#import "../template.typ": *
#import "exercises.typ": ex4

= Basic Methods <ch:methods>

This chapter surveys standard tools of algorithm design: recursion,
backtracking, divide and conquer, dynamic programming, stacks, finite
automata and rewriting systems.

== Recursion

*Recursion* specifies a process in terms of itself: complex instances are
reduced to simpler ones. Every recursive definition needs a *base case*
and a reduction that provably reaches it.

#listing("factorial.c")

The simplest recursive definitions are justified by set theory:

#theorem(title: "recursion theorem")[
  For any set $X$, any $a in X$ and any $F : X -> X$ there is exactly one
  $g : NN -> X$ with $g(0) = a$ and $g(n + 1) = F(g(n))$.
]

#example(title: "Towers of Hanoi")[
  There are three pegs and $n$ discs of distinct sizes, all on peg 1 with
  the largest at the bottom. Move them to peg 3, one disc at a time,
  never placing a larger disc on a smaller one. If we can move $n - 1$
  discs, we can move $n$: move $n - 1$ discs to the spare peg, move the
  largest disc, then move the $n - 1$ discs on top of it.
  #listing("hanoi.c")
]

#let call(pos, body, name) = node(pos, text(size: 0.78em, body), name: name, stroke: 0.5pt + c-def, fill: c-def.lighten(93%), corner-radius: 2pt, inset: 3pt)
#fig(
  diagram(
    spacing: (if is-phone { 0.5mm } else { 2mm }, 6mm),
    call((3, 0), [3: 1→3], <r>),
    call((1, 1), [2: 1→2], <a>),
    call((5, 1), [2: 2→3], <b>),
    call((0, 2), [1: 1→3], <a1>),
    call((2, 2), [1: 3→2], <a2>),
    call((4, 2), [1: 2→1], <b1>),
    call((6, 2), [1: 1→3], <b2>),
    edge(<r>, <a>, "-|>"), edge(<r>, <b>, "-|>"),
    edge(<a>, <a1>, "-|>"), edge(<a>, <a2>, "-|>"),
    edge(<b>, <b1>, "-|>"), edge(<b>, <b2>, "-|>"),
  ),
  caption: [Recursion tree of `hanoi(3, 1, 3)` (calls with $n = 0$ omitted).
    Each node performs one move between its two children: $2^3 - 1 = 7$
    moves in total.],
)

Let $H(n)$ be the number of moves made by `hanoi`. Then $H(0) = 0$ and
$H(n) = 2H(n - 1) + 1$. Unrolling gives
$H(n) = 1 + 2 + 4 + dots.c + 2^(n-1) = 2^n - 1$, which induction
confirms. No strategy does better (Problem 3). According to Lucas's 1883
legend, 64 discs are being moved in a temple. At one move per second
that takes $2^64 - 1$ seconds, about $5.8 dot 10^11$ years.

Recursion also defines functions of several variables. The *Ackermann
function* is defined by

$ A(n, m) = cases(
  m + 1 & "if" n = 0,
  A(n - 1, 1) & "if" n > 0 "and" m = 0,
  A(n - 1, A(n, m - 1)) & "otherwise".
) $

#listing("ackermann.c")

It is total and computable: induct on $(n, m)$ in lexicographic order. Yet
it grows faster than any *primitive recursive* function, that is, any
function computable with loops whose bounds are fixed in advance. We have
$A(1, m) = m + 2$, $A(2, m) = 2m + 3$ and $A(3, m) = 2^(m+3) - 3$, while
$A(4, 2) = 2^65536 - 3$ has 19 729 digits.

Recursion is not free. Every pending call occupies a stack frame, and the
stack is small: typically 8 MiB on Linux and 1 MiB on Windows. Already
`ackermann(4, 1)` $= 65 thin 533$ nests about $65 thin 000$ calls deep. Stack
overflow is not reported by C; the program simply crashes. C compilers
*may* turn a call in tail position into a jump (GCC and Clang do at
`-O2`), but the standard does not promise it.

