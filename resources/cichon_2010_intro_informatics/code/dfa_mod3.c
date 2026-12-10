#include <stdbool.h>

/* DFA over {0,1}: state = value read so far mod 3.
   Reading bit b maps state s to (2s + b) mod 3. */
bool divisible_by_3(const char *bits)
{
    static const int delta[3][2] = {
        {0, 1},   /* from 0 */
        {2, 0},   /* from 1 */
        {1, 2},   /* from 2 */
    };
    int s = 0;                       /* start state */
    for (; *bits != '\0'; bits++) {
        if (*bits != '0' && *bits != '1')
            return false;            /* reject */
        s = delta[s][*bits - '0'];
    }
    return s == 0;                   /* F = {0} */
}
