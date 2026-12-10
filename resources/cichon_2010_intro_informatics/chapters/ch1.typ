#import "../template.typ": *
#import "exercises.typ": ex1

= A Tour of C <ch:c>

#centered[```c
printf("Hello, world.\n");
```]

This book is about algorithms: precise recipes for solving problems, and
the arguments that tell us whether those recipes are correct and how much
they cost. An algorithm, however, only becomes real when it runs, and to
run it we must write it down in a language a machine understands. Our
language is C.

C was created by Dennis Ritchie at Bell Labs around 1972; Kernighan and
Ritchie's book (1978) made it famous, ANSI standardised it in 1989 (ISO
C90), and ISO has revised it as C99, C11, C17 and C23 (ISO/IEC
9899:2024). We write C17 and point out C23 changes as we go. C underlies
C++, and a great deal of other systems software is written in it.

Why C, rather than a friendlier language? Because C is small and close to
the machine. It hides almost nothing: when we store a number, we choose how
many bits it gets; when we pass an array to a function, we pass its
address. That transparency is exactly what we want when the subject is the
cost of computation. The other side of the coin is that C lets the
programmer do practically anything, including many things that are wrong,
and it rarely complains. Much of this chapter is therefore about habits
that keep us safe. We use only a small core of the language: any imperative
language would do for stating algorithms, and nothing here depends on C's
more exotic corners.

The chapter is a guided tour. We start with a complete program and the
tools that turn it into something executable, then add the ingredients one
at a time: variables and arithmetic, decisions, functions and pointers,
loops, arrays and strings. We end with the standard library and a word on
style.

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

The *preprocessor* (`cpp`) handles the lines beginning with `#`, pasting
in header files and expanding macros; the result is a single *translation
unit*. The compiler proper turns it into assembly language, the assembler
into an *object file* of machine code, and the *linker* (`ld`) joins the
object file with the code of the C library into the final program. One
command, `cc`, runs all four stages for us, but it pays to know they
exist: an error message from the linker ("undefined reference") means
something quite different from one from the compiler.

== First program

#summary[
  - A C program is a set of functions; execution starts in `main`.
  - `#include` pulls in library declarations; `printf` prints.
  - Always compile with the standard pinned and warnings on.
]

Tradition demands that the first program in a new language says hello.
Here it is:

#listing("hello.c")

Even these few lines contain most of the structure of every C program, so
it is worth reading them slowly.

A C program is a collection of *functions*. Exactly one is called `main`,
and execution starts there. A function definition consists of a *header*,
here `int main(void)`, which gives the result type, the name and the
parameter list, and a *body* in braces. The `void` says explicitly that
`main` takes no parameters. A declaration of the header alone,
`int main(void);`, is called a *prototype*: it tells the compiler how a
function may be called before it has seen the function's body.

The line `#include <stdio.h>` is a *preprocessor directive*. It pastes in
the declarations of the standard I/O library, including `printf`; without
it the compiler would not know what `printf` is. `"Hello, world.\n"` is a
*string literal*: the quotes delimit it, and `\n` denotes the newline
character. Finally, the value returned by `main` is the program's exit
status, reported to whoever started it (usually the shell), where 0 (or
`EXIT_SUCCESS`) means success.

To run the program, compile it with warnings enabled and the standard
pinned. Get into this habit from the first day:

```sh
cc -std=c17 -Wall -Wextra -pedantic -O2 hello.c -o hello
./hello
```

`-std=c17` fixes the language version, so the compiler does not silently
accept extensions. `-Wall -Wextra` turn on the warnings that catch most
beginners' mistakes, and `-pedantic` reports constructs the standard does
not allow. A program that compiles without warnings is not necessarily
correct, but a program with warnings very often is not.

== Variables and arithmetic <sec:vars>

#summary[
  - Variables have types; integer and floating arithmetic differ.
  - Integer `/` truncates toward zero, and `%` is the matching remainder.
  - Keep computation in functions and I/O in `main`.
]

A program that only prints a fixed text is not very useful. Real programs
read data, compute with it and report the results. As a first example,
take a physics question: if we drop a stone from height $h$, how long does
it fall, and how fast does it hit the ground?