=== Misuse of recursion

`int R(int n) { return R(n - 1); }` is well-formed C, but it diverges on
every input because it has no base case. A subtler failure is
*recomputation*. Pascal's rule
$binom(n, k) = binom(n-1, k-1) + binom(n-1, k)$ with
$binom(n, 0) = binom(n, n) = 1$ translates directly:

#listing("binomial.c")

#let bn(pos, n, k, name, hot: false) = node(pos, text(size: 0.75em, $binom(#str(n), #str(k))$), name: name, stroke: 0.5pt + if hot { c-warn } else { c-def }, fill: if hot { c-warn.lighten(88%) } else { c-def.lighten(93%) }, inset: 2pt, corner-radius: 2pt)
#fig(
  diagram(
    spacing: (if is-phone { 0.6mm } else { 2.5mm }, 5mm),
    bn((8, 0), 4, 2, <r>),
    bn((4, 1), 3, 1, <a>),
    bn((12, 1), 3, 2, <b>),
    bn((2, 2), 2, 0, <a1>),
    bn((6, 2), 2, 1, <a2>, hot: true),
    bn((10, 2), 2, 1, <b1>, hot: true),
    bn((14, 2), 2, 2, <b2>),
    bn((5, 3), 1, 0, <c1>), bn((7, 3), 1, 1, <c2>),
    bn((9, 3), 1, 0, <d1>), bn((11, 3), 1, 1, <d2>),
    edge(<r>, <a>), edge(<r>, <b>),
    edge(<a>, <a1>), edge(<a>, <a2>),
    edge(<b>, <b1>), edge(<b>, <b2>),
    edge(<a2>, <c1>), edge(<a2>, <c2>),
    edge(<b1>, <d1>), edge(<b1>, <d2>),
  ),
  caption: [Call tree of `binom_slow(4, 2)`: $binom(2, 1)$ is computed twice.],
)

The call tree has $2 binom(n, k) - 1$ nodes. For $binom(30, 15)$ that is
310 million calls to produce a number that `binom` obtains in 16 calls.
`binom` uses $binom(n, k) = n/k binom(n-1, k-1)$. Note its weakness: it
multiplies before dividing, so an intermediate product overflows
`uint64_t` already for $binom(63, 29)$, although the result itself fits
(`binom_dp` below avoids this). Recursion pays off when
the subproblems are *independent*. Overlapping subproblems call for
dynamic programming (@sec:dp).

== Backtracking

Some problems, such as finding a path through a maze, have no direct
construction. We must *search*: extend a partial solution step by step,
and *backtrack* as soon as it cannot be completed.

#example(title: "eight queens")[
  Place 8 queens on a chessboard so that no two attack each other (Gauss
  worked on this problem). Queens must occupy distinct columns, so a
  solution is a vector `q[0..7]` of rows. Column by column we try each row
  that is consistent with the queens already placed:
  #listing("queens.c")
  Brute force would examine $8^8 approx 1.7 dot 10^7$ vectors. Backtracking
  visits only 2057 partial placements and finds all 92 solutions.
]

== Divide and conquer <sec:dac>

_Divide et impera_ has three steps. *Divide* the problem into smaller
subproblems, *conquer* them (usually recursively), and *combine* their
solutions.

#example(title: "minimum and maximum")[
  Finding the minimum takes $n - 1$ comparisons, and finding both minimum
  and maximum naively takes $2n - 2$. Split the array into halves and
  combine the two answers with 2 comparisons: $T(2) = 1$ and
  $T(2n) = 2T(n) + 2$, so $T(n) = 3/2 n - 2$ for $n$ a power of 2. The
  iterative form processes elements in pairs, comparing each pair first:
  #listing("minmax.c")
]

