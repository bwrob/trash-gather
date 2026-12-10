#include <stdint.h>

/* Exact for n <= 20; 21! > 2^64 wraps silently. */
uint64_t factorial(unsigned n)
{
    return n == 0 ? 1 : n * factorial(n - 1);
}
