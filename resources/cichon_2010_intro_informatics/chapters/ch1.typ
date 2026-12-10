#import "../template.typ": *
#import "exercises.typ": ex1

= A Tour of C <ch:c>

#centered[```c
printf("Hello, world.\n");
```]

C was created by Dennis Ritchie at Bell Labs around 1972; Kernighan and
Ritchie's book (1978) made it famous, ANSI standardised it in 1989 (ISO
C90), and ISO has revised it as C99, C11, C17 and C23 (ISO/IEC
9899:2024). We write C17 and point out C23 changes as we go. It underlies C++, and a great deal
of other systems software is written in it. C is small and close to the
machine. It lets the programmer do practically anything, which is both its
strength and its weakness. We use only a small core of the language: any
imperative language would do for stating algorithms.

A C program is a text file. A *compiler* translates it into an executable
file in several stages:

#fig(
  diagram(
    spacing: (6mm, 5mm),
    node-stroke: 0.6pt + c-def,
    node-fill: c-def.lighten(92%),
    node-corner-radius: 3pt,
    node((0, 0), [`hello.c`]),
    edge("-|>", [cpp]),
    node((1, 0), [translation \ unit]),
    edge("-|>", [cc1]),
    node((2, 0), [`hello.s`]),
    edge("-|>", [as]),
    node((2, 1), [`hello.o`]),
    edge("-|>", [ld], label-side: center),
    node((1, 1), [`hello`]),
    node((0, 1), [libc], stroke: (dash: "dashed", paint: c-muted)),
    edge((0, 1), (1, 1), "-|>"),
  ),
  caption: [The translation pipeline: preprocessing, compilation proper,
    assembly and linking.],
)

== First program

The classic first program prints one line:

#listing("hello.c")

Compile and run it with warnings enabled and the standard pinned. Get into
this habit from the first day:

```sh
cc -std=c17 -Wall -Wextra -pedantic -O2 hello.c -o hello
./hello
```

A C program is a collection of *functions*. Exactly one is called `main`,
and execution starts there. A function definition consists of a *header*,
here `int main(void)`, which gives the result type, the name and the
parameter list, and a *body* in braces. A declaration of the header alone,
`int main(void);`, is called a *prototype*.

The line `#include <stdio.h>` is a *preprocessor directive*. It pastes in
the declarations of the standard I/O library, including `printf`.
`"Hello, world.\n"` is a *string literal*: the quotes delimit it, and `\n`
denotes the newline character. The value returned by `main` is the
program's exit status, where 0 (or `EXIT_SUCCESS`) means success.

== Variables and arithmetic <sec:vars>

A body dropped near the Earth's surface from height $h$, ignoring air
resistance, follows $s = s_0 + v_0 t + 1/2 g t^2$ with
$g approx 9.81 thin "m/s"^2$. Hence the fall time and the impact speed are

$ T = sqrt((2h) / g), quad v = g T, quad
  1 thin "m/s" = (0.001 thin "km") / (1/3600 thin "h") = 3.6 thin "km/h". $

#listing("freefall.c")

`main` handles only input and output; each computation lives in its own
function. `G` is a named constant, so moving the experiment to the Moon
means editing a single line. The `&` in `scanf("%lf", &h)` passes the
_address_ of `h` so that `scanf` can store into it (@sec:pointers).
Always check `scanf`'s return value: it is the number of items converted.

=== Types and operators

C's basic types are `char`, the signed and unsigned integers `short`,
`int`, `long` and `long long`, `bool`, the floating types `float`,
`double` and `long double`, and *pointers*. A `char` holds a character
code; in ASCII, `'A'` is 65, space is 32 and `'\n'` is 10. Whether plain
`char` is signed is implementation-defined (it is on x86, it is not on
ARM Linux), so use `signed char` or `unsigned char` when it matters. The standard fixes only
_minimum_ ranges (for example `int` has at least 16 bits). Exact widths
come from `<stdint.h>` (@sec:binary).

The arithmetic operators are `+ - * / %`. Applied to integers, `/`
*truncates toward zero* and `%` is the matching remainder. For $y != 0$:

#centered[`x == (x / y) * y + x % y`]

The one exception is `INT_MIN / -1`, whose true value does not fit:
both it and `INT_MIN % -1` are undefined.

#pitfall[
  `x = 9 / 5;` stores `1` even when `x` is a `double`, because both
  operands are integers. Write `9.0 / 5.0`. Also, `-7 % 3 == -1` in C
  (truncation since C99). The mathematical residue $-7 mod 3 = 2$ is
  `((a % b) + b) % b`.
]

