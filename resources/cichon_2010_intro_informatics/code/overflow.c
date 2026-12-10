#include <limits.h>
#include <stdbool.h>

/* Signed overflow is UB: test *before* adding. */
bool add_checked(int a, int b, int *sum)
{
    if ((b > 0 && a > INT_MAX - b) ||
        (b < 0 && a < INT_MIN - b))
        return false;
    *sum = a + b;
    return true;
}
