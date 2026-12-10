#include <stdint.h>

uint64_t ackermann(uint64_t n, uint64_t m)
{
    if (n == 0)
        return m + 1;
    if (m == 0)
        return ackermann(n - 1, 1);
    return ackermann(n - 1, ackermann(n, m - 1));
}
