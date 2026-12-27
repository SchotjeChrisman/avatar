// Says one sentence with the voice of the tiger: the numbers of its letters go
// in, a sound file comes out. Chatterbox does it in two stages: a language model
// picks 25 sounds a second, and a decoder turns those into audio.
// Usage: speak MODEL_FOLDER VOICE_FILE SOUND_FILE THREADS LETTER...
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "onnxruntime_c_api.h"

enum {
	LAYERS = 30,
	HEADS = 16,
	HEAD_SIZE = 64,
	WIDTH = 1024,
	SPEAKER_SIZE = 192,
	FEATURE_SIZE = 80,
	FEATURES_PER_SOUND = 2,
	MOST_SOUNDS_IN_VOICE = 1000,
	SAMPLE_RATE = 24000,
};
// What the models call the edges of a text and of its sounds.
enum { TEXT_START = 255, TEXT_END = 0, SOUND_START = 6561, SOUND_END = 6562, FEELING = 6563, SILENCE = 4299 };
enum { LETTERS_BEFORE = 2, LETTERS_AFTER = 3, SILENT_SOUNDS = 3 };
// Speech has about 2 sounds a letter, and 10 for a digit. The model sometimes
// breaks off early or does not find the end.
enum { FEWEST_SOUNDS_PER_LETTER = 1, MOST_SOUNDS_PER_LETTER = 10, SOUNDS_TO_SPARE = 75, MOST_SOUNDS = 1000, MOST_TRIES = 3 };

// Less random than the makers of Chatterbox set it: at 0.7 its Dutch is harder to understand.
static const float LIVELINESS = 0.5f;
static const double TEMPERATURE = 0.4, REPETITION_PENALTY = 1.2, SMALLEST_CHANCE = 0.05;
static const uint64_t SEED = 1;

// What the models need to know about a voice, made once from a recording of it.
typedef struct {
	int64_t style_length, sound_count;
	float *style, *speaker, *features;
	int64_t *sounds;
} Voice;

static const OrtApi *ort;
static OrtMemoryInfo *memory;
static OrtAllocator *allocator;

static void stop(const char *why) {
	printf("%s\n", why);
	exit(1);
}

static void check(OrtStatus *status) {
	if (status) stop(ort->GetErrorMessage(status));
}

static void *allocate(size_t size) {
	void *space = calloc(1, size);
	if (!space) stop("out of memory");
	return space;
}

static void *read_items(FILE *file, size_t count, size_t size) {
	void *items = allocate(count * size);
	if (fread(items, size, count, file) != count) stop("the voice file is too short");
	return items;
}

static Voice read_voice(const char *path) {
	FILE *file = fopen(path, "rb");
	if (!file) stop("cannot open the voice file");
	int64_t *lengths = read_items(file, 2, sizeof(int64_t));
	Voice voice = {.style_length = lengths[0], .sound_count = lengths[1]};
	if (voice.style_length < 1 || voice.style_length > MOST_SOUNDS_IN_VOICE || voice.sound_count < 1 || voice.sound_count > MOST_SOUNDS_IN_VOICE)
		stop("this is not a voice file");
	voice.style = read_items(file, voice.style_length * WIDTH, sizeof(float));
	voice.sounds = read_items(file, voice.sound_count, sizeof(int64_t));
	voice.speaker = read_items(file, SPEAKER_SIZE, sizeof(float));
	voice.features = read_items(file, voice.sound_count * FEATURES_PER_SOUND * FEATURE_SIZE, sizeof(float));
	fclose(file);
	return voice;
}

static OrtSession *open_model(OrtEnv *environment, OrtSessionOptions *options, const char *folder, const char *name) {
	char path[4096];
	if (snprintf(path, sizeof path, "%s/%s.onnx", folder, name) >= (int)sizeof path) stop("the path of the model is too long");
	OrtSession *model;
	check(ort->CreateSession(environment, path, options, &model));
	return model;
}

