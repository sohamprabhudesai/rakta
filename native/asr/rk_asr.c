#include "rk_asr.h"

#include <stdlib.h>
#include <sys/sysctl.h>
#include <time.h>

#include "tinyasr.h"

struct RkAsr {
    tinyasr_models *models;
    tinyasr_session *session;
};

static double now_seconds(void) {
    return (double)clock_gettime_nsec_np(CLOCK_UPTIME_RAW) / 1e9;
}

// TinyASR is fastest on the performance cores alone.
static uint32_t performance_cores(void) {
    int32_t cores = 0;
    size_t size = sizeof cores;
    if (sysctlbyname("hw.perflevel0.physicalcpu", &cores, &size, NULL, 0) != 0 || cores < 1) return 1;
    return (uint32_t)cores;
}

static void close_session(RkAsr *asr) {
    tinyasr_session_free(asr->session);
    asr->session = NULL;
}

RkAsr *rk_asr_load(const char *model, const char *vad, uint8_t *err, size_t err_len) {
    RkAsr *asr = calloc(1, sizeof *asr);
    if (!asr) return NULL;
    asr->models = tinyasr_load_file(model, vad, (char *)err, err_len);
    if (!asr->models) {
        free(asr);
        return NULL;
    }
    tinyasr_set_threads(asr->models, performance_cores());
    return asr;
}

int32_t rk_asr_start(RkAsr *asr, const char *lang, const char *vocabulary, uint8_t *err, size_t err_len) {
    close_session(asr);
    asr->session = tinyasr_session_new(asr->models, lang, now_seconds, 0, 0, (char *)err, err_len);
    if (!asr->session) return -1;
    if (vocabulary[0]) tinyasr_session_set_context(asr->session, vocabulary, NULL, NULL, 0);
    return 0;
}

const char *rk_asr_push(RkAsr *asr, const float *samples, size_t count) {
    return tinyasr_session_push(asr->session, samples, count);
}

const char *rk_asr_finish(RkAsr *asr) {
    return tinyasr_session_finish(asr->session);
}

void rk_asr_unload(RkAsr *asr) {
    close_session(asr);
    tinyasr_free(asr->models);
    free(asr);
}
