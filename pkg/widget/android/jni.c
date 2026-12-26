// The way from Kotlin into the Blood code of the widgets, from the exports in the widget package's bridge.blood. It is
// linked into that code's own library, libveinwidget.so, so that drawing a widget does not load the app.
#include <jni.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>

uint64_t blood_widget_draw(const uint8_t *kind, size_t kind_size, uint32_t size, double now, bool preview, const uint8_t *data, size_t data_size, uint8_t *out, size_t room);
uint64_t blood_widget_tap(const uint8_t *kind, size_t kind_size, const uint8_t *action, size_t action_size, double now, const uint8_t *data, size_t data_size, uint8_t *out, size_t room);
int32_t blood_thread_enter(void);
void blood_thread_leave(void);

typedef struct { jbyte *at; jsize size; } Given;
static Given take(JNIEnv *e, jbyteArray a) { return (Given){ (*e)->GetByteArrayElements(e, a, NULL), (*e)->GetArrayLength(e, a) }; }
static void back(JNIEnv *e, jbyteArray a, Given g) { (*e)->ReleaseByteArrayElements(e, a, g.at, JNI_ABORT); }

static jbyteArray give(JNIEnv *e, const uint8_t *bytes, size_t n) {
    jbyteArray a = (*e)->NewByteArray(e, (jsize)n);
    if (a && n) (*e)->SetByteArrayRegion(e, a, 0, (jsize)n, (const jbyte *)bytes);
    return a;
}

// Each export says how much it has to say, so a second round has the room for it.
#define ANSWER(call) \
    size_t room = 16384; \
    for (int i = 0; i < 2; i++) { \
        uint8_t *out = malloc(room); \
        if (!out) break; \
        size_t n = (size_t)(call); \
        if (n <= room) { result = give(e, out, n); free(out); break; } \
        free(out); room = n; \
    }

JNIEXPORT jbyteArray JNICALL Java_blood_widget_Code_draw(JNIEnv *e, jclass c, jbyteArray kind, jint size, jdouble now, jbyteArray data) {
    jbyteArray result = NULL;
    if (blood_thread_enter() != 0) return NULL;
    Given k = take(e, kind), d = take(e, data);
    ANSWER(blood_widget_draw((const uint8_t *)k.at, k.size, (uint32_t)size, now, false, (const uint8_t *)d.at, d.size, out, room))
    back(e, kind, k); back(e, data, d);
    blood_thread_leave();
    return result;
}

JNIEXPORT jbyteArray JNICALL Java_blood_widget_Code_tap(JNIEnv *e, jclass c, jbyteArray kind, jbyteArray action, jdouble now, jbyteArray data) {
    jbyteArray result = NULL;
    if (blood_thread_enter() != 0) return NULL;
    Given k = take(e, kind), a = take(e, action), d = take(e, data);
    ANSWER(blood_widget_tap((const uint8_t *)k.at, k.size, (const uint8_t *)a.at, a.size, now, (const uint8_t *)d.at, d.size, out, room))
    back(e, kind, k); back(e, action, a); back(e, data, d);
    blood_thread_leave();
    return result;
}
