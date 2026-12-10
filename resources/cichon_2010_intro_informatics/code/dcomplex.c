#include <math.h>

typedef struct {
    double re, im;
} dcomplex;

dcomplex c_add(dcomplex a, dcomplex b)
{
    return (dcomplex){a.re + b.re, a.im + b.im};
}

dcomplex c_mul(dcomplex a, dcomplex b)
{
    return (dcomplex){a.re * b.re - a.im * b.im,
                      a.re * b.im + a.im * b.re};
}

/* |z| without spurious overflow: hypot scales
   internally, like |x| sqrt(1 + (y/x)^2). */
double c_abs(dcomplex z) { return hypot(z.re, z.im); }