Near the Earth's surface, ignoring air resistance, a falling body follows
$s = s_0 + v_0 t + 1/2 g t^2$ with $g approx 9.81 thin "m/s"^2$. Starting
at rest, it covers the height $h$ when $h = 1/2 g T^2$. Solving for $T$,
and using $v = g t$ for the speed, gives the fall time and the impact
speed. Since speeds are easier to imagine in km/h, we also need the
conversion factor:

$ T = sqrt((2h) / g), quad v = g T, quad
  1 thin "m/s" = (0.001 thin "km") / (1/3600 thin "h") = 3.6 thin "km/h". $

The program is a direct transcription of these formulas:

#listing("freefall.c")

Notice the division of labour. `main` handles only input and output; each
computation lives in its own small function whose name says what it
computes. This makes each piece easy to test and to reuse. `G` is a named
constant, so moving the experiment to the Moon means editing a single
line, instead of hunting for every occurrence of `9.81`.

The `&` in `scanf("%lf", &h)` passes the _address_ of `h`, so that `scanf`
can store the number it reads into it; we will see why this is necessary
in @sec:pointers. Always check `scanf`'s return value: it is the number of
items converted, and if the user types something that is not a number, `h`
is never assigned. The test `!(h >= 0.0)`, rather than `h < 0.0`, also
rejects the special "not a number" value that Chapter 3 introduces.

=== Types and operators

Every variable in C has a *type*, which fixes how much memory it occupies
and what its bits mean. C's basic types are `char`, the signed and
unsigned integers `short`, `int`, `long` and `long long`, `bool`, the
floating types `float`, `double` and `long double`, and *pointers*. A
`char` holds a character code; in ASCII, `'A'` is 65, space is 32 and
`'\n'` is 10. Whether plain `char` is signed is implementation-defined (it
is on x86, it is not on ARM Linux), so use `signed char` or
`unsigned char` when it matters.

Unlike most modern languages, C does not fix the sizes of its types. The
standard fixes only _minimum_ ranges (for example `int` has at least 16
bits), so that C can run efficiently on very different machines. When you
need an exact width, `<stdint.h>` provides it (@sec:binary).

The arithmetic operators are `+ - * / %`. They behave as expected on
floating-point numbers, but integer division deserves attention. Applied
to integers, `/` *truncates toward zero*: `7 / 2` is `3` and `-7 / 2` is
`-3`. The remainder operator `%` is defined to match, so that for
$y != 0$ the following always holds:

#centered[`x == (x / y) * y + x % y`]

The one exception is `INT_MIN / -1`, whose true value does not fit:
both it and `INT_MIN % -1` are undefined.

#pitfall[
  `x = 9 / 5;` stores `1` even when `x` is a `double`, because both
  operands are integers. Write `9.0 / 5.0`. Also, `-7 % 3 == -1` in C
  (truncation since C99). The mathematical residue $-7 mod 3 = 2$ is
  `((a % b) + b) % b`.
]

The first part of this pitfall is the more common bug. The type of an
arithmetic expression is decided by its operands, not by the variable
that receives the result. The conversion to `double` happens only *after*
the integer division has already thrown the fraction away.

Finally, `=` is *assignment*, not equality. Assignment is itself an
expression, whose value is the assigned value, so `a = b = 0` sets both
variables to zero. Compound forms abbreviate the common pattern of
updating a variable: `x += y` means `x = x + y`, and likewise for the
other operators.

== Conditionals

#summary[
  - `if`/`else` chooses between two statements on a run-time test.
  - Any non-zero value counts as true; `&&` and `||` short-circuit.
  - `switch` jumps to a matching `case` and falls through until `break`.
]

Programs built from assignments alone execute a fixed sequence of
statements, the same for every input. To compute anything interesting, a
program must be able to make decisions. The *if* statement makes execution
depend on data: `if (W) I₁ else I₂` executes `I₁` when the expression `W`
is *non-zero* and `I₂` otherwise. The `else` branch is optional.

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

In C a condition is simply a number, and "true" means "not zero".
Conditions are built with the comparison and logical operators:

#table(
  columns: (auto, 1fr, auto, 1fr),
  table.header[Operator][Meaning][Operator][Meaning],
  [`<` `<=`], [less (or equal)], [`!`], [logical not],
  [`>` `>=`], [greater (or equal)], [`&&`], [logical and],
  [`==` `!=`], [equal, not equal], [`||`], [logical or],
)

