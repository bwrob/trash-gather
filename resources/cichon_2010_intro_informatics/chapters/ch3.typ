#import "../template.typ": *
#import "exercises.typ": ex3

= Bits, Bytes, Numbers <ch:bits>

#centered[```c
int i = 0;  while (n) { n &= n - 1; i++; }
```]

In a *positional system* with base (radix) $r >= 2$, a natural number is
written as a finite digit string $(d_k d_(k-1) dots d_1 d_0)_r$ with
$0 <= d_i < r$, denoting

$ N = d_0 + d_1 r + d_2 r^2 + dots.c + d_k r^k. $

The subscript is omitted for $r = 10$. The Babylonians counted in base 60,
which survives in our clocks and angles, and the Maya in base 20. Base 10
is a historical accident of anatomy. Computers use $r = 2$ internally, and
programmers read binary data in base 16 (and occasionally 8). In base $r$,
multiplying by $r$ appends a zero:
$(d_k dots d_1 0)_r = r dot (d_k dots d_1)_r$.

#definition[
  For $r, k >= 1$ let $C_k^r = {0, dots, r-1}^k$ be the digit strings of
  length $k$, $N_k^r = {0, 1, dots, r^k - 1}$, and
  $U_r (d_(k-1), dots, d_0) = sum_(i<k) d_i r^i$.
]

From $1 + r + dots.c + r^(k-1) = (r^k - 1)\/(r - 1)$ we get
$0 <= U_r (d) <= (r - 1) sum_(i<k) r^i = r^k - 1$. So $U_r : C_k^r -> N_k^r$.

#lemma[$U_r : C_k^r -> N_k^r$ is onto.]
#proof[
  Induction on $k$. For $a < r^(k+1)$ write $a = b r + q$ with
  $0 <= q < r$. Then $b < r^k$, so $b = U_r (d)$ for some $d in C_k^r$, and
  $a = U_r (d, q)$.
]

#theorem(title: "pigeonhole")[
  For finite $X$ and $Y$ with $|X| = |Y|$, a map $f : X -> Y$ is injective
  iff it is surjective.
]

#corollary[
  Every $n in N_k^r$ has a *unique* base-$r$ representation of length $k$,
  because $|C_k^r| = |N_k^r| = r^k$.
]

The proof of the lemma is an algorithm: repeatedly take the remainder
modulo $r$ (the next digit, least significant first) and divide by $r$.

#listing("to_base.c")

== Binary <sec:binary>

A *bit* (_binary digit_) has two states, written 0 and 1. Memory is an
array of *bytes*, each with its own *address*. In C a byte is the size of
a `char`: `CHAR_BIT` bits, at least 8 (exactly 8 on every mainstream
platform). The standard fixes `sizeof(char) == 1`, minimum widths, and
the inclusion of ranges: every value of `signed char` is a `short`, every
`short` an `int`, and so on up to `long long`. (It does not strictly
order the `sizeof`s, because types may contain padding bits.) The actual sizes are part of the platform's *data
model*:

#table(
  columns: (1fr,) * 7,
  align: center,
  table.header[Model][`short`][`int`][`long`][`long long`][pointer][Platforms],
  [ILP32], [2], [4], [4], [8], [4], [32-bit],
  [LP64], [2], [4], [*8*], [8], [8], [Linux, macOS],
  [LLP64], [2], [4], [*4*], [8], [8], [Windows],
)

#c17[
  When the width matters, use `<stdint.h>`: `uint8_t`, `int32_t`,
  `uint64_t` (exact width), and `size_t` (from `<stddef.h>`) for sizes and
  indices. `<limits.h>` gives the ranges, for example `INT_MAX` and
  `UINT_MAX`.
]

=== Bit maps and bitwise operators

A $k$-bit word $(b_(k-1) dots b_0)$ is the *bit map* of the set
$"set"(b) = {i < k : b_i = 1}$. This is a bijection between
$C_k^2$ and the power set $cal(P)({0, dots, k-1})$. Bitwise operators act
on all bits in parallel, which makes them set operations:

#table(
  columns: (auto, auto, 1fr),
  table.header[C][bitwise meaning][set meaning],
  [`b & c`], [$min(b_i, c_i)$, AND], [$B inter C$],
  [`b | c`], [$max(b_i, c_i)$, OR], [$B union C$],
  [`b ^ c`], [$b_i xor c_i$, XOR], [$B triangle C$ (symmetric difference)],
  [`~b`], [$1 - b_i$, NOT], [complement],
  [`b << i`], [shift left, zero-fill], [${x + i : x in B}$, cut to $k$ bits],
  [`b >> i`], [shift right], [${x - i : x in B, x >= i}$],
)

XOR satisfies $b xor c = (not b and c) or (b and not c) = (b or c) and not (b and c)$.
It is associative and commutative, and $(p xor q) xor q = p$, which is the
basis of many tricks, from parity checks to RAID-5.

#listing("bits.c")

`n & (n - 1)` clears the lowest set bit, because subtracting 1 flips the
trailing $1 0 dots 0$ into $0 1 dots 1$. For example
$40 - 1 = (101000)_2 - 1 = (100111)_2$. Hence `popcount` loops once per
element of the set, not once per bit. (C23 adds `stdc_count_ones`, and
compilers provide `__builtin_popcount`.)

#pitfall[
  Shifting by a negative amount, or by at least the width of the promoted
  left operand, is undefined. So is shifting a signed value into or past
  the sign bit: `1 << 31` with a 32-bit `int` is UB, while `1u << 31` is
  fine. Right-shifting a negative value is implementation-defined. Do bit
  manipulation on *unsigned* types.
]

== Hexadecimal

Base 16 uses the digits `0-9A-F`. One hex digit is exactly four bits (a
*nibble*), so a byte is two hex digits:
$(F)_16 = 15$, $(F F)_16 = 255$, $(F F F F)_16 = 65 thin 535$ and
$(F F F F thin F F F F)_16 = 2^32 - 1 = 4 thin 294 thin 967 thin 295$.
C literals take the prefix `0x`: `0xFA == 250`. `printf("%X", 250u)`
prints `FA`, and `%#x` prints `0xfa`. C23 adds binary literals and digit
separators, so the same value can be written `0b1111'1010`, and `%b`
prints binary.

