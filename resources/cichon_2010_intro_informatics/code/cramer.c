#include <stdbool.h>

/* Solve  a x + b y = c,  d x + e y = f  (Cramer). */
bool solve2(double a, double b, double c,
            double d, double e, double f,
            double *x, double *y)
{
    double det = a * e - d * b;
    if (det == 0.0)
        return false; /* singular: 0 or inf. many */
    *x = (c * e - f * b) / det;
    *y = (a * f - d * c) / det;
    return true;
}
