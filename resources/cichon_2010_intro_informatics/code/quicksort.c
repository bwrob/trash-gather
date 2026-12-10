#include <stddef.h>

static void swap(int *x, int *y)
{
    int t = *x;
    *x = *y;
    *y = t;
}

/* Sort a[l..r) (Lomuto partition, middle pivot). */
void quicksort(int a[], size_t l, size_t r)
{
    while (r - l > 1) {
        swap(&a[l + (r - l) / 2], &a[r - 1]);
        int p = a[r - 1];
        size_t s = l;               /* a[l..s) < p */
        for (size_t i = l; i + 1 < r; i++)
            if (a[i] < p)
                swap(&a[i], &a[s++]);
        swap(&a[s], &a[r - 1]);    /* pivot in place */
        /* recurse on smaller part: O(log n) stack */
        if (s - l < r - s - 1) {
            quicksort(a, l, s);
            l = s + 1;
        } else {
            quicksort(a, s + 1, r);
            r = s;
        }
    }
}
