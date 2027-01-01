#include "rk_fetch.h"

#import <Foundation/Foundation.h>
#include <errno.h>
#include <fcntl.h>
#include <stdatomic.h>
#include <sys/stat.h>
#include <unistd.h>

static const NSTimeInterval SILENCE_S = 30;

@interface RkFetch : NSObject <NSURLSessionDataDelegate> {
  @public
    _Atomic int32_t state;
    _Atomic uint64_t have;
    _Atomic uint32_t status;
}
@property(nonatomic) NSURLSession *session;
@property(nonatomic) dispatch_semaphore_t ended;
@property(nonatomic) uint64_t total;
@property(nonatomic) BOOL secure;
@property(nonatomic) int file;
@end

@implementation RkFetch
- (void)end:(int32_t)how {
    int32_t going = RK_FETCH_GOING;
    atomic_compare_exchange_strong(&state, &going, how);
}

- (void)endWithErrno:(int)code {
    [self end:code == ENOSPC || code == EDQUOT ? RK_FETCH_FULL : RK_FETCH_UNWRITABLE];
}

- (BOOL)startOver {
    if (ftruncate(self.file, 0) != 0 || lseek(self.file, 0, SEEK_SET) != 0) {
        [self endWithErrno:errno];
        return NO;
    }
    atomic_store(&have, 0);
    return YES;
}

- (void)URLSession:(NSURLSession *)session
                          task:(NSURLSessionTask *)task
    willPerformHTTPRedirection:(NSHTTPURLResponse *)response
                    newRequest:(NSURLRequest *)request
             completionHandler:(void (^)(NSURLRequest *))completionHandler {
    (void)session;
    (void)task;
    (void)response;
    BOOL safe = !self.secure || [request.URL.scheme.lowercaseString isEqualToString:@"https"];
    completionHandler(safe ? request : nil);
}

- (void)URLSession:(NSURLSession *)session
              dataTask:(NSURLSessionDataTask *)task
    didReceiveResponse:(NSURLResponse *)response
     completionHandler:(void (^)(NSURLSessionResponseDisposition))completionHandler {
    (void)session;
    (void)task;
    NSHTTPURLResponse *answer = (NSHTTPURLResponse *)response;
    uint64_t from = atomic_load(&have);
    BOOL go = NO;
    if (answer.statusCode == 200) {
        go = [self startOver];
    } else if (answer.statusCode == 206) {
        NSString *range = [answer valueForHTTPHeaderField:@"Content-Range"];
        NSString *wanted = [NSString stringWithFormat:@"bytes %llu-", from];
        go = [range hasPrefix:wanted];
        if (!go && [self startOver]) [self end:RK_FETCH_LOST];
    } else {
        atomic_store(&status, (uint32_t)answer.statusCode);
        if (answer.statusCode != 416 || [self startOver]) [self end:RK_FETCH_REFUSED];
    }
    completionHandler(go ? NSURLSessionResponseAllow : NSURLSessionResponseCancel);
}

- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveData:(NSData *)data {
    (void)session;
    __block int trouble = 0;
    [data enumerateByteRangesUsingBlock:^(const void *bytes, NSRange range, BOOL *stop) {
        size_t left = range.length;
        const uint8_t *at = bytes;
        uint64_t room = self.total - MIN(self.total, atomic_load(&self->have));
        if (left > room) left = (size_t)room;
        while (left > 0) {
            ssize_t wrote = write(self.file, at, left);
            if (wrote < 0 && errno == EINTR) continue;
            if (wrote <= 0) {
                trouble = wrote < 0 ? errno : EIO;
                *stop = YES;
                return;
            }
            at += wrote;
            left -= (size_t)wrote;
            atomic_fetch_add(&self->have, (uint64_t)wrote);
        }
    }];
    if (trouble) {
        [self endWithErrno:trouble];
        [task cancel];
    }
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    (void)session;
    (void)task;
    [self end:error ? RK_FETCH_LOST : RK_FETCH_DONE];
}

