// Single source for all exercises and problems: q is the statement shown
// in the chapter, a the terse solution shown in the Solutions appendix.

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
      a: [One `puts` per line. Inside a string literal, `\` is written `\\`
        and `"` is written `\"`, so the first line is
        `puts(" /\"\"\"\\    /\"\"\"\\    /\"\"\"\\");`.],
    ),
    (
      q: [Read two reals and print their sum, difference, product and
        quotient. Repeat until you can write it without any help.],
      a: [Loop on `while (scanf("%lf %lf", &x, &y) == 2)`. Print `x / y`
        only if `y != 0.0`; otherwise IEEE arithmetic gives `inf` or
        `nan`.],
    ),
    (
      q: [Convert Celsius to Fahrenheit: $F = 1.8 C + 32$.],
      a: [`double f = 1.8 * c + 32.0;`. The tempting `9 / 5 * c + 32`
        computes `9 / 5 == 1` in integers. Check: $-40 degree "C" = -40 degree "F"$.],
    ),
    (
      q: [Read a year and report whether it is a leap year.],
      a: [`if (scanf("%d", &y) == 1) puts(is_leap(y) ? "leap" : "common");`
        with `is_leap` from `leap.c`. Test 1900 (common), 2000 (leap) and
        2024 (leap).],
    ),
    (
      q: [Assuming the Gregorian calendar since year 1 (it was not),
        compute the number of days between two dates. How many seconds old
        are you?],
      a: [Map each date to a day number,
        $N = 365(y - 1) + floor((y-1)\/4) - floor((y-1)\/100) + floor((y-1)\/400)
          + D_m + d$,
        where $D_m$ is the number of days in the months before $m$, plus 1
        if $m > 2$ in a leap year. Subtract the two numbers. Age in seconds
        is days times 86 400, about $10^9$ at 31 years 8 months. Use
        `long long`.],
    ),
    (
      q: [For which $n$ is $H_n = 1 + 1/2 + dots.c + 1/n > 10$? Use the
        estimate $H_n approx ln n + gamma$, with $gamma approx 0.5772$, to
        check your answer.],
      a: [$n = 12 thin 367$. The estimate gives
        $e^(10 - gamma) approx 12 thin 366.97$. Sum in `double`; the error
        of $H_n - ln n - gamma$ is about $1\/(2n)$.],
    ),
    (
      q: [For $a > 0$ let $u_n = sqrt(n + a sqrt(n + 1)) - sqrt(n)$.
        Approximate $lim u_n$ for $a = 0.5, 1, 2, 4$, conjecture the limit,
        and prove it.],
      a: [Numerically $0.25, 0.5, 1, 2$, so conjecture $a\/2$. Proof:
        multiply by the conjugate,
        $u_n = (a sqrt(n + 1)) / (sqrt(n + a sqrt(n + 1)) + sqrt(n))$, and
        divide numerator and denominator by $sqrt(n)$: the limit is
        $a \/ (1 + 1) = a\/2$. Numerically, write $u_n$ in the conjugate
        form: the difference form cancels for large $n$.],
    ),
    (
      q: [Tabulate the number of Collatz steps for all $n <= 1000$. Which
        $n$ is the slowest?],
      a: [Call `collatz_steps(n)` for $n = 1, dots, 1000$ and track the
        maximum. The slowest is $n = 871$, with 178 steps.],
    ),
    (
      q: [Write functions returning the mean
        $E = 1/n sum_i a_i$ and the standard deviation
        $S = sqrt(1/n sum_i (a_i - E)^2)$ of a `float` array. That takes
        two passes. The one-pass shortcut $S^2 = 1/n sum a_i^2 - E^2$
        suffers cancellation: try it in `double` on
        $10^8 + {4, 7, 13, 16}$, where $S^2 = 22.5$. Then implement
        *Welford's* one-pass recurrence ($M_1 = a_1$, $Q_1 = 0$):
        $ M_k = M_(k-1) + (a_k - M_(k-1)) / k, quad
          Q_k = Q_(k-1) + (a_k - M_(k-1))(a_k - M_k), $
        so that $E = M_n$ and $S^2 = Q_n \/ n$. Why is it stable?],
      a: [Accumulate in `double`. The shortcut returns $22$ instead of
        $22.5$; with $10^9 + {dots}$ it returns $0$, and with $10^10$ it
        returns $16 thin 384$. It subtracts two numbers near $10^16$ whose
        difference is only 22.5. Welford returns 22.5 exactly. It is
        stable because it only ever squares *deviations* $a_k - M$, which
        are small, never the large values themselves.],
    ),
    (
      q: [Approximate $root(1000, 1000!)$. (Hint: sum logarithms.)],
      a: [$exp(1/1000 sum_(k=1)^1000 ln k) approx 369.49$. Compare
        Stirling: $root(n, n!) approx (n\/e) (2 pi n)^(1\/(2n)) approx 369.5$.],
    ),
    (
      q: [Test whether a string is a palindrome ("kayak", "radar").],
      a: [Two indices, `i = 0` and `j = strlen(s) - 1` (guard the empty
        string). Compare `s[i] != s[j]` while `i < j`, moving them toward
        each other.],
    ),
    (
      q: [Convert a string to upper case in place. Use `toupper` and
        explain why `c - 'a' + 'A'` is not portable. Why must the argument
        be cast, `toupper((unsigned char)c)`? (Hint: `char` may be signed,
        and the `<ctype.h>` functions accept only `EOF` and
        `unsigned char` values.)],
      a: [`for (; *s; s++) *s = (char)toupper((unsigned char)*s);`. The
        standard guarantees contiguous codes only for the digits
        `'0'`…`'9'`. In EBCDIC the letters are not contiguous, and
        `toupper` also respects the locale. A byte such as `0xE9` (é in
        Latin-1) is negative in a signed `char`, and passing a negative
        value other than `EOF` to `toupper` is undefined behaviour.],
    ),
    (
      q: [Let $sigma(n)$ be the sum of the proper divisors of $n$. Find all
        perfect numbers ($sigma(n) = n$) and amicable pairs
        ($sigma(n) = m$, $sigma(m) = n$) below 10 000.],
      a: [Compute $sigma$ by trial division up to $sqrt(n)$, adding $d$ and
        $n\/d$, or better with a sieve: add $d$ to every multiple
        $2d, 3d, dots$. Perfect: 6, 28, 496 and 8128. Amicable: (220, 284),
        (1184, 1210), (2620, 2924), (5020, 5564) and (6232, 6368).],
    ),
  ),
  pr: (
    (
      q: [Draw flowcharts of `if (U) if (W) if (V) A else B` and of
        `if (U) if (W) { if (V) A } else B`.],
      a: [In the first, `else` binds to the nearest `if`: B runs when U
        and W hold but V fails, and nothing runs if U or W fails. In the
        second, the braces close `if (V)`, so B runs when U holds and W
        fails.],
    ),
    (
      q: [Prove that every program built from assignments and conditionals
        alone (no loops, no recursion) halts. Bound its number of steps.],
      a: [Induction on the structure of the program: an assignment halts
        in one step. A sequence $P; Q$ and `if (W) P else Q` halt if $P$
        and $Q$ do (evaluating `W` takes one step). The number of executed
        statements is at most the number $s$ of statements in the text,
        because none is executed twice.],
    ),
    (
      q: [Let $a > 0$, $x_0 = a$ and $x_(n+1) = 1/2 (x_n + a/x_n)$. Prove
        that $x_n -> sqrt(a)$. Hint: from $n = 1$ on the sequence is
        monotone and bounded. Show further that the convergence is
        *quadratic*: $x_(n+1) - sqrt(a) = (x_n - sqrt(a))^2 / (2 x_n)$.],
      a: [Expand: $(x_n^2 + a)\/(2x_n) - sqrt(a) = (x_n - sqrt(a))^2\/(2 x_n)$,
        which is the identity. So $x_n >= sqrt(a)$ for $n >= 1$, and
        $x_(n+1) - x_n = (a - x_n^2)\/(2 x_n) <= 0$. Hence the sequence
        is decreasing and bounded below, so it has a limit $L > 0$, and
        $L = (L + a\/L)\/2$ gives $L = sqrt(a)$. The identity gives
        $e_(n+1) <= e_n^2 \/ (2 sqrt(a))$ for the error $e_n$: the
        number of correct digits roughly doubles with each step.],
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
      a: [Keep `f` as a digit array and multiply by $k$ (as a digit array)
        for $k = 2, dots, n$; check the return flag. $100!$ has 158 digits,
        and $1000!$ has 2568 digits and 249 trailing zeros. Multiplying by
        a small `int` directly, without a second array, is simpler and
        $Theta(N)$ per step.],
    ),
    (
      q: [Solve $a x + b = c$, handling the degenerate cases $a = 0$.],
      a: [If $a != 0$: $x = (c - b)\/a$. If $a = 0$: every $x$ is a
        solution when $b = c$, and none when $b != c$. Return 0, 1 or
        "infinitely many" as a tri-state.],
    ),
    (
      q: [Extend `solve2` to report whether a singular system is
        inconsistent or has infinitely many solutions.],
      a: [When $Delta = 0$, the system is consistent iff
        $Delta_x = c e - f b$ and $Delta_y = a f - d c$ both vanish and no
        equation reads $0 = $ nonzero ($a = b = 0 != c$, or $d = e = 0 != f$).
        Then there are infinitely many solutions; otherwise none. In
        floating point compare with a scale-aware tolerance (@sec:float).],
    ),
    (
      q: [Write a complete quadratic-equation program. Compare the naive
        and the stable formulas for $b = 10^k$, $k = 1, dots, 10$.],
      a: [Use `solve_quadratic` and print both small roots with `%.17g`.
        The naive relative error is about $10^(2k - 16)$: negligible for
        small $k$, 25 % at $k = 8$, and for $k >= 9$ the naive small root
        is exactly 0, because $b^2 - 4$ rounds to $b^2$. The stable root
        stays $approx -10^(-k)$ to full precision.],
    ),
    (
      q: [Let $pi(n)$ be the number of primes $<= n$. Tabulate $pi(n)$ and
        $n \/ ln n$ for $n = 10^4, 2 dot 10^4, dots, 10^6$.],
      a: [Sieve once up to $10^6$ and count prefix sums. For example
        $pi(10^4) = 1229$ vs. 1086, $pi(10^5) = 9592$ vs. 8686 and
        $pi(10^6) = 78 thin 498$ vs. 72 382. The ratio tends to 1 slowly
        (prime number theorem); $"li"(n)$ is a much better approximation.],
    ),
    (
      q: [Count the twin primes $(p, p + 2)$ below $10^6$. Find the prime
        quadruplets $(p, p+2, p+6, p+8)$ and the palindromic primes below
        1000.],
      a: [With the sieve: 8169 twin pairs; 166 quadruplets below $10^6$,
        starting at $p = 5, 11, 101, 191, 821, 1481, 1871, 2081, dots$;
        20 palindromic primes: 2, 3, 5, 7, 11, 101, 131, 151, 181, 191,
        313, 353, 373, 383, 727, 757, 787, 797, 919, 929. (Every
        palindrome with an even number of digits is divisible by 11.)],
    ),
    (
      q: [\* Solve $a X + b Y = c$ in integers and describe *all*
        solutions.],
      a: [Let $g = gcd(a, b)$. If $g divides.not c$ there is none.
        Otherwise `ext_gcd` gives $a s + b t = g$, so $X_0 = s c\/g$ and
        $Y_0 = t c\/g$ is a solution. All solutions are
        $X = X_0 + k b\/g$, $Y = Y_0 - k a\/g$ for $k in ZZ$, because
        $a(X - X_0) = -b(Y - Y_0)$ and $a\/g$, $b\/g$ are coprime. Beware
        of overflow in $s c$.],
    ),
    (
      q: [Using $"lcm"(x, y) = x y \/ gcd(x, y)$, write `lcm` so that it
        does not overflow when the result fits. (Divide first.)],
      a: [```c
        uint64_t lcm(uint64_t x, uint64_t y)  /* 0: overflow */
        {
            if (x == 0 || y == 0)
                return 0;
            uint64_t q = x / gcd(x, y);   /* exact */
            return q > UINT64_MAX / y ? 0 : q * y;
        }
        ```
        Here the 0 return is ambiguous with $"lcm"(0, y)$; a real API would
        return a flag.],
    ),
    (
      q: [Time insertion sort on reversed input for
        $n = 10^4, 2 dot 10^4, dots, 10^5$ and fit $c n^2$.],
      a: [Time with `clock_gettime(CLOCK_MONOTONIC, …)` around the call,
        and repeat for stability. Doubling $n$ should quadruple the time. A
        least-squares fit of $t$ against $n^2$ gives $c$, roughly the time
        of one shift: on the order of $10^(-10)$ to $10^(-9)$ s on current
        hardware.],
    ),
    (
      q: [Write a test harness for `binary_search` that compares it with
        `linear_search` on random sorted arrays.],
      a: [For many random lengths $n$, including 0 and 1, fill with
        `rand() % K` (a small `K` forces duplicates), sort with `qsort`, and
        assert that both searches agree for every `m` from `min - 1` to
        `max + 1`. Run under `-fsanitize=address,undefined`.],
    ),
    (
      q: [Change `binary_search` to return the *position* `lo` of the
        first element $>= m$ (C++'s `lower_bound`). Why is this more useful
        than a `bool`, and what does it return when every element is
        $< m$?],
      a: [Drop the equality test: `if (x[mid] < m) lo = mid + 1; else hi =
        mid;` and return `lo`. It tells you *where* $m$ is, or where to
        insert it to keep the array sorted. With `upper_bound` it counts
        occurrences and answers range queries. If every element is $< m$
        it returns $n$, one past the end; $m$ is present iff `lo < n &&
        x[lo] == m`.],
    ),
    (
      q: [Two words are *anagrams* ("listen", "silent") if one is a
        permutation of the other. Test this in $Theta(n)$ time.],
      a: [Use `int count[UCHAR_MAX + 1] = {0}`. Increment for each byte
        of the first word and decrement for the second, both through
        `(unsigned char)`. They are anagrams iff all counts end at 0 (which
        also covers different lengths). Sorting both words would cost
        $Theta(n log n)$.],
    ),
  ),
  pr: (
    (
      q: [Using Stirling's formula $n! approx sqrt(2 pi n) (n\/e)^n$,
        estimate the number of decimal digits of $1000!$.],
      a: [$log_10 1000! approx 1/2 log_10 (2000 pi) + 1000 log_10 (1000\/e)
        approx 2.15 + 2565.4 = 2567.6$, so 2568 digits.],
    ),
    (
      q: [How many trailing zeros does $(10^6)!$ have?],
      a: [Count the factors 5 (there are more 2s):
        $sum_(k>=1) floor(10^6 \/ 5^k) = 200 thin 000 + 40 thin 000 + 8000
        + 1600 + 320 + 64 + 12 + 2 = 249 thin 998$.],
    ),
    (
      q: [Prove that $f = O(g)$ and $g = O(h)$ imply $f = O(h)$.],
      a: [If $f(n) <= C_1 g(n)$ for $n > k_1$ and $g(n) <= C_2 h(n)$ for
        $n > k_2$, then $f(n) <= C_1 C_2 h(n)$ for
        $n > max(k_1, k_2)$.],
    ),
    (
      q: [Show that $a x^2 + b x + c = Theta(x^2)$ for $a > 0$.],
      a: [$(a x^2 + b x + c)\/x^2 -> a in (0, oo)$; apply the limit
        theorem. (The function is positive for large $x$.)],
    ),
    (
      q: [Is $2^(n+1) = O(2^n)$? Is $2^(2n) = O(2^n)$?],
      a: [Yes: $2^(n+1) = 2 dot 2^n$. No: $2^(2n)\/2^n = 2^n -> oo$.],
    ),
    (
      q: [Show that $max(f, g) = Theta(f + g)$ for positive $f$ and $g$.],
      a: [$1/2 (f + g) <= max(f, g) <= f + g$.],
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
        Key identities: $n^(1\/log n) = 2$; $log n! = Theta(n log n)$ by
        Stirling; $(log n)^(log n) = 2^(log n log log n) = n^(log log n)$.],
    ),
    (
      q: [Run Euclid by hand on $gcd(24, 140)$ and $gcd(1234, 4321)$.
        Without running it, how many steps does $gcd(2^60, 2^60 + 2)$
        take?],
      a: [$140 = 5 dot 24 + 20$, $24 = 20 + 4$, $20 = 5 dot 4$, so the
        gcd is 4 after 3 divisions. $4321 = 3 dot 1234 + 619$,
        $1234 = 619 + 615$, $619 = 615 + 4$, $615 = 153 dot 4 + 3$,
        $4 = 3 + 1$, $3 = 3 dot 1$, so the gcd is 1 after 6 divisions.
        $2^60 + 2 = 2^60 + 2$, then $2^60 = 2^59 dot 2$: the gcd is 2 after
        2 divisions (`gcd.c` adds one iteration that swaps the
        arguments).],
    ),
    (
      q: [At $10^6$ permutations per second, how long does it take to
        enumerate all permutations of ${1, dots, 25}$?],
      a: [$25! approx 1.55 dot 10^25$, so $1.55 dot 10^19$ s, about
        $4.9 dot 10^11$ years: some 36 times the age of the universe.],
    ),
  ),
)

