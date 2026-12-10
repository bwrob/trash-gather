#import "../template.typ": *
#import "exercises.typ": ex2

= Algorithms, Algorithms <ch:alg>

#centered[```c
while (x != y) if (x > y) x -= y; else y -= x;
```]

Long before computers, people followed algorithms. Much of school
mathematics consists of them: adding and multiplying numbers, solving
$a x = b$ and $a x^2 + b x + c = 0$, solving small linear systems. We
learnt them as rules to be applied mechanically, which is precisely what
makes them algorithms. In this chapter we revisit some of these familiar
procedures with new eyes. For each one we ask three questions: how do we
write it in C, why is it correct, and how much does it cost?

The answers will hold some surprises. The formula for a quadratic equation
that everyone learns at school turns out to be dangerous in floating
point. The ancient algorithm of Euclid, shown above in its original
subtractive form, turns out to be fast for a reason first understood in
the nineteenth century. Along the way we develop the language used to talk
about cost, the $O$-notation, and the main tool for proving correctness,
the loop invariant. The chapter ends with two algorithms of fundamental
importance: sorting and binary search.

A practical note before we start. From now on we use `bool`, `true` and
`false` from `<stdbool.h>`. They replace the `BOOLEAN`/`TRUE`/`FALSE`
macros of pre-C99 code. In C23 they are keywords and the header is
unnecessary. Where a result must have 64 bits we write `uint64_t`, not
`unsigned long`: on Windows `long` has 32 bits (@sec:binary).

== Adding and multiplying long numbers <sec:vli>

#summary[
  - Numbers too large for a machine word can be stored digit by digit.
  - $O$, $Omega$ and $Theta$ describe how cost grows with input size.
  - Schoolbook addition is $Theta(N)$; schoolbook multiplication $Theta(N^2)$.
]

How large is $100!$? It has 158 digits, far beyond any machine integer
(@sec:binary). Yet computing it is easy if we do what we did at school:
store the number as a sequence of decimal digits and operate on the
digits one at a time.

We keep the digits in an array. We store them *little-endian*: `a[0]` is
the units digit. With ten digits, the number 1234 is
$(4, 3, 2, 1, 0, 0, 0, 0, 0, 0)$. This order may look backwards, but it
means that position $i$ always has weight $10^i$, and the arrays of two
numbers line up naturally however many digits they have. Schoolbook
addition then works through the positions from the least significant up,
propagating a *carry* (Knuth @knuth treats these algorithms in depth):

#listing("vli.c")

In `vli_add`, each position adds two digits and the incoming carry. The
sum `s` is at most $9 + 9 + 1 = 19$, so `s % 10` is the new digit and
`s / 10` the carry, 0 or 1. Adding 999 and 1, for instance, produces a
carry at every one of the three lowest positions, and the result 1000.

How much work is this? Let us count elementary operations (assignments,
comparisons and arithmetic) in `vli_add`.

#let ops(n) = $2 + 7n$
There are two initialisations, and each of the $n$ iterations performs one
test, four arithmetic operations, two assignments and one increment. So
the cost is $D(n) approx #ops($n$)$. The exact constants, however, depend
on how we count and on the machine, and are not very interesting. What
matters is how the cost *grows* when the input grows. To make "grows like"
precise, we need some notation.

#definition[
  Let $f, g : NN -> RR_(>0)$. Then
  $ f = O(g) & <==> exists C > 0 med exists k med forall n > k : f(n) <= C g(n), \
    f = Omega(g) & <==> g = O(f), \
    f = Theta(g) & <==> f = O(g) and f = Omega(g). $
]

Read $f = O(g)$ as "$f$ grows at most as fast as $g$, up to a constant
factor, for large enough $n$". $Omega$ is the corresponding lower bound,
and $Theta$ says that both hold: $f$ and $g$ grow at the same rate. The
definition is cumbersome to apply directly, so in practice we usually
compute a limit:

#theorem[
  Suppose $c = lim_(n -> oo) f(n) / g(n)$ exists. If $c < oo$ then
  $f = O(g)$. If $0 < c < oo$ then $f = Theta(g)$.
]
#proof[
  For large $n$ we have $f(n)\/g(n) < c + 1$, that is
  $f(n) < (c+1) g(n)$. If $c > 0$ then $g(n)\/f(n) -> 1\/c < oo$ as well.
]

Since $(2 + 7n)\/n -> 7$, addition runs in time $Theta(N)$, where $N$ is
the number of digits. That is as good as it gets: any addition algorithm
must at least look at every digit.

Multiplication is more expensive. Schoolbook *multiplication* adds a
shifted copy of $a$ for every digit of $b$. `vli_mul` reorganises this
slightly: it accumulates all the digit products $a_i b_j$ into position
$i + j$ first, in a wide accumulator, and propagates the carries once at
the end. Either way every digit of $a$ meets every digit of $b$, which
takes $Theta(N^2)$ operations. Is the quadratic cost unavoidable? For
centuries everyone assumed so; @sec:karatsuba shows that it is not.

One more design point. Like `vli_add`, `vli_mul` *reports* overflow
instead of silently returning a truncated product. With `LEN` 64, it
signals overflow as soon as the product needs more than 64 digits. A
function that can fail must say so.

== Systems of linear equations

#summary[
  - Two equations in two unknowns: Cramer's rule via the determinant.
  - Report failure through the return value, results through pointers.
  - Never test floating-point results for exact zero.
]

Our second school algorithm solves two linear equations in two unknowns.
The system $a x + b y = c$, $d x + e y = f$ has a unique solution iff its
determinant $Delta = a e - b d$ is non-zero. Geometrically, the two
equations describe two lines in the plane, and $Delta = 0$ means that the
lines are parallel: they meet nowhere, or they coincide. Otherwise
*Cramer's rule* gives the single intersection point:
$ x = (c e - f b) / Delta, quad y = (a f - d c) / Delta. $

#listing("cramer.c")

The function has two results, $x$ and $y$, plus the possibility of
failure. C functions return a single value, so the listing follows a
common pattern: it returns a flag and writes its results through pointers
(@sec:pointers). This separates the computation from I/O and from error
reporting; the caller decides what to do with a singular system.

There is, however, a flaw in the test for singularity, and it is a flaw
of a kind we will meet repeatedly:

#pitfall[
  `det == 0.0` is the wrong test in floating point. A system that is
  singular in exact arithmetic usually produces a tiny non-zero `det`
  after rounding. @sec:float explains why and how to test
  instead.
]

== Quadratic equations

#summary[
  - The discriminant decides how many real roots there are.
  - The school formula loses accuracy through cancellation.
  - Compute the safe root first, then the other from Vieta's formula.
]

The quadratic formula is perhaps the best-known algorithm in all of school
mathematics. It is also a perfect example of an algorithm that is correct
on paper and unreliable on a computer.

First the mathematics. Completing the square,
$ a x^2 + b x + c = a (x + b/(2a))^2 - (b^2 - 4 a c)/(4a), $
shows that the *discriminant* $Delta = b^2 - 4 a c$ decides everything.
For $Delta < 0$ there are no real roots, for $Delta = 0$ there is one
($-b\/2a$), and for $Delta > 0$ there are two,
$x_(1,2) = (-b plus.minus sqrt(Delta)) \/ 2a$.

Now the trouble. Suppose $b^2$ is much larger than $4 a c$. Then
$sqrt(Delta)$ is very close to $|b|$, and one of the two numerators,
$-b plus.minus sqrt(Delta)$, subtracts two nearly equal numbers. Their
leading digits agree and cancel, leaving only the trailing digits, which
are precisely the ones polluted by rounding. This *cancellation* destroys
most significant digits. The other root, where the two terms have the
same sign and add up, is perfectly accurate.

The remedy is to compute the accurate root first and recover the other
from Vieta's formula $x_1 x_2 = c\/a$, which involves only a division:
$ q = -1/2 (b + "sgn"(b) sqrt(Delta)), quad x_1 = q / a, quad x_2 = c / q. $
Choosing the sign of $sqrt(Delta)$ to match the sign of $b$ guarantees
that the two terms in $q$ are added, never subtracted.

#listing("quadratic.c")

The difference is not academic. For $x^2 + 10^8 x + 1 = 0$ the naive
formula returns $approx -7.45 dot 10^(-9)$ for the small root, which is
25 % off. The stable version returns $-10^(-8)$ correctly to all digits.
Make $b$ a little larger and the naive formula returns exactly zero.

Two weaknesses remain, and robust solvers address both. When
$b^2 approx 4 a c$ (nearly a double root), the discriminant itself is
a cancelling difference; Kahan's remedy computes $b^2 - 4 a c$ with
fused multiply-adds (`fma`, @sec:float). And `b * b` overflows for
$|b| > 10^154$ although the roots may be modest; scaling the
coefficients by a power of 2 first avoids that.

What about higher degrees? Cubic and quartic equations also have
closed-form solutions. For degree $>= 5$ there is, in general, no formula
in radicals (Abel–Ruffini; Galois explained why). Such equations are
solved by iterative numerical methods, in the spirit of Heron's square
root from Chapter 1.

== Natural numbers <sec:nat>

#summary[
  - Well-ordering: every non-empty set of naturals has a least element.
  - Consequence: a loop whose variant decreases in $NN$ terminates.
  - Euclid's algorithm computes gcds in $O(log)$ steps (Lamé).
  - Primes: trial division, the sieve, and why fast tests matter.
]

The algorithms so far computed with numbers. The next ones are *about*
numbers: divisibility, common divisors, primes. They are among the oldest
algorithms we know, and they rest on the simplest of mathematical
structures, the natural numbers.

$NN = {0, 1, 2, dots}$ is the backbone of mathematics. Two properties
characterise its order. The first is the *well-ordering principle*: every
non-empty subset of $NN$ has a least element. The second: every $n != 0$
is $m + 1$ for some $m$. All forms of mathematical induction follow from
these. For us, the most useful consequence is the following.

#theorem[There is no infinite strictly decreasing sequence in $NN$.]
#proof[
  If $a_0 > a_1 > dots.c$, the set ${a_n}$ has a least element $a_k$, but
  $a_(k+1) < a_k$ belongs to it as well.
]

This innocent-looking theorem is the standard way of proving that a loop
*terminates*: find a natural-number quantity (a *variant*) that strictly
decreases on every iteration. Since it cannot decrease forever, the loop
must stop. We will use this argument again and again, starting with
Euclid's algorithm below. (The Collatz loop of Chapter 1 is hard precisely
because nobody has found such a quantity.)

The second basic fact is division with remainder, which we all learnt as
children and which C implements as `/` and `%`.

#theorem(title: "division with remainder")[
  For $a in ZZ$ and $b in NN without {0}$ there are unique $q, r in ZZ$ with
  $a = q b + r$ and $0 <= r < b$.
]

For $a >= 0$ and $b > 0$, C's `a / b` and `a % b` are exactly this $q$ and
$r$. For negative $a$ they differ (see the pitfall in @sec:vars).
Divisibility is $a | b <==> exists x in ZZ : a x = b$; in C,
`b % a == 0`.

=== The greatest common divisor

The greatest common divisor of two numbers is the largest number that
divides both. The obvious algorithm tries every candidate, which is hopeless
for large numbers. Euclid's insight, recorded in his _Elements_ some 2300
years ago, is that the gcd does not change when we replace the larger
number by its remainder modulo the smaller:

#lemma[
  Let $a, b != 0$. If $b | a$ then $gcd(a, b) = |b|$. If $a = q b + r$ with
  $r != 0$ then $gcd(a, b) = gcd(b, r)$.
]
#proof[
  The pairs $(a, b)$ and $(b, r)$ have the same common divisors: $x | a$
  and $x | b$ give $x | a - q b = r$, and $y | b$ and $y | r$ give
  $y | q b + r = a$.
]

The lemma turns into an algorithm at once. *Euclid's algorithm* iterates
$(x, y) <- (y, x mod y)$ until $y$ becomes zero; then $x$ is the answer.
For example, $gcd(140, 24)$: $140 = 5 dot 24 + 20$, $24 = 1 dot 20 + 4$,
$20 = 5 dot 4 + 0$, so the gcd is 4.

The two classic proof obligations are both easy. Termination follows
because $y$ is a strictly decreasing natural number: it is our variant.
Correctness follows because $gcd(x, y)$ is a *loop invariant*: by the
lemma, it is the same before and after every iteration, so at the end it
still equals the gcd of the original inputs. C has no simultaneous
assignment, so we use a temporary:

#listing("gcd.c")

The variant tells us that the loop stops, but not *when*. How fast is
Euclid? A natural guess is to look for the slowest inputs. Run backwards,
they are consecutive Fibonacci numbers: $(F_(k+1), F_k)$ needs $k - 1$
steps, because every quotient is 1 and each step makes the least possible
progress. Since Fibonacci numbers grow exponentially, the number of steps
can only be logarithmic.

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

Euclid's algorithm gives more than the gcd. Tracking the quotients lets
us express the gcd as a combination of the inputs, a fact with many uses
in number theory and cryptography:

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
set $I$, which tells us that $X$ and $Y$ exist without telling us how to
find them. *Extended Euclid* (`ext_gcd` above) computes $X$ and $Y$. The
idea is to write every remainder as a combination of the original inputs:
it maintains the invariants $a_k = s_k a + t_k b$ alongside the
remainders, updating the coefficients with the same quotient as the
remainders themselves. When the last non-zero remainder appears, its
coefficients are the answer.
For negative arguments C's truncating `/` and `%` keep these invariants,
but the last remainder may come out negative, which is why `ext_gcd`
flips all three signs at the end.

Bézout's theorem settles at once which linear equations have integer
solutions:

#corollary[
  $a X + b Y = c$ has an integer solution iff $gcd(a, b) | c$.
]

=== Prime numbers

From common divisors we turn to numbers that have no divisors at all
other than the trivial ones. $n$ is *prime* if $n >= 2$ and its only
divisors are $1$ and $n$. Primes are the building blocks of the integers,
and Euclid's algorithm already tells us something deep about them.
*Euclid's lemma* says that if $p$ is prime and $p | a b$, then $p | a$ or
$p | b$. (If $p divides.not a$ then $gcd(p, a) = 1 = p X + a Y$, so
$b = p b X + a b Y$ is divisible by $p$.) It implies the *Fundamental
Theorem of Arithmetic*: every $m > 1$ factors uniquely as
$p_1^(n_1) dots.c p_k^(n_k)$.

How do we test whether a given $n$ is prime? The direct approach tries
every possible divisor, but we need not try them all. If $n = k l$, then
$min(k, l) <= sqrt(n)$: a composite number always has a divisor no larger
than its square root. So trial division by $2, dots, floor(sqrt(n))$
suffices. Writing the bound as `i <= n / i` avoids both floating point and
overflow:

#listing("prime.c")

Is this efficient? It looks modest: up to $sqrt(n)$ steps. But we must
measure cost against the *size* of the input, and the size of $n$ is its
number of digits, about $log_10 n$. Measured that way, trial division
takes up to $sqrt(n)$ steps, which is exponential in the number of digits
of $n$, the true input size: hopeless for the 600-digit numbers of
cryptography. Agrawal, Kayal and Saxena (2002) proved that primality is
nevertheless decidable in polynomial time (PRIMES $in$ P). In practice the
randomised Miller–Rabin test is used. *Factoring*, by contrast, has no
known polynomial-time algorithm, and RSA depends on that.

When we need not one prime but all primes up to some bound, a different
idea is far more efficient. The *sieve of Eratosthenes* writes down all
the numbers and crosses out the multiples of each prime $i$, starting from
$i^2$, because smaller multiples have a smaller prime factor and are
already gone. Whatever survives is prime. It runs in
$Theta(n log log n)$, barely more than the time needed to write the
numbers down:

#listing("sieve.c")

== Sorting

#summary[
  - Sorting needs a linear (total) order on the elements.
  - Insertion sort is simple and $Theta(n^2)$ in the worst case.
  - For large inputs, the growth rate decides what is feasible.
]

Sorting is the most studied problem in computer science, and for good
reason: sorted data is easier to search, to merge, to deduplicate and to
present. Before we can sort, though, we must say what "in order" means.

#definition[
  A *partial order* on $X$ is a relation $prec.eq$ that is reflexive
  ($a prec.eq a$), transitive ($a prec.eq b and b prec.eq c ==> a prec.eq c$)
  and antisymmetric ($a prec.eq b and b prec.eq a ==> a = b$). It is
  *linear* (total) if moreover $a prec.eq b or b prec.eq a$ for all $a$
  and $b$.
]

The distinction matters because many natural orders are only partial.
Inclusion $subset.eq$ on sets is a partial order; its antisymmetry is the
axiom of extensionality. So is divisibility on $NN without {0}$. Neither
is linear: ${1}$ and ${2}$ are incomparable, and so are 2 and 3. The usual
$<=$ on $RR$ is linear, and only for a linear order does "the sorted
sequence" make sense.

*Sorting* a sequence $a_0, dots, a_(n-1)$ under a linear order means
finding a permutation $pi$ with $a_(pi(0)) prec.eq dots.c prec.eq a_(pi(n-1))$.
For example, $(12, 3, 23, 11, 7)$ is sorted by $pi = (1, 4, 3, 0, 2)$:
the smallest element, 3, sits at index 1, the next, 7, at index 4, and so
on.

The simplest good sorting method is the one card players use. *Insertion
sort* (see CLRS @clrs for this and the sorts of Chapter 4) keeps a sorted
prefix and inserts the next element into it, the way card players sort a
hand: take the next card, slide it left past every larger card, and drop
it into the gap.

#listing("insertion_sort.c")

The comment names the invariant that makes the algorithm correct: before
step $i$, the prefix `x[0..i-1]` is sorted. Inserting `x[i]` in the right
place extends the sorted prefix by one, and when $i$ reaches $n$ the
whole array is sorted.

The cost depends strongly on the input. On sorted input it performs
$n - 1$ comparisons: each new card is already in place. On reversed input
step $i$ shifts all $i$ elements, so the totals are
$C_max = sum_(i=1)^(n-1) i = n(n-1)\/2$ comparisons and as many element
shifts, both $Theta(n^2)$. The average is also $Theta(n^2)$: a random
element travels about half-way through the prefix.

Is a quadratic algorithm good enough? For a hand of cards, certainly. The
aside below shows what happens when $n$ grows:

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

The right-hand column is not hypothetical: Chapter 4 presents sorting
algorithms that achieve it, and proves that no comparison-based method
can do better.

== Binary search

#summary[
  - A sorted array can be searched in $O(log n)$ comparisons.
  - State the loop invariant; it makes the code easy to get right.
  - Compute midpoints without overflow; $o$ means "negligible".
]

Why sort at all? One of the main reasons is that sorted data can be
searched dramatically faster. Searching an unsorted array requires
looking at every element in the worst case, which is $Theta(n)$. If the
array is *sorted*, we can do what everyone does with a dictionary: open
it in the middle, see whether the word we want comes before or after, and
discard the other half. Each comparison with the middle element discards
half of the remaining range:

#listing("search.c")

Binary search is famously easy to get slightly wrong: off-by-one errors in
the bounds, loops that never end when the range has two elements. The
cure is to state precisely what the variables mean. The comment states
the *loop invariant*. If $m$ is present at all, it lies in the half-open
range `x[lo..hi)`. Initially the range is the whole array, so the
invariant holds. Each iteration either finds $m$ or moves one bound past
the middle element, which cannot be $m$, so the invariant is preserved.
When the range becomes empty, $m$ is not present.

The invariant also gives the cost. Each iteration shrinks the range
$D = "hi" - "lo"$ to at most $floor(D\/2)$. After $k$ iterations
$D_k <= n\/2^k$, so the loop runs at most $floor(log_2 n) + 1$ times. For
$n = 10^6$ that is 20 iterations instead of a million.

Even the midpoint computation hides a trap:

#pitfall[
  The "obvious" midpoint `(lo + hi) / 2` overflows when `lo + hi` exceeds
  the integer range. The bug went unnoticed in the Java standard library
  for nine years, until 2006. `lo + (hi - lo) / 2` cannot overflow.
]

The comparison between $n$ and $log n$ steps suggests a sharper notion
than $O$: not merely "grows no faster", but "grows *much* slower".

#definition[
  $f = o(g) <==> lim_(n -> oo) f(n) \/ g(n) = 0$: $f$ is asymptotically
  negligible with respect to $g$.
]

$o(g)$ implies $O(g)$, but not conversely ($f = g$). Writing $f << g$ for
$f = o(g)$, the familiar functions line up in a strict hierarchy:

$ log n << dots.c << root(3, n) << sqrt(n) << n << n log n << n^2 << n^3 << dots.c << 2^n << n!. $

The first step of the hierarchy, that the logarithm loses to every power,
however small, is worth proving, since it is the reason binary search
wins so decisively:

#corollary[$log n = o(n^alpha)$ for every $alpha > 0$.]
#proof[
  By de l'Hospital's rule,
  $ lim_(x -> oo) (ln x) / x^alpha = lim_(x -> oo) (1\/x) / (alpha x^(alpha - 1))
    = lim_(x -> oo) 1 / (alpha x^alpha) = 0. $
]

== Exercises

#summary[
  Exercises practise the material; problems go deeper. Worked
  solutions are in the appendix.
]

#exercise-list(ex2.ex)

*Problems.*
#exercise-list(ex2.pr)
