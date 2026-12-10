void swap_wrong(int x, int y)   /* swaps local copies */
{
    int t = x;
    x = y;
    y = t;
}

void swap_int(int *x, int *y)   /* swaps the originals */
{
    int t = *x;
    *x = *y;
    *y = t;
}
