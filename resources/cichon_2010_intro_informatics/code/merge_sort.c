#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* Sort a[l..r) using scratch buffer tmp (same size). */
static void msort(int a[], int tmp[], size_t l, size_t r)
{
    if (r - l < 2)
        return;
    size_t m = l + (r - l) / 2;
    msort(a, tmp, l, m);
    msort(a, tmp, m, r);
    size_t i = l, j = m, k = l;
    while (i < m && j < r)     /* <= keeps it stable */
        tmp[k++] = a[i] <= a[j] ? a[i++] : a[j++];
    while (i < m) tmp[k++] = a[i++];
    while (j < r) tmp[k++] = a[j++];
    memcpy(a + l, tmp + l, (r - l) * sizeof *a);
}

/* Returns 0, or -1 if the buffer cannot be allocated. */
int merge_sort(int a[], size_t n)
{
    if (n < 2)
        return 0;
    if (n > SIZE_MAX / sizeof *a)
        return -1;             /* n * size would wrap */
    int *tmp = malloc(n * sizeof *tmp);
    if (tmp == NULL)
        return -1;
    msort(a, tmp, 0, n);
    free(tmp);
    return 0;
}
