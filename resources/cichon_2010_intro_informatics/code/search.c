#include <stdbool.h>
#include <stddef.h>

bool linear_search(const int x[], size_t n, int m)
{
    for (size_t i = 0; i < n; i++)
        if (x[i] == m)
            return true;
    return false;
}

/* x sorted ascending.  Invariant: m in x => m in
   x[lo..hi-1]  (half-open range). */
bool binary_search(const int x[], size_t n, int m)
{
    size_t lo = 0, hi = n;
    while (lo < hi) {
        size_t mid = lo + (hi - lo) / 2; /* no overflow */
        if (x[mid] == m)
            return true;
        if (x[mid] < m)
            lo = mid + 1;
        else
            hi = mid;
    }
    return false;
}
