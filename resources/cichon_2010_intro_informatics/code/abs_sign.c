/* Illustration: fabs in <math.h> also maps -0.0
   to +0.0; this version returns -0.0 unchanged. */
double abs_value(double x)
{
    return x >= 0.0 ? x : -x;
}

int sign(double x)
{
    return (x > 0.0) - (x < 0.0); /* branch-free */
}
