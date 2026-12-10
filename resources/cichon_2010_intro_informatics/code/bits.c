#include <stdbool.h>
#include <stdint.h>

/* 1u, not 1: shifting a signed 1 into the sign bit
   is undefined behaviour.  Requires i < 32. */
void bit_set(uint32_t *n, unsigned i) { *n |= 1u << i; }
void bit_clear(uint32_t *n, unsigned i)
{
    *n &= ~(1u << i);
}
bool bit_test(uint32_t n, unsigned i)
{
    return (n >> i) & 1u;
}

/* |set(n)|: n & (n - 1) clears the lowest set bit,
   so the loop runs once per 1-bit (Kernighan). */
int popcount(uint32_t n)
{
    int k = 0;
    for (; n != 0; n &= n - 1)
        k++;
    return k;
}

/* Shift-and-add multiplication (mod 2^32). */
uint32_t mul_shift_add(uint32_t a, uint32_t b)
{
    uint32_t c = 0;
    for (; b != 0; b >>= 1, a <<= 1)
        if (b & 1u)
            c += a;
    return c;
}
