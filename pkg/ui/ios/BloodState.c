// Where Blood 0.0.22's runtime keeps its state. Debug builds only.
//
// Code that arrives while the app runs brings its own copy of the runtime, with nothing in it. Exchanging the
// two states hands it everything the app holds, and leaves the old code an empty runtime of its own, so that
// anything still pointing at old code cannot reuse memory the new code owns.
#if BLOOD_RELOAD
#include "BloodState.h"

#ifdef __APPLE__
#define NAME(name) "___blood_" #name
// A thread gives its memory back through a mark that no other file can name. The new code has its own, and sets it when
// it first runs on the thread.
#define ATTACH(X)
#else
#define NAME(name) "__blood_" #name
#define ATTACH(X) X(arena_key, 4) X(arena_key_ok, 1)
#endif
#define SHARED(X) X(argc, 4) X(argv, 8) X(environ, 8) ATTACH(X)
#define THREAD(X) X(rt_tls, 512) X(heap_deadline, 8) X(copy_deadline, 8) X(steps_left, 8) X(heap_allocs, 8) X(heap_bytes, 8) \
    X(arena_base, 8) X(arena_wm, 8) X(buffer_copies, 8) X(active_scope, 8) X(dead_head, 8) X(arena_drops, 8) \
    X(ctx_restore_head, 8) X(stack_cap_head, 8)
#define FIRST(X, Y) X(rt_root, 1024) Y(tls_tid, 8)
#define DECLARE_SHARED(name, size) extern char name[size] __asm__(NAME(name));
#define DECLARE_THREAD(name, size) extern _Thread_local char name[size] __asm__(NAME(name));
FIRST(DECLARE_SHARED, DECLARE_THREAD)
SHARED(DECLARE_SHARED)
THREAD(DECLARE_THREAD)

__attribute__((visibility("default"))) size_t blood_hot_state(BloodPart *parts) {
    size_t n = 0;
#define PART(name, size) parts[n++] = (BloodPart){ name, size };
    FIRST(PART, PART)
    SHARED(PART)
    THREAD(PART)
    return n;
}

int blood_last_trap_code(void);
const char *blood_last_trap_msg(void);
__attribute__((visibility("default"))) const char *blood_hot_trap(void) { return blood_last_trap_code() ? blood_last_trap_msg() : NULL; }
#endif
