#import "../template.typ": *
#import "exercises.typ": ex5

= Limits of Computability <ch:limits>

#centered[```c
if (n_in_T(n)) for (;;) ; else return 0;  /* ? */
```]

Every chapter so far has been optimistic. We met problems and solved
them, sometimes slowly, sometimes with surprising speed, but always
eventually. It is natural to assume that this is how things always are:
that every precisely stated problem has an algorithm, and that the only
question is how efficient it can be made.

This chapter shows that the assumption is false. It goes to the edge of
computer science. We find natural problems that *no* algorithm solves,
however much time and memory it is given. The most famous of them is the
question whether a given program halts, a question every programmer has
wished a tool could answer. The argument is short, but it needs
precision about what "algorithm" and "solve" mean, so we begin by setting
up a model. Sipser @sipser is a standard modern reference.

To abstract away from hardware limits we work on an idealised machine.
Its language $C_NN$ is a fragment of C with a single type, `nat`, whose
values are natural numbers of *unbounded* size. We assume that division by
zero yields 0, so that every operation is total. The only source of
non-termination is then a loop that never exits. This removes every
excuse: a $C_NN$ program never runs out of memory and never overflows. If
it cannot solve a problem, no real computer can.

Is $C_NN$ perhaps too weak a model, so that our impossibility results say
more about it than about computation? No. The choice of model does not
matter. Turing machines, Church's $lambda$-calculus, Gödel–Kleene
recursive functions and $C_NN$ all compute exactly the same partial
functions. The *Church–Turing thesis* asserts that these capture every
function computable by an effective procedure at all. It is a thesis, not
a theorem, because "effective procedure" is an informal notion; but no
counterexample has ever been found.

== Computable functions

#summary[
  - Programs compute *partial* functions: they may run forever.
  - Divergence is the program's way of saying "undefined".
  - Composing computable functions gives computable functions.
]

What does it mean for a program to compute a function? The answer must
account for a fact we have taken for granted: programs may run forever.
A program does not always give an answer, so the functions it computes
need not be defined everywhere. We write $f : NN^n harpoon NN$ for a
*partial* function: its domain $"dom"(f)$ may be a proper subset of
$NN^n$. To keep the setting uniform, we fix the shape of the programs we
consider. A *$C_n$-program* is a $C_NN$ program of the form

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

The second clause is the unusual one. A program is not allowed to print
an error message where the function is undefined; it must run forever.
This may seem artificial, but it is what makes the theory clean: a
program's behaviour on every input is then exactly described by one
partial function.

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

Computable functions can be combined into new ones. The most basic
combination is substitution, and it behaves exactly as one would hope:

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

#summary[
  - A set is decidable if a program always halts with the right yes/no.
  - Decidable sets are closed under intersection, union and complement.
  - Definition by cases must evaluate only the selected branch.
]

Many questions in computing are yes/no questions: is this number prime,
is this string a valid program, does this graph contain a cycle? Each
such question defines a set, namely the set of inputs whose answer is
yes, and answering the question means deciding membership in the set.
The bridge between sets and functions is the following.

The *characteristic function* of $A subset.eq Omega$ is
$bb(1)_A (x) = 1$ for $x in A$ and $0$ otherwise. For
$Omega = {0, dots, n-1}$ it is precisely the bit map of @sec:binary.
Moreover $bb(1)_(A inter B) = min(bb(1)_A, bb(1)_B)$,
$bb(1)_(A union B) = max(bb(1)_A, bb(1)_B)$ and
$bb(1)_(A^c) = 1 - bb(1)_A$.

#definition[
  $A subset.eq NN^n$ is *decidable* if $bb(1)_A$ is computable. A
  characteristic function is total, so the deciding program halts on
  *every* input with the answer yes (1) or no (0).
]

The word "every" is the heart of the matter. A program that answers yes
correctly but sometimes runs forever instead of answering no does not
decide the set. We will see shortly that the gap between these two
situations is exactly where undecidability lives.

The set operations translate into simple arithmetic on characteristic
functions, so decidability is preserved by them:

#theorem[
  If $A, B subset.eq NN^n$ are decidable, so are $A inter B$, $A union B$
  and $NN^n without A$.
]
#proof[
  $min$, $max$ and $x |-> max(0, 1 - x)$ are computable. Apply the
  composition theorem to $bb(1)_A$ and $bb(1)_B$.
]

The next result looks equally routine, a program that branches on a
decidable condition, and it is the key tool for the proof of the halting
problem. It also illustrates how carefully partial functions must be
handled:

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

#summary[
  - Programs are finite texts, so they can be numbered (Gödel numbering).
  - $phi_e$ is the function computed by program number $e$.
  - One program, an interpreter, computes $phi_e (x)$ for every $e$ and $x$.
]

To reason about all programs at once, we need to treat programs as data:
to feed one program to another as input. Since our programs read natural
numbers, we must encode every program as a number. Any injective
encoding will do; here is a classical one.

A $C_NN$ program is a finite string of characters $p = c_1 dots c_N$. Let
$p_1 = 2, p_2 = 3, p_3 = 5, dots$ be the primes. The *Gödel number* of $p$
is

$ g(p) = product_(i=1)^N p_i^("ascii"(c_i)). $

The $i$-th character is stored in the exponent of the $i$-th prime. The
numbers are astronomically large, but that does not matter in $C_NN$. By
the Fundamental Theorem of Arithmetic, $g$ is injective, and from a
number $e$ we can algorithmically recover the program it codes, or detect
that it codes none. So we can *enumerate* all programs. Write $phi_e$ for
the function of one variable computed by the program with code $e$. If
$e$ is not the code of a compiling $C_1$-program, let $phi_e = arrow.t$.
Every computable function of one variable then appears in the list
$phi_0, phi_1, phi_2, dots$, typically many times.

The list contains every computable function. Can a single program
evaluate any function in the list, given its number?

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

This theorem is easy to take for granted, because we live with its
consequences every day. One fixed program computes *every* computable
function, given the code of the function as data. This is the idea of
the stored-program computer: the same hardware runs a word processor or a
compiler depending on which program it loads.

== The halting problem

#summary[
  - No program decides whether an arbitrary program halts.
  - The proof is a diagonal argument, as in Cantor's theorem.
  - Halting is semi-decidable: "yes" answers can always be confirmed.
]

The universal function can *run* any program. Can some program also
*predict* whether another program will halt, without running it forever?
Testing cannot answer that question, because no finite number of runs
covers all inputs, and a run that has not stopped yet may still stop
tomorrow. To make the question precise, define

$ "STOP" = {(e, x) in NN^2 : (e, x) in "dom"(U)} = {(e, x) : phi_e (x) "halts"}, $
$ T = {e in NN : (e, e) in "STOP"}. $

The set $T$ is the "diagonal" of STOP: the programs that halt when given
their own number as input. Feeding a program its own code may seem
strange, but it is perfectly legitimate, and it is the key to the proof.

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

It helps to picture the argument. Imagine an infinite table whose row
$e$ lists the behaviour of $phi_e$ on the inputs $0, 1, 2, dots$. The
function $f$ is built to *disagree with the diagonal*: on input $e$, it
halts exactly when $phi_e (e)$ does not. So $f$ differs from every row,
and cannot be in the table. But the table contains every computable
function. Hence $f$ is not computable, and since $f$ was built from a
decider for $T$, no such decider exists.

The epigraph of the chapter is this $f$, written in C: a program that
asks a hypothetical oracle about itself and then does the opposite. The
general halting problem is at least as hard as its diagonal:

#corollary(title: "halting problem")[
  $"STOP"$ is not decidable.
]
#proof[
  $e in T <==> (e, e) in "STOP"$. A decision procedure for STOP would
  therefore decide $T$.
]

It is important to see exactly what is impossible. $"STOP"$ is
nonetheless *semi-decidable*: running $U(e, x)$ confirms every "yes"
instance in finite time. What is impossible is to also confirm every
"no" instance. We can always discover that a program halts, by waiting;
we cannot always discover that it never will.

== A survey of undecidable problems

#summary[
  - Undecidability spreads by reduction from the halting problem.
  - Rice: every non-trivial property of program *behaviour* is undecidable.
  - Undecidable problems arise in number theory, algebra and geometry too.
]

The halting problem is only the beginning. Once we have one undecidable
problem, we can prove others undecidable without new diagonal arguments.
Undecidability spreads from STOP by *reduction*. If deciding $B$ would
let us decide STOP, then $B$ is undecidable. To build reductions we need
to manufacture programs from other programs, algorithmically. The basic
tool is the following lemma, which says that fixing an input of a
program is a computable operation on program codes.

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

With this lemma, a single argument disposes of almost every question one
might ask about what programs do:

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
text. Questions about the text, such as "does the program contain a
`while` loop?", are easy. Questions about what the program does are,
without exception, undecidable. Consequently none of the following
questions about an arbitrary program $e$ has an algorithmic answer:

- Does $phi_e$ halt on *every* input (totality)?
- Does $phi_e$ halt on input 0? Is $phi_e$ the empty function?
- Do $e$ and $e'$ compute the same function (program equivalence)?
- Does $phi_e$ ever output 1?

The third item on the list deserves emphasis: there is no general
algorithm to check whether two programs are equivalent, so no compiler
can verify every optimisation it might wish to make, and no grader can
check every student solution automatically.

Undecidability is not confined to questions about programs. Through
reductions it reaches far into mathematics. Undecidable problems also
appear far from programming:

- *Hilbert's tenth problem.* Does a polynomial equation with integer
  coefficients have a solution in integers? It is undecidable
  (Matiyasevich, Robinson, Davis and Putnam, 1970). Contrast the corollary
  of Bézout's theorem (@sec:nat): *linear* equations $a X + b Y = c$ are
  decided by a gcd.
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

Does all this make program verification hopeless? Not at all; it only
rules out a *fully general* and *fully automatic* method. In practice,
verification tools sidestep Rice's theorem. They either analyse a
restricted class of programs, or accept "don't know" as a third answer,
or ask the programmer for help. Sound static analysers built on abstract
interpretation (Astrée proved the absence of run-time errors in Airbus
flight software) may raise false alarms but never miss a real error.
Proof assistants and verifiers such as Coq/Rocq, Lean and Frama-C require
the programmer to supply invariants of the kind used throughout these
notes. The loop invariants and variants of Chapter 2 are not merely a
teaching device: they are exactly the extra information that turns an
undecidable question into a checkable proof.

== Exercises

#summary[
  The problems below go deeper. Worked solutions are in the
  appendix.
]

*Problems.*
#exercise-list(ex5.pr)
