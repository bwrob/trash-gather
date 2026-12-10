#include <stdbool.h>
#include <stddef.h>

/* Rewriting rule: ...x y... -> ...y x...  if x > y.
   Apply until no rule applies (a normal form). */
void rewrite_sort(int a[], size_t n)
{
    bool changed = true;
    while (changed) {        /* not yet terminal */
        changed = false;
        for (size_t i = 0; i + 1 < n; i++)
            if (a[i] > a[i + 1]) {
                int t = a[i];
                a[i] = a[i + 1];
                a[i + 1] = t;
                changed = true;
            }
    }
}
