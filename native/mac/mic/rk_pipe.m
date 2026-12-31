#include "rk_pipe.h"

#import <AVFAudio/AVFAudio.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>

enum {
    RING_FRAMES = 1 << 17, // 2.7 seconds at 48 kHz
    CHUNK_FRAMES = 4096,
    MAX_TEST_CHANNELS = 8,
};

struct RkPipe {
    // The writer moves head and the reader moves tail. Both only grow.
    _Atomic uint64_t head;
    _Atomic uint64_t tail;
    _Atomic uint64_t lost;
    float ring[RING_FRAMES];

    // Only the reader touches the rest.
    bool ended;
    AVAudioConverter *converter;
    AVAudioPCMBuffer *input;
    AVAudioPCMBuffer *output;
    uint32_t output_at;
};

_Static_assert(ATOMIC_LLONG_LOCK_FREE == 2, "the ring must not lock");

RkPipe *rk_pipe_new(double rate) {
    if (!(rate > 0)) return NULL;
    @autoreleasepool {
        AVAudioFormat *from = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:rate channels:1];
        AVAudioFormat *to = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:16000 channels:1];
        AVAudioConverter *converter = [[AVAudioConverter alloc] initFromFormat:from toFormat:to];
        RkPipe *pipe = converter ? calloc(1, sizeof *pipe) : NULL;
        if (!pipe) return NULL;
        pipe->converter = converter;
        pipe->input = [[AVAudioPCMBuffer alloc] initWithPCMFormat:from frameCapacity:CHUNK_FRAMES];
        pipe->output = [[AVAudioPCMBuffer alloc] initWithPCMFormat:to frameCapacity:CHUNK_FRAMES];
        return pipe;
    }
}

// Runs on the real-time thread: plain memory and atomics only.
void rk_pipe_write_buffers(RkPipe *pipe, const AudioBufferList *list, uint32_t frames) {
    uint32_t channels = 0;
    for (uint32_t b = 0; b < list->mNumberBuffers; b++) channels += list->mBuffers[b].mNumberChannels;
    if (channels == 0) return;

    uint64_t head = atomic_load_explicit(&pipe->head, memory_order_relaxed);
    uint64_t space = RING_FRAMES - (head - atomic_load_explicit(&pipe->tail, memory_order_acquire));
    uint32_t count = frames < space ? frames : (uint32_t)space;
    for (uint32_t i = 0; i < count; i++) {
        float sum = 0;
        for (uint32_t b = 0; b < list->mNumberBuffers; b++) {
            const AudioBuffer *buffer = &list->mBuffers[b];
            const float *frame = (const float *)buffer->mData + (size_t)i * buffer->mNumberChannels;
            for (uint32_t c = 0; c < buffer->mNumberChannels; c++) sum += frame[c];
        }
        pipe->ring[(head + i) % RING_FRAMES] = sum / (float)channels;
    }
    atomic_store_explicit(&pipe->head, head + count, memory_order_release);
    if (count < frames) atomic_fetch_add_explicit(&pipe->lost, frames - count, memory_order_relaxed);
}

void rk_pipe_write(RkPipe *pipe, const float *samples, size_t count, uint32_t channels) {
    if (channels == 0 || channels > MAX_TEST_CHANNELS) return;
    struct {
        AudioBufferList list;
        AudioBuffer more[MAX_TEST_CHANNELS - 1];
    } buffers;
    uint32_t frames = (uint32_t)(count / channels);
    AudioBuffer *buffer = buffers.list.mBuffers;
    buffers.list.mNumberBuffers = channels;
    for (uint32_t c = 0; c < channels; c++) {
        buffer[c] = (AudioBuffer){
            .mNumberChannels = 1,
            .mDataByteSize = frames * (uint32_t)sizeof(float),
            .mData = (void *)(samples + (size_t)c * frames),
        };
    }
    rk_pipe_write_buffers(pipe, &buffers.list, frames);
}

void rk_pipe_end(RkPipe *pipe) {
    pipe->ended = true;
}

// Moves up to `most` samples from the ring into the converter's input buffer.
static uint32_t take(RkPipe *pipe, uint32_t most) {
    uint64_t tail = atomic_load_explicit(&pipe->tail, memory_order_relaxed);
    uint64_t ready = atomic_load_explicit(&pipe->head, memory_order_acquire) - tail;
    uint32_t count = most < CHUNK_FRAMES ? most : CHUNK_FRAMES;
    if (ready < count) count = (uint32_t)ready;
    float *into = pipe->input.floatChannelData[0];
    for (uint32_t i = 0; i < count; i++) into[i] = pipe->ring[(tail + i) % RING_FRAMES];
    pipe->input.frameLength = count;
    atomic_store_explicit(&pipe->tail, tail + count, memory_order_release);
    return count;
}

size_t rk_pipe_read(RkPipe *pipe, float *out, size_t capacity) {
    @autoreleasepool {
        size_t done = 0;
        while (done < capacity) {
            if (pipe->output_at == pipe->output.frameLength) {
                pipe->output_at = 0;
                pipe->output.frameLength = 0;
                NSError *error = nil;
                [pipe->converter convertToBuffer:pipe->output
                                           error:&error
                              withInputFromBlock:^AVAudioBuffer *(AVAudioPacketCount want, AVAudioConverterInputStatus *status) {
                                  if (take(pipe, want) > 0) {
                                      *status = AVAudioConverterInputStatus_HaveData;
                                      return pipe->input;
                                  }
                                  *status = pipe->ended ? AVAudioConverterInputStatus_EndOfStream
                                                        : AVAudioConverterInputStatus_NoDataNow;
                                  return nil;
                              }];
                if (pipe->output.frameLength == 0) break;
            }
            size_t count = pipe->output.frameLength - pipe->output_at;
            if (count > capacity - done) count = capacity - done;
            memcpy(out + done, pipe->output.floatChannelData[0] + pipe->output_at, count * sizeof *out);
            pipe->output_at += (uint32_t)count;
            done += count;
        }
        return done;
    }
}

uint64_t rk_pipe_lost(RkPipe *pipe) {
    return atomic_load_explicit(&pipe->lost, memory_order_relaxed);
}

void rk_pipe_free(RkPipe *pipe) {
    pipe->converter = nil;
    pipe->input = nil;
    pipe->output = nil;
    free(pipe);
}
