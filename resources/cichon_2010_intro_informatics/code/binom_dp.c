#include <stdint.h>

/* C(n, k) via row updates of Pascal's triangle in
   O(nk) time, O(k) space; row[j] = C(i, j) after
   iteration i.  With k <= n/2 no entry exceeds
   C(n, k), so an overflow means the result itself
   is >= 2^64: return 0 then (and for k > n). */
uint64_t binom_dp(unsigned n, unsigned k)
{
    uint64_t row[64] = {1};
    if (k > n)
        return 0;
    if (k > n - k)
        k = n - k;             /* symmetry */
    if (k >= 64)
        return 0;              /* then n >= 128 */
    for (unsigned i = 1; i <= n; i++)
        for (unsigned j = i < k ? i : k; j > 0; j--) {
            if (row[j] > UINT64_MAX - row[j - 1])
                return 0;      /* overflow */
            row[j] += row[j - 1];   /* right to left */
        }
    return row[k];
}
