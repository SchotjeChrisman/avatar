#pragma once
#include <stdbool.h>
#include <stdint.h>

// The few parts of Core Foundation and Core Audio that are used, declared here
// because the add-on is built on Linux without Apple's SDK.
typedef const void *Reference;
typedef Reference Text, Table, List;

extern void CFRelease(Reference object);
extern Text CFStringCreateWithCString(Reference allocator, const char *text, uint32_t encoding);
extern unsigned char CFEqual(Reference one, Reference other);
extern long CFArrayGetCount(List list);
extern Reference CFArrayGetValueAtIndex(List list, long index);
extern long CFDictionaryGetCount(Table table);
extern void CFDictionaryGetKeysAndValues(Table table, Reference *keys, Reference *values);
extern Reference CFDictionaryGetValue(Table table, Reference key);
extern unsigned char CFNumberGetValue(Reference number, long type, void *value);
extern Reference CFNumberCreate(Reference allocator, long type, const void *value);
extern Table CFDictionaryCreate(Reference allocator, const Reference *keys, const Reference *values, long count, const void *key_calls, const void *value_calls);
extern List CFArrayCreate(Reference allocator, const Reference *values, long count, const void *calls);
extern const char kCFTypeDictionaryKeyCallBacks[], kCFTypeDictionaryValueCallBacks[], kCFTypeArrayCallBacks[];

enum { UTF8 = 0x08000100, INT32_NUMBER = 3 };

typedef uint32_t AudioObject;
typedef struct {
	uint32_t selector, scope, element;
} AudioProperty;
extern int32_t AudioObjectGetPropertyData(AudioObject object, const AudioProperty *property, uint32_t extra_size, const void *extra, uint32_t *size, void *data);

enum { AUDIO_SYSTEM = 1, EVERYWHERE = 'glob' };

static inline Text text_of(const char *text) {
	return CFStringCreateWithCString(0, text, UTF8);
}
