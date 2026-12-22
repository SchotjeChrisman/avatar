#include <string.h>
#include <wayland-client.h>
#include "window.h"

static struct wl_compositor *compositor;

static void on_global(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version) {
	if (strcmp(interface, wl_compositor_interface.name) == 0)
		compositor = wl_registry_bind(registry, name, &wl_compositor_interface, 1);
}

static void on_global_remove(void *data, struct wl_registry *registry, uint32_t name) {}

static const struct wl_registry_listener registry_listener = {on_global, on_global_remove};

// Uses a queue of its own, because Godot reads the default one on another thread.
static void find_compositor(struct wl_display *display) {
	struct wl_event_queue *queue = wl_display_create_queue(display);
	struct wl_display *own_display = wl_proxy_create_wrapper(display);
	wl_proxy_set_queue((struct wl_proxy *)own_display, queue);
	struct wl_registry *registry = wl_display_get_registry(own_display);
	wl_proxy_wrapper_destroy(own_display);
	wl_registry_add_listener(registry, &registry_listener, NULL);
	wl_display_roundtrip_queue(display, queue);
	wl_registry_destroy(registry);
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