== Signed integers <sec:signed>

The dominant representation of negative numbers is *two's complement*:

#definition[
  For $b = (b_(k-1) dots b_0) in C_k^2$ let
  $ S_2 (b) = -b_(k-1) 2^(k-1) + sum_(i=0)^(k-2) b_i 2^i. $
]

The top bit has *negative* weight. If $b_(k-1) = 0$ then $S_2 (b) = U_2 (b)$,
otherwise $S_2 (b) = U_2 (b) - 2^k$. For $k = 3$:

#centered(table(
  columns: 9,
  align: center,
  [$b$], ..("000", "001", "010", "011", "100", "101", "110", "111").map(raw),
  [$U_2$], ..range(8).map(i => str(i)),
  [$S_2$], ..(0, 1, 2, 3, -4, -3, -2, -1).map(i => str(i)),
))

#theorem[
  For $k > 1$, $S_2$ is a bijection from $C_k^2$ onto
  ${-2^(k-1), dots, 2^(k-1) - 1}$.
]
#proof[
  Strings with top bit 0 map onto ${0, dots, 2^(k-1) - 1}$, and those with
  top bit 1 map onto ${-2^(k-1), dots, -1}$. Both sides have $2^k$ elements,
  so apply the pigeonhole theorem.
]

Unlike sign-magnitude, two's complement has a single zero. Its decisive
advantage is that *addition is the same circuit as for unsigned numbers*:
add modulo $2^k$ and reinterpret. With $k = 3$:
$-3 + 2 = S_2 (101 + 010) = S_2 (111) = -1$. The price is *wrap-around*:
$3 + 1 = S_2 (011 + 001) = S_2 (100) = -4$.