// ===================================================================== ch3
#let ex3 = (
  ex: (
    (
      q: [Print the minimum and maximum of every integer type using
        `<limits.h>` and `<stdint.h>`.],
      a: [For example `printf("%d %d\n", INT_MIN, INT_MAX)`,
        `printf("%llu\n", ULLONG_MAX)`, and for exact-width types
        `printf("%" PRId64 "\n", INT64_MIN)` from `<inttypes.h>`. Note
        `SCHAR_MIN`, `CHAR_MIN` (0 or $-128$, depending on the signedness
        of `char`) and `SIZE_MAX` (printed with `%zu`).],
    ),
    (
      q: [Examine `x + 1` for `x` from `UINT_MAX - 3` to `UINT_MAX`.
        Explain why doing the same experiment with `int` near `INT_MAX` is
        *not* a valid experiment. What does `-fsanitize=undefined`
        report?],
      a: [The unsigned values go up to `UINT_MAX` and `UINT_MAX + 1u == 0`,
        as defined. For `int` the overflow is undefined, so whatever you
        observe describes one compiler at one optimisation level, not C.
        The loop condition `x + 1 > x` may even be folded to true. UBSan
        prints `runtime error: signed integer overflow: 2147483647 + 1
        cannot be represented in type 'int'`.],
    ),
    (
      q: [Convert an `unsigned long` to base $d in {2, dots, 16}$ and
        back. Do not use `strtoul`, then compare your version with it.],
      a: [Forwards: `to_base`. Backwards, use Horner's rule `n = n * d +
        value(c)`, rejecting characters whose digit value is $>= d$ and
        checking `n > (ULONG_MAX - v) / d` before each step. `strtoul`
        additionally skips whitespace, accepts a sign and a `0x` prefix,
        reports the end position, and sets `errno = ERANGE` on overflow.],
    ),
    (
      q: [Print the first 40 base-$r$ digits of $x in [0, 1)$.],
      a: [Generalise `frac_digits.c`: `x *= r; d = (int)x; x -= d;`. For
        $r = 2, 4, 8, 16$ every step is exact. For $r = 10$, `x *= 10`
        rounds, so after about 16 digits the output is noise. The stored
        `0.1` is really
        $0.1000000000000000055511151231257827 dots$; exact arithmetic on
        the binary value would show it.],
    ),
    (
      q: [Rewrite the sieve of Eratosthenes to use one *bit* per number.
        Measure the speedup that comes from better cache use.],
      a: [Store bit $k$ in `w[k / 64] >> (k % 64) & 1` of an
        `uint64_t w[]`, and clear it with `w[k / 64] &= ~(UINT64_C(1) <<
        (k % 64))`. That is 8 times less memory than `bool`, and 16 times
        less when only odd numbers are stored. The gain appears once the
        byte array no longer fits in cache (for $n$ around $10^8$): it is
        typically a few times faster, but machine-dependent, so measure.],
    ),
    (
      q: [Evaluate $x^7 - 7x^6 + 21x^5 - 35x^4 + 35x^3 - 21x^2 + 7x - 1$
        for $x in [0.996, 1.004]$ in steps of $10^(-5)$. Plot it next to
        $(x - 1)^7$ and explain the picture. Try Horner's scheme as well.],
      a: [Here $|(x - 1)^7| <= 0.004^7 approx 1.6 dot 10^(-17)$, but the
        expanded form adds terms of size up to 35 that cancel. Rounding
        errors of order $35 u approx 4 dot 10^(-15)$ swamp the true value,
        so the plot is a noisy band around 0. Horner is no better, because
        the cancellation is in the *coefficients*. Only the factored form
        $(x - 1)^7$ is accurate.],
    ),
    (
      q: [Write a small complex-number library. Use it to solve
        $(1 + i) w + (2 - i) z = 2 - 2i$, $(1 - i) w + (3 - i) z = 3 + 3i$.],
      a: [Add `c_sub` and `c_div`, where
        $(a + b i)\/(c + d i) = ((a c + b d) + (b c - a d) i)\/(c^2 + d^2)$
        (Smith's algorithm avoids overflow). Cramer gives $Delta = 3 + 5i$,
        $w = (-35 - 4i)\/17$ and $z = (25 + 15i)\/17$. Check by
        substitution.],
    ),
    (
      q: [Convert between Roman numerals and `unsigned` (range 1–3999).],
      a: [To Roman: greedy over the table 1000 M, 900 CM, 500 D, 400 CD,
        100 C, 90 XC, 50 L, 40 XL, 10 X, 9 IX, 5 V, 4 IV, 1 I. From Roman:
        add each symbol's value, but subtract it when the next symbol is
        larger. Validate the input by converting back and comparing
        strings (this rejects "IIII" and "IC").],
    ),
    (
      q: [Convert degrees/minutes/seconds to radians and back.],
      a: [$theta = (d + m\/60 + s\/3600) dot pi\/180$. Back: $D = 180 theta\/pi$,
        $d = floor(D)$, $m = floor(60(D - d))$, and $s$ is the rest. Round
        $s$ for output, and carry if it rounds to 60. Handle negative
        angles by converting $|theta|$ and restoring the sign.],
    ),
    (
      q: [Print `dump_double` for $0.1$, $-0.0$, `DBL_MIN`, `DBL_MIN/2`,
        `INFINITY` and `NAN`, and explain each line.],
      a: [- $0.1$: $e = 1019$ (that is $2^(-4)$),
          `m = 0x999999999999A`. The repeating 1001 pattern rounds up in the
          last digit.
        - $-0.0$: $s = 1$ and $e = m = 0$, a signed zero that compares
          equal to $0.0$.
        - `DBL_MIN`: $e = 1$, $m = 0$, so $2^(-1022)$, the smallest normal.
        - `DBL_MIN/2`: $e = 0$, `m = 0x8000000000000`, a subnormal
          $0.1_2 times 2^(-1022)$.
        - `INFINITY`: $e = 2047$, $m = 0$.
        - `NAN`: $e = 2047$, $m != 0$, top fraction bit set (a quiet
          NaN). Its sign is unspecified.],
    ),
    (
      q: [Sum $sum_(k=1)^N 1\/k^2$ for $N = 10^7$ in `float`: forwards,
        backwards, and with Kahan's method in `float`. Compare with
        $pi^2\/6$ and explain why the forward sum stalls.],
      a: [Forwards: 1.6447253. Backwards: 1.6449339. Kahan: 1.6449339.
        `float` of $pi^2\/6 approx 1.6449341$. Forwards the sum reaches
        about 1.64 quickly, and from $k approx 4096$ on each term
        $1\/k^2 < 6 dot 10^(-8)$ is below half an ulp of the sum, so it is
        rounded away. The lost tail is about $sum_(k>4096) 1\/k^2 approx
        1\/4096$. Backwards adds small terms first, as rule 1 says.],
    ),
    (
      q: [Write `uint32_t rotl32(uint32_t x, unsigned r)` (rotate left)
        without undefined behaviour for $r = 0$ and $r >= 32$. GCC and
        Clang compile the usual idiom to a single rotate instruction.],
      a: [```c
        uint32_t rotl32(uint32_t x, unsigned r)
        {
            r &= 31;
            return (x << r) | (x >> (-r & 31));
        }
        ```
        For $r = 0$ both shifts are by 0, whereas the naive `x >> (32 - r)`
        would shift by 32, which is UB. `-r` is computed in `unsigned`, so
        it wraps as defined.],
    ),
  ),
  pr: (
    (
      q: [Prove $1 + p + dots.c + p^(n-1) = (p^n - 1)\/(p - 1)$ for
        $p != 1$.],
      a: [$(p - 1)(1 + p + dots.c + p^(n-1)) = (p + dots.c + p^n) - (1 + dots.c
        + p^(n-1)) = p^n - 1$ (telescoping). Divide by $p - 1 != 0$.],
    ),
    (
      q: [Prove that $xor$ is commutative and associative and that
        $(p xor q) xor q = p$.],
      a: [$p xor q = (p + q) mod 2$, and addition mod 2 is commutative
        and associative. Moreover $q xor q = 0$ and $p xor 0 = p$, so
        $(p xor q) xor q = p xor (q xor q) = p$. (Alternatively, check
        the truth tables, 4 and 8 rows.)],
    ),
    (
      q: [Write your age and the current year in binary and hex. How many
        digits does $n$ need in base $r$?],
      a: [For example $2026 = (11111101010)_2 = (7"EA")_16$ and
        $30 = (11110)_2 = (1"E")_16$. A number $n >= 1$ has
        $floor(log_r n) + 1$ digits, because $r^(k-1) <= n < r^k$ exactly
        when it has $k$ digits.],
    ),
    (
      q: [State divisibility tests for 2, 4, 8 and 3 in binary. (For 3, use
        $2 equiv -1 thin (mod 3)$.)],
      a: [$2^j | n$ iff the last $j$ bits are 0. Since
        $2^i equiv (-1)^i (mod 3)$, $3 | n$ iff (the number of 1-bits in
        even positions) $-$ (the number in odd positions) is divisible by
        3. This is the binary analogue of the rule for 11 in decimal, and
        exactly what the DFA of @sec:fa tracks.],
    ),
    (
      q: [Prove the pigeonhole theorem by induction on $|X|$.],
      a: [For $|X| = 0$ it is trivial. Suppose $f : X -> Y$ is injective
        with $|X| = |Y| = n + 1$. Pick $x in X$; then $f$ restricted to
        $X without {x}$ is an injection into $Y without {f(x)}$, both of
        size $n$, hence onto by induction, so $f$ is onto. Conversely, if
        $f$ is onto, choose one preimage $g(y)$ of each $y$. Then
        $g : Y -> X$ is injective, hence onto by the first part, so every
        $x$ is the chosen preimage of $f(x)$, and $f$ is injective.],
    ),
    (
      q: [Prove $|cal(P)(X)| = 2^(|X|)$.],
      a: [Bit maps: subsets of ${0, dots, k-1}$ correspond bijectively to
        $C_k^2$, which has $2^k$ elements. Or by induction: adding an
        element $x$ doubles the count, as each subset either contains $x$
        or not.],
    ),
    (
      q: [Build the addition and multiplication tables of 3-bit
        two's-complement integers.],
      a: [Compute in $ZZ$, reduce mod 8, and reinterpret with $S_2$ (the
        top bit has weight $-4$). Sample entries: $3 + 1 = -4$,
        $-4 + (-4) = 0$, $-1 + (-1) = -2$, $2 dot 2 = -4$, $3 dot 3 = 1$,
        $(-4)(-1) = -4$. Each row of the addition table is a cyclic shift
        of $-4, dots, 3$.],
    ),
    (
      q: [Derive the binary expansion of $1\/3$ by hand, and the stored
        double value of `1.0/3`.],
      a: [Doubling: $2\/3 -> 0$, $4\/3 -> 1$ with remainder $1\/3$, and so
        on, so $1\/3 = (0.010101 dots)_2 = (1.0101 dots)_2 times 2^(-2)$.
        The 52-bit fraction is $0101 dots 0101$. The cut-off part
        $0.0101 dots$ is less than half an ulp, so it rounds down, to
        `0x3FD5555555555555` $= 6 thin 004 thin 799 thin 503 thin 160 thin
        661 \/ 2^54 approx 0.333 thin 333 thin 333 thin 333 thin 333 thin
        31$. The error is exactly $1\/(3 dot 2^54) approx 1.85 dot 10^(-17)$.],
    ),
  ),
)

// ===================================================================== ch4
#let ex4 = (
  ex: (
    (
      q: [Sum an array recursively, without loops. What is the recursion
        depth?],
      a: [`return n == 0 ? 0 : t[n - 1] + sum(t, n - 1);` has depth
        $n + 1$, so it overflows the stack near a million elements. Summing
        the two halves recursively has depth $ceil(log_2 n) + 1$, and is
        also pairwise summation (@sec:float).],
    ),
    (
      q: [Find the minimum and maximum of $n$ reals with $ceil(3n\/2) - 2$
        comparisons, and test `min_max` exhaustively on small arrays.],
      a: [Adapt `min_max` to `double`. Test every array over ${0, 1, 2}$
        of every length $1 <= n <= 8$ ($3^n$ arrays each, which covers all
        orderings with ties) against a linear scan. Count comparisons
        through a wrapper to check the bound.],
    ),
    (
      q: [Using $x^(2n) = (x^n)^2$ and $x^(2n+1) = (x^n)^2 x$, write a
        recursive `double ipow(double x, unsigned n)`. Show that it
        performs $Theta(log n)$ multiplications.],
      a: [```c
        double ipow(double x, unsigned n)
        {
            if (n == 0)
                return 1.0;
            double h = ipow(x, n / 2);
            return n % 2 ? h * h * x : h * h;
        }
        ```
        Each level halves $n$ and does 1 or 2 multiplications, so there
        are $floor(log_2 n) + 1$ levels and between $log_2 n$ and
        $2 log_2 n + 2$ multiplications.],
    ),
    (
      q: [Compare merge sort, quicksort, insertion sort and `qsort` on
        random, sorted and reversed arrays of size $10^3, dots, 10^7$, and
        on random arrays with only 2 distinct values. Repair `quicksort`
        with three-way partitioning.],
      a: [Expect the following:
        - Insertion sort is quadratic except on sorted input, where it is
          linear.
        - Merge sort and `qsort` stay $n log n$ throughout.
        - The middle-pivot quicksort is fast on random, sorted and
          reversed input, but quadratic on two-valued arrays.
        For the repair, keep `a[l..lt) < p`, `a[lt..i) == p` and
        `a(gt..r) > p`, scan `i` until it meets `gt`, and recurse only on
        the `<` and `>` parts. Equal keys are then finished in one pass.],
    ),
    (
      q: [For which $n$ do all $binom(n, k)$ fit in 64 bits? Plot
        $k |-> binom(30, k)$.],
      a: [For $n <= 67$: $binom(67, 33) approx 1.42 dot 10^19 < 2^64$, but
        $binom(68, 34) approx 2.85 dot 10^19$ does not fit. The plot is a
        bell curve, symmetric about $k = 15$ with peak
        $binom(30, 15) = 155 thin 117 thin 520$; after normalisation it is
        close to a Gaussian with standard deviation $sqrt(30)\/2$.],
    ),
    (
      q: [Write `bool str_match(const char *pattern, const char *s)` where
        `?` matches any one character and `*` any string, including the
        empty one. For example `str_match("*.doc", s)` holds iff `s` ends
        in `.doc`, and `str_match("a???", s)` iff `s` has length 4 and
        starts with `a`. Do it by backtracking, then compare with the table
        of @sec:dp.],
      a: [```c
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
        Patterns like `"*a*a*a*b"` against a long run of `a`s take
        exponential time here, but $Theta(n m)$ with the table.],
    ),
    (
      q: [Find a knight's tour of the $8 times 8$ board: a sequence of
        knight moves visiting every square exactly once.],
      a: [Backtrack over the 8 moves from the current square, marking
        visited squares. Plain backtracking can be very slow. Warnsdorff's
        heuristic (1823) fixes that: always try first the move to the
        square with the *fewest* onward moves. It finds a tour from any
        start almost without backtracking.],
    ),
    (
      q: [Generate all permutations of ${1, dots, n}$ and all $k$-subsets,
        both recursively and in lexicographic order.],
      a: [Recursively, for permutations: for each unused value, place it
        at position $i$ and recurse on $i + 1$. For subsets: either take
        element $j$ or skip it, stopping when $k$ are taken.
        Lexicographically, for the next permutation:
        + Find the largest $i$ with $a_i < a_(i+1)$ (none means done).
        + Find the largest $j$ with $a_j > a_i$.
        + Swap $a_i$ and $a_j$, and reverse $a_(i+1) dots$.
        For the next $k$-subset $c_1 < dots.c < c_k$: increment the
        rightmost $c_i$ that is below $n - k + i$, and reset the ones
        after it to consecutive values.],
    ),
    (
      q: [Read a formula in reverse Polish notation over $p, dots, t$,
        print its truth table, and decide whether it is a tautology.],
      a: [Loop `for (unsigned m = 0; m < 32; m++)`, set `v[i] = m >> i & 1`,
        and call `eval_rpn`. Print only the variables that occur, so
        $2^k$ rows. It is a tautology iff every row gives 1, and malformed
        iff any row gives $-1$. For example `pp-+` ($p or not p$) is a
        tautology.],
    ),
  ),
  pr: (
    (
      q: [How many permutations does ${1, dots, n}$ have? How many
        $k$-element subsets?],
      a: [$n!$: $n$ choices for the first position, $n - 1$ for the next,
        and so on. $binom(n, k) = n! \/ (k! (n-k)!)$: each subset arises
        from $k! (n-k)!$ permutations by taking the first $k$ entries.],
    ),
    (
      q: [Prove that the number of calls made by `binom_slow(n, k)` is
        $2 binom(n, k) - 1$.],
      a: [Induction on $n$. In a base case there is one call and
        $binom(n, k) = 1$. Otherwise
        $c(n, k) = 1 + c(n-1, k-1) + c(n-1, k)
          = 1 + 2 binom(n-1, k-1) - 1 + 2 binom(n-1, k) - 1
          = 2 binom(n, k) - 1$ by Pascal's rule.],
    ),
    (
      q: [Prove that $2^n - 1$ moves are *necessary* for the Towers of
        Hanoi.],
      a: [Let $M(n)$ be the minimum. The largest disc must move at least
        once. Before its first move, the other $n - 1$ discs must all be on
        the spare peg ($>= M(n-1)$ moves). After its last move they must
        all be moved onto it ($>= M(n-1)$ more). So
        $M(n) >= 2 M(n-1) + 1$ with $M(0) = 0$, which gives
        $M(n) >= 2^n - 1$.],
    ),
    (
      q: [Prove that the Ackermann function is well defined, that is, that
        the recursion terminates. Compute $A(n, m)$ for $n <= 3$.],
      a: [Every recursive call has a lexicographically smaller argument
        pair: $(n - 1, dots) < (n, m)$ whatever the second component, and
        $(n, m - 1) < (n, m)$. The lexicographic order on $NN^2$ is a
        well-order, so there is no infinite descending chain of calls.
        Then $A(0, m) = m + 1$, $A(1, m) = m + 2$, $A(2, m) = 2m + 3$ and
        $A(3, m) = 2^(m+3) - 3$; each follows by induction on $m$ from the
        previous one.],
    ),
    (
      q: [Solve $T(n) = 2T(n\/2) + n log n$ and $T(n) = T(n\/2) + 1$.],
      a: [Unroll: level $i$ costs $n log(n\/2^i) = n (log n - i)$, so the
        total is $n sum_(i=0)^(log n) (log n - i) = Theta(n log^2 n)$. The
        second recurrence has $log_2 n$ levels of cost 1, so
        $T(n) = Theta(log n)$, as in binary search.],
    ),
    (
      q: [Show that the sorting rewriting system is locally confluent.],
      a: [Consider two one-step rewrites of the same sequence. If they
        swap disjoint pairs, apply the other one afterwards: the results
        coincide. If they overlap, the pattern is $x y z$ with
        $x > y > z$. Then $y x z -> y z x -> z y x$ and
        $x z y -> z x y -> z y x$ meet. With termination, Newman's lemma
        gives confluence.],
    ),
    (
      q: [Extend `edit_distance` to print an optimal sequence of edits.
        Why does that need the whole table, not one row? Hirschberg's trick
        recovers it in linear space.],
      a: [Keep the full $(n + 1) times (m + 1)$ table. Walk back from
        $D_(n,m)$ to $D_(0,0)$, at each cell choosing a predecessor that
        attains the minimum (diagonal: match or substitute; up: delete;
        left: insert), then print the steps in reverse. One row forgets
        which predecessor won. Hirschberg's trick computes the middle row
        forwards and the same row backwards, splits $t$ where their sum is
        minimal, and recurses on both halves: $O(n m)$ time,
        $O(n + m)$ space.],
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
      a: [Running $U(e, x)$ halts exactly when $x in "dom"(phi_e)$. If $A$
        is decidable, so is its complement, and decidable implies
        semi-decidable. Conversely, run the semi-deciders for $A$ and for
        its complement *alternately*, one step each. Exactly one of them
        halts, which decides membership. (Running them one after the other
        fails, because the first may never halt.)],
    ),
    (
      q: [Reduce STOP to the totality problem: from $(e, x)$ compute $e'$
        such that $phi_(e')$ is total iff $phi_e (x)$ halts.],
      a: [By the s-m-n lemma let $e'$ code "on input $y$: run $phi_e (x)$,
        then return 0". If $phi_e (x)$ halts, $phi_(e')$ is the constant 0,
        which is total; otherwise it is the empty function. The map
        $(e, x) |-> e'$ is total and computable, so a decider for totality
        would decide STOP.],
    ),
    (
      q: [Explain why the Collatz loop of Chapter 1 does not by itself give
        an undecidable problem, although nobody knows whether it always
        halts. (Contrast Conway (1972): for generalised Collatz maps, with a
        different affine rule for each residue modulo $m$, the question
        *is* undecidable.)],
      a: [Undecidability is about infinite families of questions.
        "Does the Collatz loop halt on every $n$?" is a *single* yes/no
        question, and one of the two constant programs answers it. We just
        don't know which. For each fixed $n$ the question is semi-decidable
        (run it). Conway's family, indexed by the map, can encode any
        program, so no algorithm handles all its members.],
    ),
  ),
)
