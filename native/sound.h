#pragma once
#include <stdbool.h>
#include <stdint.h>

// What the computer is playing. Sound is only turned into how loud it was, a
// hundred times a second; it is never stored and never leaves this process.

// Starts listening to everything the computer plays, before the volume is
// applied. False when that is not possible. It may take a while, and may be
// called on any thread, but not on two at once.
bool start_listening(void);
void stop_listening(void);

// How loud the next hundredth of a second was, or -1 when there is none yet: in
// the high 32 bits all of the sound and in the low 32 bits only its bass, both
// in millionths.
int64_t next_moment(void);

// macOS: looks which apps play something, and returns how many there are.
int64_t find_players(void);

// What was found out about one of them; numbered like Players.Fact.
enum PlayerFact {
	PLAYS_SOUND,
	USES_MICROPHONE,
	KEEPS_SCREEN_ON,
	WINDOW_X,
	WINDOW_Y,
	WINDOW_WIDTH, // 0 without a window on screen
	WINDOW_HEIGHT,
};
int64_t player_fact(int64_t player, int64_t fact);