Relational and logical operators yield `int` 0 or 1. `&&` and `||`
*short-circuit*: the right operand is evaluated only if it is needed. This
is not merely an optimisation; programs rely on it. In
`if (n != 0 && total / n > 10)` the division is safe, because it is never
evaluated when `n` is zero.

#pitfall[
  `if (x = 2) …` assigns 2 to `x`, and the condition is always true.
  `-Wall` warns about this. Write `x == 2`.
]

A second classic trap concerns nested `if`s. An `else` binds to the
*nearest* preceding unmatched `if`, so `if (W₁) if (W₂) I₁ else I₂` means
`if (W₁) { if (W₂) I₁ else I₂ }`. Indentation does not change this: the
compiler ignores layout entirely. When in doubt, add braces.

Sometimes we want to choose not between two statements but between two
*values*. The *conditional expression* `W ? E₁ : E₂` is the
expression-level `if`: it evaluates `W`, then *only one* of `E₁` and `E₂`,
and yields that value. So `c = (x < 0.5) ? 0 : 1;` replaces a four-line
`if`. The two small functions below use both forms; note how `sign`
computes its result without any branch at all, by subtracting the values
of two comparisons.

#example(title: "absolute value and sign")[
  #listing("abs_sign.c")
]

Conditions can combine several tests. The rule for leap years is a good
example, because it has an exception to an exception: every fourth year,
except centuries, except every fourth century.

#example(title: "leap years")[
  In the Gregorian calendar, year $r$ is a leap year iff
  $((4 | r) and not (100 | r)) or (400 | r)$:
  #listing("leap.c")
  Precedence makes the inner parentheses redundant (`%` > `==` > `&&` >
  `||`). Write them anyway: `-Wall` warns about `&&` inside `||` without
  parentheses, because mixing the two is a classic source of bugs.
]

When a decision has many outcomes that depend on a single integer value,
a chain of `if`s becomes clumsy. The `switch` statement dispatches on an
integer expression. The `case` labels must be constant expressions.
Control *jumps* to the matching label (or to `default`) and then *falls
through* the following cases until it meets `break`. Here it selects an
arithmetic operation by its symbol:

#listing("calc_switch.c")

Forgetting a `break` is a common error: execution would continue into the
next case and overwrite the result. The function also reports failure
through its return value, which keeps error handling out of the
arithmetic.

== Function parameters and pointers <sec:pointers>

#summary[
  - C passes every argument *by value*: functions get copies.
  - A pointer holds an address; `&x` takes one, `*p` follows one.
  - Passing `&x` lets a function modify the caller's variable.
]

We have been writing functions all along. It is time to look closely at
how information flows into them, because C's rule is simple but has
far-reaching consequences.

C has exactly one parameter-passing mechanism: *call by value*. A function
receives *copies* of its arguments. Whatever it does to those copies, the
caller's variables are untouched. That is why `swap_wrong` below has no
effect on the caller: it carefully swaps two local variables that are
discarded the moment it returns.

#listing("swap.c")

How, then, can a function such as `scanf` or `swap_int` change a variable
of its caller? It cannot receive the variable itself, but it can receive
the variable's *address*, and use the address to reach the original.

#definition[
  A *pointer* is an object whose value is the address of another object
  (or the null pointer). For an object `x`, `&x` is its address. For a
  pointer `p`, `*p` is the object it points to (*indirection*).
]

A short experiment makes this concrete. Two pointers start out pointing
at two different integers; then one pointer is redirected:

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

The assignment `py = px` copied an address, not a number: `y` still holds
11, but nothing points to it any more. Keeping the difference between a
pointer and the object it points to clear in your mind is the single most
important skill in C.

Now `swap_int` makes sense. The call `swap_int(&a, &b)` passes the
addresses of `a` and `b`; inside, `*x` and `*y` *are* the caller's
objects, so the function can modify them. The same idea explains the `&`
in `scanf`.

Two more terms complete the picture. A return type of `void` means that no
value is returned. Variables declared inside a block are *local*
(automatic storage): they come into existence when the block is entered
and vanish when it is left. Variables declared at file scope live for the
whole run of the program.

== Loops

#summary[
  - `while`, `do … while` and `for` repeat a statement.
  - Loops give full computational power, but can be hard to reason about.
  - Watch for overflow and for floating-point special values in loops.
]

