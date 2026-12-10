// Shared styling for the three targets of this book.
//
//   typst compile main.typ --input format=a4             (A4 PDF)
//   typst compile main.typ --input format=phone          (phone PDF)
//   typst compile main.typ --features html --format html --input format=epub
//
// The EPUB build branches on `is-epub`: Typst's HTML export ignores fills,
// strokes and page geometry, so every boxed element is emitted as a
// classed <div> and styled by epub.css instead.

#import "@preview/fletcher:0.5.8" as fletcher: diagram, edge, node

#let format = sys.inputs.at("format", default: "a4")
#let is-epub = format == "epub"
#let is-phone = format == "phone"

// --- fonts --------------------------------------------------------------
#let mono = ("Noto Sans Mono", "DejaVu Sans Mono")
#let sans-font = "Noto Sans"

// --- palette ------------------------------------------------------------
#let c-def = rgb("#1d5c8c")
#let c-thm = rgb("#6b3fa0")
#let c-ex = rgb("#2b7a4b")
#let c-warn = rgb("#b0452b")
#let c-note = rgb("#8a6d1d")
#let c-code-bg = rgb("#f6f8fa")
#let c-code-border = rgb("#d8dee4")
#let c-muted = rgb("#57606a")

#let html-div(class, body) = html.elem("div", attrs: (class: class), body)
#let html-span(class, body) = html.elem("span", attrs: (class: class), body)

// --- numbered environments ----------------------------------------------
#let env-counter = counter("env")

#let env-kinds = (
  definition: ("Definition", c-def),
  theorem: ("Theorem", c-thm),
  lemma: ("Lemma", c-thm),
  corollary: ("Corollary", c-thm),
  example: ("Example", c-ex),
)

#let env(kind, title: none, body) = {
  let (label, color) = env-kinds.at(kind)
  env-counter.step()
  context {
    let ch = counter(heading).get().first()
    let n = env-counter.get().first()
    let head = [#label #ch.#n#if title != none [ (#title)].]
    if is-epub {
      html-div("env " + kind)[#html-span("env-head", strong(head)) #body]
    } else {
      block(
        width: 100%,
        breakable: true,
        inset: (left: 9pt, right: 8pt, y: 7pt),
        fill: color.lighten(95%),
        stroke: (left: 2.2pt + color),
        radius: (right: 3pt),
      )[#text(fill: color.darken(15%), weight: "bold", head) #body]
    }
  }
}

#let definition = env.with("definition")
#let theorem = env.with("theorem")
#let lemma = env.with("lemma")
#let corollary = env.with("corollary")
#let example = env.with("example")

#let proof(body) = {
  if is-epub {
    html-div("proof")[_Proof._ #body ∎]
  } else {
    block(width: 100%, breakable: true, inset: (left: 9pt))[
      _Proof._ #body #h(1fr) $square$
    ]
  }
}

// --- call-outs (unnumbered) ----------------------------------------------
#let callout-kinds = (
  note: ("Note", c-note),
  pitfall: ("Pitfall", c-warn),
  c17: ("ISO C17", c-def),
  c23: ("C23", c-def),
  new: ("New in this edition", c-ex),
  aside: ("Aside", c-muted),
  summary: ("In this section", c-thm),
)

#let callout(kind, body) = {
  let (label, color) = callout-kinds.at(kind)
  if is-epub {
    html-div("callout " + kind)[#html-span("callout-head", strong(label)) #body]
  } else {
    block(
      width: 100%,
      breakable: true,
      inset: 8pt,
      radius: 3pt,
      fill: color.lighten(93%),
      stroke: 0.6pt + color.lighten(40%),
    )[#text(fill: color.darken(10%), weight: "bold", size: 0.85em, upper(label)) \ #body]
  }
}

#let note = callout.with("note")
#let pitfall = callout.with("pitfall")
#let c17 = callout.with("c17")
#let c23 = callout.with("c23")
#let new = callout.with("new")
#let aside = callout.with("aside")
#let summary = callout.with("summary")

// --- exercises ----------------------------------------------------------
// Each exercise is a dictionary (q: statement, a: solution), defined once in
// chapters/exercises.typ. Chapters list the statements; the Solutions
// appendix repeats each statement and adds its solution.
#let exercise-list(items) = enum(..items.map(it => it.q))

#let solution-list(items) = enum(..items.map(it => {
  if is-epub {
    html-div("exq", it.q)
    html-div("exa", it.a)
  } else {
    block(
      width: 100%,
      breakable: true,
      inset: (left: 6pt, y: 3pt),
      stroke: (left: 1.2pt + c-muted.lighten(50%)),
      text(fill: c-muted, it.q),
    )
    block(width: 100%, breakable: true, above: 0.5em, below: 1em, it.a)
  }
}))

// --- code ---------------------------------------------------------------
// Listings live in code/*.c so that every one of them is compile-checked.
#let listing(file) = {
  let src = read("code/" + file).trim(at: end)
  if is-epub {
    html-div("listing")[
      #html-div("listing-name", file)
      #raw(src, lang: "c", block: true)
    ]
  } else {
    block(
      width: 100%,
      breakable: true,
      fill: c-code-bg,
      stroke: 0.6pt + c-code-border,
      radius: 4pt,
      inset: if is-phone { (x: 5pt, top: 3pt, bottom: 6pt) } else { (x: 9pt, top: 4pt, bottom: 8pt) },
    )[
      #block(below: 4pt, width: 100%, align(right, text(
        size: 6pt,
        fill: c-muted,
        font: mono,
        file,
      )))
      #raw(src, lang: "c", block: true)
    ]
  }
}

