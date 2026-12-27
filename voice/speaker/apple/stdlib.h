#pragma once
#include <stddef.h>

extern void *calloc(size_t count, size_t size);
extern void free(void *space);
extern long strtol(const char *text, char **end, int base);
extern _Noreturn void exit(int code);
