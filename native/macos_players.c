#include "apple_objects.h"
#include "sound.h"

extern int32_t IOPMCopyAssertionsByProcess(Table *assertions);
extern List CGWindowListCopyWindowInfo(uint32_t options, uint32_t window);
typedef struct {
	double x, y, width, height;
} Rectangle;
extern bool CGRectMakeWithDictionaryRepresentation(Table table, Rectangle *rectangle);
extern int32_t getpid(void);
// Which app a helper process belongs to; browsers play sound in helpers.
extern int32_t responsibility_get_pid_responsible_for_pid(int32_t process) __attribute__((weak_import));

// Values from CoreAudio's AudioHardware.h and CoreGraphics' CGWindow.h.
enum {
	PROCESS_LIST = 'prs#',
	PROCESS_ID = 'ppid',
	IS_RUNNING_INPUT = 'piri',
	IS_RUNNING_OUTPUT = 'piro',
	ON_SCREEN_ONLY = 1 << 0,
	WITHOUT_DESKTOP = 1 << 4,
};

// Above these are menus and the like; a floating video is just above a window.
#define HIGHEST_LAYER 3
// Smaller ones are tooltips and buttons.
#define SMALLEST_WIDTH 200
#define SMALLEST_HEIGHT 110

#define MOST_PLAYERS 32
#define MOST_PROCESSES 512
#define FACT_COUNT (WINDOW_HEIGHT + 1)

static struct {
	int32_t app;
	int64_t facts[FACT_COUNT];
} players[MOST_PLAYERS];
static int64_t player_count;

static int64_t *facts_of(int32_t process) {
	int32_t app = responsibility_get_pid_responsible_for_pid ? responsibility_get_pid_responsible_for_pid(process) : process;
	if (app <= 0)
		app = process;
	for (int64_t index = 0; index < player_count; index++)
		if (players[index].app == app)
			return players[index].facts;
	if (player_count == MOST_PLAYERS)
		return 0;
	players[player_count].app = app;
	for (int fact = 0; fact < FACT_COUNT; fact++)
		players[player_count].facts[fact] = 0;
	return players[player_count++].facts;
}

static uint32_t number_of(AudioObject object, uint32_t selector) {
	const AudioProperty property = {selector, EVERYWHERE, 0};
	uint32_t number = 0, size = sizeof(number);
	return AudioObjectGetPropertyData(object, &property, 0, 0, &size, &number) == 0 ? number : 0;
}

static void find_sound(void) {
	static AudioObject processes[MOST_PROCESSES];
	const AudioProperty list = {PROCESS_LIST, EVERYWHERE, 0};
	uint32_t size = sizeof(processes);
	if (AudioObjectGetPropertyData(AUDIO_SYSTEM, &list, 0, 0, &size, processes) != 0)
		return;
	for (uint32_t index = 0; index < size / sizeof(AudioObject); index++) {
		bool plays = number_of(processes[index], IS_RUNNING_OUTPUT);
		bool records = number_of(processes[index], IS_RUNNING_INPUT);
		int32_t process = plays || records ? (int32_t)number_of(processes[index], PROCESS_ID) : 0;
		// The avatar itself listens.
		int64_t *facts = process > 0 && process != getpid() ? facts_of(process) : 0;
		if (!facts)
			continue;
		facts[PLAYS_SOUND] |= plays;
		facts[USES_MICROPHONE] |= records;
	}
}

static int32_t whole_number(Table table, const char *key) {
	Text name = text_of(key);
	Reference number = CFDictionaryGetValue(table, name);
	int32_t value = 0;
	if (number)
		CFNumberGetValue(number, INT32_NUMBER, &value);
	CFRelease(name);
	return value;
}

static bool keeps_screen_on(List assertions) {
	Text key = text_of("AssertType"), old_name = text_of("NoDisplaySleepAssertion"), new_name = text_of("PreventUserIdleDisplaySleep");
	bool keeps_on = false;
	for (long index = 0; index < CFArrayGetCount(assertions); index++) {
		Reference type = CFDictionaryGetValue(CFArrayGetValueAtIndex(assertions, index), key);
		keeps_on |= type && (CFEqual(type, old_name) || CFEqual(type, new_name));
	}
	CFRelease(key);
	CFRelease(old_name);
	CFRelease(new_name);
	return keeps_on;
}

static void find_who_keeps_screen_on(void) {
	static Reference processes[MOST_PROCESSES], assertions[MOST_PROCESSES];
	Table all = 0;
	if (IOPMCopyAssertionsByProcess(&all) != 0 || !all)
		return;
	long count = CFDictionaryGetCount(all);
	if (count <= MOST_PROCESSES) {
		CFDictionaryGetKeysAndValues(all, processes, assertions);
		for (long index = 0; index < count; index++) {
			int32_t process = 0;
			CFNumberGetValue(processes[index], INT32_NUMBER, &process);
			int64_t *facts = keeps_screen_on(assertions[index]) ? facts_of(process) : 0;
			if (facts)
				facts[KEEPS_SCREEN_ON] = 1;
		}
	}
	CFRelease(all);
}

// The list starts with the window in front, so the first of an app counts.
static void find_windows(void) {
	List windows = CGWindowListCopyWindowInfo(ON_SCREEN_ONLY | WITHOUT_DESKTOP, 0);
	if (!windows)
		return;
	Text bounds_key = text_of("kCGWindowBounds");
	for (long index = 0; index < CFArrayGetCount(windows); index++) {
		Table window = CFArrayGetValueAtIndex(windows, index);
		int32_t owner = whole_number(window, "kCGWindowOwnerPID"), layer = whole_number(window, "kCGWindowLayer");
		Table bounds = CFDictionaryGetValue(window, bounds_key);
		Rectangle place;
		if (layer < 0 || layer > HIGHEST_LAYER || !bounds || !CGRectMakeWithDictionaryRepresentation(bounds, &place)
				|| place.width < SMALLEST_WIDTH || place.height < SMALLEST_HEIGHT)
			continue;
		for (int64_t player = 0; player < player_count; player++) {
			int64_t *facts = players[player].facts;
			if (players[player].app != owner || facts[WINDOW_WIDTH])
				continue;
			facts[WINDOW_X] = (int64_t)place.x;
			facts[WINDOW_Y] = (int64_t)place.y;
			facts[WINDOW_WIDTH] = (int64_t)place.width;
			facts[WINDOW_HEIGHT] = (int64_t)place.height;
		}
	}
	CFRelease(bounds_key);
	CFRelease(windows);
}

int64_t find_players(void) {
	player_count = 0;
	find_sound();
	find_who_keeps_screen_on();
	if (player_count)
		find_windows();
	return player_count;
}

int64_t player_fact(int64_t player, int64_t fact) {
	return player >= 0 && player < player_count && fact >= 0 && fact < FACT_COUNT ? players[player].facts[fact] : 0;
}
