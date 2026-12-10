#!/usr/bin/env python3
"""Build the lecture notes: A4 PDF, phone PDF and EPUB 3 from one Typst source.

Usage:  python3 build.py [--check-c]

Requires `typst` (>= 0.15, for HTML export with MathML) on PATH.
`--check-c` also compiles every listing in code/ with
`cc -std=c17 -Wall -Wextra -pedantic -Werror`.

The EPUB is produced from Typst's HTML export (MathML for formulas, inline
SVG for diagrams): the single HTML file is parsed with the standard library,
re-serialised as XHTML, split into one file per chapter, and packaged
together with the OPF package document and the navigation document.
"""

from __future__ import annotations

import datetime as dt
import html
import re
import subprocess
import sys
import tempfile
import uuid
import zipfile
from dataclasses import dataclass, field
from html.parser import HTMLParser
from pathlib import Path

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "out"
STEM = "cichon_2010_intro_informatics"
TITLE = "Introduction to Computer Science with Examples in C"
AUTHORS = ("Jacek Cichoń", "Przemysław Kobylański")

VOID = {
    "area",
    "base",
    "br",
    "col",
    "embed",
    "hr",
    "img",
    "input",
    "link",
    "meta",
    "source",
    "track",
    "wbr",
}
# HTMLParser lower-cases names; SVG is case-sensitive in XML.
SVG_CASE = {
    n.lower(): n
    for n in [
        "viewBox",
        "preserveAspectRatio",
        "clipPath",
        "clipPathUnits",
        "linearGradient",
        "radialGradient",
        "gradientUnits",
        "gradientTransform",
        "patternUnits",
        "patternTransform",
        "foreignObject",
        "textPath",
        "markerWidth",
        "markerHeight",
        "markerUnits",
        "refX",
        "refY",
        "maskUnits",
    ]
}
NS_MATHML = "http://www.w3.org/1998/Math/MathML"
NS_SVG = "http://www.w3.org/2000/svg"

EPUB_CSS = """
body { font-family: serif; line-height: 1.5; margin: 0 4%; }
h1, h2, h3, h4 { font-family: sans-serif; color: #163f60; line-height: 1.25; }
h2 { font-size: 1.6em; margin-top: 1.2em; }
pre { white-space: pre-wrap; font-size: 0.82em; margin: 0; }
code, pre { font-family: monospace; font-variant-ligatures: none;
             font-feature-settings: "liga" 0, "calt" 0; }
p code, li code, td code { background: #f6f8fa; padding: 0 0.15em; border-radius: 2px; }
.listing { background: #f6f8fa; border: 1px solid #d8dee4; border-radius: 4px;
           padding: 0.3em 0.6em 0.5em; margin: 0.8em 0; }
.listing-name { text-align: right; font-family: monospace; font-size: 0.7em; color: #57606a; }
.env, .callout { margin: 0.9em 0; padding: 0.4em 0.7em; border-radius: 0 4px 4px 0; }
.env { border-left: 3px solid #1d5c8c; background: #f2f6fa; }
.env.theorem, .env.lemma, .env.corollary { border-left-color: #6b3fa0; background: #f6f2fa; }
.env.example { border-left-color: #2b7a4b; background: #f1f8f3; }
.env-head { margin-right: 0.3em; }
.callout { border: 1px solid #d8c8a0; background: #fbf8ef; border-radius: 4px; }
.callout.pitfall { border-color: #e0b0a4; background: #fcf3f1; }
.callout.c17, .callout.c23 { border-color: #a9c3da; background: #f2f6fa; }
.callout.new { border-color: #a8cfb6; background: #f1f8f3; }
.callout.summary { border-color: #c4b2dc; background: #f7f3fb; }
.callout-head { display: block; font-family: sans-serif; font-size: 0.8em;
                text-transform: uppercase; letter-spacing: 0.05em; }
.proof { margin: 0.6em 0 0.9em 0.8em; }
.exq { color: #57606a; border-left: 2px solid #c0c6cc; padding-left: 0.5em; }
.exa { margin: 0.4em 0 1em; }
figure { margin: 1em 0; text-align: center; }
figure svg { max-width: 100%; height: auto; }
figcaption { font-size: 0.85em; color: #57606a; }
table { border-collapse: collapse; margin: 0.8em auto; font-size: 0.9em; }
td, th { border: 1px solid #d8dee4; padding: 0.2em 0.5em; }
math[display="block"] { margin: 0.6em 0; }
.titlepage { margin-top: 30%; }
.booktitle { font-family: sans-serif; font-size: 2em; font-weight: bold; color: #163f60; }
.booksubtitle { font-family: sans-serif; font-size: 1.3em; color: #57606a; }
.authors { margin-top: 3em; }
.edition { color: #57606a; font-size: 0.9em; }
"""


# --------------------------------------------------------------------------
# Minimal DOM built with html.parser
# --------------------------------------------------------------------------
@dataclass
class Element:
    tag: str
    attrs: dict[str, str] = field(default_factory=dict)
    children: list[Element | str] = field(default_factory=list)

    def iter(self) -> list[Element]:
        out: list[Element] = [self]
        for c in self.children:
            if isinstance(c, Element):
                out.extend(c.iter())
        return out

    def text(self) -> str:
        return "".join(c if isinstance(c, str) else c.text() for c in self.children)


