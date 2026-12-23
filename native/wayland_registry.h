#pragma once
#include <wayland-client.h>

// Asks the desktop for its interfaces on an event queue of the add-on's own,
// because Godot reads the default queue on another thread. Returns the queue;
// what on_global binds stays on it.
struct wl_event_queue *find_globals(struct wl_display *display, void (*on_global)(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version));