#theorem(title: "master theorem, simple form")[
  Let $a, b > 0$ and let $c >= 2$ be an integer. Suppose that for powers of
  $c$, $T(1) = b$ and $T(n) = a T(n\/c) + b n$. Then
  $ T(n) = cases(
    Theta(n) & "if" a < c,
    Theta(n log n) & "if" a = c,
    Theta(n^(log_c a)) & "if" a > c.
  ) $
]
#proof[
  By induction, $T(c^k) = b c^k sum_(i=0)^k (a\/c)^i$. For $n = c^k$ the
  geometric sum is bounded by a constant when $a < c$, equals
  $log_c n + 1$ when $a = c$, and is $Theta((a\/c)^(log_c n))$ when $a > c$.
  In the last case $n (a\/c)^(log_c n) = n dot n^(log_c a - 1) = n^(log_c a)$.
]

=== Merge sort

Sort each half recursively, then *merge* the two sorted halves in linear
time:

#listing("merge_sort.c")

#let ms-row(k, n) = grid(
  columns: (1fr,) * k,
  column-gutter: 2pt,
  ..range(k).map(_ => box(
    width: 100%,
    inset: 3pt,
    radius: 2pt,
    stroke: 0.5pt + c-def,
    fill: c-def.lighten(93%),
    align(center, text(size: 0.75em, str(n))),
  )),
)
#fig(
  box(width: if is-phone { 80mm } else { 110mm }, grid(
    columns: (1fr, auto),
    column-gutter: 8pt,
    row-gutter: 5pt,
    align: horizon,
    ms-row(1, 8), text(size: 0.75em)[$n$],
    ms-row(2, 4), text(size: 0.75em)[$n$],
    ms-row(4, 2), text(size: 0.75em)[$n$],
    ms-row(8, 1), text(size: 0.75em)[$n$],
  )),
  caption: [Merge sort on $n = 8$: $log_2 n$ levels of subarray sizes; the
    merges on each level touch $n$ elements in total.],
)

The merge cost satisfies $C(n) = 2C(n\/2) + Theta(n)$, which is the case
$a = c = 2$ of the master theorem. For other $n$, pad the array up to the
next power of two (less than $2n$).

#theorem[Merge sort sorts $n$ elements in $Theta(n log n)$ time.]

#theorem(title: "comparison lower bound")[
  Every comparison-based sorting algorithm performs $Omega(n log n)$
  comparisons in the worst case.
]
#proof[
  Model the algorithm as a binary *decision tree* whose inner nodes are
  comparisons. Each of the $n!$ input orders needs its own leaf, so the
  height $h$ satisfies $2^h >= n!$. Hence
  $h >= log_2 n! >= log_2 (n\/2)^(n\/2) = n/2 log_2 (n/2) = Omega(n log n)$.
]

So merge sort is asymptotically optimal. It is also *stable*: equal keys
keep their relative order (hence `<=` in the merge), which matters when
records are sorted by one field after another. Its drawback is the
$Theta(n)$ scratch buffer. Production merge sorts are *adaptive*:
Timsort (Python, Java's object sort) and its successor Powersort (Python
since 3.11) detect runs that are already sorted and merge them, so they
run in $O(n)$ on sorted input.

=== Quicksort

*Quicksort* (Hoare, 1961) does the work *before* recursing. It
*partitions* the array around a pivot $p$ into $< p$, $p$ and $>= p$, then
sorts the two parts in place:

#listing("quicksort.c")

Its expected cost on random input is $2n ln n approx 1.39 n log_2 n$
comparisons. The worst case is $Theta(n^2)$, when the pivot is always
extreme. This Lomuto partition has a further trap: if all keys are
*equal*, every element goes to the right part and the cost is again
$Theta(n^2)$. Hoare's original partition, or Dijkstra's *three-way*
partition into $< p$, $= p$ and $> p$, avoids that. Recursing only into
the *smaller* part bounds the stack depth by $log_2 n$. Production
implementations add more safeguards. Introsort (C++ `std::sort`) switches
to heap sort when the recursion gets too deep, which restores the
$O(n log n)$ worst case, and pattern-defeating quicksort (Go, and in
derived form Rust) also detects sorted runs. Use `qsort` from `<stdlib.h>` in practice.

