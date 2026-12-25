// The Blood code of the widget extension, from the exports in the widget package's bridge.blood.
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
uint64_t blood_widget_draw(const uint8_t *kind, size_t kind_size, uint32_t size, double now, bool preview, const uint8_t *data, size_t data_size, uint8_t *out, size_t room);
uint64_t blood_widget_tap(const uint8_t *kind, size_t kind_size, const uint8_t *action, size_t action_size, double now, const uint8_t *data, size_t data_size, uint8_t *out, size_t room);
int32_t blood_thread_enter(void);
void blood_thread_leave(void);