#table(
  columns: (auto, 1fr, 1fr),
  table.header[bits][signed range][unsigned range],
  [8], [$-2^7 = $ `-128` … `127`], [`0` … `255` (`0xFF`)],
  [16], [`-32768` … `32767`], [`0` … `65535` (`0xFFFF`)],
  [32], [$-2^31$ … $2^31 - 1 approx 2.1 dot 10^9$], [`0` … `0xFFFFFFFF`],
  [64], [$-2^63$ … $2^63 - 1 approx 9.2 dot 10^18$], [`0` … $2^64 - 1$],
)

#c17[
  The 2010 notes claimed that `INT_MAX + 1` "becomes negative". In ISO C @iso
  that is wrong, and the difference matters:
  - *Unsigned* arithmetic is defined to wrap modulo $2^N$.
  - *Signed* overflow is *undefined behaviour*. The compiler may assume it
    never happens. For example, it may fold `x + 1 > x` to `true` and
    delete your overflow check.
  - C17 still permits ones' complement and sign-magnitude representations.
    C23 finally mandates two's complement, but overflow remains UB.
  - Converting an out-of-range value *to* a signed type is
    implementation-defined.
  Test *before* the operation (or use C23 `ckd_add` from
  `<stdckdint.h>`, or GCC/Clang `__builtin_add_overflow`). During
  development, `-fsanitize=undefined` reports every signed overflow at
  run time:
  #listing("overflow.c")
]

== Real numbers <sec:float>

$RR$ differs from $ZZ$ in an essential way. It is *uncountable*, and its
defining order property is *completeness*: every non-empty set that is
bounded above has a least upper bound $sup A$. Only a countable, indeed
finite, subset of it can be represented.

#theorem[
  For every $x in RR$ and base $r >= 2$ there are $k in ZZ$ and digits
  $b_i in {0, dots, r-1}$ with
  $x = k + sum_(i>=1) b_i r^(-i) = k + (0.b_1 b_2 dots)_r$.
]
#proof[
  Let $k = floor(x)$ and $y_0 = x - k in [0, 1)$. Define
  $b_(n+1) = floor(r y_n)$ and $y_(n+1) = r y_n - b_(n+1)$. By induction
  $y_n in [0, 1)$ and $y_n = r^n (y_0 - sum_(i<=n) b_i r^(-i))$. Hence
  $|y_0 - sum_(i<=n) b_i r^(-i)| = y_n r^(-n) < r^(-n) -> 0$.
]

Again the proof is an algorithm. With $r = 2$, multiplying by 2 is exact
in binary floating point:

#listing("frac_digits.c")

Some examples: $7\/2 = (11.1)_2 = (1.11)_2 times 2^1$, while
$ 1/10 = (0.000110011 thin 0011 dots)_2 = (1.10011001 dots)_2 times 2^(-4), $
with the block $0011$ repeating forever.
A fraction $p\/q$ in lowest terms has a *finite* binary expansion iff $q$
is a power of 2. So neither $0.1$ nor $1\/3$ is representable exactly.

=== IEEE 754 floating point

Almost every machine implements *IEEE 754* (1985; revised 2008 and 2019; see Goldberg @goldberg for a classic tutorial).
Like scientific notation $3.6525 times 10^2$, a non-zero number is stored
as $plus.minus M times 2^E$ with $1 <= M < 2$. Because the leading bit of
$M$ is always 1 it is *not stored* (the "hidden bit"):

#let f32 = fields(
  (("s", 1), ("exp. (8)", 4), ("fraction (23 bits)", 11)),
  unit: if is-phone { 1.15em } else { 1.6em },
  fill-colors: (c-warn.lighten(80%), c-def.lighten(80%), c-ex.lighten(80%)),
)
#let f64 = fields(
  (("s", 1), ("exp. (11)", 5), ("fraction (52 bits)", 13)),
  unit: if is-phone { 1.15em } else { 1.6em },
  fill-colors: (c-warn.lighten(80%), c-def.lighten(80%), c-ex.lighten(80%)),
)
#fig(
  grid(row-gutter: 6pt, f32, f64),
  caption: [`binary32` (`float`) and `binary64` (`double`) layouts.],
)