`=` is *assignment*, not equality. Assignment is itself an expression, with
the assigned value, so `a = b = 0` works. Compound forms abbreviate
updates: `x += y` means `x = x + y`.

== Conditionals

Programs built from assignments alone execute a fixed sequence of
statements. The *if* statement makes execution depend on data:
`if (W) I₁ else I₂` executes `I₁` when the expression `W` is *non-zero*
and `I₂` otherwise. The `else` branch is optional.

#let flow-if = diagram(
  spacing: (8mm, 6mm),
  node-stroke: 0.6pt,
  node-corner-radius: 2pt,
  node((0, 0), [W ≠ 0 ?], shape: fletcher.shapes.diamond, fill: c-note.lighten(88%), name: <w>),
  node((-1, 1), [I₁], fill: c-def.lighten(92%), name: <a>),
  node((1, 1), [I₂], fill: c-def.lighten(92%), name: <b>),
  node((0, 2), [ ], stroke: none, name: <j>),
  edge(<w>, <a>, "-|>", [yes], label-side: right),
  edge(<w>, <b>, "-|>", [no], label-side: left),
  edge(<a>, (-1, 2), (0, 2), "-|>"),
  edge(<b>, (1, 2), (0, 2), "-|>"),
)
#fig(flow-if, caption: [Flowchart of `if (W) I₁ else I₂`.])

#table(
  columns: (auto, 1fr, auto, 1fr),
  table.header[Operator][Meaning][Operator][Meaning],
  [`<` `<=`], [less (or equal)], [`!`], [logical not],
  [`>` `>=`], [greater (or equal)], [`&&`], [logical and],
  [`==` `!=`], [equal, not equal], [`||`], [logical or],
)

Relational and logical operators yield `int` 0 or 1. `&&` and `||`
*short-circuit*: the right operand is evaluated only if it is needed.

#pitfall[
  `if (x = 2) …` assigns 2 to `x`, and the condition is always true.
  `-Wall` warns about this. Write `x == 2`.
]

An `else` binds to the *nearest* preceding unmatched `if`, so
`if (W₁) if (W₂) I₁ else I₂` means `if (W₁) { if (W₂) I₁ else I₂ }`.
Indentation does not change this. When in doubt, add braces.

The *conditional expression* `W ? E₁ : E₂` is the expression-level
`if`: it evaluates `W`, then *only one* of `E₁` and `E₂`, and yields that
value. So `c = (x < 0.5) ? 0 : 1;` replaces a four-line `if`.

#example(title: "absolute value and sign")[
  #listing("abs_sign.c")
]

#example(title: "leap years")[
  In the Gregorian calendar, year $r$ is a leap year iff
  $((4 | r) and not (100 | r)) or (400 | r)$:
  #listing("leap.c")
  Precedence makes the inner parentheses redundant (`%` > `==` > `&&` >
  `||`). Write them anyway: `-Wall` warns about `&&` inside `||` without
  parentheses, because mixing the two is a classic source of bugs.
]

The `switch` statement dispatches on an integer expression. The `case`
labels must be constant expressions. Control *jumps* to the matching label
(or to `default`) and then *falls through* the following cases until it
meets `break`:

#listing("calc_switch.c")

== Function parameters and pointers <sec:pointers>

C has exactly one parameter-passing mechanism: *call by value*. A function
receives *copies* of its arguments, so `swap_wrong` below has no effect on
the caller.

#listing("swap.c")

#definition[
  A *pointer* is an object whose value is the address of another object
  (or the null pointer). For an object `x`, `&x` is its address. For a
  pointer `p`, `*p` is the object it points to (*indirection*).
]

```c
int x = 5, y = 11;
int *px = &x, *py = &y;
printf("%d %d\n", *px, *py);    /* 5 11 */
py = px;                        /* now both point to x */
printf("%d %d\n", *px, *py);    /* 5 5  */
```

#let cell(pos, body, name, fill: c-def.lighten(92%)) = node(
  pos,
  body,
  name: name,
  shape: rect,
  fill: fill,
  stroke: 0.6pt,
  width: 14mm,
)
#fig(
  diagram(
    spacing: (14mm, 6mm),
    cell((0, 0), [`5`], <x>),
    cell((0, 1), [`11`], <y>),
    cell((-1.6, 0), [•], <px>, fill: c-note.lighten(85%)),
    cell((-1.6, 1), [•], <py>, fill: c-note.lighten(85%)),
    node((0.75, 0), text(size: 0.85em)[`x`]),
    node((0.75, 1), text(size: 0.85em)[`y`]),
    node((-2.35, 0), text(size: 0.85em)[`px`]),
    node((-2.35, 1), text(size: 0.85em)[`py`]),
    edge(<px>, <x>, "-|>"),
    edge(<py>, <y>, "--|>", stroke: c-muted),
    edge(<py>, <x>, "-|>", stroke: c-warn),
  ),
  caption: [After `py = px;` the dashed arrow is replaced by the red one:
    both pointers now reference `x`.],
)

