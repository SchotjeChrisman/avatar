#include "apple_objects.h"
#include "moments.h"
#include "sound.h"

typedef void *Object;
extern Object objc_getClass(const char *name);
extern void *sel_registerName(const char *name);
extern void objc_msgSend(void);

// Since macOS 14.2. Before that they are missing, and nothing can be heard.
extern int32_t AudioHardwareCreateProcessTap(Object description, AudioObject *tap) __attribute__((weak_import));
extern int32_t AudioHardwareDestroyProcessTap(AudioObject tap) __attribute__((weak_import));
extern int32_t AudioHardwareCreateAggregateDevice(Table settings, AudioObject *device);
extern int32_t AudioHardwareDestroyAggregateDevice(AudioObject device);

typedef struct {
	uint32_t count;
	struct {
		uint32_t channel_count, size;
		const float *samples;
	} buffers[1];
} Buffers;
typedef int32_t (*Reader)(AudioObject device, const void *now, const Buffers *input, const void *input_time, void *output, const void *output_time, void *data);
extern int32_t AudioDeviceCreateIOProcID(AudioObject device, Reader reader, void *data, void **id);
extern int32_t AudioDeviceDestroyIOProcID(AudioObject device, void *id);
extern int32_t AudioDeviceStart(AudioObject device, void *id);
extern int32_t AudioDeviceStop(AudioObject device, void *id);

// Values from CoreAudio's AudioHardware.h and CoreAudioBaseTypes.h.
enum { TAP_FORMAT = 'tfmt', IS_FLOAT = 1 << 0, IS_NOT_INTERLEAVED = 1 << 5 };
typedef struct {
	double samples_per_second;
	uint32_t id, flags, packet_size, frames_per_packet, frame_size, channel_count, bits, reserved;
} Format;

static AudioObject tap, device;
static void *reader_id;

static int32_t on_sound(AudioObject from, const void *now, const Buffers *input, const void *input_time, void *output, const void *output_time, void *data) {
	// Apart, the first channel is enough to find the beat.
	if (input->count && input->buffers[0].samples && input->buffers[0].channel_count) {
		uint32_t channels = input->buffers[0].channel_count;
		add_samples(input->buffers[0].samples, input->buffers[0].size / sizeof(float) / channels, channels);
	}
	return 0;
}

static Object send(Object receiver, const char *selector) {
	return ((Object(*)(Object, void *))objc_msgSend)(receiver, sel_registerName(selector));
}

static Object send_object(Object receiver, const char *selector, Reference argument) {
	return ((Object(*)(Object, void *, Reference))objc_msgSend)(receiver, sel_registerName(selector), argument);
}

// Everything that plays, for this app only, and without silencing it.
static Object describe_tap(void) {
	List nobody = CFArrayCreate(0, 0, 0, kCFTypeArrayCallBacks);
	Object description = send_object(send(objc_getClass("CATapDescription"), "alloc"), "initStereoGlobalTapButExcludeProcesses:", nobody);
	CFRelease(nobody);
	if (description)
		((void (*)(Object, void *, bool))objc_msgSend)(description, sel_registerName("setPrivate:"), true);
	return description;
}

static Table table_of(const char *const *keys, const Reference *values, long count) {
	Reference names[8];
	for (long index = 0; index < count; index++)
		names[index] = text_of(keys[index]);
	Table table = CFDictionaryCreate(0, names, values, count, kCFTypeDictionaryKeyCallBacks, kCFTypeDictionaryValueCallBacks);
	for (long index = 0; index < count; index++)
		CFRelease(names[index]);
	return table;
}

// A tap can only be read through a device of its own, which no other app sees.
static bool make_device(Text tap_name) {
	const int32_t yes = 1;
	Reference on = CFNumberCreate(0, INT32_NUMBER, &yes);
	Text name = text_of("Avatar");
	Table part = table_of((const char *const[]){"uid", "drift"}, (const Reference[]){tap_name, on}, 2);
	List parts = CFArrayCreate(0, &part, 1, kCFTypeArrayCallBacks);
	Table settings = table_of((const char *const[]){"name", "uid", "private", "tapautostart", "taps"},
			(const Reference[]){name, tap_name, on, on, parts}, 5);
	bool is_made = AudioHardwareCreateAggregateDevice(settings, &device) == 0;
	CFRelease(settings);
	CFRelease(parts);
	CFRelease(part);
	CFRelease(name);
	CFRelease(on);
	return is_made;
}

static bool read_format(Format *format) {
	const AudioProperty property = {TAP_FORMAT, EVERYWHERE, 0};
	uint32_t size = sizeof(*format);
	return AudioObjectGetPropertyData(tap, &property, 0, 0, &size, format) == 0 && format->flags & IS_FLOAT
			&& format->bits == 32 && format->samples_per_second >= 8000.0;
}

bool start_listening(void) {
	if (reader_id)
		return true;
	if (!AudioHardwareCreateProcessTap || !objc_getClass("CATapDescription"))
		return false;
	Object pool = send(send(objc_getClass("NSAutoreleasePool"), "alloc"), "init");
	Object description = describe_tap();
	Format format;
	bool is_started = description && AudioHardwareCreateProcessTap(description, &tap) == 0 && read_format(&format)
			&& make_device(send(send(description, "UUID"), "UUIDString"));
	if (is_started) {
		begin_moments(format.samples_per_second);
		is_started = AudioDeviceCreateIOProcID(device, on_sound, 0, &reader_id) == 0 && AudioDeviceStart(device, reader_id) == 0;
	}
	if (description)
		send(description, "release");
	send(pool, "drain");
	if (!is_started)
		stop_listening();
	return is_started;
}

void stop_listening(void) {
	if (reader_id) {
		AudioDeviceStop(device, reader_id);
		AudioDeviceDestroyIOProcID(device, reader_id);
	}
	if (device)
		AudioHardwareDestroyAggregateDevice(device);
	if (tap)
		AudioHardwareDestroyProcessTap(tap);
	reader_id = 0;
	device = tap = 0;
}
