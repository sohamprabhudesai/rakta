#include "rk_spell.h"

#import <AppKit/AppKit.h>
#include <stdatomic.h>

enum { RK_MISSPELT = 0, RK_KNOWN = 1, RK_NO_ANSWER = -1 };

static atomic_int waiting;

static dispatch_queue_t rk_queue(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        queue = dispatch_queue_create("rakta.spell", DISPATCH_QUEUE_SERIAL);
    });
    return queue;
}

static int32_t rk_ask(NSString *word) {
    NSSpellChecker *checker = NSSpellChecker.sharedSpellChecker;
    if (checker == nil) return RK_NO_ANSWER;
    NSArray<NSString *> *languages = checker.availableLanguages;
    BOOL asked = NO;
    for (NSString *wanted in @[ @"en", @"en_US", @"en_GB", @"en_IN" ]) {
        if (![languages containsObject:wanted]) continue;
        asked = YES;
        NSRange wrong = [checker checkSpellingOfString:word startingAt:0 language:wanted wrap:NO inSpellDocumentWithTag:0 wordCount:NULL];
        if (wrong.location == NSNotFound || wrong.length == 0) return RK_KNOWN;
    }
    return asked ? RK_MISSPELT : RK_NO_ANSWER;
}

int32_t rk_spell_check(const uint8_t *word, size_t length, uint32_t wait_ms) {
    @autoreleasepool {
        NSString *text = [[NSString alloc] initWithBytes:word length:length encoding:NSUTF8StringEncoding];
        if (text.length == 0 || atomic_load(&waiting) > 0) return RK_NO_ANSWER;
        dispatch_semaphore_t done = dispatch_semaphore_create(0);
        __block int32_t answer = RK_NO_ANSWER;
        atomic_fetch_add(&waiting, 1);
        dispatch_async(rk_queue(), ^{
            @autoreleasepool {
                @try {
                    answer = rk_ask(text);
                } @catch (NSException *exception) {
                    answer = RK_NO_ANSWER;
                }
            }
            atomic_fetch_sub(&waiting, 1);
            dispatch_semaphore_signal(done);
        });
        if (dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, (int64_t)wait_ms * NSEC_PER_MSEC)) != 0) return RK_NO_ANSWER;
        return answer;
    }
}

void rk_spell_warm(void) {
    dispatch_async(rk_queue(), ^{
        @autoreleasepool {
            @try {
                (void)rk_ask(@"hello");
            } @catch (NSException *exception) {
            }
        }
    });
}
