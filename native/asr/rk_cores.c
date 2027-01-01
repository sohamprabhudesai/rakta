#ifdef __ANDROID__
#define _GNU_SOURCE
#include <sched.h>
#include <stdio.h>
#else
#include <stddef.h>
#include <sys/sysctl.h>
#endif
#include <stdint.h>

#ifdef __ANDROID__
uint32_t rk_asr_cores(void) {
    int capacity[CPU_SETSIZE];
    int count = 0;
    int most = 0;
    for (; count < CPU_SETSIZE; count++) {
        char path[64];
        snprintf(path, sizeof path, "/sys/devices/system/cpu/cpu%d/cpu_capacity", count);
        FILE *file = fopen(path, "r");
        if (!file) break;
        if (fscanf(file, "%d", &capacity[count]) != 1) capacity[count] = 0;
        fclose(file);
        if (capacity[count] > most) most = capacity[count];
    }
    if (most == 0) return 1;
    cpu_set_t big;
    CPU_ZERO(&big);
    uint32_t cores = 0;
    for (int i = 0; i < count; i++) {
        if (capacity[i] * 10 >= most * 9) {
            CPU_SET(i, &big);
            cores++;
        }
    }
    return sched_setaffinity(0, sizeof big, &big) == 0 ? cores : 1;
}
#else
uint32_t rk_asr_cores(void) {
    int32_t cores = 0;
    size_t size = sizeof cores;
    if (sysctlbyname("hw.perflevel0.physicalcpu", &cores, &size, NULL, 0) != 0 || cores < 1) return 1;
    return (uint32_t)cores;
}
#endif
