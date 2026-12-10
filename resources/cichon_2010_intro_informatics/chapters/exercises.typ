// Single source for all exercises and problems: q is the statement shown
// in the chapter, a the worked solution shown in the Solutions appendix.

// ===================================================================== ch1
#let ex1 = (
  ex: (
    (
      q: [Write an ASCII-art program that prints faces in several moods:
        ```text
         /"""\    /"""\    /"""\
         |o o|    |^ ^|    |@ @|
         \ - /    \ U /    \ = /
          |_|      |_|      |_|
        ```],
      a: [The program is just four calls to `puts`, one per line of the
        picture. The only difficulty is that two characters in the picture
        are special inside a C string literal. A backslash starts an
        escape sequence, so a literal `\` must be written `\\`, and a
        double quote would end the string, so it must be written `\"`.
        Translating the picture character by character gives:
        ```c
        #include <stdio.h>

        int main(void)
        {
            puts(" /\"\"\"\\    /\"\"\"\\    /\"\"\"\\");
            puts(" |o o|    |^ ^|    |@ @|");
            puts(" \\ - /    \\ U /    \\ = /");
            puts("  |_|      |_|      |_|");
            return 0;
        }
        ```
        `puts` appends the newline itself. If the output looks shifted,
        count the characters: each `\\` in the source prints a single
        `\`.],
    ),
    (
      q: [Read two reals and print their sum, difference, product and
        quotient. Repeat until you can write it without any help.],
      a: [Read in a loop and stop as soon as `scanf` fails to read two
        numbers, which happens at end of input or on malformed input.
        Testing the return value of `scanf` is essential: if it is not 2,
        the variables hold garbage.
        ```c
        #include <stdio.h>

        int main(void)
        {
            double x, y;
            while (scanf("%lf %lf", &x, &y) == 2) {
                printf("%g %g %g", x + y, x - y, x * y);
                if (y != 0.0)
                    printf(" %g", x / y);
                putchar('\n');
            }
            return 0;
        }
        ```
        Note `%lf` for reading a `double` but `%g` (or `%f`) for printing
        one. The division is guarded: with $y = 0$ IEEE arithmetic would
        not crash, but would print `inf`, `-inf` or `nan`, which is
        rarely what the user wants.],
    ),
    (
      q: [Convert Celsius to Fahrenheit: $F = 1.8 C + 32$.],
      a: [The formula translates directly:
        `double f = 1.8 * c + 32.0;`. The trap is the equivalent-looking
        `9 / 5 * c + 32`. Both `9` and `5` are `int` constants, so `9 / 5`
        is computed in integer arithmetic and gives 1. The result would be
        $c + 32$. Write `9.0 / 5.0`, or keep `1.8`.

        Check your program on values you know: $0 degree "C" = 32 degree "F"$,
        $100 degree "C" = 212 degree "F"$, and the one point where both
        scales agree, $-40 degree "C" = -40 degree "F"$.],
    ),
    (
      q: [Read a year and report whether it is a leap year.],
      a: [In the Gregorian calendar a year is a leap year if it is
        divisible by 4, except for century years, which are leap years
        only if divisible by 400. The function `is_leap` from `leap.c`
        implements this rule, so the program only has to read and report:
        ```c
        int y;
        if (scanf("%d", &y) == 1)
            puts(is_leap(y) ? "leap" : "common");
        ```
        Choose test cases that exercise every branch of the rule: 2023
        (common, not divisible by 4), 2024 (leap), 1900 (common, a
        century not divisible by 400) and 2000 (leap, divisible by 400).],
    ),
    (
      q: [Assuming the Gregorian calendar since year 1 (it was not),
        compute the number of days between two dates. How many seconds old
        are you?],
      a: [Subtracting dates field by field is messy, because months and
        years have different lengths. The clean approach is to map each
        date to a *day number*, counting days from a fixed origin, and to
        subtract the two numbers. The day number of $d\/m\/y$ is
        $N = 365(y - 1) + floor((y-1)\/4) - floor((y-1)\/100) + floor((y-1)\/400)
          + D_m + d$.
        The first four terms count the days in the complete years
        $1, dots, y - 1$: 365 each, plus one for each leap year among
        them (the three floor terms apply the leap-year rule). $D_m$ is the
        number of days in the months before $m$, plus 1 if $m > 2$ in a
        leap year.

        For 1 January 2000 the formula gives $N = 730 thin 120$, and for 1
        January 2026 it gives 9497 days more. (Python's
        `date.toordinal()` uses the same numbering, which makes a
        convenient check.) Age in seconds is the number of days times
        86 400. That is about $10^9$ at 31 years 8 months, beyond the
        range of a 32-bit `int`, so use `long long`.],
    ),
    (
      q: [For which $n$ is $H_n = 1 + 1/2 + dots.c + 1/n > 10$? Use the
        estimate $H_n approx ln n + gamma$, with $gamma approx 0.5772$, to
        check your answer.],
      a: [Add terms $1\/k$ in a `double` until the sum exceeds 10:
        ```c
        double h = 0.0;
        unsigned n = 0;
        while (h <= 10.0)
            h += 1.0 / ++n;
        ```
        The loop stops at $n = 12 thin 367$: $H_(12366) approx 9.99996$ and
        $H_(12367) approx 10.00004$.

        To check, solve $ln n + gamma = 10$, which gives
        $n = e^(10 - gamma) approx 12 thin 366.97$, so the first integer with
        $H_n > 10$ should be 12 367, in agreement. The estimate is this
        good because the error $H_n - ln n - gamma$ is about $1\/(2n)$,
        here $4 dot 10^(-5)$. Rounding errors in the loop are much smaller
        still, since $n$ is modest.],
    ),
    (
      q: [For $a > 0$ let $u_n = sqrt(n + a sqrt(n + 1)) - sqrt(n)$.
        Approximate $lim u_n$ for $a = 0.5, 1, 2, 4$, conjecture the limit,
        and prove it.],
      a: [Computing $u_n$ for large $n$ gives values approaching 0.25,
        0.5, 1 and 2, so the natural conjecture is $lim u_n = a\/2$.

        For the proof, remove the difference of square roots by
        multiplying by the conjugate. Since
        $(sqrt(A) - sqrt(B))(sqrt(A) + sqrt(B)) = A - B$,
        $ u_n = (a sqrt(n + 1)) / (sqrt(n + a sqrt(n + 1)) + sqrt(n)). $
        Divide numerator and denominator by $sqrt(n)$. The numerator
        becomes $a sqrt(1 + 1\/n) -> a$, and the denominator
        $sqrt(1 + a sqrt(n + 1)\/n) + 1 -> 1 + 1 = 2$, because
        $sqrt(n + 1)\/n -> 0$. Hence $u_n -> a\/2$.

        The proof also tells us how to compute. The difference form
        subtracts two nearly equal numbers and suffers cancellation for
        large $n$; the conjugate form has no subtraction and stays
        accurate.],
    ),
    (
      q: [Tabulate the number of Collatz steps for all $n <= 1000$. Which
        $n$ is the slowest?],
      a: [Call `collatz_steps(n)` for $n = 1, dots, 1000$ and remember the
        largest value seen and where it occurred:
        ```c
        long best = -1;
        unsigned arg = 0;
        for (unsigned n = 1; n <= 1000; n++) {
            long s = collatz_steps(n);
            if (s > best) {
                best = s;
                arg = n;
            }
        }
        ```
        The slowest is $n = 871$, which takes 178 steps to reach 1. The
        table itself is irregular: neighbouring numbers can take very
        different numbers of steps, which is part of what makes the
        problem so hard.],
    ),
    (
      q: [Write functions returning the mean
        $E = 1/n sum_i a_i$ and the standard deviation
        $S = sqrt(1/n sum_i (a_i - E)^2)$ of a `float` array. That takes
        two passes. The one-pass shortcut $S^2 = 1/n sum a_i^2 - E^2$
        suffers cancellation: try it in `double` on
        $10^8 + {4, 7, 13, 16}$, where $S^2 = 22.5$. Then implement
        *Welford's* one-pass recurrence ($M_1 = a_1$, $Q_1 = 0$):
        $ M_k & = M_(k-1) + (a_k - M_(k-1)) / k, \
          Q_k & = Q_(k-1) + (a_k - M_(k-1))(a_k - M_k), $
        so that $E = M_n$ and $S^2 = Q_n \/ n$. Why is it stable?],
      a: [The two-pass version computes $E$ in the first pass and the sum
        of squared deviations in the second. Even for a `float` array,
        accumulate in `double`; the sums lose precision long before the
        individual values do.

        The shortcut formula is mathematically correct but numerically
        poor. On $10^8 + {4, 7, 13, 16}$ it returns 22 instead of 22.5;
        with $10^9 + {dots}$ it returns 0, and with $10^10$ it returns
        $16 thin 384$, which is not even close. The reason is cancellation:
        both $1/n sum a_i^2$ and $E^2$ are near $10^16$, where consecutive
        doubles are 2 apart, and their difference is only 22.5. All the
        information about the spread is in the last few bits, which
        rounding has destroyed.

        Welford's recurrence returns 22.5 exactly. $M_k$ is the running
        mean, and each step moves it towards the new value by a $1\/k$
        share of the difference. $Q_k$ accumulates squared deviations.
        It is stable because it only ever squares *deviations* $a_k - M$,
        which are small, never the large values themselves. No two large,
        nearly equal quantities are ever subtracted.],
    ),
    (
      q: [Approximate $root(1000, 1000!)$. (Hint: sum logarithms.)],
      a: [The direct approach fails: $1000!$ has 2568 digits, far beyond
        the largest `double` (about $1.8 dot 10^308$), so computing it
        first overflows to infinity. Logarithms turn the product into a
        sum and the root into a division:
        $ root(1000, 1000!) = exp(1/1000 sum_(k=1)^1000 ln k) approx 369.49. $
        Every term $ln k$ is at most about 6.9, so nothing overflows.

        Stirling's formula provides a check:
        $root(n, n!) approx (n\/e) (2 pi n)^(1\/(2n)) approx 369.5$. The
        main term $n\/e approx 367.9$ shows that the $n$-th root of $n!$
        grows linearly in $n$.],
    ),
    (
      q: [Test whether a string is a palindrome ("kayak", "radar").],
      a: [Compare the string with itself from both ends. Two indices start
        at the first and last characters and move towards each other; the
        string is a palindrome iff no pair differs:
        ```c
        bool is_palindrome(const char *s)
        {
            size_t n = strlen(s);
            if (n == 0)
                return true;
            for (size_t i = 0, j = n - 1; i < j;
                 i++, j--)
                if (s[i] != s[j])
                    return false;
            return true;
        }
        ```
        The guard for the empty string matters. `size_t` is unsigned, so
        for $n = 0$ the expression `n - 1` would wrap around to
        `SIZE_MAX`, and `s[j]` would read far outside the string. The loop
        makes about $n\/2$ comparisons, and stops at the middle character
        of an odd-length string, which needs no partner.],
    ),
    (
      q: [Convert a string to upper case in place. Use `toupper` and
        explain why `c - 'a' + 'A'` is not portable. Why must the argument
        be cast, `toupper((unsigned char)c)`? (Hint: `char` may be signed,
        and the `<ctype.h>` functions accept only `EOF` and
        `unsigned char` values.)],
      a: [The loop is one line:
        `for (; *s; s++) *s = (char)toupper((unsigned char)*s);`.

        The arithmetic `c - 'a' + 'A'` assumes that the letters `'a'` to
        `'z'` have consecutive codes, as do `'A'` to `'Z'`. That holds in
        ASCII, but the standard guarantees contiguous codes only for the
        digits `'0'`…`'9'`. In EBCDIC, still used on IBM mainframes, the
        letters are not contiguous. `toupper` is correct for every
        character set, and also respects the locale, so it can handle
        accented letters.

        The cast is about negative values. A `char` may be signed, and
        then a byte such as `0xE9` (é in Latin-1) is stored as a negative
        number. The `<ctype.h>` functions accept only `EOF` and values
        representable as `unsigned char`; passing any other negative value
        is undefined behaviour, and in practice often indexes before the
        start of a lookup table. Converting to `unsigned char` first maps
        the byte to the range 0–255.],
    ),
    (
      q: [Let $sigma(n)$ be the sum of the proper divisors of $n$. Find all
        perfect numbers ($sigma(n) = n$) and amicable pairs
        ($sigma(n) = m$, $sigma(m) = n$) below 10 000.],
      a: [Computing each $sigma(n)$ separately by trial division up to
        $sqrt(n)$ works: whenever $d$ divides $n$, add both $d$ and
        $n\/d$, taking care not to add $sqrt(n)$ twice and not to add $n$
        itself. A sieve is simpler and faster. Instead of asking "which
        numbers divide $n$?", turn the question around and add each $d$
        to all of its multiples:
        ```c
        for (int d = 1; d < N; d++)
            for (int m = 2 * d; m < N; m += d)
                sigma[m] += d;
        ```
        The inner loop runs $N\/d$ times, so the total work is about
        $N ln N$.

        Then scan the table. The perfect numbers below 10 000 are 6, 28,
        496 and 8128. For amicable pairs, look for $n$ with
        $m = sigma(n) > n$, $m < N$ and $sigma(m) = n$; the condition
        $m > n$ reports each pair once and excludes perfect numbers. The
        pairs are (220, 284), (1184, 1210), (2620, 2924), (5020, 5564) and
        (6232, 6368).],
    ),
  ),
  pr: (
    (
      q: [Draw flowcharts of `if (U) if (W) if (V) A else B` and of
        `if (U) if (W) { if (V) A } else B`.],
      a: [The point of the exercise is the rule for a "dangling" `else`:
        it belongs to the nearest unmatched `if`.

        In the first statement, `else B` therefore belongs to `if (V)`.
        The flowchart tests U, then W, then V. If all three hold, A runs;
        if U and W hold but V fails, B runs. If U or W fails, the
        flowchart leads straight to the end, and nothing runs.

        In the second statement, the braces close `if (V) A`, so the
        `else` can no longer attach to it, and it belongs to `if (W)`.
        Now B runs when U holds and W fails. When U, W and V all hold, A
        runs; when U and W hold but V fails, nothing runs.

        The indentation of the source code has no effect on either
        reading. When in doubt, use braces.],
    ),
    (
      q: [Prove that every program built from assignments and conditionals
        alone (no loops, no recursion) halts. Bound its number of steps.],
      a: [Use induction on the structure of the program, that is, on how
        it is built up from smaller programs.
        - *Base case.* An assignment halts after one step.
        - *Sequence.* If $P$ and $Q$ halt, then $P; Q$ halts: it runs
          $P$ to completion and then $Q$.
        - *Conditional.* If $P$ and $Q$ halt, then `if (W) P else Q`
          halts: evaluating `W` takes one step, and then exactly one of
          $P$ and $Q$ runs.
        Every program of this kind is built by finitely many applications
        of these rules, so every such program halts.

        For the bound, notice that control only moves *forwards* through
        the program text: without loops or recursion, nothing sends it
        back to an earlier statement. So no statement is executed twice,
        and the number of executed steps is at most the number $s$ of
        statements (and conditions) in the text.],
    ),
    (
      q: [Let $a > 0$, $x_0 = a$ and $x_(n+1) = 1/2 (x_n + a/x_n)$. Prove
        that $x_n -> sqrt(a)$. Hint: from $n = 1$ on the sequence is
        monotone and bounded. Show further that the convergence is
        *quadratic*: $x_(n+1) - sqrt(a) = (x_n - sqrt(a))^2 / (2 x_n)$.],
      a: [Start with the identity, since everything else follows from it.
        Write the step over a common denominator and subtract $sqrt(a)$:
        $ x_(n+1) - sqrt(a) = (x_n^2 + a - 2 x_n sqrt(a)) / (2 x_n)
          = (x_n - sqrt(a))^2 / (2 x_n). $
        All $x_n$ are positive (by induction, since $x_0 = a > 0$), so the
        right-hand side is $>= 0$. Hence $x_n >= sqrt(a)$ for every
        $n >= 1$, whatever $x_0$ was.

        Next, monotonicity. For $n >= 1$,
        $x_(n+1) - x_n = (a - x_n^2)\/(2 x_n) <= 0$, because
        $x_n^2 >= a$. So from $n = 1$ on, the sequence is decreasing and
        bounded below by $sqrt(a)$. A decreasing sequence that is bounded
        below converges, to some $L >= sqrt(a) > 0$. Taking limits on both
        sides of the recurrence gives $L = (L + a\/L)\/2$, that is
        $L^2 = a$, so $L = sqrt(a)$.

        Finally, the speed. For the error $e_n = x_n - sqrt(a)$ the
        identity gives $e_(n+1) = e_n^2 \/ (2 x_n) <= e_n^2 \/ (2 sqrt(a))$.
        If $e_n \/ (2 sqrt(a)) = 10^(-4)$, then
        $e_(n+1) \/ (2 sqrt(a)) <= 10^(-8)$: the number of correct digits roughly doubles with
        each step. That is why a handful of iterations reach full
        `double` precision.],
    ),
  ),
)

// ===================================================================== ch2
#let ex2 = (
  ex: (
    (
      q: [Multiply long numbers with `vli_mul` and compute $100!$ (with
        `LEN` 64, `vli_mul` reports overflow from $50!$ on; raise `LEN` to
        at least 160, and to about 2600 for $1000!$). It begins with
        `93326215443944152681…` and ends with 24 zeros. Then compute
        $1000!$.],
      a: [Keep the running product `f` as a digit array, starting with 1.
        For $k = 2, dots, n$, convert $k$ to a digit array and replace
        `f` by `vli_mul(f, k)`. Always check the flag that `vli_mul`
        returns: if the product no longer fits in `LEN` digits, the
        result is wrong, and continuing silently would print garbage.

        $100!$ has 158 digits, so `LEN` must be at least 160 or so. $1000!$
        has 2568 digits and 249 trailing zeros, so `LEN` around 2600
        suffices. (Problem 1 below derives the number of digits without
        computing $1000!$, and the method of Problem 2 gives the zeros:
        $200 + 40 + 8 + 1 = 249$.)

        There is a simpler and faster way. Multiplying by a small `int`
        needs no second digit array: walk through the digits from the
        least significant, multiply each by $k$, add the carry, keep the
        last decimal digit and carry the rest. That costs $Theta(N)$ per
        step instead of $Theta(N^2)$ for a general long multiplication.],
    ),
    (
      q: [Solve $a x + b = c$, handling the degenerate cases $a = 0$.],
      a: [If $a != 0$, there is exactly one solution, $x = (c - b)\/a$.

        If $a = 0$, the equation reads $b = c$ and no longer involves $x$
        at all. Either it is true, and then *every* $x$ is a solution, or
        it is false, and then there is none.

        The function must therefore report three outcomes, not two. A
        good interface returns the number of solutions, 0 or 1, or a
        special value such as `-1` for "infinitely many", and writes the
        solution through a pointer only in the case of exactly one.],
    ),
    (
      q: [Extend `solve2` to report whether a singular system is
        inconsistent or has infinitely many solutions.],
      a: [When $Delta = 0$ the two equations describe parallel lines (or
        degenerate "lines"), which either coincide or never meet. To
        decide which, look at the other two determinants. The system is
        consistent iff $Delta_x = c e - f b$ and $Delta_y = a f - d c$ both
        vanish, and no equation reads $0 = $ nonzero, that is, it is not
        the case that $a = b = 0 != c$ or $d = e = 0 != f$. Then there are
        infinitely many solutions; otherwise there are none.

        The second condition is needed because the determinants alone
        cannot see an equation such as $0 x + 0 y = 1$: if both equations
        have all coefficients zero, every determinant vanishes, although
        the system may still be inconsistent.

        In floating point, exact tests for zero are unreliable, as the
        singular system of @sec:float shows. Compare with a scale-aware
        tolerance instead.],
    ),
    (
      q: [Write a complete quadratic-equation program. Compare the naive
        and the stable formulas for $b = 10^k$, $k = 1, dots, 10$.],
      a: [Use `solve_quadratic` for the stable formula, write the school
        formula separately, and print both small roots with `%.17g` so
        that every digit is visible.

        The equation $x^2 + b x + 1 = 0$ has a small root near $-1\/b$.
        The naive formula computes it as $(-b + sqrt(b^2 - 4))\/2$: a
        difference of two numbers that agree in most of their digits.
        Its relative error is about $10^(2k - 16)$. That is negligible for
        small $k$, about 25 % at $k = 8$, and for $k >= 9$ the naive small
        root is exactly 0, because $b^2 - 4$ rounds to $b^2$ and the two
        terms cancel completely.

        The stable formula first computes the large root, which involves
        no cancellation, and obtains the small one from the product of
        the roots. It stays $approx -10^(-k)$ to full precision for every
        $k$.],
    ),
    (
      q: [Let $pi(n)$ be the number of primes $<= n$. Tabulate $pi(n)$ and
        $n \/ ln n$ for $n = 10^4, 2 dot 10^4, dots, 10^6$.],
      a: [Do not call a primality test 100 times. Sieve once up to $10^6$,
        then walk through the sieve, keeping a running count of primes,
        and print the count whenever the index is a multiple of $10^4$.
        The whole table costs one sieve.

        Some sample rows: $pi(10^4) = 1229$ against $10^4 \/ ln 10^4
        approx 1086$; $pi(10^5) = 9592$ against 8686; $pi(10^6) = 78 thin 498$
        against 72 382. The ratio $pi(n) \/ (n \/ ln n)$ tends to 1, as the
        prime number theorem asserts, but slowly: it is still about 1.08
        at $10^6$. The logarithmic integral $"li"(n)$ is a much better
        approximation.],
    ),
    (
      q: [Count the twin primes $(p, p + 2)$ below $10^6$. Find the prime
        quadruplets $(p, p+2, p+6, p+8)$ and the palindromic primes below
        1000.],
      a: [All three questions are answered by one sieve up to $10^6$
        followed by simple scans.
        - *Twin primes.* Count the $p$ with both $p$ and $p + 2$ prime:
          there are 8169 pairs below $10^6$.
        - *Quadruplets.* Test $p, p + 2, p + 6, p + 8$: there are 166
          below $10^6$, starting at $p = 5, 11, 101, 191, 821, 1481,
          1871, 2081, dots$. (The pattern is the densest possible for
          four primes beyond the smallest ones: $p + 4$ cannot also be
          prime, because one of $p, p + 2, p + 4$ is divisible by 3.)
        - *Palindromic primes.* Reverse the decimal digits and compare.
          There are 20 below 1000: 2, 3, 5, 7, 11, 101, 131, 151, 181,
          191, 313, 353, 373, 383, 727, 757, 787, 797, 919, 929.
        Why is 11 the only two-digit palindromic prime? Every palindrome
        with an even number of digits is divisible by 11, because the
        alternating sum of its digits is 0 (the digits pair up with
        opposite signs).],
    ),
    (
      q: [\* Solve $a X + b Y = c$ in integers and describe *all*
        solutions.],
      a: [Let $g = gcd(a, b)$. Every combination $a X + b Y$ is divisible
        by $g$, so if $g divides.not c$ there is no solution at all.

        If $g | c$, `ext_gcd` gives integers $s, t$ with $a s + b t = g$.
        Multiplying by $c\/g$ yields one solution, $X_0 = s c\/g$ and
        $Y_0 = t c\/g$.

        To find all solutions, subtract: any solution $(X, Y)$ satisfies
        $a(X - X_0) = -b(Y - Y_0)$. Dividing by $g$ gives the same
        equation with the coprime coefficients $a\/g$ and $b\/g$. So
        $b\/g$ divides $X - X_0$, and all solutions are
        $ X = X_0 + k b\/g, quad Y = Y_0 - k a\/g, quad k in ZZ. $

        For example, $6X + 10Y = 8$: $g = 2$ divides 8, and
        $6 dot 2 + 10 dot (-1) = 2$, so $(X_0, Y_0) = (8, -4)$, and all
        solutions are $X = 8 + 5k$, $Y = -4 - 3k$. For $k = 1$:
        $6 dot 13 + 10 dot (-7) = 8$. In C, beware of overflow in the
        product $s c$.],
    ),
    (
      q: [Using $"lcm"(x, y) = x y \/ gcd(x, y)$, write `lcm` so that it
        does not overflow when the result fits. (Divide first.)],
      a: [The formula as written computes the product $x y$ first, and
        that may overflow even when the lcm is small. For $x = y = 2^40$
        the product is $2^80$, far beyond 64 bits, while the lcm is just
        $2^40$. Since $gcd(x, y)$ divides $x$, we can divide first, and
        then the only remaining risk is a result that is genuinely too
        large, which we test before multiplying:
        ```c
        uint64_t lcm(uint64_t x, uint64_t y)  /* 0: overflow */
        {
            if (x == 0 || y == 0)
                return 0;
            uint64_t q = x / gcd(x, y);   /* exact */
            return q > UINT64_MAX / y ? 0 : q * y;
        }
        ```
        The test `q > UINT64_MAX / y` is the standard way to ask whether
        `q * y` would exceed `UINT64_MAX` without computing it. One flaw
        remains: the return value 0 is ambiguous, since
        $"lcm"(0, y) = 0$ too. A real API would return a separate success
        flag.],
    ),
    (
      q: [Time insertion sort on reversed input for
        $n = 10^4, 2 dot 10^4, dots, 10^5$ and fit $c n^2$.],
      a: [Reversed input is the worst case for insertion sort: every new
        element must travel to the front, so it makes $n(n-1)\/2$ shifts.

        Measure with `clock_gettime(CLOCK_MONOTONIC, …)` immediately
        before and after the call. A monotonic clock cannot jump when the
        system time is adjusted. Repeat each measurement a few times and
        take the minimum, which is least disturbed by other processes.

        Doubling $n$ should roughly quadruple the time. A least-squares
        fit of $t$ against $n^2$ (minimise $sum (t_i - c n_i^2)^2$, which
        gives $c = sum t_i n_i^2 \/ sum n_i^4$) yields $c$. It should
        correspond to roughly half the time of one shift, on the order of
        $10^(-10)$ to $10^(-9)$ s on current hardware.],
    ),
    (
      q: [Write a test harness for `binary_search` that compares it with
        `linear_search` on random sorted arrays.],
      a: [`linear_search` is too simple to be wrong, which makes it an
        ideal *oracle*: wherever the two functions disagree,
        `binary_search` has a bug.

        Bugs in binary search hide at the boundaries, so the test data
        must reach them:
        - Try many random lengths $n$, always including 0 and 1.
        - Fill the arrays with `rand() % K` for a small `K`, which forces
          duplicates, then sort with `qsort`.
        - Query every `m` from `min - 1` to `max + 1`. That covers values
          below, above and between the elements, and every element
          itself.
        Assert that both searches agree, and run the whole harness under
        `-fsanitize=address,undefined`, so that an off-by-one read
        outside the array is reported even when it happens to give the
        right answer.],
    ),
    (
      q: [Change `binary_search` to return the *position* `lo` of the
        first element $>= m$ (C++'s `lower_bound`). Why is this more useful
        than a `bool`, and what does it return when every element is
        $< m$?],
      a: [Drop the equality test and keep narrowing the interval until it
        is empty:
        ```c
        size_t lower_bound(const int x[], size_t n,
                           int m)
        {
            size_t lo = 0, hi = n;
            while (lo < hi) {
                size_t mid = lo + (hi - lo) / 2;
                if (x[mid] < m)
                    lo = mid + 1;
                else
                    hi = mid;
            }
            return lo;
        }
        ```
        The invariant is that every element before `lo` is $< m$ and
        every element from `hi` on is $>= m$. When the loop ends with
        `lo == hi`, `lo` is exactly the boundary.

        A position is more useful than a `bool`: it tells you *where* $m$
        is, or, if $m$ is absent, where to insert it to keep the array
        sorted. Together with `upper_bound` (the first element $> m$) it
        counts occurrences and answers range queries. If every element is
        $< m$, it returns $n$, one past the end. So $m$ is present iff
        `lo < n && x[lo] == m`.],
    ),
    (
      q: [Two words are *anagrams* ("listen", "silent") if one is a
        permutation of the other. Test this in $Theta(n)$ time.],
      a: [Two words are anagrams iff every letter occurs equally often in
        both. Count with one array indexed by byte value: increment for
        each byte of the first word and decrement for each byte of the
        second.
        ```c
        int count[UCHAR_MAX + 1] = {0};
        for (; *s; s++)
            count[(unsigned char)*s]++;
        for (; *t; t++)
            count[(unsigned char)*t]--;
        ```
        The words are anagrams iff every count ends at 0. This also
        covers words of different lengths, which leave some count
        non-zero. The cast to `unsigned char` is needed because a plain
        `char` may be negative, and a negative index would be out of
        bounds.

        Each byte is touched once, so the time is $Theta(n)$ plus a
        constant 256 for the final scan. Sorting both words and comparing
        them would also work, but costs $Theta(n log n)$.],
    ),
  ),
  pr: (
    (
      q: [Using Stirling's formula $n! approx sqrt(2 pi n) (n\/e)^n$,
        estimate the number of decimal digits of $1000!$.],
      a: [A positive number $N$ has $floor(log_10 N) + 1$ decimal digits,
        so we need $log_10 1000!$. Taking logarithms of Stirling's
        formula turns the product into a sum:
        $ log_10 1000! & approx 1/2 log_10 (2000 pi) + 1000 log_10 (1000\/e) \
          & approx 2.15 + 2565.4 = 2567.6. $
        Hence $1000!$ has 2568 digits. The error of Stirling's formula is
        a factor $1 + O(1\/n)$, which changes the logarithm by far less
        than needed to move the result across an integer.],
    ),
    (
      q: [How many trailing zeros does $(10^6)!$ have?],
      a: [Each trailing zero is a factor $10 = 2 dot 5$. The product
        $1 dot 2 dots.c 10^6$ contains many more factors 2 than 5, so the
        number of zeros equals the number of factors 5.

        Count them in layers. Every multiple of 5 contributes one factor:
        $floor(10^6\/5)$ of them. Every multiple of 25 contributes a
        second one, every multiple of 125 a third, and so on:
        $ sum_(k>=1) floor(10^6 \/ 5^k) & = 200 thin 000 + 40 thin 000 + 8000 \
          & + 1600 + 320 + 64 + 12 + 2 \
          & = 249 thin 998. $
        The sum stops at $5^8 = 390 thin 625$; $5^9$ exceeds $10^6$. This is
        Legendre's formula for the exponent of a prime in $n!$.],
    ),
    (
      q: [Prove that $f = O(g)$ and $g = O(h)$ imply $f = O(h)$.],
      a: [Unfold the definitions. $f = O(g)$ means there are $C_1$ and
        $k_1$ with $f(n) <= C_1 g(n)$ for all $n > k_1$. Likewise there are
        $C_2$ and $k_2$ with $g(n) <= C_2 h(n)$ for all $n > k_2$.

        For $n > max(k_1, k_2)$ both inequalities hold, and chaining them
        gives $f(n) <= C_1 g(n) <= C_1 C_2 h(n)$. So $f = O(h)$, with
        constant $C_1 C_2$ and threshold $max(k_1, k_2)$.],
    ),
    (
      q: [Show that $a x^2 + b x + c = Theta(x^2)$ for $a > 0$.],
      a: [Divide by $x^2$:
        $(a x^2 + b x + c)\/x^2 = a + b\/x + c\/x^2 -> a$. The limit is a
        positive real number, so by the limit theorem for $Theta$, the
        two functions grow at the same rate.

        Without the theorem: for large $x$ the quotient lies between
        $a\/2$ and $2a$, which gives explicit constants. (The function is
        positive for large $x$, as the definition requires.) Only the
        leading term matters; $b$ and $c$ may be anything, even
        negative.],
    ),
    (
      q: [Is $2^(n+1) = O(2^n)$? Is $2^(2n) = O(2^n)$?],
      a: [The first: yes. $2^(n+1) = 2 dot 2^n$, a constant multiple, so
        $C = 2$ works for every $n$.

        The second: no. $2^(2n) \/ 2^n = 2^n -> oo$, so no constant $C$
        can satisfy $2^(2n) <= C 2^n$ for all large $n$. The lesson is
        that constant factors in the exponent are not "constant factors":
        $2^(2n) = 4^n$ grows exponentially faster than $2^n$.],
    ),
    (
      q: [Show that $max(f, g) = Theta(f + g)$ for positive $f$ and $g$.],
      a: [For positive numbers, the maximum is at least the average and
        at most the sum:
        $ 1/2 (f + g) <= max(f, g) <= f + g. $
        The left inequality holds because the larger of two numbers is
        at least their mean, and the right one because the other number
        is positive. These are exactly the two bounds that $Theta$
        requires, with constants $1\/2$ and 1. In practice this means that
        a program running two phases one after the other costs as much,
        up to a constant, as its more expensive phase.],
    ),
    (
      q: [Order by growth rate: $(3\/2)^n$, $n^2$, $log^2 n$, $log n!$,
        $2^(2^n)$, $n^(1\/log n)$, $log log n$, $n 2^n$, $n^(log log n)$,
        $2^(log n)$, $(log n)^(log n)$, $4^(log n)$, $(n+1)!$,
        $sqrt(log n)$, $n log n$, $1$.],
      a: [With $log = log_2$, and $tilde.op$ for "same $Theta$":
        $ & 1 tilde.op n^(1\/log n) << log log n << sqrt(log n) \
          & << log^2 n << 2^(log n) = n << n log n tilde.op log n! \
          & << 4^(log n) = n^2 << n^(log log n) = (log n)^(log n) \
          & << (3\/2)^n << n 2^n << (n+1)! << 2^(2^n). $
        Most of the work is in rewriting the disguised functions in a
        common form:
        - $n^(1\/log n) = 2^(log n \/ log n) = 2$, a constant.
        - $2^(log n) = n$ and $4^(log n) = (2^(log n))^2 = n^2$.
        - $log n! = Theta(n log n)$, by Stirling's formula.
        - $(log n)^(log n) = 2^(log n log log n) = n^(log log n)$. This
          grows faster than any polynomial, since $log log n$ eventually
          exceeds every constant, but slower than any exponential
          $c^n$.
        The rest follows from the standard hierarchy: logarithms below
        polynomials below exponentials below factorials.],
    ),
    (
      q: [Run Euclid by hand on $gcd(24, 140)$ and $gcd(1234, 4321)$.
        Without running it, how many steps does $gcd(2^60, 2^60 + 2)$
        take?],
      a: [Each step replaces the pair by the smaller number and the
        remainder. For the first pair:
        $140 = 5 dot 24 + 20$, $24 = 20 + 4$, $20 = 5 dot 4$. The last
        non-zero remainder is the gcd: 4, after 3 divisions.

        For the second: $4321 = 3 dot 1234 + 619$, $1234 = 619 + 615$,
        $619 = 615 + 4$, $615 = 153 dot 4 + 3$, $4 = 3 + 1$, $3 = 3 dot 1$.
        The gcd is 1 after 6 divisions: the numbers are coprime.

        For the third pair, no computation is needed. The first division
        gives $2^60 + 2 = 1 dot 2^60 + 2$, remainder 2. The second gives
        $2^60 = 2^59 dot 2$, remainder 0. So the gcd is 2 after just 2
        divisions, although the numbers have 19 digits. (`gcd.c` performs
        one extra iteration, which merely swaps the arguments when the
        first is smaller.)],
    ),
    (
      q: [At $10^6$ permutations per second, how long does it take to
        enumerate all permutations of ${1, dots, 25}$?],
      a: [There are $25! approx 1.55 dot 10^25$ permutations. At $10^6$ per
        second that takes $1.55 dot 10^19$ seconds. A year has about
        $3.16 dot 10^7$ seconds, so this is about $4.9 dot 10^11$ years:
        some 36 times the age of the universe. A thousand times faster
        hardware would not change the conclusion. Brute-force enumeration
        of permutations is hopeless beyond $n approx 15$, and a better
        algorithm is the only way forward.],
    ),
  ),
)

// ===================================================================== ch3
#let ex3 = (
  ex: (
    (
      q: [Print the minimum and maximum of every integer type using
        `<limits.h>` and `<stdint.h>`.],
      a: [Each type has its own macros and its own `printf` conversion,
        and mismatching them is undefined behaviour. For example:
        ```c
        printf("%d %d\n", INT_MIN, INT_MAX);
        printf("%ld %ld\n", LONG_MIN, LONG_MAX);
        printf("%llu\n", ULLONG_MAX);
        printf("%zu\n", SIZE_MAX);
        printf("%" PRId64 "\n", INT64_MIN);
        ```
        The exact-width types have no fixed conversion letters, because
        `int64_t` is `long` on some platforms and `long long` on others.
        `<inttypes.h>` provides macros such as `PRId64` that expand to the
        right string, which is then joined with the neighbouring string
        literals.

        Notice a few details in the output. `CHAR_MIN` is either 0 or
        $-128$, depending on whether plain `char` is signed. `SCHAR_MIN`
        is $-128$ on all two's-complement machines. And `LONG_MAX` differs
        between Linux and Windows, as the data-model table showed.],
    ),
    (
      q: [Examine `x + 1` for `x` from `UINT_MAX - 3` to `UINT_MAX`.
        Explain why doing the same experiment with `int` near `INT_MAX` is
        *not* a valid experiment. What does `-fsanitize=undefined`
        report?],
      a: [For `unsigned`, the values increase up to `UINT_MAX`, and then
        `UINT_MAX + 1u == 0`. That is guaranteed by the standard, because
        unsigned arithmetic is defined modulo $2^N$.

        For `int` the experiment proves nothing. Signed overflow is
        undefined behaviour, so whatever you observe describes one
        compiler at one optimisation level, not the C language. You will
        probably see `INT_MIN`, because that is what the hardware does,
        but the compiler is entitled to assume that overflow never
        happens. A loop whose condition is `x + 1 > x` may be folded to
        "always true", and an overflow check written after the addition
        may be deleted. Changing `-O0` to `-O2` can change the result.

        UBSan turns the silent problem into a clear diagnostic:
        ```text
        runtime error: signed integer overflow:
        2147483647 + 1 cannot be represented in type 'int'
        ```],
    ),
    (
      q: [Convert an `unsigned long` to base $d in {2, dots, 16}$ and
        back. Do not use `strtoul`, then compare your version with it.],
      a: [The forward direction is `to_base`. For the reverse, read the
        digits from the left and use Horner's rule: each new digit
        multiplies the value so far by the base and adds the digit,
        `n = n * d + v`. For example
        $(7"EA")_16 = (7 dot 16 + 14) dot 16 + 10 = 2026$.

        A robust version must reject bad input in two ways. A character
        whose digit value is $>= d$, such as `8` in octal, is an error.
        And the multiplication may overflow, which for unsigned arithmetic
        would silently wrap. Test before each step whether
        `n > (ULONG_MAX - v) / d`; if so, the result would not fit.

        Comparing with `strtoul` shows how much a library function does
        beyond the core loop. It skips leading whitespace, accepts a sign
        and, in base 16, a `0x` prefix, reports through its second
        argument where parsing stopped, and sets `errno = ERANGE` on
        overflow, returning `ULONG_MAX`.],
    ),
    (
      q: [Print the first 40 base-$r$ digits of $x in [0, 1)$.],
      a: [Generalise `frac_digits.c` by replacing 2 with $r$. The loop is
        `x *= r; d = (int)x; x -= d;`, printing `d` as a digit each time.
        This is the algorithm from the proof of the expansion theorem.

        For $r = 2, 4, 8, 16$ every step is exact. Multiplying by a power
        of two only changes the exponent of a binary float, and
        subtracting the integer part removes leading bits. The output is
        then exactly the expansion of the stored value.

        For $r = 10$, `x *= 10` rounds, and after about 16 digits the
        output is noise. This hides an interesting truth: the stored
        `0.1` is not $0.1$ but
        $0.1000000000000000055511151231257827 dots$, a number with a
        *finite* decimal expansion (every binary fraction has one, since
        $2^(-k) = 5^k \/ 10^k$). Exact arithmetic on the binary value,
        for instance with a big-number library, would print it in full.],
    ),
    (
      q: [Rewrite the sieve of Eratosthenes to use one *bit* per number.
        Measure the speedup that comes from better cache use.],
      a: [Store the flags in an array of 64-bit words. Number $k$ lives in
        word $k\/64$, at bit position $k mod 64$:
        ```c
        uint64_t w[(N + 63) / 64];
        /* test bit k */
        int is_set = w[k / 64] >> (k % 64) & 1;
        /* clear bit k */
        w[k / 64] &= ~(UINT64_C(1) << (k % 64));
        ```
        `UINT64_C(1)` makes the constant 64 bits wide; a plain `1` is an
        `int`, and shifting it by 32 or more would be undefined.

        This uses 8 times less memory than a `bool` per number, and 16
        times less if only odd numbers are stored. The extra shifts and
        masks cost a few instructions, so for small $n$ the bit version
        may even be slower. The gain appears once the byte array no longer
        fits in the processor cache, for $n$ around $10^8$: memory traffic
        dominates, and the bit version is typically a few times faster.
        The exact factor is machine-dependent, so measure.],
    ),
    (
      q: [Evaluate $x^7 - 7x^6 + 21x^5 - 35x^4 + 35x^3 - 21x^2 + 7x - 1$
        for $x in [0.996, 1.004]$ in steps of $10^(-5)$. Plot it next to
        $(x - 1)^7$ and explain the picture. Try Horner's scheme as well.],
      a: [The polynomial is $(x - 1)^7$ expanded by the binomial theorem,
        so mathematically the two curves are identical. On this interval
        $|(x - 1)^7| <= 0.004^7 approx 1.6 dot 10^(-17)$, a tiny smooth
        curve.

        The expanded form, however, adds terms of size up to 35 that
        almost cancel. Each term carries a rounding error of relative
        size $u$, so the absolute errors are of order
        $35 u approx 4 dot 10^(-15)$, more than a hundred times larger than
        the true value. The plot of the expanded form is a noisy band
        around 0, with no trace of the smooth curve.

        Horner's scheme does not help. It reduces the number of
        operations, but the cancellation is built into the
        *coefficients*: any evaluation of the expanded form must combine
        terms of size 35 into a result of size $10^(-17)$. Only the
        factored form $(x - 1)^7$, which computes the small quantity
        $x - 1$ exactly first, is accurate.],
    ),
    (
      q: [Write a small complex-number library. Use it to solve
        $(1 + i) w + (2 - i) z = 2 - 2i$, $(1 - i) w + (3 - i) z = 3 + 3i$.],
      a: [Extend `dcomplex.c` with `c_sub` and `c_div`. Division
        multiplies numerator and denominator by the conjugate of the
        denominator, which makes the denominator real:
        $ (a + b i) / (c + d i) = ((a c + b d) + (b c - a d) i) / (c^2 + d^2). $
        Computing $c^2 + d^2$ can overflow, just like the naive modulus.
        Smith's algorithm divides by the larger of $|c|$ and $|d|$ first
        to avoid this.

        Cramer's rule works over the complex numbers exactly as over the
        reals. The determinant is
        $Delta = (1 + i)(3 - i) - (2 - i)(1 - i) = 3 + 5i$, and the
        solution is $w = (-35 - 4i)\/17$ and $z = (25 + 15i)\/17$. Check
        by substituting back into both equations; in floating point,
        expect agreement to about 15 digits, not exact equality.],
    ),
    (
      q: [Convert between Roman numerals and `unsigned` (range 1–3999).],
      a: [*To Roman.* Work greedily through a table that includes the
        six subtractive pairs: 1000 M, 900 CM, 500 D, 400 CD, 100 C,
        90 XC, 50 L, 40 XL, 10 X, 9 IX, 5 V, 4 IV, 1 I. While the number
        is at least the current value, append its symbol and subtract.
        For example $1994 = 1000 + 900 + 90 + 4$ = MCMXCIV. Including the
        pairs in the table makes the greedy choice always correct.

        *From Roman.* Add each symbol's value, but subtract it when the
        next symbol is larger: in "XC", the X counts $-10$.

        *Validation.* The reading rule also accepts invalid strings such
        as "IIII" or "IC". The simplest complete check is to convert the
        result back to Roman and compare the strings. Only the canonical
        form survives the round trip.],
    ),
    (
      q: [Convert degrees/minutes/seconds to radians and back.],
      a: [A degree has 60 minutes and a minute 60 seconds, so first
        convert to decimal degrees, then to radians:
        $theta = (d + m\/60 + s\/3600) dot pi\/180$.

        Back: compute decimal degrees $D = 180 theta\/pi$. The whole
        degrees are $d = floor(D)$, the minutes $m = floor(60(D - d))$,
        and the seconds are what remains, times 60. For example, one
        radian is $57.2958 dots degree$, which is $57 degree 17' 44.8''$.

        Two details make the output correct in every case. When $s$ is
        rounded for printing, it may become 60, which must be carried
        into the minutes (and possibly the minutes into the degrees). And
        `floor` of a negative number rounds away from zero, so convert
        $|theta|$ and restore the sign at the end.],
    ),
    (
      q: [Print `dump_double` for $0.1$, $-0.0$, `DBL_MIN`, `DBL_MIN/2`,
        `INFINITY` and `NAN`, and explain each line.],
      a: [Each line shows the sign $s$, the biased exponent $e$ and the
        52-bit fraction $m$. Recall that the bias is 1023.
        - $0.1$: $e = 1019$, so the exponent is $1019 - 1023 = -4$, and
          `m = 0x999999999999A`. The fraction is the repeating pattern
          1001 1001 …, cut off after 52 bits. The cut-off part is more
          than half an ulp, so it rounds up, which turns the final 9 into
          an A. That is why the stored `0.1` is slightly *larger* than
          $0.1$.
        - $-0.0$: $s = 1$ and $e = m = 0$. This is a signed zero. It
          compares equal to $0.0$, but `1.0 / -0.0` gives $-oo$.
        - `DBL_MIN`: $e = 1$ and $m = 0$, which means $1.0 times
          2^(-1022)$, the smallest *normal* double.
        - `DBL_MIN/2`: $e = 0$ and `m = 0x8000000000000`. The exponent
          field 0 marks a subnormal, $0.1_2 times 2^(-1022)$: the hidden
          bit is now 0, which lets the value go below `DBL_MIN`.
        - `INFINITY`: $e = 2047$ (all ones) and $m = 0$.
        - `NAN`: $e = 2047$ and $m != 0$, with the top fraction bit set,
          which marks a *quiet* NaN. Its sign bit is unspecified, so it
          may differ between platforms.],
    ),
    (
      q: [Sum $sum_(k=1)^N 1\/k^2$ for $N = 10^7$ in `float`: forwards,
        backwards, and with Kahan's method in `float`. Compare with
        $pi^2\/6$ and explain why the forward sum stalls.],
      a: [The results are: forwards 1.6447253, backwards 1.6449339, Kahan
        1.6449339, against the `float` value of $pi^2\/6 approx 1.6449341$.
        The forward sum is wrong in the fourth decimal place, while the
        other two are correct to within the precision of `float`.

        Why does the forward sum stall? It reaches about 1.64 after only
        a few thousand terms. Near 1.64, one ulp of a `float` is
        $2^(-23) approx 1.2 dot 10^(-7)$. From $k approx 4096$ on, each term
        $1\/k^2 < 6 dot 10^(-8)$ is below half an ulp of the sum, so adding
        it changes nothing: it is rounded away completely. All the
        remaining terms are lost, and they add up to about
        $sum_(k>4096) 1\/k^2 approx 1\/4096 approx 2.4 dot 10^(-4)$, the
        size of the observed error of $2.1 dot 10^(-4)$. (Terms just below
        $k = 4096$ are already partly rounded away, so the match is not
        exact.)

        Backwards, the small terms are added first, while the sum is
        still small enough to register them, as rule 1 of @sec:float
        recommends. Kahan's method keeps the lost low-order bits in its
        correction term and feeds them back, so it succeeds even in the
        unfavourable order.],
    ),
    (
      q: [Write `uint32_t rotl32(uint32_t x, unsigned r)` (rotate left)
        without undefined behaviour for $r = 0$ and $r >= 32$. GCC and
        Clang compile the usual idiom to a single rotate instruction.],
      a: [A rotation moves the bits shifted out at the top back in at the
        bottom. The textbook formula `(x << r) | (x >> (32 - r))` is
        broken for $r = 0$: it shifts by 32, the full width of the type,
        which is undefined behaviour. The safe idiom reduces both shift
        amounts modulo 32:
        ```c
        uint32_t rotl32(uint32_t x, unsigned r)
        {
            r &= 31;
            return (x << r) | (x >> (-r & 31));
        }
        ```
        `r &= 31` handles $r >= 32$: rotating by 32 is the identity. The
        expression `-r & 31` is $32 - r$ for $0 < r < 32$, and 0 for
        $r = 0$, in which case both shifts are by 0 and the result is
        `x`. `-r` is safe because it is computed in `unsigned`, where
        negation wraps modulo $2^N$ as defined.],
    ),
  ),
  pr: (
    (
      q: [Prove $1 + p + dots.c + p^(n-1) = (p^n - 1)\/(p - 1)$ for
        $p != 1$.],
      a: [Multiply the left side by $p - 1$ and expand:
        $ & (p - 1)(1 + p + dots.c + p^(n-1)) \
          & = (p + p^2 + dots.c + p^n) - (1 + p + dots.c + p^(n-1)). $
        Every power from $p$ to $p^(n-1)$ appears once with each sign and
        cancels. Only $p^n - 1$ survives; a sum of this kind is called
        *telescoping*. Since $p != 1$, we may divide by $p - 1$, which
        gives the formula.

        (Alternatively, use induction on $n$: adding $p^n$ to
        $(p^n - 1)\/(p - 1)$ gives $(p^(n+1) - 1)\/(p - 1)$.)],
    ),
    (
      q: [Prove that $xor$ is commutative and associative and that
        $(p xor q) xor q = p$.],
      a: [The key observation is that XOR on bits is addition modulo 2:
        $p xor q = (p + q) mod 2$. Check the four cases: $0 + 0 = 0$,
        $0 + 1 = 1 + 0 = 1$, and $1 + 1 = 2 equiv 0$.

        Addition modulo 2 is commutative and associative, because ordinary
        addition is, and reducing modulo 2 respects both. So XOR inherits
        both properties.

        For the last identity, note that $q xor q = 2q mod 2 = 0$ and
        $p xor 0 = p$. By associativity,
        $(p xor q) xor q = p xor (q xor q) = p xor 0 = p$.

        A direct alternative is to check truth tables: 4 rows for
        commutativity, 8 rows for associativity.],
    ),
    (
      q: [Write your age and the current year in binary and hex. How many
        digits does $n$ need in base $r$?],
      a: [For example $2026 = (11111101010)_2 = (7"EA")_16$, and an age of
        30 is $(11110)_2 = (1"E")_16$. To convert to hexadecimal, group
        the bits in fours from the right: $111 thin 1110 thin 1010$ reads
        7, E, A.

        A number with $k$ digits in base $r$ lies between the smallest
        and the largest $k$-digit number: $r^(k-1) <= n < r^k$. Taking
        logarithms, $k - 1 <= log_r n < k$, so
        $k = floor(log_r n) + 1$ for every $n >= 1$. For example 2026 has
        $floor(log_2 2026) + 1 = 10 + 1 = 11$ binary digits.],
    ),
    (
      q: [State divisibility tests for 2, 4, 8 and 3 in binary. (For 3, use
        $2 equiv -1 thin (mod 3)$.)],
      a: [*Powers of 2.* $2^j | n$ iff the last $j$ bits are 0, just as
        $10^j | n$ iff the last $j$ decimal digits are 0. Every bit above
        position $j - 1$ contributes a multiple of $2^j$.

        *3.* Since $2 equiv -1 (mod 3)$, we have
        $2^i equiv (-1)^i (mod 3)$. So bits in even positions contribute
        $+1$ and bits in odd positions $-1$, and $3 | n$ iff (the number
        of 1-bits in even positions) $-$ (the number in odd positions) is
        divisible by 3. For example
        $21 = (10101)_2$ has three 1-bits in even positions and none in
        odd ones, and $3 - 0 = 3$, so $3 | 21$.

        This is the binary analogue of the rule for 11 in decimal, which
        uses $10 equiv -1 (mod 11)$. It is also exactly what the DFA of
        @sec:fa tracks, one bit at a time.],
    ),
    (
      q: [Prove the pigeonhole theorem by induction on $|X|$.],
      a: [There are two directions to prove: injective implies
        surjective, and surjective implies injective.

        *Injective implies surjective*, by induction on $n = |X|$. For
        $n = 0$ both sets are empty and there is nothing to prove.
        Suppose $f : X -> Y$ is injective and $|X| = |Y| = n + 1$. Pick
        any $x in X$. Since $f$ is injective, no other element maps to
        $f(x)$, so $f$ restricted to $X without {x}$ is an injection into
        $Y without {f(x)}$. Both sets have $n$ elements, so by the
        induction hypothesis the restriction is onto. Together with
        $f(x)$ itself, $f$ hits every element of $Y$.

        *Surjective implies injective.* Suppose $f$ is onto. For each
        $y in Y$ choose one preimage $g(y)$. Then $g : Y -> X$ is
        injective, because different $y$ have different images under $f$,
        hence different chosen preimages. By the first part, $g$ is onto.
        So every $x$ is the chosen preimage of some $y$, necessarily
        $y = f(x)$; two different $x$ cannot share an image, since each
        $y$ has only one chosen preimage. Hence $f$ is injective.],
    ),
    (
      q: [Prove $|cal(P)(X)| = 2^(|X|)$.],
      a: [*Using bit maps.* Number the elements of $X$ as
        $0, dots, k - 1$. A subset corresponds to its bit map, a string
        of $k$ bits in which bit $i$ says whether element $i$ belongs to
        it. This correspondence is a bijection between subsets and
        $C_k^2$, which has $2^k$ elements.

        *By induction.* The empty set has one subset, $2^0 = 1$. Adding a
        new element $x$ to a set doubles the number of subsets: each old
        subset $A$ gives two new ones, $A$ and $A union {x}$, and every
        subset of the larger set arises exactly once in this way.],
    ),
    (
      q: [Build the addition and multiplication tables of 3-bit
        two's-complement integers.],
      a: [The recipe is the same for every entry: compute the result in
        ordinary integers, reduce it modulo 8, and reinterpret the 3-bit
        pattern with $S_2$, where the top bit has weight $-4$.
        Equivalently, add or subtract 8 until the result lies in
        $-4, dots, 3$.

        Some sample entries: $3 + 1 = 4 -> -4$, the overflow from the
        largest number to the smallest. $-4 + (-4) = -8 -> 0$.
        $-1 + (-1) = -2$, no overflow. $2 dot 2 = 4 -> -4$.
        $3 dot 3 = 9 -> 1$. $(-4)(-1) = 4 -> -4$: negating the smallest
        number gives the number itself.

        The tables have structure. Each row of the addition table is a
        cyclic shift of $-4, dots, 3$; for instance the row of $-1$ reads
        $3, -4, -3, -2, -1, 0, 1, 2$. This is the arithmetic of
        $ZZ\/8ZZ$, with the residues relabelled.],
    ),
    (
      q: [Derive the binary expansion of $1\/3$ by hand, and the stored
        double value of `1.0/3`.],
      a: [Use the doubling algorithm from the expansion theorem. Double
        $1\/3$ to get $2\/3$: the integer part is 0, the first digit.
        Double again: $4\/3$, digit 1, remainder $1\/3$. We are back where
        we started, so the digits repeat:
        $1\/3 = (0.010101 dots)_2 = (1.0101 dots)_2 times 2^(-2)$.

        A double keeps 52 fraction bits after the leading 1, so the
        fraction is $0101 dots 0101$. The part that is cut off begins
        $0.0101 dots$ (in units of the last place), that is, about a
        third of an ulp. That is less than half an ulp, so the value is
        rounded down. The stored number is `0x3FD5555555555555`, equal to
        $6 thin 004 thin 799 thin 503 thin 160 thin 661 \/ 2^54 approx 0.333
        thin 333 thin 333 thin 333 thin 333 thin 31$.

        The error is exactly $1\/(3 dot 2^54) approx 1.85 dot 10^(-17)$,
        within the unit roundoff bound $u dot 1\/3$, as correct rounding
        guarantees.],
    ),
  ),
)

// ===================================================================== ch4
#let ex4 = (
  ex: (
    (
      q: [Sum an array recursively, without loops. What is the recursion
        depth?],
      a: [The direct translation of "the sum of $n$ elements is the sum of
        the first $n - 1$ plus the last" is
        ```c
        double sum(const double t[], size_t n)
        {
            return n == 0 ? 0 : t[n - 1] + sum(t, n - 1);
        }
        ```
        Every call waits for a call with $n - 1$, so the recursion depth
        is $n + 1$. With frames of a few dozen bytes and an 8 MiB stack,
        it overflows near a million elements. Compilers cannot easily turn
        this into a loop, because the addition happens *after* the
        recursive call returns.

        Divide and conquer fixes the depth. Summing the two halves
        recursively and adding the results has depth
        $ceil(log_2 n) + 1$, which is about 21 for a million elements. As a
        bonus, this is pairwise summation (@sec:float), whose rounding
        error grows like $log n$ instead of $n$.],
    ),
    (
      q: [Find the minimum and maximum of $n$ reals with $ceil(3n\/2) - 2$
        comparisons, and test `min_max` exhaustively on small arrays.],
      a: [Adapt `min_max` to `double`. The idea is the one explained in
        @sec:dac: process the elements in pairs, compare the two elements
        of each pair first, and then compare only the smaller with the
        current minimum and only the larger with the current maximum.
        That is 3 comparisons per pair instead of 4.

        For the exhaustive test, the observation is that a comparison
        algorithm only sees the *relative order* of the elements. So it
        suffices to test arrays over a small alphabet ${0, 1, 2}$: all
        $3^n$ arrays of every length $1 <= n <= 8$ cover every ordering,
        including ties. Compare each result with a simple linear scan.

        To check the bound, count comparisons through a wrapper function
        that increments a global counter, and assert that the count never
        exceeds $ceil(3n\/2) - 2$.],
    ),
    (
      q: [Using $x^(2n) = (x^n)^2$ and $x^(2n+1) = (x^n)^2 x$, write a
        recursive `double ipow(double x, unsigned n)`. Show that it
        performs $Theta(log n)$ multiplications.],
      a: [The two identities translate directly. Compute $h = x^(n\/2)$
        once (with integer division), square it, and multiply by one more
        $x$ if $n$ is odd:
        ```c
        double ipow(double x, unsigned n)
        {
            if (n == 0)
                return 1.0;
            double h = ipow(x, n / 2);
            return n % 2 ? h * h * x : h * h;
        }
        ```
        It is essential to store `ipow(x, n / 2)` in `h` rather than
        writing `ipow(x, n / 2) * ipow(x, n / 2)`. Two recursive calls
        would bring back a linear number of multiplications.

        Each level of the recursion halves $n$ and performs 1 or 2
        multiplications. Halving reaches 0 after $floor(log_2 n) + 1$
        levels, so there are between $log_2 n$ and $2 log_2 n + 2$
        multiplications. For example $x^13$ goes through
        $n = 13, 6, 3, 1, 0$ and uses 7 multiplications instead of 12.],
    ),
    (
      q: [Compare merge sort, quicksort, insertion sort and `qsort` on
        random, sorted and reversed arrays of size $10^3, dots, 10^7$, and
        on random arrays with only 2 distinct values. Repair `quicksort`
        with three-way partitioning.],
      a: [The experiment should confirm the theory of @sec:dac:
        - Insertion sort is quadratic, except on sorted input, where each
          element is already in place and the sort is linear. (Stop it
          early on the large arrays; $10^7$ squared is far too much.)
        - Merge sort and `qsort` stay $n log n$ on every input.
        - The middle-pivot `quicksort` is fast on random, sorted and
          reversed input, since the middle element of sorted data is a
          perfect pivot. On two-valued arrays, however, it becomes
          quadratic: with the Lomuto partition, all elements equal to the
          pivot go to the right part, so each partition peels off very
          little.
        The repair is Dijkstra's three-way partition. Maintain four
        regions: `a[l..lt) < p`, `a[lt..i) == p`, `a[i..gt]` not yet
        examined, and `a(gt..r) > p`. Scan `i` until it meets `gt`; each
        element is swapped into the correct region. Then recurse only on
        the `<` and `>` parts. All keys equal to the pivot are finished in
        one pass, so two-valued arrays are sorted in linear time.],
    ),
    (
      q: [For which $n$ do all $binom(n, k)$ fit in 64 bits? Plot
        $k |-> binom(30, k)$.],
      a: [For fixed $n$ the largest coefficient is the middle one,
        $binom(n, floor(n\/2))$, so it suffices to check that one. All
        coefficients fit in an unsigned 64-bit integer for $n <= 67$:
        $binom(67, 33) approx 1.42 dot 10^19 < 2^64 approx 1.84 dot 10^19$,
        but $binom(68, 34) approx 2.85 dot 10^19$ does not fit.

        The plot is a bell curve, symmetric about $k = 15$ (because
        $binom(n, k) = binom(n, n - k)$) with peak
        $binom(30, 15) = 155 thin 117 thin 520$. After dividing by $2^30$
        it is the distribution of the number of heads in 30 coin tosses,
        which by the central limit theorem is close to a Gaussian with
        standard deviation $sqrt(30)\/2$.],
    ),
    (
      q: [Write `bool str_match(const char *pattern, const char *s)` where
        `?` matches any one character and `*` any string, including the
        empty one. For example `str_match("*.doc", s)` holds iff `s` ends
        in `.doc`, and `str_match("a???", s)` iff `s` has length 4 and
        starts with `a`. Do it by backtracking, then compare with the table
        of @sec:dp.],
      a: [Consider the first pattern character. If the pattern is empty,
        it matches only the empty string. A `*` has two choices: match
        nothing (skip the star), or swallow one character of `s` and stay
        on the star. Any other character must match the first character
        of `s`:
        ```c
        bool str_match(const char *p, const char *s)
        {
            if (*p == '\0')
                return *s == '\0';
            if (*p == '*')
                return str_match(p + 1, s)
                    || (*s && str_match(p, s + 1));
            return *s && (*p == '?' || *p == *s)
                && str_match(p + 1, s + 1);
        }
        ```
        The `||` operator is where the backtracking happens: if the first
        choice fails, the second is tried.

        This is correct but can be very slow. For a pattern like
        `"*a*a*a*b"` against a long run of `a`s, every star tries every
        split point, and the calls multiply exponentially, only to fail
        at the end. The table of @sec:dp solves the same problem in
        $Theta(n m)$, because it answers each subproblem "does pattern
        prefix $i$ match string prefix $j$?" only once.],
    ),
    (
      q: [Find a knight's tour of the $8 times 8$ board: a sequence of
        knight moves visiting every square exactly once.],
      a: [Backtracking applies directly. Mark the starting square visited,
        then try each of the 8 knight moves in turn; for each one that
        stays on the board and reaches an unvisited square, mark it and
        recurse. If all 64 squares are visited, a tour has been found. If
        no move works, unmark the square and return, so that the caller
        tries its next move.

        Plain backtracking can be very slow: the search space is
        enormous, and a bad early choice may only be detected deep in the
        search. Warnsdorff's heuristic (1823) fixes that. Always try
        first the move to the square with the *fewest* onward moves. This
        visits awkward squares, near the corners and edges, before they
        become unreachable. With this ordering the search finds a tour
        from any starting square almost without backtracking.],
    ),
    (
      q: [Generate all permutations of ${1, dots, n}$ and all $k$-subsets,
        both recursively and in lexicographic order.],
      a: [*Recursively, permutations.* Fill positions one by one. At
        position $i$, try each value not yet used: place it, mark it used,
        recurse on position $i + 1$, then unmark it. When all $n$
        positions are filled, output the permutation. This is
        backtracking without any pruning.

        *Recursively, subsets.* For each element $j$ in turn, either take
        it or skip it. Stop when $k$ elements have been taken, and also
        when too few elements remain to reach $k$.

        *Lexicographically, permutations.* To get the next permutation
        after $a_1 dots a_n$:
        + Find the largest $i$ with $a_i < a_(i+1)$. If there is none,
          the sequence is decreasing, and this was the last permutation.
        + Find the largest $j$ with $a_j > a_i$.
        + Swap $a_i$ and $a_j$, and reverse $a_(i+1) dots a_n$.
        The suffix after position $i$ is decreasing, so it is the largest
        arrangement of its elements. The step increases $a_i$ minimally
        and makes the suffix as small as possible. For example, after
        1342 comes 1423: $i$ points at the 3, $j$ at the 4, the swap
        gives 1432, and reversing the suffix gives 1423.

        *Lexicographically, $k$-subsets.* Represent the subset as
        $c_1 < dots.c < c_k$. Increment the rightmost $c_i$ that is below
        its maximum possible value $n - k + i$, and reset the ones after it
        to consecutive values $c_i + 1, c_i + 2, dots$.],
    ),
    (
      q: [Read a formula in reverse Polish notation over $p, dots, t$,
        print its truth table, and decide whether it is a tautology.],
      a: [A truth table lists every assignment of truth values to the
        variables. With 5 variables there are $2^5 = 32$ assignments, and
        the bits of a counter $m = 0, dots, 31$ enumerate them all:
        ```c
        for (unsigned m = 0; m < 32; m++) {
            int v[5];
            for (int i = 0; i < 5; i++)
                v[i] = m >> i & 1;
            /* print v and eval_rpn(f, v) */
        }
        ```
        To keep the output readable, print only the variables that occur
        in the formula, so that a formula with $k$ variables has $2^k$
        rows.

        The formula is a tautology iff every row gives 1. If any row
        gives $-1$, the formula is malformed, and the program should
        report that instead. For example `pp-+`, which is $p or not p$,
        is a tautology.],
    ),
  ),
  pr: (
    (
      q: [How many permutations does ${1, dots, n}$ have? How many
        $k$-element subsets?],
      a: [*Permutations.* There are $n$ choices for the first position,
        then $n - 1$ for the second (any value except the first), and so
        on, down to 1 choice for the last. By the multiplication rule
        there are $n (n - 1) dots.c 1 = n!$ permutations.

        *Subsets.* Write down all $n!$ permutations and take the first
        $k$ entries of each as a subset. Every $k$-subset arises in this
        way, and arises exactly $k! (n - k)!$ times: the first $k$ entries
        can be in any of $k!$ orders, and the remaining $n - k$ in any of
        $(n - k)!$ orders. Hence the number of $k$-subsets is
        $ binom(n, k) = n! / (k! (n - k)!). $],
    ),
    (
      q: [Prove that the number of calls made by `binom_slow(n, k)` is
        $2 binom(n, k) - 1$.],
      a: [Let $c(n, k)$ be the number of calls, including the first one.
        Use induction on $n$.

        In a base case ($k = 0$ or $k = n$) there is a single call and
        $binom(n, k) = 1$, so $c = 1 = 2 dot 1 - 1$.

        Otherwise the call makes two recursive calls, so
        $ c(n, k) & = 1 + c(n-1, k-1) + c(n-1, k) \
          & = 1 + (2 binom(n-1, k-1) - 1) + (2 binom(n-1, k) - 1) \
          & = 2 (binom(n-1, k-1) + binom(n-1, k)) - 1 = 2 binom(n, k) - 1, $
        using the induction hypothesis and then Pascal's rule.

        The result has a simple interpretation: the call tree is a binary
        tree whose leaves each return 1, so it has $binom(n, k)$ leaves;
        a binary tree in which every inner node has two children has one
        fewer inner node than leaves.],
    ),
    (
      q: [Prove that $2^n - 1$ moves are *necessary* for the Towers of
        Hanoi.],
      a: [Let $M(n)$ be the minimum number of moves needed for $n$ discs.
        We show $M(n) >= 2 M(n - 1) + 1$.

        Consider the largest disc. It must move at least once. When it
        first moves, from peg 1 to some peg $Q$, all the other $n - 1$
        discs must be off peg 1 (it must be at the top) and off peg $Q$
        (it may not land on a smaller disc). So they are all stacked on
        the third peg, and getting them there took at least $M(n - 1)$
        moves.

        Similarly, after the largest disc's *last* move, onto peg 3, the
        other discs must all be moved on top of it, which takes at least
        $M(n - 1)$ more moves. These two phases do not overlap, and the
        largest disc moves at least once between them. Hence
        $M(n) >= 2 M(n - 1) + 1$, with $M(0) = 0$.

        By induction, $M(n) >= 2^n - 1$: if $M(n - 1) >= 2^(n-1) - 1$, then
        $M(n) >= 2 (2^(n-1) - 1) + 1 = 2^n - 1$. Since `hanoi` achieves
        $2^n - 1$, it is optimal.],
    ),
    (
      q: [Prove that the Ackermann function is well defined, that is, that
        the recursion terminates. Compute $A(n, m)$ for $n <= 3$.],
      a: [*Termination.* Order pairs lexicographically: $(n', m') <
        (n, m)$ if $n' < n$, or $n' = n$ and $m' < m$. Every recursive
        call has a smaller argument pair. The calls $A(n - 1, 1)$ and the
        outer call $A(n - 1, dots)$ decrease the first component, whatever
        the second component is, even if it is huge. The inner call
        $A(n, m - 1)$ keeps the first component and decreases the second.
        The lexicographic order on $NN^2$ is a well-order: there is no
        infinite descending chain. So no infinite chain of nested calls
        exists, and the recursion terminates.

        *Values.* $A(0, m) = m + 1$ by definition. For the rest, use
        induction on $m$ and the formula for the previous row:
        - $A(1, m) = A(0, A(1, m - 1)) = A(1, m - 1) + 1$ with
          $A(1, 0) = A(0, 1) = 2$, so $A(1, m) = m + 2$.
        - $A(2, m) = A(2, m - 1) + 2$ with $A(2, 0) = A(1, 1) = 3$, so
          $A(2, m) = 2m + 3$.
        - $A(3, m) = 2 A(3, m - 1) + 3$ with $A(3, 0) = A(2, 1) = 5$.
          Then $A(3, m) + 3$ doubles at each step, starting from 8, so
          $A(3, m) = 2^(m+3) - 3$.
        Each row iterates the one before: adding, then multiplying, then
        exponentiating.],
    ),
    (
      q: [Solve $T(n) = 2T(n\/2) + n log n$ and $T(n) = T(n\/2) + 1$.],
      a: [Neither recurrence fits the simple master theorem directly, so
        unroll them.

        *First.* Level $i$ of the recursion tree has $2^i$ subproblems of
        size $n\/2^i$, each costing $(n\/2^i) log(n\/2^i)$. The total for
        the level is $n log(n\/2^i) = n (log n - i)$. Summing over the
        $log n + 1$ levels,
        $ T(n) = n sum_(i=0)^(log n) (log n - i) = n dot (log n (log n + 1)) / 2
          = Theta(n log^2 n). $
        The extra logarithmic factor in the combine step costs one more
        logarithm overall.

        *Second.* Each level does constant work and halves $n$, so there
        are $log_2 n$ levels of cost 1, and $T(n) = Theta(log n)$. This is
        the recurrence of binary search.],
    ),
    (
      q: [Show that the sorting rewriting system is locally confluent.],
      a: [We must show that whenever a sequence can be rewritten in one
        step in two different ways, the two results can be rewritten to a
        common sequence. There are two cases.

        *Disjoint swaps.* The two rules swap pairs that do not share a
        position. Then they do not interfere: apply the other swap to
        each result, and both reach the same sequence.

        *Overlapping swaps.* The two pairs share a position. Then the
        pattern is three adjacent elements $x y z$ with $x > y$ and
        $y > z$. One rewrite gives $y x z$, the other $x z y$. Both can
        continue to the sorted triple:
        $y x z -> y z x -> z y x$ and $x z y -> z x y -> z y x$, using
        $x > z$, which follows from transitivity.

        So the system is locally confluent. It also terminates, since
        each step removes one inversion. By Newman's lemma it is
        confluent, and every sequence has a unique normal form, the
        sorted one.],
    ),
    (
      q: [Extend `edit_distance` to print an optimal sequence of edits.
        Why does that need the whole table, not one row? Hirschberg's trick
        recovers it in linear space.],
      a: [The distance alone says how many edits are needed, not which
        ones. To recover the edits, keep the full $(n + 1) times (m + 1)$
        table. Then walk back from $D_(n,m)$ to $D_(0,0)$. At each cell,
        choose a neighbour from which the minimum was attained:
        - diagonal: a match (no edit) or a substitution;
        - up: a deletion from $s$;
        - left: an insertion into $s$.
        The walk produces the edits from last to first, so print them in
        reverse.

        One row is not enough because the walk needs to know, for every
        cell on the path, which predecessor won, and a single row has
        long since overwritten that information.

        Hirschberg's trick avoids storing the table. Compute the middle
        row of $D$ forwards, with one row of memory, and the
        corresponding row of the problem for the reversed strings
        backwards. Where the sum of the two is minimal, the optimal path
        crosses the middle row, which splits $t$ into two parts. Recurse
        on both halves. The total time is still $O(n m)$, because the
        subproblems shrink geometrically, while the space is
        $O(n + m)$.],
    ),
  ),
)

// ===================================================================== ch5
#let ex5 = (
  ex: (),
  pr: (
    (
      q: [Show that $"dom"(phi_e)$ is semi-decidable for every $e$, and
        that a set is decidable iff both it and its complement are
        semi-decidable.],
      a: [*First part.* A set is semi-decidable if some program halts
        exactly on its elements. The program "on input $x$, compute
        $U(e, x)$" does this for $"dom"(phi_e)$: by the definition of the
        universal function, it halts exactly when $phi_e (x)$ is defined.

        *Decidable implies both semi-decidable.* If $A$ is decidable, so
        is its complement, by the closure theorem. A decidable set is
        semi-decidable: run the decider, and if the answer is 0, enter an
        infinite loop instead of returning.

        *Both semi-decidable implies decidable.* Run the semi-decider for
        $A$ and the one for its complement *alternately*, one step of each
        in turn. Every $x$ lies in exactly one of the two sets, so exactly
        one of the programs halts, after finitely many steps. If it is the
        one for $A$, answer 1; otherwise answer 0.

        The interleaving is essential. Running the two programs one after
        the other fails, because the first may never halt, and then the
        second never gets a chance.],
    ),
    (
      q: [Reduce STOP to the totality problem: from $(e, x)$ compute $e'$
        such that $phi_(e')$ is total iff $phi_e (x)$ halts.],
      a: [The idea is to build a program that ignores its own input and
        instead runs $phi_e (x)$. By the s-m-n lemma there is a computable
        way to obtain from $(e, x)$ the code $e'$ of the program
        "on input $y$: run $phi_e (x)$, then return 0".

        Now consider the two cases. If $phi_e (x)$ halts, then
        $phi_(e')$ halts on *every* input and returns 0: it is the
        constant 0, which is total. If $phi_e (x)$ does not halt, then
        $phi_(e')$ halts on *no* input: it is the empty function, which is
        certainly not total.

        So $phi_(e')$ is total iff $(e, x) in "STOP"$. The map
        $(e, x) |-> e'$ is total and computable. If some program decided
        totality, applying it to $e'$ would decide STOP, which is
        impossible. Hence totality is undecidable.],
    ),
    (
      q: [Explain why the Collatz loop of Chapter 1 does not by itself give
        an undecidable problem, although nobody knows whether it always
        halts. (Contrast Conway (1972): for generalised Collatz maps, with a
        different affine rule for each residue modulo $m$, the question
        *is* undecidable.)],
      a: [The key is what "undecidable" means. It is a property of an
        *infinite family* of questions: no single program answers all of
        them correctly.

        "Does the Collatz loop halt on every $n$?" is a *single* yes/no
        question. One of the two constant programs, "print yes" and
        "print no", answers it correctly. We just don't know which. That
        is ignorance, not undecidability.

        The family of questions "does the loop halt on $n$?", one for
        each $n$, is semi-decidable: run the loop. It is not known whether
        it is decidable. If the Collatz conjecture is true, it is, since
        the answer is always yes.

        Conway's generalised Collatz maps are different. They form an
        infinite family indexed by the map itself, and such maps are
        powerful enough to simulate any program. A procedure that decided
        halting for all of them would therefore decide STOP, so no
        algorithm can handle all members of the family.],
    ),
  ),
)
