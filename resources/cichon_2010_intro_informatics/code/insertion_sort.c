#include <stddef.h>

void insertion_sort(int x[], size_t n)
{
    for (size_t i = 1; i < n; i++) {
        int m = x[i];
        size_t j = i;
        /* invariant: x[0..i-1] sorted, hole at j */
        while (j > 0 && x[j - 1] > m) {
            x[j] = x[j - 1];
            j--;
        }
        x[j] = m;
    }
}
