#import "../template.typ": *
#import "exercises.typ": ex2

= Algorithms, Algorithms <ch:alg>

#centered[```c
while (x != y) if (x > y) x -= y; else y -= x;
```]

Much of school mathematics consists of algorithms: adding and multiplying
numbers, solving $a x = b$ and $a x^2 + b x + c = 0$, solving small linear
systems. We start with a few of these, turn them into C, and analyse their
cost. Then we look at two algorithms of fundamental importance: sorting and
binary search.

From now on we use `bool`, `true` and `false` from `<stdbool.h>`. They
replace the `BOOLEAN`/`TRUE`/`FALSE` macros of pre-C99 code. In C23 they
are keywords and the header is unnecessary. Where a result must have 64
bits we write `uint64_t`, not `unsigned long`: on Windows `long` has 32
bits (@sec:binary).

== Adding and multiplying long numbers <sec:vli>

Machine integers have a fixed width (@sec:binary). For exact arithmetic
on larger numbers we store the decimal digits in an array. We store them
*little-endian*: `a[0]` is the units digit. With ten digits, the number
1234 is $(4, 3, 2, 1, 0, 0, 0, 0, 0, 0)$. Schoolbook addition propagates a
*carry* (Knuth @knuth treats these algorithms in depth):

#listing("vli.c")

#let ops(n) = $2 + 7n$
Count elementary operations (assignments, comparisons and arithmetic) in
`vli_add`. There are two initialisations, and each of the $n$ iterations
performs one test, four arithmetic operations, two assignments and one
increment. So the cost is $D(n) approx #ops($n$)$. Only the growth rate
matters:

#definition[
  Let $f, g : NN -> RR_(>0)$. Then
  $ f = O(g) & <==> exists C > 0 med exists k med forall n > k : f(n) <= C g(n), \
    f = Omega(g) & <==> g = O(f), \
    f = Theta(g) & <==> f = O(g) and f = Omega(g). $
]

#theorem[
  Suppose $c = lim_(n -> oo) f(n) / g(n)$ exists. If $c < oo$ then
  $f = O(g)$. If $0 < c < oo$ then $f = Theta(g)$.
]
#proof[
  For large $n$ we have $f(n)\/g(n) < c + 1$, that is
  $f(n) < (c+1) g(n)$. If $c > 0$ then $g(n)\/f(n) -> 1\/c < oo$ as well.
]

Since $(2 + 7n)\/n -> 7$, addition runs in time $Theta(N)$, where $N$ is
the number of digits. Schoolbook *multiplication* adds a shifted copy of
$a$ for every digit of $b$. `vli_mul` accumulates all the digit products
$a_i b_j$ into position $i + j$ first and propagates the carries once at
the end. That takes $Theta(N^2)$ operations; @sec:karatsuba
shows how to do better. Like `vli_add`, it *reports* overflow instead of
silently returning a truncated product: a function that can fail must
say so.

== Systems of linear equations

The system $a x + b y = c$, $d x + e y = f$ has a unique solution iff its
determinant $Delta = a e - b d$ is non-zero. In that case *Cramer's rule*
gives
$ x = (c e - f b) / Delta, quad y = (a f - d c) / Delta. $

#listing("cramer.c")

The function returns a flag and writes its results through pointers. This
separates the computation from I/O and from error reporting.

#pitfall[
  `det == 0.0` is the wrong test in floating point. A system that is
  singular in exact arithmetic usually produces a tiny non-zero `det`
  after rounding. @sec:float explains why and how to test
  instead.
]

== Quadratic equations

Completing the square,
$ a x^2 + b x + c = a (x + b/(2a))^2 - (b^2 - 4 a c)/(4a), $
shows that the *discriminant* $Delta = b^2 - 4 a c$ decides everything.
For $Delta < 0$ there are no real roots, for $Delta = 0$ there is one
($-b\/2a$), and for $Delta > 0$ there are two,
$x_(1,2) = (-b plus.minus sqrt(Delta)) \/ 2a$.

The textbook formula is numerically poor. When $b^2 >> 4 a c$, one of
$-b plus.minus sqrt(Delta)$ subtracts two nearly equal numbers, and that
*cancellation* destroys most significant digits. The remedy is to compute
the root without cancellation first and recover the other from Vieta's
formula $x_1 x_2 = c\/a$:
$ q = -1/2 (b + "sgn"(b) sqrt(Delta)), quad x_1 = q / a, quad x_2 = c / q. $

#listing("quadratic.c")

For $x^2 + 10^8 x + 1 = 0$ the naive formula returns $approx -7.45 dot 10^(-9)$
for the small root, which is 25 % off. The stable version returns
$-10^(-8)$ correctly to all digits.

Two weaknesses remain, and robust solvers address both. When
$b^2 approx 4 a c$ (nearly a double root), the discriminant itself is
a cancelling difference; Kahan's remedy computes $b^2 - 4 a c$ with
fused multiply-adds (`fma`, @sec:float). And `b * b` overflows for
$|b| > 10^154$ although the roots may be modest; scaling the
coefficients by a power of 2 first avoids that.

Cubic and quartic equations also have closed-form solutions. For degree
$>= 5$ there is, in general, no formula in radicals (Abel–Ruffini; Galois
explained why).

== Natural numbers <sec:nat>

$NN = {0, 1, 2, dots}$ is the backbone of mathematics. Two properties
characterise its order. The first is the *well-ordering principle*: every
non-empty subset of $NN$ has a least element. The second: every $n != 0$
is $m + 1$ for some $m$. All forms of mathematical induction follow from
these.

#theorem[There is no infinite strictly decreasing sequence in $NN$.]
#proof[
  If $a_0 > a_1 > dots.c$, the set ${a_n}$ has a least element $a_k$, but
  $a_(k+1) < a_k$ belongs to it as well.
]

This theorem is the standard way of proving that a loop *terminates*: find
a natural-number quantity (a *variant*) that strictly decreases on every
iteration.

#theorem(title: "division with remainder")[
  For $a in ZZ$ and $b in NN without {0}$ there are unique $q, r in ZZ$ with
  $a = q b + r$ and $0 <= r < b$.
]

For $a >= 0$ and $b > 0$, C's `a / b` and `a % b` are exactly this $q$ and
$r$. For negative $a$ they differ (see the pitfall in @sec:vars).
Divisibility is $a | b <==> exists x in ZZ : a x = b$; in C,
`b % a == 0`.

=== The greatest common divisor

#lemma[
  Let $a, b != 0$. If $b | a$ then $gcd(a, b) = |b|$. If $a = q b + r$ with
  $r != 0$ then $gcd(a, b) = gcd(b, r)$.
]
#proof[
  The pairs $(a, b)$ and $(b, r)$ have the same common divisors: $x | a$
  and $x | b$ give $x | a - q b = r$, and $y | b$ and $y | r$ give
  $y | q b + r = a$.
]

*Euclid's algorithm* iterates $(x, y) <- (y, x mod y)$. Termination
follows because $y$ is a strictly decreasing natural number. Correctness
follows because $gcd(x, y)$ is a *loop invariant*. C has no simultaneous
assignment, so we use a temporary:

#listing("gcd.c")

How fast is Euclid? Run backwards, the slowest inputs are consecutive
Fibonacci numbers: $(F_(k+1), F_k)$ needs $k - 1$ steps, because every
quotient is 1.

#theorem(title: "Lamé, 1844")[
  If Euclid's algorithm on $x > y > 0$ takes $k$ steps, then
  $x >= F_(k+2)$ and $y >= F_(k+1)$ (with $F_1 = F_2 = 1$). Hence the
  number of steps is $O(log y)$: at most $4.8 log_10 y + 1$, and in
  particular at most five times the number of decimal digits of $y$.
]
#proof[
  Induction on $k$. For $k = 1$, $y >= 1 = F_2$ and $x >= 2 = F_3$. For
  $k > 1$ the first step gives $(y, r)$ with $r > 0$, which takes $k - 1$
  steps, so $y >= F_(k+1)$ and $r >= F_k$. As the quotient is at least 1,
  $x >= y + r >= F_(k+2)$. Finally $F_(k+1) >= phi^(k-1)$ with
  $phi = (1 + sqrt(5)) \/ 2$, and $1 \/ log_10 phi approx 4.785$.
]

This is often cited as the first complexity analysis of an algorithm. The
cost is linear in the *length* of the input, which makes `gcd` cheap
even on numbers with thousands of digits.

#theorem(title: "Bézout")[
  For $a, b in ZZ$, not both zero, there are $X, Y in ZZ$ with
  $a X + b Y = gcd(a, b)$.
]
#proof[
  Let $m$ be the least positive element of $I = {a X + b Y : X, Y in ZZ}$.
  Every common divisor of $a$ and $b$ divides $m$, so $gcd(a, b) <= m$.
  Write $a = q m + r$ with $0 <= r < m$. Then $r = a - q m in I$, so
  minimality forces $r = 0$, that is $m | a$. Likewise $m | b$, so
  $m <= gcd(a, b)$.
]

This proof is short but not *constructive*: it minimises over the infinite
set $I$. *Extended Euclid* (`ext_gcd` above) computes $X$ and $Y$. It
maintains the invariants $a_k = s_k a + t_k b$ alongside the remainders.
For negative arguments C's truncating `/` and `%` keep these invariants,
but the last remainder may come out negative, which is why `ext_gcd`
flips all three signs at the end.

#corollary[
  $a X + b Y = c$ has an integer solution iff $gcd(a, b) | c$.
]

=== Prime numbers

$n$ is *prime* if $n >= 2$ and its only divisors are $1$ and $n$.
*Euclid's lemma* says that if $p$ is prime and $p | a b$, then $p | a$ or
$p | b$. (If $p divides.not a$ then $gcd(p, a) = 1 = p X + a Y$, so
$b = p b X + a b Y$ is divisible by $p$.) It implies the *Fundamental
Theorem of Arithmetic*: every $m > 1$ factors uniquely as
$p_1^(n_1) dots.c p_k^(n_k)$.

If $n = k l$, then $min(k, l) <= sqrt(n)$. So trial division by
$2, dots, floor(sqrt(n))$ suffices. Writing the bound as `i <= n / i`
avoids both floating point and overflow:

#listing("prime.c")

Trial division takes up to $sqrt(n)$ steps. That is exponential in the
number of digits of $n$, the true input size: hopeless for the 600-digit
numbers of cryptography. Agrawal, Kayal and Saxena (2002) proved that
primality is nevertheless decidable in polynomial time (PRIMES $in$ P).
In practice the randomised Miller–Rabin test is used. *Factoring*, by
contrast, has no known polynomial-time algorithm, and RSA depends on
that.

The *sieve of Eratosthenes* crosses out the multiples of each prime $i$,
starting from $i^2$, because smaller multiples have a smaller prime factor
and are already gone. It runs in $Theta(n log log n)$:

#listing("sieve.c")

== Sorting

#definition[
  A *partial order* on $X$ is a relation $prec.eq$ that is reflexive
  ($a prec.eq a$), transitive ($a prec.eq b and b prec.eq c ==> a prec.eq c$)
  and antisymmetric ($a prec.eq b and b prec.eq a ==> a = b$). It is
  *linear* (total) if moreover $a prec.eq b or b prec.eq a$ for all $a$
  and $b$.
]

Inclusion $subset.eq$ on sets is a partial order; its antisymmetry is the
axiom of extensionality. So is divisibility on $NN without {0}$. Neither
is linear. The usual $<=$ on $RR$ is linear.

*Sorting* a sequence $a_0, dots, a_(n-1)$ under a linear order means
finding a permutation $pi$ with $a_(pi(0)) prec.eq dots.c prec.eq a_(pi(n-1))$.
For example, $(12, 3, 23, 11, 7)$ is sorted by $pi = (1, 4, 3, 0, 2)$.

*Insertion sort* (see CLRS @clrs for this and the sorts of Chapter 4) keeps a sorted prefix and inserts the next element into
it, the way card players sort a hand:

#listing("insertion_sort.c")

On sorted input it performs $n - 1$ comparisons. On reversed input step
$i$ shifts all $i$ elements, so the totals are
$C_max = sum_(i=1)^(n-1) i = n(n-1)\/2$ comparisons and as many element
shifts, both $Theta(n^2)$. The average is also
$Theta(n^2)$.

#aside[
  *Is $n^2$ really that bad?* Assume $10^9$ simple operations per second.
  A day has $86 thin 400 approx 10^5$ s, and a year has
  $approx pi dot 10^7$ s ("$pi$ seconds is a nanocentury", T. Duff). The
  universe is about $4 dot 10^17$ s old.
  #table(
    columns: (auto, 1fr, 1fr),
    table.header[$n$][$n^2$ steps][$n log_2 n$ steps],
    [$10^6$], [$10^3$ s ≈ 17 min], [$2 dot 10^(-2)$ s],
    [$4 dot 10^7$ (Poland)], [$1.6 dot 10^6$ s ≈ 18 days], [$1$ s],
    [$8 dot 10^9$ (Earth)], [$6.4 dot 10^10$ s ≈ 2000 years], [$4.4$ min],
  )
  The algorithm, not the hardware, decides what is feasible (@sec:dac).
]

== Binary search

Searching an unsorted array requires looking at every element in the worst
case, which is $Theta(n)$. If the array is *sorted*, each comparison with
the middle element discards half of the remaining range:

#listing("search.c")

The comment states the *loop invariant*. If $m$ is present at all, it
lies in the half-open range `x[lo..hi)`. Each iteration preserves the
invariant and shrinks the range $D = "hi" - "lo"$ to at most $floor(D\/2)$.
After $k$ iterations $D_k <= n\/2^k$, so the loop runs at most
$floor(log_2 n) + 1$ times. For $n = 10^6$ that is 20 iterations instead
of a million.

#pitfall[
  The "obvious" midpoint `(lo + hi) / 2` overflows when `lo + hi` exceeds
  the integer range. The bug went unnoticed in the Java standard library
  for nine years, until 2006. `lo + (hi - lo) / 2` cannot overflow.
]

#definition[
  $f = o(g) <==> lim_(n -> oo) f(n) \/ g(n) = 0$: $f$ is asymptotically
  negligible with respect to $g$.
]

$o(g)$ implies $O(g)$, but not conversely ($f = g$). Writing $f << g$ for
$f = o(g)$:

$ log n << dots.c << root(3, n) << sqrt(n) << n << n log n << n^2 << n^3 << dots.c << 2^n << n!. $

#corollary[$log n = o(n^alpha)$ for every $alpha > 0$.]
#proof[
  By de l'Hospital's rule,
  $ lim_(x -> oo) (ln x) / x^alpha = lim_(x -> oo) (1\/x) / (alpha x^(alpha - 1))
    = lim_(x -> oo) 1 / (alpha x^alpha) = 0. $
]

== Exercises

#exercise-list(ex2.ex)

*Problems.*
#exercise-list(ex2.pr)