`swap_int(&a, &b)` passes the addresses of `a` and `b`, so the function
can modify the caller's objects. A return type of `void` means that no
value is returned. Variables declared inside a block are *local* (automatic
storage). Variables declared at file scope live for the whole run of the
program.

== Loops

C has three loop statements. `while (W) I` evaluates `W` and, while it is
non-zero, executes `I`. `do I while (W);` executes `I` *at least once* and
tests afterwards.

#fig(
  grid(
    columns: 2,
    column-gutter: 14mm,
    diagram(
      spacing: (8mm, 6mm),
      node-stroke: 0.6pt,
      node((0, 0), [W ≠ 0 ?], shape: fletcher.shapes.diamond, fill: c-note.lighten(88%), name: <w>),
      node((0, 1), [I], fill: c-def.lighten(92%), name: <i>),
      node((1.2, 0), [exit], stroke: none, name: <e>),
      edge(<w>, <i>, "-|>", [yes], label-side: left),
      edge(<i>, (-0.9, 1), (-0.9, 0), <w>, "-|>"),
      edge(<w>, <e>, "-|>", [no]),
    ),
    diagram(
      spacing: (8mm, 6mm),
      node-stroke: 0.6pt,
      node((0, 0), [I], fill: c-def.lighten(92%), name: <i>),
      node((0, 1), [W ≠ 0 ?], shape: fletcher.shapes.diamond, fill: c-note.lighten(88%), name: <w>),
      node((1.2, 1), [exit], stroke: none, name: <e>),
      edge(<i>, <w>, "-|>"),
      edge(<w>, (-0.9, 1), (-0.9, 0), <i>, "-|>", [yes], label-side: left),
      edge(<w>, <e>, "-|>", [no]),
    ),
  ),
  caption: [`while (W) I` (left) and `do I while (W)` (right).],
)

`for (E₁; E₂; E₃) I` is shorthand for `E₁; while (E₂) { I; E₃; }`, except
that `continue` inside `I` still executes `E₃`. The `for` loop is the
idiom for loops whose length is known in advance.

`x++` and `++x` both increment `x`. The value of the *postfix* form `x++`
is the *old* value; the value of the *prefix* form `++x` is the *new* one.

#example[
  The least $n$ with $1^2 + 2^2 + dots.c + n^2 >= C$:
  ```c
  long long n = 0, sum = 0;
  while (sum < C) { n++; sum += n * n; }
  ```
  With `int`, `sum` would overflow for $C$ near $2^31$ (that is UB,
  @sec:signed); `long long` postpones the problem to $C approx 9 dot 10^18$.
]

#example(title: "Heron's method")[
  For $a > 0$ the sequence $x_(n+1) = 1/2 (x_n + a slash x_n)$ converges
  to $sqrt(a)$ (Problem 1.3). It decreases monotonically once
  $x_n >= sqrt(a)$, by the AM–GM inequality. In floating point the iteration
  therefore stops exactly when it stops decreasing, with no tolerance
  parameter at all:
  #listing("heron.c")
  The guard matters: for $a = 0$ the iterates halve down to the smallest
  subnormal, then become $0$, and $0\/0$ yields NaN; for $a = oo$,
  $oo\/oo$ is NaN at once. Every ordered comparison with NaN is false,
  so `next >= x` never holds and without the guard the loop never stops. This is an illustration only. Do not re-implement library functions:
  `sqrt` is in `<math.h>`.
]

#example(title: "computing as experiment")[
  Does $a_0 = sqrt(6)$, $a_(n+1) = sqrt(6 + a_n)$ converge? Run it and
  form a hypothesis. A fixed point satisfies $L = sqrt(6 + L)$, so $L = 3$.
  #listing("nested_root.c")
]

Loops give a language its full computational power (Chapter 5). The price
is that loops can be very hard to reason about:

#example(title: "Collatz")[
  #listing("collatz.c")
  Nobody knows whether this loop terminates for every $n >= 1$. It has
  been checked by computer for every $n$ up to beyond $10^20$, and Tao (2019) proved that
  almost all orbits reach almost bounded values, but no proof is in
  sight. Note the overflow guard: an orbit may climb far above its start.
]

