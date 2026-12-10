#include <limits.h>
#include <stddef.h>

/* Write n in base r (2 <= r <= 16) into s; returns s,
   or NULL for a bad base.  s must hold at least
   CHAR_BIT * sizeof n + 1 chars (base 2 worst case). */
char *to_base(unsigned long n, unsigned r, char *s)
{
    static const char DIGITS[] = "0123456789ABCDEF";
    if (r < 2 || r > 16)
        return NULL;            /* r = 1 never ends */
    size_t i = 0;
    do {                        /* handles n == 0 too */
        s[i++] = DIGITS[n % r];
        n /= r;
    } while (n != 0);
    s[i] = '\0';
    for (size_t l = 0, h = i - 1; l < h; l++, h--) {
        char c = s[l];
        s[l] = s[h];
        s[h] = c;
    }
    return s;
}