Let $w$ be the width of the exponent field (8 or 11). For a *normal*
number, $0 < e < 2^w - 1$ and

$ "value" = (-1)^s times (1.f)_2 times 2^(e - "bias"), $
where $"bias" = 127$ for binary32 and $1023$ for binary64.

#table(
  columns: (auto, 1fr, 1fr),
  table.header[][`float` (binary32)][`double` (binary64)],
  [precision $p$], [24 bits ≈ 7 digits], [53 bits ≈ 16 digits],
  [exponent range], [$-126 dots 127$], [$-1022 dots 1023$],
  [largest], [$(2 - 2^(-23)) 2^127 approx 3.4 dot 10^38$], [$approx 1.8 dot 10^308$],
  [smallest normal], [$2^(-126) approx 1.2 dot 10^(-38)$], [$2^(-1022) approx 2.2 dot 10^(-308)$],
  [smallest subnormal], [$2^(-149) approx 1.4 dot 10^(-45)$], [$2^(-1074) approx 4.9 dot 10^(-324)$],
  [$epsilon$ (`FLT_`/`DBL_EPSILON`)], [$2^(-23) approx 1.2 dot 10^(-7)$], [$2^(-52) approx 2.2 dot 10^(-16)$],
)

The two reserved exponent values carry the rest of the system:

- $e = 0$ encodes *zero* ($f = 0$; there are $+0$ and $-0$) and the
  *subnormals* $(0.f)_2 times 2^(1 - "bias")$. Subnormals fill the gap
  around zero evenly ("gradual underflow").
- $e = 2^w - 1$ (all ones) encodes $plus.minus oo$ ($f = 0$), produced for
  example by `1.0/0.0`, and *NaN* ($f != 0$), produced by `0.0/0.0` or
  `sqrt(-1.0)`. NaN is unordered: `x != x` holds iff `x` is NaN.

For example $1.0$ has $s = 0$, $e = 1023 = (01111111111)_2$ and $f = 0$,
that is `0x3FF0000000000000`. Inspect any double portably with `memcpy`
(type-punning through a pointer cast violates the aliasing rules). The
static assertion makes the program refuse to compile where `double` is
not binary64:

#listing("float_bits.c")

The representable numbers are a *discrete, non-uniform* grid. In
$[2^k, 2^(k+1))$ consecutive doubles are $2^(k-52)$ apart (one *ulp*). So
the spacing is $2^(-52)$ in $[1, 2)$, $2^(-51)$ in $[2, 4)$ and exactly 1
in $[2^52, 2^53)$. In $[2^53, 2^54)$ only even integers exist, so in
`double` arithmetic

$ 2^53 + 1 = 2^53. $

*Machine epsilon* $epsilon = 2^(-52)$ is the gap from 1 to the next double.

=== Rounding error

There are two sources of error. The first is *representation error*.
$1\/3 = (0.010101 dots)_2$ is stored rounded, with relative error $2^(-54)$,
and `0.1 + 0.2 != 0.3` in `double`. The second is *operation error*.
IEEE 754 requires every basic operation to be *correctly rounded*. With the
default round-to-nearest-even,

$ "fl"(x circle.small y) = (x circle.small y)(1 + delta), quad |delta| <= u = epsilon / 2 = 2^(-53), $

for $circle.small in {+, -, times, \/}$ and `sqrt`, barring overflow and
underflow. The constant $u$ is the *unit roundoff*.

