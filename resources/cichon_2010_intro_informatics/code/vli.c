enum { LEN = 64 };   /* decimal digits, little-endian */

/* c = a + b; returns final carry (1 = overflow). */
int vli_add(const int a[LEN], const int b[LEN],
            int c[LEN])
{
    int carry = 0;
    for (int i = 0; i < LEN; i++) {
        int s = a[i] + b[i] + carry;
        c[i] = s % 10;
        carry = s / 10;
    }
    return carry;
}

/* c = a * b mod 10^LEN: Theta(LEN^2).  Returns 1 if
   the product did not fit (c is then truncated). */
int vli_mul(const int a[LEN], const int b[LEN],
            int c[LEN])
{
    long long acc[2 * LEN] = {0};
    for (int i = 0; i < LEN; i++)
        for (int j = 0; j < LEN; j++)
            acc[i + j] += a[i] * b[j];
    long long carry = 0;
    int lost = 0;
    for (int k = 0; k < 2 * LEN; k++) {
        long long s = acc[k] + carry;
        if (k < LEN)
            c[k] = (int)(s % 10);
        else if (s != 0)
            lost = 1;           /* nonzero high digit */
        carry = s / 10;
    }
    return lost;
}
