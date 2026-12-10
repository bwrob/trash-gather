#include <float.h>
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

_Static_assert(sizeof(double) == sizeof(uint64_t)
               && DBL_MANT_DIG == 53, "binary64");

/* Print the IEEE 754 binary64 fields of x.  memcpy is the
   portable way to reinterpret bytes (no aliasing UB). */
void dump_double(double x)
{
    uint64_t u;
    memcpy(&u, &x, sizeof u);
    unsigned s = (unsigned)(u >> 63);
    unsigned e = (unsigned)(u >> 52) & 0x7FFu;
    uint64_t m = u & ((UINT64_C(1) << 52) - 1);
    printf("%-12g s=%u e=%4u m=0x%013" PRIX64,
           x, s, e, m);
    if (e == 0x7FF)
        puts(m ? "  NaN" : "  infinity");
    else if (e == 0)
        puts(m ? "  subnormal, 0.m * 2^-1022" : "  zero");
    else
        printf("  1.m * 2^%d\n", (int)e - 1023);
}
