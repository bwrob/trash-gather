#include <math.h>

/* Real roots of a x^2 + b x + c = 0 (x1 <= x2).
   Returns number of roots, or -1 if a == 0. */
int solve_quadratic(double a, double b, double c,
                    double *x1, double *x2)
{
    if (a == 0.0)
        return -1;
    double disc = b * b - 4.0 * a * c;
    if (disc < 0.0)
        return 0;
    if (disc == 0.0) {
        *x1 = *x2 = -b / (2.0 * a);
        return 1;
    }
    /* avoid cancellation in -b +- sqrt(disc) */
    double q = -0.5 * (b + copysign(sqrt(disc), b));
    double r1 = q / a, r2 = c / q;
    *x1 = fmin(r1, r2);
    *x2 = fmax(r1, r2);
    return 2;
}