=== Karatsuba multiplication <sec:karatsuba>

Back to long multiplication (@sec:vli). Split two $n$-digit numbers, with
$n = 2m$, as $x = 10^m x_1 + x_2$ and $y = 10^m y_1 + y_2$:

$ x y = 10^(2m) x_1 y_1 + 10^m (x_1 y_2 + x_2 y_1) + x_2 y_2. $

That is four half-size products. Karatsuba (1962) observed that *three*
suffice. With $A = x_1 y_1$, $B = x_2 y_2$ and $C = (x_1 + x_2)(y_1 + y_2)$,

$ x_1 y_2 + x_2 y_1 = C - A - B. $

#theorem[Karatsuba's algorithm runs in $Theta(n^(log_2 3)) = O(n^1.585)$.]
#proof[$T(n) = 3T(n\/2) + b n$: master theorem with $a = 3 > c = 2$.]

Faster methods exist. Toom–Cook splits into more parts, and
Schönhage–Strassen (1971) uses the fast Fourier transform to reach
$O(n log n log log n)$. Harvey and van der Hoeven (2019) proved that
$O(n log n)$ is achievable @harvey. That last algorithm only pays off for
astronomically large inputs. Real libraries such as GMP switch between
schoolbook, Karatsuba, Toom–Cook and FFT multiplication according to
operand size, at thresholds tuned for each processor.

== Dynamic programming <sec:dp>

When subproblems *overlap*, solve each one once and store its answer.
That is *dynamic programming* (Bellman, 1950s). It applies when an optimal
solution is assembled from optimal solutions of subproblems (*optimal
substructure*). There are two styles: *memoisation* (top-down recursion
with a cache) and *tabulation* (bottom-up, in dependency order).

Fibonacci is the smallest example. The naive recursion makes
$Theta(phi^n)$ calls, while a loop that keeps the last two values does
$Theta(n)$ work. Pascal's triangle is the next. Each entry depends on two
entries of the previous row:

#centered(table(
  columns: 7,
  align: center,
  stroke: none,
  [$n = 0$], [1], [], [], [], [], [],
  [$1$], [1], [1], [], [], [], [],
  [$2$], [1], [2], [1], [], [], [],
  [$3$], [1], [3], [3], [1], [], [],
  [$4$], [1], [4], [*6*], [4], [1], [],
  [$5$], [1], [5], [10], [10], [5], [1],
))

Updating a single row from right to left turns this into an $O(k)$-space
algorithm:

#listing("binom_dp.c")

#example(title: "wildcard matching")[
  Exercise 6 asks whether a pattern with `?` (any one character) and `*`
  (any string, possibly empty) matches a string. Backtracking over the
  choices for each `*` can take exponential time. Instead, let $M_(i,j)$
  say whether the first $i$ pattern characters match the first $j$
  characters of the string:
  $ M_(i,j) = cases(
    M_(i-1,j) or M_(i,j-1) & "if" p_(i-1) = "*",
    M_(i-1,j-1) and (p_(i-1) = "?" or p_(i-1) = s_(j-1)) & "otherwise",
  ) $
  with $M_(0,0)$ true and $M_(0,j)$ false for $j > 0$. In column $0$,
  $M_(i,0)$ holds iff $p_0 dots p_(i-1)$ consists of `*`s only. A `*` either
  matches nothing ($M_(i-1,j)$) or swallows one more character
  ($M_(i,j-1)$). Filling the table row by row takes $Theta(n m)$ time.
  Row $i$ needs only row $i - 1$, so one array suffices. It is swept left
  to right for `*`, which needs the *new* $M_(i,j-1)$, and right to left
  otherwise, which needs the *old* $M_(i-1,j-1)$:
  #listing("wildcard.c")
]