== Arrays and strings

`T a[N];` declares $N$ consecutive objects of type `T`, indexed from *0*
to $N - 1$. An array can be initialised at its declaration:
`int x[10] = {9, 8, 7, 6, 5, 4, 3, 2, 1, 0};`. Elements left out of an
initialiser are zero.

In most expressions, and in particular when an array is passed to a
function, it *decays* to a pointer to its first element. The function
then works on the caller's array, not a copy, and it cannot know the
length. Pass the length explicitly, with type `size_t`:

#listing("arrays.c")

#pitfall[
  Indexing outside `0 … N-1` is undefined behaviour. Nothing checks it.
  Use `-fsanitize=address` while developing.
]

A *string* is a `char` array terminated by the null character `'\0'`.
`"hello"` occupies six bytes:

#let str-cells = ("h", "e", "l", "l", "o", "\\0")
#let str-codes = ("104", "101", "108", "108", "111", "0")
#centered(table(
  columns: (auto,) + (8mm,) * 6,
  align: center,
  [index], ..range(6).map(i => raw(str(i))),
  [char], ..str-cells.map(c => raw(c)),
  [code], ..str-codes.map(c => text(size: 0.85em, c)),
))

`<string.h>` provides `strlen`, `strcpy`, `strcmp`, `memcpy` and so on.
Here are two hand-written examples for practice. The second uses pointer
arithmetic: `p - s` is the distance between the two pointers in elements.

#listing("strings.c")

== The standard library

Know the standard headers well. Re-implementing a library function is a
mistake unless you do it for practice or have a measured reason.

#table(
  columns: (auto, 1fr),
  table.header[Header][Contents (selection)],
  [`<stdio.h>`], [formatted I/O (`printf`, `scanf`), files (`fopen` …)],
  [`<stdlib.h>`], [`malloc`/`free`, `strtol`/`strtod`, `qsort`, `bsearch`, `rand`, `exit`],
  [`<string.h>`], [`strlen`, `strcmp`, `memcpy`, `memset`, …],
  [`<math.h>`], [`sqrt`, `pow`, `exp`, `log`, `sin`, `hypot`, `fma`, …],
  [`<ctype.h>`], [`isdigit`, `isalpha`, `toupper`, …],
  [`<limits.h>`, `<float.h>`], [ranges: `INT_MAX`, `DBL_EPSILON`, …],
  [`<stdint.h>`, `<stdbool.h>`], [exact-width integers, `bool`],
)

`rand` is a weak generator: `RAND_MAX` may be as small as 32767, and
`rand() % k` is biased unless $k$ divides `RAND_MAX + 1`. It is fine for
exercises, but never for statistics or cryptography.

== Style

The free-fall program could equally be written like this:

#listing("style_bad.c")

It compiles, but nobody can read it: the function boundaries are
invisible, the names are meaningless (`SG` is the gravitational
acceleration), and the input prompt has disappeared. Write for the next
programmer. Use descriptive names for functions and globals (short names
are fine for loop counters), indent consistently, put one statement per
line, and let a formatter such as `clang-format` enforce the layout.
Note also `int main()`: before C23 empty parentheses mean "unspecified
parameters", not "none" (Clang warns about it). Write `(void)`.

#c23[
  *What C23 changes* (ISO/IEC 9899:2024 @iso23). The notes use C17, the
  version every current compiler supports fully. C23 is a modernisation;
  GCC 15 made it the default dialect and recent Clang accepts `-std=c23`:
  - `bool`, `true`, `false`, `static_assert`, `alignof` and
    `thread_local` are keywords; `<stdbool.h>` is no longer needed.
  - `nullptr` is a null pointer constant of its own type, unlike `NULL`.
  - `f()` finally means `f(void)`; old-style K&R definitions are gone.
  - `= {}` zero-initialises anything, `constexpr` names true constants,
    and `typeof` and `auto` infer types.
  - Binary literals `0b1010`, digit separators `1'000'000`, and `%b` in
    `printf`.
  - `<stdckdint.h>` (checked arithmetic) and `<stdbit.h>` (bit
    utilities), both in Chapter 3. Two's complement is mandatory.
  - Attributes such as `[[nodiscard]]`, `[[maybe_unused]]` and
    `[[fallthrough]]` (for deliberate `switch` fall-through).
]

== Exercises

#exercise-list(ex1.ex)

*Problems.*
#exercise-list(ex1.pr)
