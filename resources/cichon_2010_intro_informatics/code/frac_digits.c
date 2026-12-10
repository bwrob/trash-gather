/* First n binary digits of x in [0, 1): the constructive
   proof of the expansion theorem, with r = 2. */
void frac_to_binary(double x, int c[], int n)
{
    for (int i = 0; i < n; i++) {
        x *= 2.0;              /* exact in binary FP */
        c[i] = x >= 1.0;
        x -= c[i];
    }
}
