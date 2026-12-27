#pragma once
#include <stddef.h>

typedef struct File FILE;
extern FILE *fopen(const char *path, const char *mode);
extern int fclose(FILE *file);
extern size_t fread(void *items, size_t size, size_t count, FILE *file);
extern size_t fwrite(const void *items, size_t size, size_t count, FILE *file);
extern int fputc(int byte, FILE *file);
extern int printf(const char *format, ...);
extern int snprintf(char *text, size_t size, const char *format, ...);
