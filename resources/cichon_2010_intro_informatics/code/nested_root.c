#include <math.h>
#include <stdio.h>

/* a0 = sqrt 6, a(n+1) = sqrt(6 + a(n)): the limit? */
int main(void)
{
    double x = sqrt(6.0);
    for (int i = 0; i <= 20; i++) {
        printf("%2d  %.15f\n", i, x);
        x = sqrt(6.0 + x);
    }
    return 0;
}