Conditionals let a program choose; loops let it *repeat*. With loops, the
length of a computation is no longer bounded by the length of the program
text, and that is where real computational power begins.

C has three loop statements. `while (W) I` evaluates `W` and, while it is
non-zero, executes `I`. `do I while (W);` executes `I` *at least once* and
tests afterwards. The flowcharts show the difference: in a `while` loop
the test comes first, so the body may not run at all.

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

The third form packages the most common loop shape, "initialise, test,
step", into one line. `for (E₁; E₂; E₃) I` is shorthand for
`E₁; while (E₂) { I; E₃; }`, except that `continue` inside `I` still
executes `E₃`. The `for` loop is the idiom for loops whose length is known
in advance, such as `for (int i = 0; i < n; i++)`.

That example uses `i++`. Both `x++` and `++x` increment `x`; they differ
only in the value of the expression itself. The value of the *postfix*
form `x++` is the *old* value; the value of the *prefix* form `++x` is the
*new* one. On a line of its own, as in a `for` loop, the two are
interchangeable.

Let us now see loops at work. The first example searches for the first
$n$ at which a growing sum reaches a target:

#example[
  The least $n$ with $1^2 + 2^2 + dots.c + n^2 >= C$:
  ```c
  long long n = 0, sum = 0;
  while (sum < C) { n++; sum += n * n; }
  ```
  With `int`, `sum` would overflow for $C$ near $2^31$ (that is UB,
  @sec:signed); `long long` postpones the problem to $C approx 9 dot 10^18$.
]

This loop does not know in advance how often it will run; it stops when a
condition becomes false. Our next example is of the same kind, but its
stopping rule is more subtle. To find $sqrt(a)$, start with a guess $x$
and replace it by the average of $x$ and $a\/x$. If $x$ is too large,
$a\/x$ is too small, and their average is a better guess than either. The
method is often called the Babylonian method; Heron of Alexandria
described it in the first century.

#example(title: "Heron's method")[
  For $a > 0$ the sequence $x_(n+1) = 1/2 (x_n + a slash x_n)$ converges
  to $sqrt(a)$ (Problem 3 at the end of this chapter). It decreases
  monotonically once $x_n >= sqrt(a)$, by the AM–GM inequality. In
  floating point the iteration therefore stops exactly when it stops
  decreasing, with no tolerance parameter at all:
  #listing("heron.c")
  The guard matters: for $a = 0$ the iterates halve down to the smallest
  subnormal, then become $0$, and $0\/0$ yields NaN; for $a = oo$,
  $oo\/oo$ is NaN at once. Every ordered comparison with NaN is false,
  so `next >= x` never holds and without the guard the loop never stops.
  This is an illustration only. Do not re-implement library functions:
  `sqrt` is in `<math.h>`.
]

The stopping rule deserves a second look. Instead of asking "is the
answer close enough?", which needs a tolerance we would have to choose,
the loop asks "did the guess improve?". Mathematics guarantees steady
improvement, and the finite precision of the machine guarantees that
improvement must eventually stop. Together the two facts give a loop that
terminates with the best answer the hardware can represent.

Loops also make the computer a laboratory. We can run a process and
*observe* it before we can prove anything about it:

#example(title: "computing as experiment")[
  Does $a_0 = sqrt(6)$, $a_(n+1) = sqrt(6 + a_n)$ converge? Run it and
  form a hypothesis. A fixed point satisfies $L = sqrt(6 + L)$, so $L = 3$.
  #listing("nested_root.c")
]

The printed values creep up towards 3, which suggests the conjecture; the
fixed-point equation $L^2 = 6 + L$, whose only positive root is 3, tells
us what the limit must be if there is one. Experiment proposes, proof
disposes.

Loops give a language its full computational power (Chapter 5). The price
is that loops can be very hard to reason about. Our last example is only a
few lines long, yet it marks the frontier of mathematical knowledge:

#example(title: "Collatz")[
  #listing("collatz.c")
  Nobody knows whether this loop terminates for every $n >= 1$. It has
  been checked by computer for every $n$ up to beyond $10^20$, and Tao
  (2019) proved that almost all orbits reach almost bounded values, but no
  proof is in sight. Note the overflow guard: an orbit may climb far
  above its start.
]

