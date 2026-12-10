#include <math.h>

/* Heron/Newton iteration x <- (x + a/x)/2. */
double heron_sqrt(double a)
{
    if (!isfinite(a) || a <= 0.0)
        return sqrt(a);  /* 0, -0, inf, NaN, a < 0 */
    double x = a > 1.0 ? a : 1.0; /* x0 >= sqrt(a) */
    for (;;) {
        double next = 0.5 * (x + a / x);
        if (next >= x) /* stalled: done (monotone) */
            return x;
        x = next;
    }
}
