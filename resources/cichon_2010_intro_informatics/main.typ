#import "template.typ": *

#let title = "Introduction to Computer Science"
#let subtitle = "with Examples in C"

#show: book.with(title: title, subtitle: subtitle)

// ---------------------------------------------------------------- title
#if is-epub {
  html.elem("header", attrs: (class: "titlepage"))[
    #html.elem("p", attrs: (class: "booktitle"))[#title]
    #html.elem("p", attrs: (class: "booksubtitle"))[#subtitle]
    #html.elem("p", attrs: (class: "authors"))[after lecture notes by \ Jacek Cichoń and Przemysław Kobylański]
    #html.elem("p", attrs: (class: "edition"))[English edition, modernised to ISO C17. Original (Polish): #link("https://cs.pwr.edu.pl/cichon/Materialy/IntroInfo.pdf")[cs.pwr.edu.pl/cichon/Materialy/IntroInfo.pdf]]
  ]
} else {
  set page(header: none, footer: none, numbering: none)
  let big = if is-phone { 22pt } else { 34pt }
  v(1fr)
  set text(hyphenate: false)
  set par(justify: false)
  block(width: 100%, inset: (left: 12pt), stroke: (left: 4pt + c-def))[
    #text(font: sans-font, size: big, weight: "bold", fill: c-def.darken(30%), title) \
    #v(2pt)
    #text(font: sans-font, size: big * 0.62, fill: c-muted, subtitle)
  ]
  v(if is-phone { 10mm } else { 18mm })
  text(size: if is-phone { 11pt } else { 13pt })[
    after the lecture notes by \
    *Jacek Cichoń* and *Przemysław Kobylański* \
    #text(fill: c-muted, size: 0.85em)[Faculty of Fundamental Problems of Technology (WPPT), \ Wrocław University of Science and Technology, 2010]
  ]
  v(1.2fr)
  text(size: if is-phone { 8pt } else { 9pt }, fill: c-muted)[
    English edition, modernised to ISO C17. \
    Original (Polish): #link("https://cs.pwr.edu.pl/cichon/Materialy/IntroInfo.pdf")[`cs.pwr.edu.pl/cichon/Materialy/IntroInfo.pdf`]
  ]
  pagebreak()
}

// -------------------------------------------------------------- preface
#heading(numbering: none, outlined: true)[Preface]

This is an introduction to computer science understood as the science of
*algorithms*. That is a narrowing of the field, but algorithmics is its
core: it plays for computing the role that logic plays for mathematics
(Harel @harel). Hardware, operating systems and file systems are out of
scope. Algorithms are written in C, yet this is not a C textbook; the
standard companions are Kernighan & Ritchie @kr and, for the modern
language, Gustedt @gustedt.

Programming, like swimming, cannot be learnt from a book alone. Type in
the programs, break them, and write many more of your own.

#new[
  This edition is an English rewrite of the 2010 Polish notes. Beyond
  translation it:
  - *explains* the material in narrative form, motivating each topic
    before it is formalised, and opens every section with a boxed summary
    of its main points;
  - *modernises the code* to ISO C17 (`bool`, `size_t`, `const`,
    `<stdint.h>`, declarations in `for`), notes what C23 changes, and
    makes every listing a real `.c` file compiled with
    `-std=c17 -Wall -Wextra -pedantic -Werror` and tested on its edge
    cases under the address and undefined-behaviour sanitizers;
  - *corrects* a number of errors in the original: undefined behaviour of
    signed overflow (§3.3), `1 << 31` (§3.1), the `x++`/`++x` description
    (§1.5), the comparison-sorting lower bound (§4.3), the IEEE exponent
    pattern of $1.0$ (§3.4), several non-compiling listings, and others;
  - *completes* sections that were unfinished: dynamic programming (§4.4),
    finite automata (§4.6), rewriting systems (§4.7), the universal
    function, Rice's theorem and the survey of undecidable problems
    (§5.3–§5.5);
  - *adds* diagrams, and deepens existing topics: a numerically stable
    quadratic formula, IEEE special values, Kahan summation, Welford's
    variance, Lamé's bound for Euclid, edit distance, an overflow-safe
    binary search, the quicksort the original announced, and pointers to
    current results (AKS, Harvey–van der Hoeven, Backurs–Indyk) and
    practice (Timsort, introsort, regex engines, static analysis);
  - *adds* an appendix with worked, fully explained solutions to every
    exercise and problem, each statement repeated.
]

#if not is-epub {
  pagebreak(weak: true)
  outline(depth: 2, indent: auto)
}

#include "chapters/ch1.typ"
#include "chapters/ch2.typ"
#include "chapters/ch3.typ"
#include "chapters/ch4.typ"
#include "chapters/ch5.typ"
#include "chapters/solutions.typ"

#bibliography("refs.yml", title: "Bibliography", style: "ieee")