class TreeBuilder(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.root = Element("#root")
        self.stack: list[Element] = [self.root]
        self.svg_depth = 0

    def _name(self, name: str) -> str:
        return SVG_CASE.get(name, name) if self.svg_depth else name

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        if tag == "svg":
            self.svg_depth += 1
        el = Element(self._name(tag), {self._name(k): (v or "") for k, v in attrs})
        self.stack[-1].children.append(el)
        if tag not in VOID:
            self.stack.append(el)

    def handle_startendtag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        self.handle_starttag(tag, attrs)
        if tag not in VOID:
            self.handle_endtag(tag)

    def handle_endtag(self, tag: str) -> None:
        name = self._name(tag)
        for i in range(len(self.stack) - 1, 0, -1):
            if self.stack[i].tag == name:
                del self.stack[i:]
                break
        if tag == "svg":
            self.svg_depth -= 1

    def handle_data(self, data: str) -> None:
        self.stack[-1].children.append(data)


def parse(source: str) -> Element:
    builder = TreeBuilder()
    builder.feed(source)
    builder.close()
    return builder.root


def find(el: Element, tag: str) -> Element:
    for e in el.iter():
        if e.tag == tag:
            return e
    raise LookupError(tag)


def serialise(node: Element | str, seen_ids: set[str]) -> str:
    if isinstance(node, str):
        return html.escape(node, quote=False)
    attrs = dict(node.attrs)
    if node.tag == "math":
        attrs.setdefault("xmlns", NS_MATHML)
    if node.tag == "svg":
        attrs.setdefault("xmlns", NS_SVG)
        attrs.pop("xmlns:h5", None)
    if "id" in attrs:
        if attrs["id"] in seen_ids:
            if node.tag == "symbol":  # identical glyph already defined in this file
                return ""
            del attrs["id"]
        else:
            seen_ids.add(attrs["id"])
    rendered = "".join(f' {k}="{html.escape(v, quote=True)}"' for k, v in attrs.items())
    if node.tag in VOID:
        return f"<{node.tag}{rendered}/>"
    inner = "".join(serialise(c, seen_ids) for c in node.children)
    return f"<{node.tag}{rendered}>{inner}</{node.tag}>"


# --------------------------------------------------------------------------
# EPUB assembly
# --------------------------------------------------------------------------
@dataclass
class Chapter:
    file: str
    title: str
    nodes: list[Element | str]
    sections: list[tuple[str, str]] = field(default_factory=list)  # (id, title)


def is_chapter_start(node: Element | str) -> Element | None:
    if not isinstance(node, Element):
        return None
    if node.tag == "h2":
        return node
    if node.tag == "section" and node.children:
        first = next((c for c in node.children if isinstance(c, Element)), None)
        if first is not None and first.tag == "h2":
            return first
    return None


def split_chapters(body: Element) -> list[Chapter]:
    chapters = [Chapter("title.xhtml", "Title page", [])]
    for node in body.children:
        heading = is_chapter_start(node)
        if heading is not None:
            n = len(chapters)
            chapters.append(Chapter(f"ch{n:02d}.xhtml", heading.text().strip(), []))
        chapters[-1].nodes.append(node)
    counter = 0
    for ch in chapters:
        for node in ch.nodes:
            if not isinstance(node, Element):
                continue
            for el in node.iter():
                if el.tag in {"h2", "h3"}:
                    counter += 1
                    el.attrs.setdefault("id", f"sec-{counter}")
                    if el.tag == "h3":
                        ch.sections.append((el.attrs["id"], el.text().strip()))
    return chapters


def relink(chapters: list[Chapter]) -> None:
    owner: dict[str, str] = {}
    for ch in chapters:
        for node in ch.nodes:
            if isinstance(node, Element):
                for el in node.iter():
                    if "id" in el.attrs:
                        owner.setdefault(el.attrs["id"], ch.file)
    for ch in chapters:
        for node in ch.nodes:
            if isinstance(node, Element):
                for el in node.iter():
                    href = el.attrs.get("href", "")
                    if el.tag == "a" and href.startswith("#"):
                        target = owner.get(href[1:])
                        if target is not None and target != ch.file:
                            el.attrs["href"] = f"{target}{href}"


def xhtml_page(title: str, body: str) -> str:
    return (
        '<?xml version="1.0" encoding="utf-8"?>\n<!DOCTYPE html>\n'
        '<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops"'
        ' lang="en" xml:lang="en">\n'
        f'<head><meta charset="utf-8"/><title>{html.escape(title)}</title>'
        '<link rel="stylesheet" type="text/css" href="style.css"/></head>\n'
        f"<body>{body}</body>\n</html>\n"
    )


def nav_page(chapters: list[Chapter]) -> str:
    items = []
    for ch in chapters[1:]:
        sub = "".join(
            f'<li><a href="{ch.file}#{sid}">{html.escape(t)}</a></li>' for sid, t in ch.sections
        )
        sub_ol = f"<ol>{sub}</ol>" if sub else ""
        items.append(f'<li><a href="{ch.file}">{html.escape(ch.title)}</a>{sub_ol}</li>')
    body = f'<nav epub:type="toc" id="toc"><h1>Contents</h1><ol>{"".join(items)}</ol></nav>'
    return xhtml_page("Contents", body)


def package(chapters: list[Chapter], pages: dict[str, str], modified: str) -> str:
    book_id = uuid.uuid5(
        uuid.NAMESPACE_URL, "https://cs.pwr.edu.pl/cichon/Materialy/IntroInfo.pdf#en"
    )
    manifest = [
        '<item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>',
        '<item id="css" href="style.css" media-type="text/css"/>',
    ]
    spine = []
    for i, ch in enumerate(chapters):
        props = [p for p, tag in (("mathml", "<math"), ("svg", "<svg")) if tag in pages[ch.file]]
        prop_attr = f' properties="{" ".join(props)}"' if props else ""
        manifest.append(
            f'<item id="c{i}" href="{ch.file}" media-type="application/xhtml+xml"{prop_attr}/>'
        )
        spine.append(f'<itemref idref="c{i}"/>')
    creators = "".join(f"<dc:creator>{html.escape(a)}</dc:creator>" for a in AUTHORS)
    return (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<package xmlns="http://www.idpf.org/2007/opf" version="3.0"'
        ' unique-identifier="bookid" xml:lang="en">\n'
        '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">'
        f'<dc:identifier id="bookid">urn:uuid:{book_id}</dc:identifier>'
        f"<dc:title>{html.escape(TITLE)}</dc:title>{creators}<dc:language>en</dc:language>"
        f'<meta property="dcterms:modified">{modified}</meta></metadata>\n'
        f"<manifest>{''.join(manifest)}</manifest>\n<spine>{''.join(spine)}</spine>\n</package>\n"
    )


def build_epub(html_path: Path, epub_path: Path) -> None:
    root = parse(html_path.read_text(encoding="utf-8"))
    head, body = find(root, "head"), find(root, "body")
    typst_css = "\n".join(el.text() for el in head.iter() if el.tag == "style")
    chapters = split_chapters(body)
    relink(chapters)
    pages = {}
    for ch in chapters:
        seen: set[str] = set()
        pages[ch.file] = xhtml_page(ch.title, "".join(serialise(n, seen) for n in ch.nodes))
    modified = dt.datetime.now(dt.UTC).strftime("%Y-%m-%dT%H:%M:%SZ")
    container = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">'
        '<rootfiles><rootfile full-path="OEBPS/content.opf"'
        ' media-type="application/oebps-package+xml"/>'
        "</rootfiles></container>\n"
    )
    with zipfile.ZipFile(epub_path, "w") as z:
        z.writestr(
            zipfile.ZipInfo("mimetype"), "application/epub+zip", compress_type=zipfile.ZIP_STORED
        )
        deflate = zipfile.ZIP_DEFLATED
        z.writestr("META-INF/container.xml", container, compress_type=deflate)
        z.writestr("OEBPS/content.opf", package(chapters, pages, modified), compress_type=deflate)
        z.writestr("OEBPS/nav.xhtml", nav_page(chapters), compress_type=deflate)
        z.writestr("OEBPS/style.css", typst_css + "\n" + EPUB_CSS, compress_type=deflate)
        for name, text in pages.items():
            z.writestr(f"OEBPS/{name}", text, compress_type=deflate)