#example(title: "edit distance")[
  The *Levenshtein distance* $D(s, t)$ is the least number of single
  character insertions, deletions and substitutions turning $s$ into $t$.
  For example $D("“kitten”", "“sitting”") = 3$. It drives spell checkers,
  `diff`-like tools and DNA alignment. On prefixes,
  $ D_(i,j) = min(D_(i-1,j) + 1, D_(i,j-1) + 1,
      D_(i-1,j-1) + [s_(i-1) != t_(j-1)]), $
  with $D_(i,0) = i$ and $D_(0,j) = j$. The last operation either deletes
  $s_(i-1)$, inserts $t_(j-1)$, or matches or substitutes the two final
  characters. This is the same table pattern as wildcard matching, with
  one row kept (Wagner and Fischer, 1974):
  #listing("edit_distance.c")
  Is quadratic time necessary? Backurs and Indyk (2015) showed that a
  *strongly* subquadratic algorithm, $O(n^(2 - epsilon))$, would refute
  the Strong Exponential Time Hypothesis, a widely believed conjecture
  about satisfiability.
]

== Stacks

Recursion, backtracking and divide and conquer are design methods. A
*stack* is a tool for implementing them. It is a sequence with *LIFO*
access: `push` adds an element on top, `pop` removes the top element, and
we may also ask for the size. Every mainstream C implementation keeps the
activation records of function calls on a stack (the standard does not
require one), which is what makes recursion possible.

#example(title: "a postfix evaluator")[
  In *reverse Polish notation* (after Łukasiewicz's Polish notation),
  operators follow their operands: $p and (q or r)$ is written `pqr+*`.
  No parentheses or precedence rules are needed. Scan left to right: push
  each variable's value, and for each operator pop its operands and push
  the result.
  #listing("rpn_bool.c")
  For `pq-+` with $p = 0$ and $q = 1$ the stack evolves as
  `[0]`, `[0 1]`, `[0 0]` (after `-`) and `[0]` (after `+`), printing
  `0 1 | 0`.
]

The checks for overflow and underflow are part of the abstraction.
Malformed input must not be allowed to corrupt memory.

== Finite automata <sec:fa>

Finite automata are at once the simplest and one of the most widely used
models of computation: they drive lexers, regular-expression engines,
protocol parsers and hardware controllers.

#definition[
  A *deterministic finite automaton* (DFA) is $M = (Q, Sigma, delta, q_0, F)$
  where $Q$ is a finite set of *states*, $Sigma$ a finite *alphabet*,
  $delta : Q times Sigma -> Q$ the *transition function*, $q_0 in Q$ the
  *start state* and $F subset.eq Q$ the *accepting states*. $M$ *accepts* a
  word $w = w_1 dots w_n$ if the run $q_i = delta(q_(i-1), w_i)$ ends with
  $q_n in F$. The set $L(M)$ of accepted words is the *language* of $M$.
]

The 2010 notes used a variant with an output function
$beta : Q times Sigma -> Sigma$, a *Mealy machine*, which translates its
input instead of just accepting or rejecting it.

