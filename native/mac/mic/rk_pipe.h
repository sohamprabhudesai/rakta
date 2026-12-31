#pragma once
#include <CoreAudioTypes/CoreAudioTypes.h>
#include <stddef.h>
#include <stdint.h>

typedef struct RkPipe RkPipe;

RkPipe *rk_pipe_new(double rate);

void rk_pipe_write_buffers(RkPipe *pipe, const AudioBufferList *list, uint32_t frames);

void rk_pipe_write(RkPipe *pipe, const float *samples, size_t count, uint32_t channels);

void rk_pipe_end(RkPipe *pipe);

size_t rk_pipe_read(RkPipe *pipe, float *out, size_t capacity);

uint64_t rk_pipe_lost(RkPipe *pipe);

void rk_pipe_free(RkPipe *pipe);
