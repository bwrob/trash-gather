#include <stdbool.h>
#include <stdio.h>

enum { N = 8 };

/* q[c] = row of the queen in column c. */
static bool safe(const int q[], int col, int row)
{
    for (int c = 0; c < col; c++) {
        int d = q[c] - row;
        if (d == 0 || d == col - c || d == c - col)
            return false;   /* same row or diagonal */
    }
    return true;
}

/* Columns 0..col-1 are placed; extend or backtrack. */
static long place(int q[], int col)
{
    if (col == N)
        return 1;           /* a full solution */
    long count = 0;
    for (int row = 0; row < N; row++)
        if (safe(q, col, row)) {
            q[col] = row;
            count += place(q, col + 1);
        }
    return count;
}

int main(void)
{
    int q[N];
    printf("%ld solutions\n", place(q, 0)); /* 92 */
    return 0;
}
