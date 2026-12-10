#include <stddef.h>

/* Compensated (Kahan) summation: c carries the
   low-order bits lost by each addition.  The error
   is about 2u sum|a_i|, independent of n.
   -ffast-math may "simplify" c away entirely. */
double kahan_sum(const double a[], size_t n)
{
    double s = 0.0, c = 0.0;
    for (size_t i = 0; i < n; i++) {
        double y = a[i] - c;   /* corrected term   */
        double t = s + y;      /* big + small      */
        c = (t - s) - y;       /* what got lost    */
        s = t;
    }
    return s;
}