- (void)URLSession:(NSURLSession *)session didBecomeInvalidWithError:(NSError *)error {
    (void)session;
    (void)error;
    dispatch_semaphore_signal(self.ended);
}
@end

static BOOL allowed(NSURL *url) {
    NSString *scheme = url.scheme.lowercaseString;
    return [scheme isEqualToString:@"https"] ||
           ([scheme isEqualToString:@"http"] && [url.host isEqualToString:@"127.0.0.1"]);
}

void *rk_fetch_start(const char *address, const char *path, uint64_t total) {
    @autoreleasepool {
        RkFetch *fetch = [[RkFetch alloc] init];
        fetch.ended = dispatch_semaphore_create(0);
        fetch.total = total;
        fetch.file = open(path, O_WRONLY | O_CREAT | O_CLOEXEC, 0600);
        off_t size = fetch.file < 0 ? -1 : lseek(fetch.file, 0, SEEK_END);
        if (size < 0) {
            [fetch endWithErrno:errno];
            return (void *)CFBridgingRetain(fetch);
        }
        atomic_store(&fetch->have, (uint64_t)size);
        if ((uint64_t)size >= total) {
            [fetch end:RK_FETCH_DONE];
            return (void *)CFBridgingRetain(fetch);
        }
        NSURL *url = [NSURL URLWithString:@(address)];
        if (!allowed(url)) {
            [fetch end:RK_FETCH_REFUSED];
            return (void *)CFBridgingRetain(fetch);
        }
        fetch.secure = [url.scheme.lowercaseString isEqualToString:@"https"];

        NSURLSessionConfiguration *how = NSURLSessionConfiguration.ephemeralSessionConfiguration;
        how.URLCache = nil;
        how.HTTPCookieStorage = nil;
        how.URLCredentialStorage = nil;
        how.timeoutIntervalForRequest = SILENCE_S;
        NSOperationQueue *queue = [[NSOperationQueue alloc] init];
        queue.maxConcurrentOperationCount = 1;
        fetch.session = [NSURLSession sessionWithConfiguration:how delegate:fetch delegateQueue:queue];

        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
        [request setValue:@"identity" forHTTPHeaderField:@"Accept-Encoding"];
        [request setValue:@"Rakta" forHTTPHeaderField:@"User-Agent"];
        if (size > 0) {
            [request setValue:[NSString stringWithFormat:@"bytes=%lld-", size] forHTTPHeaderField:@"Range"];
        }
        [[fetch.session dataTaskWithRequest:request] resume];
        return (void *)CFBridgingRetain(fetch);
    }
}

int32_t rk_fetch_state(void *handle, uint64_t *have, uint32_t *status) {
    RkFetch *fetch = (__bridge RkFetch *)handle;
    int32_t state = atomic_load(&fetch->state);
    *have = atomic_load(&fetch->have);
    *status = atomic_load(&fetch->status);
    return state;
}

void rk_fetch_stop(void *handle) {
    @autoreleasepool {
        RkFetch *fetch = CFBridgingRelease(handle);
        if (fetch.session) {
            [fetch.session invalidateAndCancel];
            dispatch_semaphore_wait(fetch.ended, DISPATCH_TIME_FOREVER);
        }
        if (fetch.file >= 0) close(fetch.file);
    }
}

uint64_t rk_fetch_room(const char *folder) {
    @autoreleasepool {
        NSURL *url = [NSURL fileURLWithPath:@(folder) isDirectory:YES];
        NSNumber *important = nil;
        NSNumber *plain = nil;
        [url getResourceValue:&important forKey:NSURLVolumeAvailableCapacityForImportantUsageKey error:nil];
        [url getResourceValue:&plain forKey:NSURLVolumeAvailableCapacityKey error:nil];
        return MAX(important.unsignedLongLongValue, plain.unsignedLongLongValue);
    }
}
