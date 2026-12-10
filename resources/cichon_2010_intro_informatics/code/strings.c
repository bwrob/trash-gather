#include <stddef.h>
#include <string.h>

size_t str_length(const char *s)
{
    const char *p = s;
    while (*p != '\0')
        p++;
    return (size_t)(p - s);
}

void str_reverse(char *s)
{
    size_t n = strlen(s);
    if (n < 2)
        return;
    for (char *l = s, *r = s + n - 1; l < r; l++, r--) {
        char c = *l;
        *l = *r;
        *r = c;
    }
}
