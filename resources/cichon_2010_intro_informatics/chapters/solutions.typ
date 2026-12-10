#import "../template.typ": *
#import "exercises.typ": ex1, ex2, ex3, ex4, ex5

#heading(numbering: none, outlined: true)[Solutions]

Each exercise is repeated in grey, followed by a terse solution: enough to
check an answer or get unstuck, not a substitute for writing the program.

#let chapter-solutions(title, ex) = {
  heading(level: 2, numbering: none, outlined: false, title)
  if ex.ex.len() > 0 {
    [*Exercises.*]
    solution-list(ex.ex)
  }
  [*Problems.*]
  solution-list(ex.pr)
}

#chapter-solutions([Chapter 1: A Tour of C], ex1)
#chapter-solutions([Chapter 2: Algorithms, Algorithms], ex2)
#chapter-solutions([Chapter 3: Bits, Bytes, Numbers], ex3)
#chapter-solutions([Chapter 4: Basic Methods], ex4)
#chapter-solutions([Chapter 5: Limits of Computability], ex5)