#example(title: "binary multiples of three")[
  Reading bit $b$ after the prefix with value $v$ gives value $2v + b$.
  So it suffices to remember $v mod 3$: $Q = {0, 1, 2}$,
  $delta(s, b) = (2s + b) mod 3$, $q_0 = 0$ and $F = {0}$.
  #let st(pos, label, name, accept: false) = node(pos, label, name: name, shape: circle, stroke: 0.7pt + c-def, fill: c-def.lighten(92%), extrude: if accept { (-2.5, 0) } else { (0,) }, radius: 4mm)
  #fig(
    diagram(
      spacing: (16mm, 10mm),
      st((0, 0), $0$, <q0>, accept: true),
      st((1, 0), $1$, <q1>),
      st((2, 0), $2$, <q2>),
      edge((-0.7, 0), <q0>, "-|>", [start], label-side: left),
      edge(<q0>, <q0>, "-|>", [0], bend: 130deg, loop-angle: 90deg),
      edge(<q0>, <q1>, "-|>", [1], bend: 25deg),
      edge(<q1>, <q0>, "-|>", [1], bend: 25deg),
      edge(<q1>, <q2>, "-|>", [0], bend: 25deg),
      edge(<q2>, <q1>, "-|>", [0], bend: 25deg),
      edge(<q2>, <q2>, "-|>", [1], bend: 130deg, loop-angle: 90deg),
    ),
    caption: [A DFA accepting binary numerals divisible by 3 (accepting state double-circled).],
  )
  A table-driven implementation is a single array lookup per input symbol:
  #listing("dfa_mod3.c")
]

The languages accepted by DFAs are exactly those described by *regular
expressions* (Kleene's theorem). That is why automaton-based engines
(RE2, Go's `regexp`, Rust's `regex`) match in time linear in the input. Engines
that backtrack, as in Perl, Python and PCRE, support non-regular extras
such as back-references but can take exponential time on patterns like
`(a+)+b`. This is the "ReDoS" denial-of-service bug. Their limits follow from the pigeonhole
principle. For example, ${0^n 1^n : n >= 0}$ is not regular. A DFA with
$k$ states that reads $0^0, 0^1, dots, 0^k$ must repeat a state, say after
$0^i$ and $0^j$ with $i < j$. From then on it cannot tell the two prefixes
apart, so it accepts $0^j 1^i$ together with $0^i 1^i$. Counting without bound needs more than finite memory, as with the
stack of the previous section.

== Rewriting systems <sec:rewrite>

#definition[
  A *rewriting system* is a pair $S = (X, ->)$ of a non-empty set $X$ and
  a binary relation $->$ on $X$, whose elements are the *rules*. An element
  $x$ is *terminal* (a *normal form*) if no $y$ satisfies $x -> y$. $S$ is
  *terminating* if there is no infinite chain $x_0 -> x_1 -> x_2 -> dots.c$.
]

Terminating systems are the ones of practical use. Each one yields an
algorithm that runs until no rule applies:

```c
T normalise(T x)
{
    while (!is_terminal(x))
        x = some y with x -> y;    /* apply any rule */
    return x;
}
```

*Termination* is proved with a *measure* $mu : X -> NN$ that every rule
strictly decreases (@sec:nat: there are no infinite descending chains in
$NN$). *Uniqueness* of the result requires *confluence*: whenever $x$
rewrites to both $y_1$ and $y_2$, these can be rewritten to a common $z$.
*Newman's lemma* says that a terminating system is confluent as soon as
it is *locally* confluent, which only needs to be checked for one-step
divergences. Every element then has exactly one normal form.

#example(title: "Euclid as rewriting")[
  On pairs of positive integers take $(x, y) -> (x - y, y)$ if $x > y$ and
  $(x, y) -> (x, y - x)$ if $y > x$. The measure $x + y$ decreases, the
  rules preserve $gcd$, and the normal forms are the pairs $(g, g)$. This
  is the epigraph of Chapter 2.
]

#example(title: "sorting by rewriting")[
  On integer sequences, rewrite $dots x thin y dots -> dots y thin x dots$
  whenever $x > y$. Each step reduces the number of *inversions* (pairs
  $i < j$ with $a_i > a_j$) by exactly one. So the system terminates after
  at most $n(n-1)\/2$ steps, which reproves the $O(n^2)$ bound. The unique
  normal form is the sorted sequence. Bubble sort is one particular
  strategy for choosing which rule to apply:
  #listing("rewrite_sort.c")
]

Rewriting underlies term simplification in computer algebra, compiler
peephole optimisers and the semantics of functional languages.

== Exercises

#exercise-list(ex4.ex)

*Problems.*
#exercise-list(ex4.pr)
