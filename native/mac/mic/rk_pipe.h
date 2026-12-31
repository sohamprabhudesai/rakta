// Carries audio from the real-time callback to the app: a lock-free ring of
// mono samples at the microphone's rate, resampled to 16 kHz when read.
// One thread writes and one thread reads.
#pragma once
#include <CoreAudioTypes/CoreAudioTypes.h>
#include <stddef.h>
#include <stdint.h>

typedef struct RkPipe RkPipe;

// Returns NULL if the rate cannot be converted to 16 kHz.
RkPipe *rk_pipe_new(double rate);

// Mixes the channels to mono and stores them. Safe on the real-time thread: it
// never allocates, locks or waits. Samples that do not fit are counted as lost.
void rk_pipe_write_buffers(RkPipe *pipe, const AudioBufferList *list, uint32_t frames);

// The same, for tests: samples holds each channel in turn, up to 8 of them.
void rk_pipe_write(RkPipe *pipe, const float *samples, size_t count, uint32_t channels);

// Says that no more audio will be written, so reading also gives the last
// samples still held by the resampler.
void rk_pipe_end(RkPipe *pipe);

// Fills out with 16 kHz mono samples and returns how many. 0 means none yet,
// or none left after rk_pipe_end.
size_t rk_pipe_read(RkPipe *pipe, float *out, size_t capacity);

// Samples dropped because the reader fell behind, at the microphone's rate.
uint64_t rk_pipe_lost(RkPipe *pipe);

void rk_pipe_free(RkPipe *pipe);
