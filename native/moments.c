#include <stdatomic.h>
#include "moments.h"
#include "sound.h"

#define MOMENTS_PER_SECOND 100
#define BASS_BELOW_HERTZ 150.0
#define TURN 6.283185307
// A few seconds; what nobody asks for in time is dropped.
#define ROOM 512
#define MILLIONTHS 1000000.0f
#define LOUDEST 1000.0f

static int64_t moments[ROOM];
static _Atomic uint32_t written, taken;

static uint32_t frames_per_moment, frames;
static float smoothing, once_smoothed, bass, power, bass_power;

void begin_moments(double samples_per_second) {
	frames_per_moment = (uint32_t)(samples_per_second / MOMENTS_PER_SECOND);
	smoothing = (float)(TURN * BASS_BELOW_HERTZ / samples_per_second);
	frames = 0;
	once_smoothed = bass = power = bass_power = 0.0f;
	atomic_store(&taken, atomic_load(&written));
}

static int64_t loudness(float sum) {
	float root = __builtin_sqrtf(sum / (float)frames_per_moment);
	return root < LOUDEST ? (int64_t)(root * MILLIONTHS) : 0;
}

static void finish_moment(void) {
	uint32_t place = atomic_load(&written);
	if (place - atomic_load(&taken) < ROOM) {
		moments[place % ROOM] = loudness(power) << 32 | loudness(bass_power);
		atomic_store(&written, place + 1);
	}
	frames = 0;
	power = bass_power = 0.0f;
}

void add_samples(const float *samples, uint32_t frame_count, uint32_t channel_count) {
	for (uint32_t frame = 0; frame < frame_count; frame++) {
		float sample = 0.0f;
		for (uint32_t channel = 0; channel < channel_count; channel++)
			sample += *samples++;
		sample /= (float)channel_count;
		// Twice, so that higher notes really disappear.
		once_smoothed += smoothing * (sample - once_smoothed);
		bass += smoothing * (once_smoothed - bass);
		power += sample * sample;
		bass_power += bass * bass;
		if (++frames >= frames_per_moment)
			finish_moment();
	}
}

int64_t next_moment(void) {
	uint32_t place = atomic_load(&taken);
	if (place == atomic_load(&written))
		return -1;
	int64_t moment = moments[place % ROOM];
	atomic_store(&taken, place + 1);
	return moment;
}
