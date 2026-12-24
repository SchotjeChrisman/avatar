#define _GNU_SOURCE // For pipe2.
#include <fcntl.h>
#include <pthread.h>
#include <signal.h>
#include <spawn.h>
#include <sys/wait.h>
#include <unistd.h>
#include "moments.h"
#include "sound.h"

// PipeWire's own recorder does the listening, so no library is needed. It is
// told to follow the speakers without keeping them awake.
#define RATE 48000
#define SAMPLES_AT_ONCE 1024

extern char **environ;
static char *const recorder[] = {
	"pw-record", "--raw", "--rate", "48000", "--channels", "1", "--format", "f32", "--latency", "20ms",
	"-P", "{ stream.capture.sink = true node.passive = true application.name = Avatar }", "-", NULL,
};

static pid_t recorder_id;
static int sound;
static pthread_t reader;

static void *read_sound(void *data) {
	float samples[SAMPLES_AT_ONCE];
	size_t held = 0;
	ssize_t count;
	while ((count = read(sound, (char *)samples + held, sizeof(samples) - held)) > 0) {
		held += (size_t)count;
		size_t whole = held / sizeof(float);
		add_samples(samples, (uint32_t)whole, 1);
		// A read may end halfway a sample.
		held -= whole * sizeof(float);
		for (size_t index = 0; index < held; index++)
			((char *)samples)[index] = ((char *)(samples + whole))[index];
	}
	return NULL;
}

bool start_listening(void) {
	int ends[2];
	if (recorder_id || pipe2(ends, O_CLOEXEC) != 0)
		return recorder_id;
	posix_spawn_file_actions_t actions;
	posix_spawn_file_actions_init(&actions);
	posix_spawn_file_actions_adddup2(&actions, ends[1], STDOUT_FILENO);
	posix_spawn_file_actions_addopen(&actions, STDERR_FILENO, "/dev/null", O_WRONLY, 0);
	bool is_started = posix_spawnp(&recorder_id, recorder[0], &actions, NULL, recorder, environ) == 0;
	posix_spawn_file_actions_destroy(&actions);
	close(ends[1]);
	begin_moments(RATE);
	sound = ends[0];
	if (is_started && pthread_create(&reader, NULL, read_sound, NULL) == 0)
		return true;
	if (is_started) {
		kill(recorder_id, SIGTERM);
		waitpid(recorder_id, NULL, 0);
	}
	recorder_id = 0;
	close(sound);
	return false;
}

void stop_listening(void) {
	if (!recorder_id)
		return;
	kill(recorder_id, SIGTERM);
	waitpid(recorder_id, NULL, 0);
	recorder_id = 0;
	pthread_join(reader, NULL);
	close(sound);
}

int64_t find_players(void) {
	return 0;
}

int64_t player_fact(int64_t player, int64_t fact) {
	return 0;
}
