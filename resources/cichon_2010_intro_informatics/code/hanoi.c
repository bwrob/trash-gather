#include <stdio.h>

/* Move n discs from peg `from` to `to` (pegs 1..3) */
void hanoi(unsigned n, int from, int to)
{
    if (n == 0)
        return;
    int spare = 6 - from - to;   /* 1 + 2 + 3 = 6 */
    hanoi(n - 1, from, spare);
    printf("%d -> %d\n", from, to);
    hanoi(n - 1, spare, to);
}
