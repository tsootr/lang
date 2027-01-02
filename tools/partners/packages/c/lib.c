// The library that the tests of C functions call.

#include <errno.h>
#include <math.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

// ---- Numbers

int8_t neg8(int8_t x) { return -x; }
int16_t neg16(int16_t x) { return -x; }
int neg32(int x) { return -x; }
long neg64(long x) { return -x; }
uint8_t next8(uint8_t x) { return x + 1; }
uint16_t next16(uint16_t x) { return x + 1; }
unsigned next32(unsigned x) { return x + 1; }
unsigned long next64(unsigned long x) { return x + 1; }
float half32(float x) { return x / 2; }
double half64(double x) { return x / 2; }
bool not(bool x) { return !x; }

// More arguments than registers, in every order.
double many(int a, double b, long c, float d, uint8_t e, double f, short g, double h, int i,
            double j, int k, double l, bool m, double n, int8_t o, double p, long q, float r) {
    // The compiler of this file relies on a stack that is a multiple of 16.
    return a + 2 * b + 3 * c + 4 * d + 5 * e + 6 * f + 7 * g + 8 * h + 9 * i + 10 * j + 11 * k +
           12 * l + 13 * m + 14 * n + 15 * o + 16 * p + 17 * q + 18 * r;
}

// Adds to each, and says how many it changed.
int change(int *a, double *b, bool *c, uint8_t *d, long *e) {
    *a += 1;
    *b += 0.5;
    *c = !*c;
    *d += 1;
    *e -= 1;
    return 5;
}

// ---- Bytes and text

unsigned long sum(const uint8_t *p, size_t n) {
    // No bytes have an address too.
    if (!p) return 999;
    unsigned long out = 0;
    for (size_t i = 0; i < n; i++) out += p[i];
    return out;
}

size_t fill(uint8_t *p, size_t room, uint8_t with) {
    if (!p) return 999;
    size_t n = room < 5 ? room : 5;
    memset(p, with, n);
    return n;
}

size_t length(const char *s) { return s ? strlen(s) : 999; }

// Text that is gone after the next call.
const char *twice(const char *s) {
    static char *last;
    free(last);
    last = NULL;
    if (!s) return NULL;
    last = malloc(2 * strlen(s) + 1);
    strcpy(last, s);
    strcat(last, s);
    return last;
}

// ---- Objects

struct counter {
    int n;
};
static int alive;

struct counter *counter_new(int start) {
    if (start < 0) return NULL;
    struct counter *c = malloc(sizeof *c);
    c->n = start;
    alive++;
    return c;
}

// Gives it through its last argument, or null.
int counter_open(int start, struct counter **out) {
    if (*out) return 77;
    *out = counter_new(start);
    return *out ? 0 : 22;
}

int counter_add(struct counter *c, int n) { return c ? c->n += n : -1; }

void counter_free(struct counter *c) {
    free(c);
    alive--;
}

int counters_alive(void) { return alive; }

// ---- What only a complete C library can do

static int deeper(int n) {
    volatile char page[4096];
    page[0] = n;
    return n == 0 ? 0 : deeper(n - 1) + 1 + (page[0] - page[0]);
}

// Uses 7 MB of the stack.
int deep(void) { return deeper(1700); }

static __thread int kept;

int keep(int n) {
    int old = kept;
    kept = n;
    return old;
}

int fails_with(const char *path) {
    FILE *f = fopen(path, "r");
    if (f) {
        fclose(f);
        return 0;
    }
    return errno;
}

double format(double x) {
    char text[64];
    snprintf(text, sizeof text, "%.3f", sin(x));
    return strtod(text, NULL);
}

// Stays in the buffer of the C library until the program ends.
void say(const char *s) { fputs(s, stdout); }

__attribute__((destructor)) static void at_end(void) { fputs("the library ends\n", stdout); }

// ---- Threads

// Uses the heap, a file, the locale and the stack of the calling thread.
long work(int seed) {
    long out = 0;
    for (int i = 0; i < 200; i++) {
        size_t n = 16 + (seed * 31 + i * 977) % 5000;
        char *p = malloc(n);
        memset(p, seed, n);
        char text[32];
        out += snprintf(text, sizeof text, "%d %.2f", seed, i / 7.0);
        out += p[n - 1] == (char)seed;
        free(p);
    }
    return out;
}

static atomic_int arrived;

// Waits until another call is here too, and says whether one came.
bool meet(int ms) {
    int mine = ++arrived;
    if (mine % 2 == 0) return true;
    struct timespec t = {0, 1000000L};
    for (int i = 0; i < ms; i++) {
        if (arrived > mine) return true;
        nanosleep(&t, NULL);
    }
    return !atomic_compare_exchange_strong(&arrived, &mine, mine - 1);
}

long wait_ms(int ms) {
    struct timespec t = {ms / 1000, ms % 1000 * 1000000L};
    nanosleep(&t, NULL);
    return ms;
}
