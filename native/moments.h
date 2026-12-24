#pragma once
#include <stdint.h>

// Turns samples into the moments that next_moment() gives.

// Before the first samples, and never while add_samples() may be running.
void begin_moments(double samples_per_second);

// Samples between -1 and 1, the channels of one after the other. Called on one
// thread, which may be the one that must never wait.
void add_samples(const float *samples, uint32_t frame_count, uint32_t channel_count);
