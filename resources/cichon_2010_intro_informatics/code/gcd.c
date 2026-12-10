#include <stdint.h>

/* Euclid: invariant gcd(x, y) = gcd(x0, y0). */
uint64_t gcd(uint64_t x, uint64_t y)
{
    while (y != 0) {
        uint64_t r = x % y;
        x = y;
        y = r;
    }
    return x;
}

/* Extended Euclid: returns g = gcd(a, b) >= 0 and
   sets *s, *t with a*s + b*t = g (Bezout).
   Requires a, b > LLONG_MIN. */
long long ext_gcd(long long a, long long b,
                  long long *s, long long *t)
{
    long long s0 = 1, s1 = 0, t0 = 0, t1 = 1;
    while (b != 0) {
        long long q = a / b, r = a % b;
        long long s2 = s0 - q * s1, t2 = t0 - q * t1;
        a = b;   b = r;
        s0 = s1; s1 = s2;
        t0 = t1; t1 = t2;
    }
    if (a < 0) {             /* C's / truncates */
        a = -a; s0 = -s0; t0 = -t0;
    }
    *s = s0;
    *t = t0;
    return a;
}
