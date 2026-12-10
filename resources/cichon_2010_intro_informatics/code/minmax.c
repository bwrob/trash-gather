#include <stddef.h>

/* Min and max of t[0..n-1], n >= 1, with at most
   ceil(3n/2) - 2 comparisons: compare pairwise first. */
void min_max(const int t[], size_t n, int *lo, int *hi)
{
    size_t i;
    if (n % 2) {
        *lo = *hi = t[0];
        i = 1;
    } else {
        int sm = t[0] < t[1];
        *lo = sm ? t[0] : t[1];
        *hi = sm ? t[1] : t[0];
        i = 2;
    }
    for (; i + 1 < n; i += 2) {
        int a = t[i], b = t[i + 1];
        if (a > b) { int c = a; a = b; b = c; }
        if (a < *lo) *lo = a;
        if (b > *hi) *hi = b;
    }
}