#let centered(body) = if is-epub { body } else { align(center, body) }

// --- diagrams -----------------------------------------------------------
// In HTML a diagram is rasterised to inline SVG with html.frame.
#let fig(body, caption: none) = {
  let content = if is-epub { html.frame(body) } else { body }
  figure(content, caption: caption, kind: image)
}

// Byte/bit field diagram: cells = ((label, width-in-units), ...).
#let fields(cells, unit: 1.6em, fill-colors: none) = {
  let cols = cells.map(c => c.at(1) * unit)
  table(
    columns: cols,
    align: center + horizon,
    inset: (x: 2pt, y: 5pt),
    stroke: 0.6pt + c-muted,
    fill: (x, _) => if fill-colors == none { none } else { fill-colors.at(x) },
    ..cells.map(c => text(size: 0.8em, c.at(0))),
  )
}

// --- whole-document setup -------------------------------------------------
#let book(title: "", subtitle: "", body) = {
  set document(title: title, author: ("Jacek Cichoń", "Przemysław Kobylański"))
  set text(lang: "en")
  set heading(numbering: "1.1", supplement: [§])
  show heading.where(level: 1): it => {
    env-counter.update(0)
    counter(figure.where(kind: image)).update(0)
    counter(figure.where(kind: table)).update(0)
    it
  }
  set figure(numbering: n => context [#counter(heading).get().first().#n])
  set math.equation(numbering: none)

  if is-epub {
    body
    return
  }

  // ----- paged targets -----
  let (page-w, page-h, margins, base) = if is-phone {
    (105mm, 210mm, (x: 6mm, top: 9mm, bottom: 10mm), 9.6pt)
  } else {
    (210mm, 297mm, (inside: 27mm, outside: 25mm, top: 27mm, bottom: 25mm), 10.8pt)
  }

  set page(
    width: page-w,
    height: page-h,
    margin: margins,
    numbering: "1",
    header: context {
      let p = here().page()
      let starts = query(heading.where(level: 1)).filter(h => h.location().page() == p)
      let before = query(selector(heading.where(level: 1)).before(here()))
      if starts.len() == 0 and before.len() > 0 and not is-phone {
        set text(size: 8pt, fill: c-muted)
        let hd = before.last()
        [#counter(heading).at(hd.location()).first() #h(0.6em) #hd.body #h(1fr) #p]
        v(-6pt)
        line(length: 100%, stroke: 0.4pt + c-code-border)
      }
    },
    footer: context {
      if is-phone {
        align(center, text(size: 7pt, fill: c-muted, counter(page).display()))
      } else {
        let p = here().page()
        let starts = query(heading.where(level: 1)).filter(h => h.location().page() == p)
        if starts.len() > 0 { align(center, text(size: 8pt, fill: c-muted, str(p))) }
      }
    },
  )

  set text(font: ("Libertinus Serif", "New Computer Modern"), size: base)
  set par(justify: true, leading: 0.62em, spacing: 0.95em)
  show math.equation: set text(font: "New Computer Modern Math")
  set list(indent: 0.6em)
  set enum(indent: 0.6em)
  show raw: set text(font: mono, size: if is-phone { 0.86em } else { 0.84em })
  show raw.where(block: false): it => box(
    fill: c-code-bg,
    inset: (x: 2pt),
    outset: (y: 2pt),
    radius: 2pt,
    it,
  )
  show raw.where(block: true): set par(justify: false)
  show raw.where(block: true): set text(size: if is-phone { 6.9pt } else { 8.6pt })
  show link: set text(fill: c-def)
  set table(stroke: 0.5pt + c-code-border, inset: 5pt)
  show table.cell.where(y: 0): set text(weight: "bold")
  show figure.caption: set text(size: 0.88em, fill: c-muted)
  show figure: set block(breakable: false)

  let sans = sans-font
  show heading: set text(font: sans, fill: c-def.darken(30%))
  show heading.where(level: 1): it => {
    env-counter.update(0)
    counter(figure.where(kind: image)).update(0)
    counter(figure.where(kind: table)).update(0)
    pagebreak(weak: true)
    v(if is-phone { 6mm } else { 22mm })
    if it.numbering != none {
      text(size: if is-phone { 10pt } else { 12pt }, fill: c-muted, weight: "regular", tracking: 0.08em, [CHAPTER #counter(heading).display("1")])
      v(2pt)
    }
    text(size: if is-phone { 17pt } else { 24pt }, weight: "bold", it.body)
    v(if is-phone { 5mm } else { 10mm })
  }
  show heading.where(level: 2): set text(size: if is-phone { 12pt } else { 13.5pt })
  show heading.where(level: 2): set block(above: 1.6em, below: 0.8em)
  show heading.where(level: 3): set text(size: if is-phone { 10.5pt } else { 11pt })

  body
}
