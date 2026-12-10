#include <stddef.h>

enum { FIB_N = 40 };

void fib_table(long f[FIB_N])
{
    f[0] = f[1] = 1;
    for (int i = 2; i < FIB_N; i++)
        f[i] = f[i - 2] + f[i - 1];
}

double sum_floats(const float t[], size_t n)
{
    double s = 0.0; /* accumulate in wider type */
    for (size_t i = 0; i < n; i++)
        s += t[i];
    return s;
}

void zero_ints(int t[], size_t n) /* t aliases caller */
{
    for (size_t i = 0; i < n; i++)
        t[i] = 0;
}
