#pragma once
#include <stdbool.h>
#include <stdint.h>

// What Godot cannot do with a desktop itself. A platform leaves the functions
// empty that it has no use for.

// Wayland: lets only the given rectangles catch clicks. Each rectangle is four
// numbers: x, y, width and height, in logical pixels.
void set_click_area(void *display, void *surface, const int32_t *numbers, int64_t rectangle_count);

// macOS: shows the window on every Space and above fullscreen apps, without a
// Dock icon. Call it on the main thread.
void stay_above_everything(void *window);

// True when nobody has touched the keyboard, mouse or touchpad for so many
// seconds, and no app such as a video player asked to stay awake on Wayland.
// Always false on a Wayland desktop without ext-idle-notify. The first call
// fixes the number of seconds there.
bool is_left_alone(void *display, int64_t seconds);

// macOS: whether the app in front has the whole screen to itself.
bool is_fullscreen_app_in_front(void);

// macOS: how often Control-Option-A was pressed since the last call, in any app.
// The first call claims the keys.
int64_t hide_key_presses(void);
