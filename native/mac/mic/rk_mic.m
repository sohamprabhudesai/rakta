#include "rk_mic.h"

#import <AVFoundation/AVFoundation.h>
#import <CoreAudio/CoreAudio.h>
#include <stdio.h>
#include <stdlib.h>

#include "rk_pipe.h"

struct RkMic {
    AVAudioEngine *engine;
    RkPipe *pipe;
    AudioObjectID device;
    double rate;
};

static RkMic *spare;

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

static bool read_property(AudioObjectID object, AudioObjectPropertySelector selector, void *into, UInt32 size) {
    AudioObjectPropertyAddress address = {selector, kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain};
    return AudioObjectGetPropertyData(object, &address, 0, NULL, &size, into) == noErr;
}

static AudioObjectID default_input(void) {
    AudioObjectID device = kAudioObjectUnknown;
    read_property(kAudioObjectSystemObject, kAudioHardwarePropertyDefaultInputDevice, &device, sizeof device);
    return device;
}

static double rate_of(AudioObjectID device) {
    double rate = 0;
    read_property(device, kAudioDevicePropertyNominalSampleRate, &rate, sizeof rate);
    return rate;
}

static RkMic *build(uint8_t *err, size_t err_len) {
    if (rk_mic_permission() != 1) return fail(err, err_len, @"Microphone access is not allowed");
    RkPipe *pipe = NULL;
    NSString *reason = nil;
    @try {
        AudioObjectID device = default_input();
        double rate = rate_of(device);
        AVAudioEngine *engine = [[AVAudioEngine alloc] init];
        AVAudioInputNode *input = engine.inputNode;
        AVAudioFormat *format = [input outputFormatForBus:0];
        if (format.sampleRate <= 0 || format.channelCount == 0) return fail(err, err_len, @"No microphone was found");
        pipe = rk_pipe_new(format.sampleRate);
        if (!pipe) return fail(err, err_len, @"The microphone's sample rate is not supported");

        RkPipe *to = pipe;
        AVAudioSinkNode *sink = [[AVAudioSinkNode alloc]
            initWithReceiverBlock:^OSStatus(const AudioTimeStamp *time, AVAudioFrameCount frames, const AudioBufferList *data) {
                (void)time;
                rk_pipe_write_buffers(to, data, frames);
                return noErr;
            }];
        [engine attachNode:sink];
        [engine connect:input to:sink format:format];
        RkMic *mic = calloc(1, sizeof *mic);
        if (mic) {
            mic->engine = engine;
            mic->pipe = pipe;
            mic->device = device;
            mic->rate = rate;
            return mic;
        }
        reason = @"Out of memory";
    } @catch (NSException *exception) {
        reason = exception.reason;
    }
    if (pipe) rk_pipe_free(pipe);
    return fail(err, err_len, reason ?: @"The microphone did not start");
}

static bool begin(RkMic *mic, uint8_t *err, size_t err_len) {
    NSString *reason = nil;
    @try {
        NSError *error = nil;
        if ([mic->engine startAndReturnError:&error]) return true;
        reason = error.localizedDescription;
    } @catch (NSException *exception) {
        reason = exception.reason;
    }
    fail(err, err_len, reason ?: @"The microphone did not start");
    return false;
}

static bool is_current(RkMic *mic) {
    return mic->device == default_input() && mic->rate == rate_of(mic->device);
}

void rk_mic_prepare(void) {
    @autoreleasepool {
        if (spare && is_current(spare)) return;
        if (spare) rk_mic_free(spare);
        spare = build(NULL, 0);
        if (!spare) return;
        @try {
            [spare->engine prepare];
        } @catch (NSException *exception) {
            (void)exception;
            rk_mic_free(spare);
            spare = NULL;
        }
    }
}

RkMic *rk_mic_start(uint8_t *err, size_t err_len) {
    @autoreleasepool {
        RkMic *mic = spare;
        spare = NULL;
        if (mic) {
            if (rk_mic_permission() == 1 && is_current(mic) && begin(mic, err, err_len)) return mic;
            rk_mic_free(mic);
        }
        mic = build(err, err_len);
        if (!mic || begin(mic, err, err_len)) return mic;
        rk_mic_free(mic);
        return NULL;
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
