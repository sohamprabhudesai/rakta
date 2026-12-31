#include "rk_mic.h"

#import <AVFoundation/AVFoundation.h>
#include <stdio.h>
#include <stdlib.h>

#include "rk_pipe.h"

struct RkMic {
    AVAudioEngine *engine;
    RkPipe *pipe;
};

int32_t rk_mic_permission(void) {
    switch ([AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio]) {
        case AVAuthorizationStatusNotDetermined: return 0;
        case AVAuthorizationStatusAuthorized: return 1;
        default: return 2;
    }
}

void rk_mic_ask(void) {
    @autoreleasepool {
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^(BOOL allowed) { (void)allowed; }];
    }
}

static RkMic *fail(uint8_t *err, size_t err_len, NSString *reason) {
    if (err_len > 0) snprintf((char *)err, err_len, "%s", reason.UTF8String);
    return NULL;
}

RkMic *rk_mic_start(uint8_t *err, size_t err_len) {
    @autoreleasepool {
        if (rk_mic_permission() != 1) return fail(err, err_len, @"Microphone access is not allowed");
        RkPipe *pipe = NULL;
        NSString *reason = nil;
        // AVAudioEngine throws if the device changes while it is being set up.
        @try {
            AVAudioEngine *engine = [[AVAudioEngine alloc] init];
            AVAudioInputNode *input = engine.inputNode;
            AVAudioFormat *format = [input outputFormatForBus:0];
            if (format.sampleRate <= 0 || format.channelCount == 0) return fail(err, err_len, @"No microphone was found");
            pipe = rk_pipe_new(format.sampleRate);
            if (!pipe) return fail(err, err_len, @"The microphone's sample rate is not supported");

            // This block runs on the real-time thread. It captures one plain
            // pointer, so it has no Objective-C object to retain or message.
            RkPipe *to = pipe;
            AVAudioSinkNode *sink = [[AVAudioSinkNode alloc]
                initWithReceiverBlock:^OSStatus(const AudioTimeStamp *time, AVAudioFrameCount frames, const AudioBufferList *data) {
                    (void)time;
                    rk_pipe_write_buffers(to, data, frames);
                    return noErr;
                }];
            [engine attachNode:sink];
            [engine connect:input to:sink format:format];
            NSError *error = nil;
            if ([engine startAndReturnError:&error]) {
                RkMic *mic = calloc(1, sizeof *mic);
                if (mic) {
                    mic->engine = engine;
                    mic->pipe = pipe;
                    return mic;
                }
                [engine stop];
                reason = @"Out of memory";
            } else {
                reason = error.localizedDescription;
            }
        } @catch (NSException *exception) {
            reason = exception.reason;
        }
        if (pipe) rk_pipe_free(pipe);
        return fail(err, err_len, reason ?: @"The microphone did not start");
    }
}

size_t rk_mic_read(RkMic *mic, float *out, size_t capacity) {
    return rk_pipe_read(mic->pipe, out, capacity);
}

int32_t rk_mic_running(RkMic *mic) {
    return mic->engine.isRunning;
}

uint64_t rk_mic_lost(RkMic *mic) {
    return rk_pipe_lost(mic->pipe);
}

void rk_mic_stop(RkMic *mic) {
    @autoreleasepool {
        [mic->engine stop];
        rk_pipe_end(mic->pipe);
    }
}

void rk_mic_free(RkMic *mic) {
    @autoreleasepool {
        [mic->engine stop];
        mic->engine = nil;
        rk_pipe_free(mic->pipe);
        free(mic);
    }
}
