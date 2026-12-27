#pragma once
#include <stddef.h>
#include <stdint.h>
#include <string.h>
#ifdef __cplusplus
extern "C" {
#endif
#define BLOOD_PARTS 32
typedef struct { char *at; size_t size; } BloodPart;
// Lists the runtime state of the calling thread and of the process, always in the same order.
// The first is the process-wide root, and the second is the variable whose address names the calling thread.
size_t blood_hot_state(BloodPart *parts);
// Why the code it is linked with last trapped, or NULL.
const char *blood_hot_trap(void);

// `std.hot` notes which thread owns a value. Blood names a thread by an address inside its runtime.
static inline void blood_rename_thread(char *root, char *from, char *to) {
    enum { TableReady = 256, TableBase = 264, TableCount = 272, Entry = 64, Owner = 40 };
    if (*(uint32_t *)(root + TableReady) != 2) return;
    char *base = *(char **)(root + TableBase);
    for (uint64_t i = 1; i < *(uint64_t *)(root + TableCount); i++) {
        char **owner = (char **)(base + i * Entry + Owner);
        if (*owner == from) *owner = to;
    }
}
// Swaps the runtime state of two pieces of code, so the app's data moves from one to the other.
static inline void blood_exchange(size_t (*a)(BloodPart *), size_t (*b)(BloodPart *)) {
    BloodPart x[BLOOD_PARTS], y[BLOOD_PARTS];
    size_t n = a(x);
    b(y);
    char keep[1024];
    for (size_t i = 0; i < n; i++) {
        memcpy(keep, x[i].at, x[i].size);
        memcpy(x[i].at, y[i].at, x[i].size);
        memcpy(y[i].at, keep, x[i].size);
    }
    blood_rename_thread(y[0].at, x[1].at, y[1].at);
    blood_rename_thread(x[0].at, y[1].at, x[1].at);
}
#ifdef __cplusplus
}
#endif