static OrtValue *tensor_of(void *data, ONNXTensorElementDataType type, size_t item_size, const int64_t *shape, size_t dimensions) {
	size_t size = item_size;
	for (size_t i = 0; i < dimensions; i++) size *= shape[i];
	OrtValue *tensor;
	check(ort->CreateTensorWithDataAsOrtValue(memory, data, size, shape, dimensions, type, &tensor));
	return tensor;
}

static OrtValue *floats(float *data, const int64_t *shape, size_t dimensions) {
	return tensor_of(data, ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT, sizeof *data, shape, dimensions);
}

static OrtValue *row_of_integers(int64_t *data, int64_t count) {
	return tensor_of(data, ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64, sizeof *data, (int64_t[]){1, count}, 2);
}

static float *content_of(OrtValue *tensor, size_t *count) {
	OrtTensorTypeAndShapeInfo *shape;
	check(ort->GetTensorTypeAndShape(tensor, &shape));
	check(ort->GetTensorShapeElementCount(shape, count));
	ort->ReleaseTensorTypeAndShapeInfo(shape);
	float *content;
	check(ort->GetTensorMutableData(tensor, (void **)&content));
	return content;
}

// Writes what the language model should see for these letters or sounds.
static void embed(OrtSession *embedder, int64_t *items, int64_t *places, int64_t count, float *embedded) {
	const char *input_names[] = {"input_ids", "position_ids", "exaggeration"}, *output_name = "inputs_embeds";
	float liveliness = LIVELINESS;
	OrtValue *inputs[] = {row_of_integers(items, count), row_of_integers(places, count), floats(&liveliness, (int64_t[]){1}, 1)};
	OrtValue *output = NULL;
	check(ort->Run(embedder, NULL, input_names, (const OrtValue *const *)inputs, 3, &output_name, 1, &output));
	size_t size;
	float *content = content_of(output, &size);
	if (size != (size_t)count * WIDTH) stop("the embedder gives another size than expected");
	memcpy(embedded, content, size * sizeof *content);
	ort->ReleaseValue(output);
	for (int i = 0; i < 3; i++) ort->ReleaseValue(inputs[i]);
}

// From 0 up to 1, the same row of numbers every time (xorshift64*).
static double next_random(void) {
	static uint64_t state = SEED;
	state ^= state >> 12;
	state ^= state << 25;
	state ^= state >> 27;
	return ((state * 0x2545F4914F6CDD1DULL) >> 11) / 9007199254740992.0;
}

// Draws one of the likely sounds. Changes the scores.
static int64_t pick_sound(float *scores, size_t count, const int64_t *earlier, int64_t earlier_count) {
	double *chances = allocate(count * sizeof *chances);
	for (int64_t i = 0; i < earlier_count; i++) chances[earlier[i]] = 1;
	for (size_t i = 0; i < count; i++)
		if (chances[i]) scores[i] = scores[i] < 0 ? scores[i] * REPETITION_PENALTY : scores[i] / REPETITION_PENALTY;
	float highest = scores[0];
	for (size_t i = 1; i < count; i++)
		if (scores[i] > highest) highest = scores[i];
	double sum = 0;
	for (size_t i = 0; i < count; i++) {
		double chance = exp((scores[i] - highest) / TEMPERATURE);
		chances[i] = chance < SMALLEST_CHANCE ? 0 : chance;
		sum += chances[i];
	}
	double left = next_random() * sum;
	int64_t picked = -1;
	for (size_t i = 0; i < count && left >= 0; i++) {
		if (chances[i] == 0) continue;
		picked = i;
		left -= chances[i];
	}
	free(chances);
	if (picked < 0) stop("the language model gives no usable scores");
	return picked;
}

