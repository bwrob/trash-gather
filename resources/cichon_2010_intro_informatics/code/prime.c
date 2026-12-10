#include <stdbool.h>
#include <stdint.h>

bool is_prime(uint64_t n)
{
    if (n < 2)
        return false;
    /* i <= n / i  is  i*i <= n  without overflow */
    for (uint64_t i = 2; i <= n / i; i++)
        if (n % i == 0)
            return false;
    return true;
}
