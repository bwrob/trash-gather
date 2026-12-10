#include <math.h>
#include <stdio.h>

static const double G = 9.81; /* m/s^2, near Earth */

double fall_time(double h) { return sqrt(2.0 * h / G); }
double impact_speed(double h) { return G * fall_time(h); }
double ms_to_kmh(double v) { return 3.6 * v; }

int main(void)
{
    double h;
    printf("Height [m]: ");
    /* !(h >= 0) also rejects NaN, unlike h < 0 */
    if (scanf("%lf", &h) != 1 || !(h >= 0.0)) {
        fprintf(stderr, "invalid height\n");
        return 1;
    }
    double v = impact_speed(h);
    printf("time  : %8.2f s\n", fall_time(h));
    printf("speed : %8.2f m/s\n", v);
    printf("speed : %8.2f km/h\n", ms_to_kmh(v));
    return 0;
}
