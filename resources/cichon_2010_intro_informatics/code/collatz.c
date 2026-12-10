#include <stdint.h>

/* Number of steps of the 3n+1 map until n reaches 1,
   or -1 if 3n + 1 would overflow. */
long collatz_steps(uint64_t n)
{
    long steps = 0;
    while (n > 1) {
        if (n % 2 == 0)
            n /= 2;
        else if (n <= (UINT64_MAX - 1) / 3)
            n = 3 * n + 1;
        else
            return -1;
        steps++;
    }
    return steps;
}
