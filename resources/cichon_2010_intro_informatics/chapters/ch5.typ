#import "../template.typ": *
#import "exercises.typ": ex5

= Limits of Computability <ch:limits>

#centered[```c
if (n_in_T(n)) for (;;) ; else return 0;  /* ? */
```]

This chapter goes to the edge of computer science. We find natural
problems that *no* algorithm solves, however much time and memory it is
given. Sipser @sipser is a standard modern reference.

To abstract away from hardware limits we work on an idealised machine.
Its language $C_NN$ is a fragment of C with a single type, `nat`, whose
values are natural numbers of *unbounded* size. We assume that division by
zero yields 0, so that every operation is total. The only source of
non-termination is then a loop that never exits.

The choice of model does not matter. Turing machines, Church's
$lambda$-calculus, Gödel–Kleene recursive functions and $C_NN$ all compute
exactly the same partial functions. The *Church–Turing thesis* asserts
that these capture every function computable by an effective procedure
at all. It is a thesis, not a theorem, because "effective procedure" is
an informal notion; but no counterexample has ever been found.

== Computable functions

We write $f : NN^n harpoon NN$ for a *partial* function: its domain
$"dom"(f)$ may be a proper subset of $NN^n$. A *$C_n$-program* is a $C_NN$
program of the form

```c
int main(void)
{
    nat x1, ..., xn;
    read(x1, ..., xn);
    print(f(x1, ..., xn));
}
```

#definition[
  $f : NN^n harpoon NN$ is *computable* if some $C_n$-program $P$ satisfies
  the following for every input $(x_1, dots, x_n)$:
  + if $(x_1, dots, x_n) in "dom"(f)$, $P$ halts after finitely many steps
    and prints $f(x_1, dots, x_n)$;
  + if $(x_1, dots, x_n) in.not "dom"(f)$, $P$ never halts.
]

#example[
  Constant functions, addition, multiplication and exponentiation are
  computable. For instance `nat f(nat n, nat m) { return n + m; }`.
]

#example(title: "a partial function")[
  Division is undefined for $m = 0$. Its domain is $NN times (NN without {0})$,
  and the program must *diverge* there:
  ```c
  nat f(nat n, nat m)
  {
      if (m == 0)
          for (;;) ;        /* loop forever */
      return n / m;
  }
  ```
]

Let $cal(O)_n$ be the class of computable functions of $n$ variables and
$cal(O) = union.big_(n>=1) cal(O)_n$. The smallest partial function is the
*empty function* $arrow.t$, with $"dom"(arrow.t) = emptyset$. It is
computable: everyone has written a program that loops on every input.

#theorem(title: "composition")[
  If $f in cal(O)_n$ and $g_1, dots, g_n in cal(O)_k$, then
  $g(arrow(x)) = f(g_1 (arrow(x)), dots, g_n (arrow(x)))$ is computable.
  Here $g(arrow(x))$ is defined iff every $g_i (arrow(x))$ is defined and $f$
  is defined at the resulting tuple.
]
#proof[
  Put the programs for $f, g_1, dots, g_n$ into one file as functions and
  call `f(g1(x), …, gn(x))`. If some $g_i$ diverges, so does the call,
  exactly as the definition requires.
]

== Decidable sets

The *characteristic function* of $A subset.eq Omega$ is
$bb(1)_A (x) = 1$ for $x in A$ and $0$ otherwise. For $Omega = {0, dots, n-1}$
it is precisely the bit map of @sec:binary. Moreover
$bb(1)_(A inter B) = min(bb(1)_A, bb(1)_B)$,
$bb(1)_(A union B) = max(bb(1)_A, bb(1)_B)$ and
$bb(1)_(A^c) = 1 - bb(1)_A$.

#definition[
  $A subset.eq NN^n$ is *decidable* if $bb(1)_A$ is computable. A
  characteristic function is total, so the deciding program halts on
  *every* input with the answer yes (1) or no (0).
]

#theorem[
  If $A, B subset.eq NN^n$ are decidable, so are $A inter B$, $A union B$
  and $NN^n without A$.
]
#proof[
  $min$, $max$ and $x |-> max(0, 1 - x)$ are computable. Apply the
  composition theorem to $bb(1)_A$ and $bb(1)_B$.
]

#theorem(title: "definition by cases")[
  If $A subset.eq NN$ is decidable and $f, g in cal(O)_1$, then
  $h(x) = f(x)$ for $x in A$ and $h(x) = g(x)$ for $x in.not A$ is
  computable.
]
#proof[
  ```c
  nat h(nat x) { return charA(x) ? f(x) : g(x); }
  ```
  Only the selected branch is evaluated. (The original notes wrote
  $h = bb(1)_A dot f + bb(1)_(A^c) dot g$. That formula is wrong when $f$
  or $g$ is *partial*: the product evaluates both functions, so $h$ would
  diverge wherever *either* one diverges.)
]

== The universal function

A $C_NN$ program is a finite string of characters $p = c_1 dots c_N$. Let
$p_1 = 2, p_2 = 3, p_3 = 5, dots$ be the primes. The *Gödel number* of $p$
is

$ g(p) = product_(i=1)^N p_i^("ascii"(c_i)). $

By the Fundamental Theorem of Arithmetic, $g$ is injective, and from a
number $e$ we can algorithmically recover the program it codes, or detect
that it codes none. So we can *enumerate* all programs. Write $phi_e$ for
the function of one variable computed by the program with code $e$. If
$e$ is not the code of a compiling $C_1$-program, let $phi_e = arrow.t$.
Every computable function of one variable then appears in the list
$phi_0, phi_1, phi_2, dots$, typically many times.

#definition[
  The *universal function* is $U(e, x) = phi_e (x)$.
]

#theorem[$U$ is computable.]
#proof[
  We need a $C_2$-program that decodes $e$ into source text, checks that
  it is a $C_1$-program, and *interprets* it on input $x$:
  ```c
  nat U(nat e, nat x)
  {
      char *prog = decode(e);              /* undo g */
      if (!is_c1_program(prog))
          for (;;) ;                  /* phi_e = empty */
      return interpret(prog, x);           /* run it */
  }
  ```
  `decode` factors $e$. `is_c1_program` is a syntax check, which always
  terminates. `interpret` is an interpreter for $C_NN$ written in
  $C_NN$: it keeps the variables of the interpreted program in a table and
  executes its statements one by one. If `prog` halts on $x$, `interpret`
  returns its result, and otherwise it runs forever, as it should.
  Writing such an interpreter is laborious but routine; compilers and
  virtual machines are exactly such programs.
]

One fixed program computes *every* computable function, given the code of
the function as data. This is the idea of the stored-program computer.

== The halting problem

Can a program check whether another program halts? Testing cannot answer
that question, because no finite number of runs covers all inputs. Define

$ "STOP" = {(e, x) in NN^2 : (e, x) in "dom"(U)} = {(e, x) : phi_e (x) "halts"}, $
$ T = {e in NN : (e, e) in "STOP"}. $

#theorem[$T$ is not decidable.]
#proof[
  Suppose it were. By definition by cases,
  $ f(x) = cases(arrow.t(x) & "if" x in T, 0 & "if" x in.not T) $
  is computable, which is the program of the epigraph. So $f = phi_(e_0)$
  for some code $e_0$. Then
  $ e_0 in "dom"(f) <==> e_0 in.not T <==> phi_(e_0)(e_0) "diverges"
    <==> e_0 in.not "dom"(f), $
  a contradiction. This is Cantor's *diagonal argument*: $f$ differs from
  every $phi_e$ at the argument $e$. The result is due to Turing (1936),
  for his machines; Church reached an equivalent result the same year.
]

#corollary(title: "halting problem")[
  $"STOP"$ is not decidable.
]
#proof[
  $e in T <==> (e, e) in "STOP"$. A decision procedure for STOP would
  therefore decide $T$.
]

$"STOP"$ is nonetheless *semi-decidable*: running $U(e, x)$ confirms every
"yes" instance in finite time. What is impossible is to also confirm every
"no" instance.

== A survey of undecidable problems

Undecidability spreads from STOP by *reduction*. If deciding $B$ would
let us decide STOP, then $B$ is undecidable. The basic tool is the
following lemma.

#lemma(title: "s-m-n lemma")[
  There is a total computable function $s : NN^2 -> NN$ such that
  $phi_(s(e, y)) (x) = U_2 (e, y, x)$ for all $e$, $y$ and $x$, where $U_2$
  is the universal function for two-variable programs.
]
#proof[
  Given $e$ and $y$, write out the source text of the one-variable program
  ```c
  nat f(nat x) { return phi_e(y, x); }   /* y inlined */
  ```
  that is, program $e$ with its first argument fixed to the constant $y$,
  and let $s(e, y)$ be its Gödel number. Producing text and computing $g$
  always terminate.
]

#theorem(title: "Rice, 1953")[
  Let $cal(F)$ be a set of computable functions of one variable that is
  neither empty nor all of $cal(O)_1$. Then ${e : phi_e in cal(F)}$ is not
  decidable.
]
#proof[
  Without loss of generality $arrow.t in.not cal(F)$; otherwise pass to the
  complement. Pick $psi in cal(F)$. Using the s-m-n lemma, build from $e$
  the code $s(e)$ of the program
  "on input $x$: first run $phi_e (e)$, then return $psi(x)$". If
  $e in T$, then $phi_(s(e)) = psi in cal(F)$. Otherwise
  $phi_(s(e)) = arrow.t in.not cal(F)$. A decision procedure for $cal(F)$
  would therefore decide $T$.
]

Rice's theorem says that *every* non-trivial property of what a program
computes is undecidable: a property of its behaviour, that is, not of its
text. Consequently none of the following questions about an
arbitrary program $e$ has an algorithmic answer:

- Does $phi_e$ halt on *every* input (totality)?
- Does $phi_e$ halt on input 0? Is $phi_e$ the empty function?
- Do $e$ and $e'$ compute the same function (program equivalence)?
- Does $phi_e$ ever output 1?

Undecidable problems also appear far from programming:

- *Hilbert's tenth problem.* Does a polynomial equation with integer
  coefficients have a solution in integers? It is undecidable
  (Matiyasevich, Robinson, Davis and Putnam, 1970). Contrast the corollary
  of Bézout's theorem (@sec:nat): *linear* equations $a X + b Y = c$ are decided by a gcd.
- *Post's correspondence problem* (Post, 1946). Given pairs of words
  $(u_1, v_1), dots, (u_k, v_k)$, is there a sequence of indices with
  $u_(i_1) dots u_(i_m) = v_(i_1) dots v_(i_m)$?
- *Word problems.* Given a finite string-rewriting system
  (@sec:rewrite) whose rules may be applied in both directions, can one
  word be transformed into another? This is undecidable (Post and Markov,
  1947). Even for finitely presented *groups*, a much more special case,
  equality of words is undecidable (Novikov, 1955; Boone, 1958).
  Termination of rewriting systems is undecidable too.
- *Tiling.* Does a finite set of Wang tiles tile the plane (Berger,
  1966)?

In practice, verification tools sidestep Rice's theorem. They either
analyse a restricted class of programs, or accept "don't know" as a third
answer, or ask the programmer for help. Sound static analysers built on
abstract interpretation (Astrée proved the absence of run-time errors in
Airbus flight software) may raise false alarms but never miss a real
error. Proof assistants and verifiers such as Coq/Rocq, Lean and Frama-C
require the programmer to supply invariants of the kind used throughout
these notes.

== Exercises

*Problems.*
#exercise-list(ex5.pr)
