#include "wayland_registry.h"

static void on_global_remove(void *data, struct wl_registry *registry, uint32_t name) {}

struct wl_event_queue *find_globals(struct wl_display *display, void (*on_global)(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version)) {
	struct wl_event_queue *queue = wl_display_create_queue(display);
	struct wl_display *own_display = wl_proxy_create_wrapper(display);
	wl_proxy_set_queue((struct wl_proxy *)own_display, queue);
	struct wl_registry *registry = wl_display_get_registry(own_display);
	wl_proxy_wrapper_destroy(own_display);
	const struct wl_registry_listener listener = {on_global, on_global_remove};
	wl_registry_add_listener(registry, &listener, NULL);
	wl_display_roundtrip_queue(display, queue);
	wl_registry_destroy(registry);
	return queue;
}
