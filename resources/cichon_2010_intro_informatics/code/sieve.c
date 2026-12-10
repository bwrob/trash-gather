#include <stdbool.h>
#include <stddef.h>

/* Afterwards is_p[k] is true iff k is prime (k < n) */
void sieve(bool is_p[], size_t n)
{
    for (size_t k = 0; k < n; k++)
        is_p[k] = k >= 2;
    for (size_t i = 2; i * i < n; i++)
        if (is_p[i])
            for (size_t j = i * i; j < n; j += i)
                is_p[j] = false;
}
