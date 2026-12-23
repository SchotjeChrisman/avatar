#include "window.h"

// The Objective-C runtime, declared here because the add-on is built on Linux
// without Apple's SDK. Godot itself brings the libraries.
typedef void *Class;
typedef void *Object;
typedef void *Selector;
extern Class objc_getClass(const char *name);
extern Selector sel_registerName(const char *name);
extern void objc_msgSend(void);

// Carbon's part for keys that work in every app. It asks for no permission.
typedef struct {
	uint32_t class, kind;
} EventType;
typedef struct {
	uint32_t signature, id;
} HotKeyId;
typedef int32_t (*EventHandler)(void *next, void *event, void *data);
extern void *GetApplicationEventTarget(void);
extern int32_t InstallEventHandler(void *target, EventHandler handler, unsigned long type_count, const EventType *types, void *data, void **installed);
extern int32_t RegisterEventHotKey(uint32_t key_code, uint32_t modifiers, HotKeyId id, void *target, uint32_t options, void **registered);

extern double CGEventSourceSecondsSinceLastEventType(int32_t source, uint32_t event_type);

// Values from AppKit's NSWindow.h and NSApplication.h.
enum {
	CAN_JOIN_ALL_SPACES = 1 << 0,
	STATIONARY = 1 << 4,
	IGNORES_CYCLE = 1 << 6,
	FULL_SCREEN_AUXILIARY = 1 << 8,
	STATUS_WINDOW_LEVEL = 25,
	ACTIVATION_POLICY_ACCESSORY = 1,
	PRESENTATION_FULL_SCREEN = 1 << 10,
};

// Values from Carbon's Events.h and CarbonEvents.h.
enum {
	KEY_A = 0x00,
	OPTION_KEY = 1 << 11,
	CONTROL_KEY = 1 << 12,
	KEYBOARD_EVENTS = 'keyb',
	HOT_KEY_PRESSED = 5,
};

// Values from CoreGraphics' CGEventTypes.h.
#define COMBINED_SESSION_STATE 0
#define ANY_INPUT_EVENT UINT32_MAX

static void send_number(Object receiver, const char *selector, long number) {
	((void (*)(Object, Selector, long))objc_msgSend)(receiver, sel_registerName(selector), number);
}

static Object shared_application(void) {
	return ((Object(*)(Class, Selector))objc_msgSend)(
			objc_getClass("NSApplication"), sel_registerName("sharedApplication"));
}

void stay_above_everything(void *window) {
	// Only an accessory app may show a window over another app's fullscreen Space.
	send_number(shared_application(), "setActivationPolicy:", ACTIVATION_POLICY_ACCESSORY);
	send_number(window, "setCollectionBehavior:",
			CAN_JOIN_ALL_SPACES | STATIONARY | IGNORES_CYCLE | FULL_SCREEN_AUXILIARY);
	send_number(window, "setLevel:", STATUS_WINDOW_LEVEL);
}

bool is_fullscreen_app_in_front(void) {
	unsigned long options = ((unsigned long (*)(Object, Selector))objc_msgSend)(
			shared_application(), sel_registerName("currentSystemPresentationOptions"));
	return options & PRESENTATION_FULL_SCREEN;
}

static int64_t uncounted_presses;

static int32_t on_hide_key(void *next, void *event, void *data) {
	uncounted_presses++;
	return 0;
}

int64_t hide_key_presses(void) {
	static void *hide_key;
	if (!hide_key) {
		const EventType pressed = {KEYBOARD_EVENTS, HOT_KEY_PRESSED};
		const HotKeyId id = {'avtr', 1};
		InstallEventHandler(GetApplicationEventTarget(), on_hide_key, 1, &pressed, 0, 0);
		if (RegisterEventHotKey(KEY_A, CONTROL_KEY | OPTION_KEY, id, GetApplicationEventTarget(), 0, &hide_key) != 0)
			hide_key = &uncounted_presses; // Another app has these keys: do not ask again.
	}
	int64_t presses = uncounted_presses;
	uncounted_presses = 0;
	return presses;
}

bool is_left_alone(void *display, int64_t seconds) {
	return CGEventSourceSecondsSinceLastEventType(COMBINED_SESSION_STATE, ANY_INPUT_EVENT) >= seconds;
}

void set_click_area(void *display, void *surface, const int32_t *numbers, int64_t rectangle_count) {}
