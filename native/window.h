#pragma once
#include <stdint.h>

// What Godot cannot do with a desktop window itself. Each platform implements
// the part it needs and leaves the other one empty.

// Wayland: lets only the given rectangles catch clicks. Each rectangle is four
// numbers: x, y, width and height, in logical pixels.
void set_click_area(void *display, void *surface, const int32_t *numbers, int64_t rectangle_count);

// macOS: shows the window on every Space and above fullscreen apps, without a
// Dock icon. Call it on the main thread.
void stay_above_everything(void *window);