// Fills in the sounds of a text, after a start sign, and returns how many there
// are, or 0 when it does not come to an end.
static int64_t find_sounds(OrtSession *embedder, OrtSession *language_model, const Voice *voice, int64_t *letters, int64_t letter_count, int64_t *sounds, int64_t most_sounds) {
	int64_t length = voice->style_length + letter_count, new_length = length;
	float *embedded = allocate(length * WIDTH * sizeof *embedded);
	memcpy(embedded, voice->style, voice->style_length * WIDTH * sizeof *embedded);
	int64_t *places = allocate(letter_count * sizeof *places);
	for (int64_t i = 0; i < letter_count; i++) places[i] = letters[i] >= SOUND_START ? 0 : i - 1;
	embed(embedder, letters, places, letter_count, embedded + voice->style_length * WIDTH);

	enum { INPUTS = 2 + 2 * LAYERS, OUTPUTS = 1 + 2 * LAYERS };
	static char names[INPUTS + OUTPUTS][32];
	const char *input_names[INPUTS] = {"inputs_embeds", "attention_mask"}, *output_names[OUTPUTS] = {"logits"};
	// The model gives its memory of what came before, and gets it back for the next sound.
	OrtValue *inputs[INPUTS] = {0}, *outputs[OUTPUTS] = {0};
	for (int i = 0; i < 2 * LAYERS; i++) {
		const char *part = i % 2 ? "value" : "key";
		snprintf(names[i], sizeof names[i], "past_key_values.%d.%s", i / 2, part);
		snprintf(names[INPUTS + i], sizeof names[i], "present.%d.%s", i / 2, part);
		input_names[2 + i] = names[i];
		output_names[1 + i] = names[INPUTS + i];
		check(ort->CreateTensorAsOrtValue(allocator, (int64_t[]){1, HEADS, 0, HEAD_SIZE}, 4, ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT, &inputs[2 + i]));
	}
	int64_t *mask = allocate((length + most_sounds) * sizeof *mask);
	for (int64_t i = 0; i < length + most_sounds; i++) mask[i] = 1;

	sounds[0] = SOUND_START;
	for (int64_t count = 1;; count++) {
		inputs[0] = floats(embedded, (int64_t[]){1, new_length, WIDTH}, 3);
		inputs[1] = row_of_integers(mask, length);
		check(ort->Run(language_model, NULL, input_names, (const OrtValue *const *)inputs, INPUTS, output_names, OUTPUTS, outputs));
		for (int i = 0; i < INPUTS; i++) ort->ReleaseValue(inputs[i]);
		memcpy(inputs + 2, outputs + 1, 2 * LAYERS * sizeof *inputs);

		size_t size;
		float *scores = content_of(outputs[0], &size);
		size_t kinds = size / new_length;
		if (kinds <= SOUND_END) stop("the language model knows other sounds than expected");
		int64_t sound = pick_sound(scores + size - kinds, kinds, sounds, count);
		ort->ReleaseValue(outputs[0]);
		memset(outputs, 0, sizeof outputs);
		if (sound == SOUND_END || count == most_sounds) {
			for (int i = 2; i < INPUTS; i++) ort->ReleaseValue(inputs[i]);
			free(embedded);
			free(places);
			free(mask);
			return sound == SOUND_END ? count - 1 : 0;
		}
		sounds[count] = sound;
		embed(embedder, &sounds[count], &(int64_t){count}, 1, embedded);
		new_length = 1;
		length++;
	}
}

static void write_number(FILE *file, uint32_t number, int bytes) {
	for (int i = 0; i < bytes; i++) fputc(number >> (8 * i) & 0xff, file);
}

static void write_sound(const char *path, const float *samples, size_t count) {
	FILE *file = fopen(path, "wb");
	if (!file) stop("cannot write the sound file");
	uint32_t size = count * 2;
	fwrite("RIFF", 1, 4, file);
	write_number(file, 36 + size, 4);
	fwrite("WAVEfmt ", 1, 8, file);
	write_number(file, 16, 4);
	write_number(file, 1, 2);
	write_number(file, 1, 2);
	write_number(file, SAMPLE_RATE, 4);
	write_number(file, SAMPLE_RATE * 2, 4);
	write_number(file, 2, 2);
	write_number(file, 16, 2);
	fwrite("data", 1, 4, file);
	write_number(file, size, 4);
	for (size_t i = 0; i < count; i++) {
		float sample = samples[i] > 1 ? 1 : samples[i] < -1 ? -1 : samples[i];
		write_number(file, (uint32_t)(int32_t)(sample * 32767), 2);
	}
	if (fclose(file)) stop("cannot write the sound file");
}

