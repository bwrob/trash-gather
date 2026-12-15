# Introduction to Computer Science with Examples in C (English edition)

An English rewrite of the Polish lecture notes *Wstęp do informatyki
z przykładami w języku C* by Jacek Cichoń and Przemysław Kobylański (WPPT,
Wrocław University of Science and Technology, 2010).
Original: <https://cs.pwr.edu.pl/cichon/Materialy/IntroInfo.pdf>.

## Outputs (`out/`)

| File                                      | Target                          |
| :---------------------------------------- | :------------------------------ |
| `cichon_2010_intro_informatics_a4.pdf`    | A4 print layout                 |
| `cichon_2010_intro_informatics_phone.pdf` | 105 × 210 mm, large smartphones |
| `cichon_2010_intro_informatics.epub`      | EPUB 3, reflowable (MathML+SVG) |

## Changes from the original

- Translated and modernised to ISO C17 (`bool`, `size_t`,
  `<stdint.h>`, `const`, C99 declarations), with notes on C23.
- Every listing is a real file in `code/`, compiled with
  `-std=c17 -Wall -Wextra -pedantic -Werror`.
- Errors corrected: signed overflow is undefined behaviour (not
  wrap-around), `1 << 31`, the `x++`/`++x` description, the
  Celsius/Fahrenheit formula, the comparison-sort lower bound, the IEEE
  bit pattern of `1.0`, definition by cases for partial functions, and
  several listings that did not compile.
- Deepened: stable quadratic formula, IEEE special values, Kahan
  summation, Welford's variance (exercise), Lamé's theorem, edit
  distance, quicksort pitfalls, adaptive merge sorts, regex engines,
  Church–Turing thesis, and pointers to current results.
- Narrative, explanatory prose that motivates each topic, with a boxed
  summary at the start of every section.
- Appendix with worked, fully explained solutions to all exercises and
  problems. Both the
  chapters and the appendix render them from `chapters/exercises.typ`.
- Unfinished sections completed: dynamic programming (4.4), finite
  automata (4.6), rewriting systems (4.7), the universal function (5.3),
  and the survey of undecidable problems (5.5).

## Layout

```text
main.typ        title page, preface, outline, bibliography
template.typ    styles for all three targets (switch: --input format=...)
chapters/       ch1.typ ... ch5.typ, exercises.typ (statements + solutions),
                solutions.typ (appendix)
code/           C listings included verbatim
refs.yml        bibliography (Hayagriva)
build.py        builds out/ (stdlib-only Python)
```

## Building

Requires `typst` >= 0.15 (HTML export with MathML). Packages
(`@preview/fletcher`) are fetched on first build. Python >= 3.11.
Headings and code use Noto Sans / Noto Sans Mono; on systems without them
Typst falls back, and the phone code-width tuning may shift.

```sh
uv run python build.py            # all three outputs
uv run python build.py --check-c  # also compile-check code/*.c
```

The EPUB is produced from Typst's experimental HTML export. `build.py`
re-serialises it as XHTML, splits it into chapters, and packages it as
EPUB 3.

The A4 PDF is linked into `resources/cichon_2010_intro_informatics.pdf` and
registered in `resources/references.bib` so it is indexed by the literature RAG.
