#include <stdio.h>

// the same loops as the asm version: fib(x) for x >= 2 is fib(x - 1) + fib(x - 3) + ... while the argument
// stays >= 2, then 1, with three levels inlined
__attribute__((noinline)) static long fib_add(long n) {
    long s = 0;
    for (long a = n; a > 2; a -= 2) {
        for (long b = a - 1; b > 2; b -= 2) {
            for (long c = b - 1; c > 2; c -= 2) {
                for (long d = c - 1; d > 2; d -= 2) {
                    s += fib_add(d - 1);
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