# --------------------------------------------------------------------------
def run(cmd: list[str]) -> None:
    print("$", " ".join(cmd))
    res = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    noise = re.compile(r"html export is under active development|^\s*=\s*hint:|^\s*$")
    diag = [ln for ln in res.stderr.splitlines() if not noise.search(ln)]
    if res.returncode != 0 or any(ln.startswith(("warning", "error")) for ln in diag):
        sys.stderr.write("\n".join(diag) + "\n")
    if res.returncode != 0:
        sys.exit(res.returncode)


def check_c() -> None:
    for src in sorted((ROOT / "code").glob("*.c")):
        run(
            [
                "cc",
                "-std=c17",
                "-Wall",
                "-Wextra",
                "-pedantic",
                "-Werror",
                "-c",
                str(src),
                "-o",
                "/dev/null",
            ]
        )


def main() -> None:
    if "--check-c" in sys.argv:
        check_c()
    OUT.mkdir(exist_ok=True)
    run(["typst", "compile", "main.typ", str(OUT / f"{STEM}_a4.pdf"), "--input", "format=a4"])
    run(["typst", "compile", "main.typ", str(OUT / f"{STEM}_phone.pdf"), "--input", "format=phone"])
    with tempfile.TemporaryDirectory() as tmp:
        html_path = Path(tmp) / "book.html"
        run(
            [
                "typst",
                "compile",
                "--features",
                "html",
                "--format",
                "html",
                "--input",
                "format=epub",
                "main.typ",
                str(html_path),
            ]
        )
        build_epub(html_path, OUT / f"{STEM}.epub")
    print("built:", *sorted(p.name for p in OUT.iterdir()))


if __name__ == "__main__":
    main()
