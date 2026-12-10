#include <stdbool.h>
#include <stdlib.h>
#include <string.h>

/* Does pattern p (with '?' and '*') match all of s?
   Row i of the table M (M[i][j]: does p[0..i) match
   s[0..j)?) is kept in one array of length m + 1.
   Returns 1/0, or -1 if out of memory. */
int str_match(const char *p, const char *s)
{
    size_t m = strlen(s);
    bool *row = malloc((m + 1) * sizeof *row);
    if (row == NULL)
        return -1;
    row[0] = true;                 /* M[0][0] */
    for (size_t j = 1; j <= m; j++)
        row[j] = false;            /* M[0][j] */
    for (; *p != '\0'; p++) {
        if (*p == '*') {           /* left to right */
            for (size_t j = 1; j <= m; j++)
                row[j] = row[j] || row[j - 1];
        } else {                   /* right to left */
            for (size_t j = m; j > 0; j--)
                row[j] = row[j - 1]
                    && (*p == '?' || *p == s[j - 1]);
            row[0] = false;
        }
    }
    int r = row[m];
    free(row);
    return r;
}