Try $n = 27$: the sequence climbs to 9232 before it finally falls to 1,
after 111 steps. Whether *every* starting value eventually reaches 1 is
the Collatz conjecture. In Chapter 5 we will see that, in general, there
can be no algorithm that decides whether a loop terminates.

== Arrays and strings

#summary[
  - An array is a row of objects indexed from 0; C never checks bounds.
  - Passed to a function, an array decays to a pointer: pass the length.
  - A string is a `char` array ending in `'\0'`.
]

So far every variable has held a single value. Most interesting data
comes in quantity: a list of measurements, a sequence of characters, a
table of results. C's basic tool for this is the array.

`T a[N];` declares $N$ consecutive objects of type `T`, indexed from *0*
to $N - 1$. An array can be initialised at its declaration:
`int x[10] = {9, 8, 7, 6, 5, 4, 3, 2, 1, 0};`. Elements left out of an
initialiser are zero, so `int z[100] = {0};` is a convenient way to zero
a whole array.

Arrays behave unlike other values in one important respect. In most
expressions, and in particular when an array is passed to a function, it
*decays* to a pointer to its first element. The function then works on
the caller's array, not a copy, and it cannot know the length. Pass the
length explicitly, with type `size_t`, the unsigned type that C uses for
sizes:

#listing("arrays.c")

Look at `zero_ints`: it changes the caller's array, even though C passes
everything by value. There is no contradiction. What was passed by value
is the *pointer*, and a copy of a pointer still points to the same
elements. `sum_floats` also illustrates a small numerical habit we will
justify in Chapter 3: it accumulates `float` values in a `double`.

#pitfall[
  Indexing outside `0 … N-1` is undefined behaviour. Nothing checks it.
  Use `-fsanitize=address` while developing.
]

Text is the most common array of all. A *string* is a `char` array
terminated by the null character `'\0'`. The terminator is how functions
find the end of a string, since the array itself does not carry its
length. So `"hello"` occupies six bytes, not five:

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
Here are two hand-written examples for practice. The first walks a pointer
along the string until it finds the terminator, then uses pointer
arithmetic: `p - s` is the distance between the two pointers in elements.
The second reverses a string in place, moving two pointers towards each
other from both ends.

#listing("strings.c")

== The standard library

#summary[
  - Learn what the standard headers provide before writing your own.
  - `rand` is too weak for statistics or cryptography.
]

Every C implementation ships with a standard library. It covers
input/output, memory management, string handling, mathematics and more.
Its functions are tested, portable, and usually faster than anything we
would write in an afternoon. Know the standard headers well.
Re-implementing a library function is a mistake unless you do it for
practice or have a measured reason.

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

The library is not uniformly excellent, though, and one function deserves
a warning. `rand` is a weak generator: `RAND_MAX` may be as small as 32767,
and `rand() % k` is biased unless $k$ divides `RAND_MAX + 1`. It is fine for
exercises, but never for statistics or cryptography.

== Style

#summary[
  - Code is read far more often than it is written.
  - Use descriptive names, consistent layout, and a formatter.
  - C23 modernises the language; the notes use C17.
]

A program has two audiences: the compiler, which needs it to be correct,
and people, who need to understand it. The compiler is easy to satisfy.
To see how badly the second audience can be served, here is the free-fall
program again, written so that the compiler still accepts it:

#listing("style_bad.c")

It compiles, but nobody can read it: the function boundaries are
invisible, the names are meaningless (`SG` is the gravitational
acceleration), and the input prompt has disappeared. It also quietly
computes in `float` and ignores invalid input. None of this is the
compiler's business, which is precisely why it is ours.

Write for the next programmer, who may well be yourself in six months. Use
descriptive names for functions and globals (short names are fine for
loop counters), indent consistently, put one statement per line, and let
a formatter such as `clang-format` enforce the layout. Note also
`int main()`: before C23 empty parentheses mean "unspecified parameters",
not "none" (Clang warns about it). Write `(void)`.

C itself keeps evolving. The latest standard tidies up several of the
historical oddities we have met in this chapter:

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

#summary[
  Exercises practise the material; problems go deeper. Worked
  solutions are in the appendix.
]

#exercise-list(ex1.ex)

*Problems.*
#exercise-list(ex1.pr)
