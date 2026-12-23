#include <string.h>
#include "wayland_registry.h"
#include "window.h"

static struct wl_compositor *compositor;

static void on_global(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version) {
	if (strcmp(interface, wl_compositor_interface.name) == 0)
		compositor = wl_registry_bind(registry, name, &wl_compositor_interface, 1);
}

static void find_compositor(struct wl_display *display) {
	struct wl_event_queue *queue = find_globals(display, on_global);
	if (compositor)
		wl_proxy_set_queue((struct wl_proxy *)compositor, NULL);
	wl_event_queue_destroy(queue);
}

void set_click_area(void *display, void *surface, const int32_t *numbers, int64_t rectangle_count) {
	if (!compositor)
		find_compositor(display);
	if (!compositor)
		return;
	struct wl_region *region = wl_compositor_create_region(compositor);
	for (int64_t index = 0; index < rectangle_count; index++) {
		const int32_t *rectangle = numbers + index * 4;
		wl_region_add(region, rectangle[0], rectangle[1], rectangle[2], rectangle[3]);
	}
	// Takes effect with the next frame Godot draws.
	wl_surface_set_input_region(surface, region);
	wl_region_destroy(region);
}

void stay_above_everything(void *window) {}

bool is_fullscreen_app_in_front(void) {
	return false;
}

int64_t hide_key_presses(void) {
	return 0;
}
