#include <stdint.h>

/* Pascal's rule directly: Theta(C(n,k)) calls. */
uint64_t binom_slow(unsigned n, unsigned k)
{
    if (k > n)
        return 0;  /* else n - 1 wraps around */
    if (k == 0 || k == n)
        return 1;
    return binom_slow(n - 1, k - 1)
         + binom_slow(n - 1, k);
}

/* C(n,k) = C(n-1,k-1) * n / k: k + 1 calls.
   Multiply first: the division is then exact, but
   the product C(n,k) * k may overflow although
   C(n,k) itself fits (first for C(63, 29)). */
uint64_t binom(unsigned n, unsigned k)
{
    if (k > n)
        return 0;
    if (k == 0 || k == n)
        return 1;
    return binom(n - 1, k - 1) * n / k;
}