int main(int argument_count, char **arguments) {
	if (argument_count < 6) stop("usage: speak MODEL_FOLDER VOICE_FILE SOUND_FILE THREADS LETTER...");
	const char *folder = arguments[1], *sound_path = arguments[3];
	Voice voice = read_voice(arguments[2]);
	int64_t text_length = argument_count - 5, letter_count = LETTERS_BEFORE + text_length + LETTERS_AFTER;
	int64_t *letters = allocate(letter_count * sizeof *letters);
	letters[0] = FEELING;
	letters[1] = TEXT_START;
	for (int64_t i = 0; i < text_length; i++) letters[LETTERS_BEFORE + i] = strtol(arguments[5 + i], NULL, 10);
	int64_t *end = letters + LETTERS_BEFORE + text_length;
	end[0] = TEXT_END;
	end[1] = end[2] = SOUND_START;

	ort = OrtGetApiBase()->GetApi(ORT_API_VERSION);
	if (!ort) stop("another version of ONNX Runtime than expected");
	OrtEnv *environment;
	OrtSessionOptions *options;
	check(ort->CreateEnv(ORT_LOGGING_LEVEL_ERROR, "speak", &environment));
	check(ort->CreateSessionOptions(&options));
	check(ort->SetIntraOpNumThreads(options, strtol(arguments[4], NULL, 10)));
	check(ort->CreateCpuMemoryInfo(OrtArenaAllocator, OrtMemTypeDefault, &memory));
	check(ort->GetAllocatorWithDefaultOptions(&allocator));

	OrtSession *embedder = open_model(environment, options, folder, "embed_tokens");
	OrtSession *language_model = open_model(environment, options, folder, "language_model_q4");
	int64_t most_sounds = SOUNDS_TO_SPARE + MOST_SOUNDS_PER_LETTER * text_length;
	if (most_sounds > MOST_SOUNDS) most_sounds = MOST_SOUNDS;
	int64_t *sounds = allocate((voice.sound_count + most_sounds + SILENT_SOUNDS) * sizeof *sounds);
	memcpy(sounds, voice.sounds, voice.sound_count * sizeof *sounds);
	int64_t *spoken = allocate(most_sounds * sizeof *spoken), spoken_count = 0;
	for (int try = 0; try < MOST_TRIES && spoken_count < FEWEST_SOUNDS_PER_LETTER * text_length; try++)
		spoken_count = find_sounds(embedder, language_model, &voice, letters, letter_count, spoken, most_sounds);
	if (spoken_count == 0) stop("the language model finds no words for this");
	memcpy(sounds + voice.sound_count, spoken + 1, spoken_count * sizeof *sounds);
	int64_t sound_count = voice.sound_count + spoken_count;
	for (int i = 0; i < SILENT_SOUNDS; i++) sounds[sound_count++] = SILENCE;
	// Two models of hundreds of megabytes that are not needed next to the third.
	ort->ReleaseSession(embedder);
	ort->ReleaseSession(language_model);

	OrtSession *decoder = open_model(environment, options, folder, "conditional_decoder_q4");
	const char *input_names[] = {"speech_tokens", "speaker_embeddings", "speaker_features"}, *output_name = "waveform";
	const OrtValue *inputs[] = {
		row_of_integers(sounds, sound_count),
		floats(voice.speaker, (int64_t[]){1, SPEAKER_SIZE}, 2),
		floats(voice.features, (int64_t[]){1, voice.sound_count * FEATURES_PER_SOUND, FEATURE_SIZE}, 3),
	};
	OrtValue *output = NULL;
	check(ort->Run(decoder, NULL, input_names, inputs, 3, &output_name, 1, &output));
	size_t sample_count;
	float *samples = content_of(output, &sample_count);
	write_sound(sound_path, samples, sample_count);
	return 0;
}
