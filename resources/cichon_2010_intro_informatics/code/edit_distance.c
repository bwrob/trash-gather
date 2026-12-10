#include <stdlib.h>
#include <string.h>

/* Levenshtein distance: fewest insertions, deletions
   and substitutions turning s into t.  D[i][j] for
   prefixes s[0..i), t[0..j); one row of length m + 1.
   Returns the distance, or -1 if out of memory. */
long edit_distance(const char *s, const char *t)
{
    size_t m = strlen(t);
    size_t *row = malloc((m + 1) * sizeof *row);
    if (row == NULL)
        return -1;
    for (size_t j = 0; j <= m; j++)
        row[j] = j;                    /* D[0][j] = j */
    for (size_t i = 1; s[i - 1] != '\0'; i++) {
        size_t diag = row[0];          /* D[i-1][j-1] */
        row[0] = i;                    /* D[i][0] = i */
        for (size_t j = 1; j <= m; j++) {
            size_t up = row[j];        /* D[i-1][j]   */
            size_t best = diag + (s[i - 1] != t[j - 1]);
            if (up + 1 < best)
                best = up + 1;         /* delete s[i-1] */
            if (row[j - 1] + 1 < best)
                best = row[j - 1] + 1; /* insert t[j-1] */
            row[j] = best;
            diag = up;
        }
    }
    long d = (long)row[m];
    free(row);
    return d;
}