#example(title: "a singular system \"solved\"")[
  $x + 3y = 4$, $0.1 x + 0.3 y = 0.5$ has no solution: the determinant is
  exactly $0$. In `double`, however, `0.1*3` is
  $0.300 thin 000 thin 000 thin 000 thin 000 thin 04$, so
  $Delta = -5.55 dot 10^(-17) != 0$, and Cramer's rule confidently returns
  $x approx 5.4 dot 10^15$, $y approx -1.8 dot 10^15$. An absolute
  threshold such as `fabs(det) < 1e-15` is no fix, because it depends on
  the scale of the coefficients. Compare with the size of the terms
  instead:
  ```c
  double scale = fabs(a * e) + fabs(d * b);
  if (fabs(det) <= 8 * DBL_EPSILON * scale)
      /* numerically singular */
  ```
  In practice, use Gaussian elimination with pivoting from a numerical
  library @higham.
]

Errors *propagate*. To first order $f(x + delta) approx f(x) + f'(x) delta$.
For a sum of positive numbers,

$ "fl"("fl"(X + Y) + Z) approx (X + Y + Z) + (X + Y) delta_1 + (X + Y + Z) delta_2, $

so the error is bounded by $(2X + 2Y + Z) u$. Early terms are counted
repeatedly. Two practical rules follow:

+ When summing positive numbers, add them in *increasing* order.
+ If the sum is much smaller than the largest term ($sum |a_i| >> |sum a_i|$),
  expect a large relative error: this is *cancellation*.

The worst-case error of a plain loop grows like $n u sum |a_i|$.
*Pairwise* summation (add the halves recursively) reduces the factor $n$
to $log_2 n$ at no extra cost, which is why NumPy uses it. Kahan's
*compensated summation* goes further: it recovers the rounding error of
each addition, which is exact in IEEE arithmetic, and feeds it back.

#listing("kahan.c")

Algebraically `c` is always zero, and that is exactly the danger:
`-ffast-math` lets the compiler apply algebra that is false in floating
point and delete the compensation. For $1 + 10^(-16) + 10^(-16) + 10^(-16)$
the plain loop returns $1$, because each small term is below half an ulp
of 1, while `kahan_sum` returns the correctly rounded $1 + 2^(-52)$.

#pitfall[
  Never test floating-point results for exact equality unless you know the
  computation is exact. The same source can also round differently on
  different compilers:
  - Compilers may *contract* `a*b + c` into one fused multiply-add,
    rounding once instead of twice. GCC does so by default in its GNU
    dialects but not under `-std=c17`. Clang contracts by default. The
    standard `#pragma STDC FP_CONTRACT OFF` works in Clang, but GCC
    ignores it; use `-ffp-contract=off` there.
  - Old x87 code evaluates intermediates in 80-bit precision;
    `FLT_EVAL_METHOD` in `<float.h>` tells you which rule applies.
  - `-ffast-math` allows reassociation and assumes there are no NaNs or
    infinities. It breaks Kahan summation, and `isnan` checks may be
    optimised away.
]

== Complex numbers

A complex number $a + b i$ is a pair of reals. A `struct` groups several
objects into one, and `typedef` names the resulting type:

#listing("dcomplex.c")

Members are accessed with `.` (`z.re`), or with `->` through a pointer.
*Compound literals* such as `(dcomplex){1.0, 1.0}` (C99) build values in
place, and structs are passed and returned by value. The formulas are
$(a + b i)(c + d i) = (a c - b d) + (a d + b c) i$. For the modulus, the
naive `sqrt(x*x + y*y)` overflows already for $|x| approx 10^155$. The
form $|x| sqrt(1 + (y\/x)^2)$ (for $|x| >= |y|$), which `hypot` implements
carefully, does not.

#c17[
  C99 has built-in complex types (`<complex.h>`, `double complex`, `I`).
  C11 made them *optional* (test `__STDC_NO_COMPLEX__`), and MSVC does not
  implement them. That is one reason to know the struct-based approach.
]

== Exercises

#exercise-list(ex3.ex)

*Problems.*
#exercise-list(ex3.pr)
