#include <string.h>
#include "ext-idle-notify-v1-client-protocol.h"
#include "wayland_registry.h"
#include "window.h"

#define MILLISECONDS 1000

static struct wl_seat *seat;
static struct ext_idle_notifier_v1 *notifier;
static bool is_idle;

static void on_global(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version) {
	if (!seat && strcmp(interface, wl_seat_interface.name) == 0)
		seat = wl_registry_bind(registry, name, &wl_seat_interface, 1);
	else if (strcmp(interface, ext_idle_notifier_v1_interface.name) == 0)
		notifier = wl_registry_bind(registry, name, &ext_idle_notifier_v1_interface, 1);
}

static void on_capabilities(void *data, struct wl_seat *own_seat, uint32_t capabilities) {}

static const struct wl_seat_listener seat_listener = {.capabilities = on_capabilities};

static void on_idled(void *data, struct ext_idle_notification_v1 *notification) {
	is_idle = true;
}

static void on_resumed(void *data, struct ext_idle_notification_v1 *notification) {
	is_idle = false;
}

static const struct ext_idle_notification_v1_listener notification_listener = {on_idled, on_resumed};

bool is_left_alone(void *display, int64_t seconds) {
	static struct wl_event_queue *queue;
	if (!queue) {
		queue = find_globals(display, on_global);
		if (seat && notifier) {
			wl_seat_add_listener(seat, &seat_listener, NULL);
			struct ext_idle_notification_v1 *notification =
					ext_idle_notifier_v1_get_idle_notification(notifier, (uint32_t)(seconds * MILLISECONDS), seat);
			ext_idle_notification_v1_add_listener(notification, &notification_listener, NULL);
			wl_display_flush(display);
		}
	}
	// Godot's thread reads from the desktop; this only handles what has arrived.
	wl_display_dispatch_queue_pending(display, queue);
	return is_idle;
}
