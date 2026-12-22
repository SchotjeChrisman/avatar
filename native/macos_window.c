#include "window.h"

// The Objective-C runtime, declared here because the add-on is built on Linux
// without Apple's SDK. Godot itself brings the libraries.
typedef void *Class;
typedef void *Object;
typedef void *Selector;
extern Class objc_getClass(const char *name);
extern Selector sel_registerName(const char *name);
extern void objc_msgSend(void);

// Values from AppKit's NSWindow.h and NSApplication.h.
enum {
	CAN_JOIN_ALL_SPACES = 1 << 0,
	STATIONARY = 1 << 4,
	IGNORES_CYCLE = 1 << 6,
	FULL_SCREEN_AUXILIARY = 1 << 8,
	STATUS_WINDOW_LEVEL = 25,
	ACTIVATION_POLICY_ACCESSORY = 1,
};

static void send_number(Object receiver, const char *selector, long number) {
	((void (*)(Object, Selector, long))objc_msgSend)(receiver, sel_registerName(selector), number);
}

void stay_above_everything(void *window) {
	Object application = ((Object(*)(Class, Selector))objc_msgSend)(
			objc_getClass("NSApplication"), sel_registerName("sharedApplication"));
	// Only an accessory app may show a window over another app's fullscreen Space.
	send_number(application, "setActivationPolicy:", ACTIVATION_POLICY_ACCESSORY);
	send_number(window, "setCollectionBehavior:",
			CAN_JOIN_ALL_SPACES | STATIONARY | IGNORES_CYCLE | FULL_SCREEN_AUXILIARY);
	send_number(window, "setLevel:", STATUS_WINDOW_LEVEL);
}

void set_click_area(void *display, void *surface, const int32_t *numbers, int64_t rectangle_count) {}
