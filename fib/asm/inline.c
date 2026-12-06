#include <stdio.h>

// the loops of same.c, with the terms that have an argument up to 7 run in place instead of a call: they are 94%
// of the calls of same.c. The terms of the innermost level come with a falling argument, first the ones that
// call fib_add, then the ones that run in place
__attribute__((noinline)) static long fib_add(long n) {
    long s = 0;
    for (long a = n; a > 2; a -= 2) {
        for (long b = a - 1; b > 2; b -= 2) {
            for (long c = b - 1; c > 2; c -= 2) {
                long d = c - 1;
                for (; d > 8; d -= 2) {
                    s += fib_add(d - 1);
                }
                for (; d > 4; d -= 2) {
                    long t = 1;
                    for (long x = d - 1; x > 2; x -= 2) {
                        for (long y = x - 1; y > 2; y -= 2) {
                            for (long z = y - 1; z > 2; z -= 2) {
                                if (z > 3) {
                                    t += 1;
                                    if (z > 4) {
                                        t += 1;
                                    }
                                }
                                t += 1;
                            }
                            t += 1;
                        }
                        t += 1;
                    }
                    s += t;
                }
                if (d > 2) {
                    s += 1;
                    if (d > 3) {
                        s += 1;
                    }
                }
                s += 1;
            }
            s += 1;
        }
        s += 1;
    }
    return s + 1;
}

static long fib(long n) {
    return n <= 1 ? n : fib_add(n);
}

int main(void) {
    printf("%ld\n", fib(45));
    return 0;
}
