#!/usr/bin/env python3
"""Export every guide in dist/ as Markdown and PDF, next to its page.

Run after the Typst build (build.sh does it):  python3 export.py dist

  dist/<slug>.html  (a guide's front page holds the whole guide)
    -> dist/<slug>.md   readable Markdown: maths as Unicode, diagrams kept as inline SVG
    -> dist/<slug>.pdf  the page printed by headless Chrome/Chromium (print styles in theme.css)

Standard library only. The PDF step is skipped, with a message, when no Chrome/Chromium is found.
Shared with ~/code/blog: keep both copies identical.
"""
import html
import os
import re
import shutil
import subprocess
import sys
import threading
import unicodedata
from urllib.parse import urljoin
from functools import partial
from html.parser import HTMLParser
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

BASE_URL = ""  # set in main(): the page's public URL, for absolute image links
VOID = {"br", "hr", "img", "meta", "link", "input", "source", "wbr", "col"}
# Parts of the page that are site chrome, not article text.
SKIP_CLASSES = {"read-meter", "flow-chapter-end", "export-links", "read-mark", "toc-legend", "sheet-btn", "top-pill", "side"}


class Node:
    def __init__(self, tag, attrs=None, parent=None):
        self.tag, self.attrs, self.parent, self.kids = tag, dict(attrs or {}), parent, []

    @property
    def classes(self):
        return set(self.attrs.get("class", "").split())

    def find(self, tag):
        for k in self.kids:
            if isinstance(k, Node):
                if k.tag == tag:
                    return k
                hit = k.find(tag)
                if hit:
                    return hit
        return None


class TreeBuilder(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.root = Node("root")
        self.cur = self.root

    def handle_starttag(self, tag, attrs):
        n = Node(tag, attrs, self.cur)
        self.cur.kids.append(n)
        if tag not in VOID:
            self.cur = n

    def handle_startendtag(self, tag, attrs):
        self.cur.kids.append(Node(tag, attrs, self.cur))

    def handle_endtag(self, tag):
        n = self.cur
        while n is not self.root and n.tag != tag:
            n = n.parent
        if n is not self.root:
            self.cur = n.parent

    def handle_data(self, data):
        self.cur.kids.append(data)


def parse(text):
    b = TreeBuilder()
    b.feed(text)
    return b.root


def skipped(n):
    if n.tag in {"script", "style", "nav", "button", "footer"}:
        return True
    if n.tag == "header" and "post-header" not in n.classes:
        return True
    return bool(n.classes & SKIP_CLASSES)


def raw(n):
    """Serialise a node back to HTML (used for inline SVG diagrams)."""
    if isinstance(n, str):
        return html.escape(n, quote=False)
    attrs = "".join(f' {k}="{html.escape(v or "", quote=True)}"' for k, v in n.attrs.items())
    if n.tag in VOID:
        return f"<{n.tag}{attrs}>"
    return f"<{n.tag}{attrs}>" + "".join(raw(k) for k in n.kids) + f"</{n.tag}>"


# ---------- MathML -> readable Unicode ----------
def math(n):
    if isinstance(n, str):
        return n.strip()
    t, k = n.tag, [c for c in n.kids if not (isinstance(c, str) and not c.strip())]
    m = [math(c) for c in k]

    def grp(s):
        return s if len(s) <= 1 or re.fullmatch(r"[\w.]+", s) else f"({s})"

    if t in ("msub",) and len(m) == 2:
        return f"{m[0]}_{grp(m[1])}" + (" " if m[0] in "∑∏∫" else "")
    if t in ("msup",) and len(m) == 2:
        return f"{m[0]}^{grp(m[1])}"
    big = " " if m and m[0] in "∑∏∫∮⋃⋂" else ""
    if t in ("msubsup", "munderover") and len(m) == 3:
        return f"{m[0]}_{grp(m[1])}^{grp(m[2])}{big}"
    if t == "munder" and len(m) == 2:
        return f"{m[0]}_{grp(m[1])}{big}"
    if t == "mover" and len(m) == 2:
        accents = {"^": "\u0302", "ˆ": "\u0302", "~": "\u0303", "˜": "\u0303", "¯": "\u0304", "‾": "\u0304", "→": "\u20d7"}
        return m[0] + accents[m[1]] if m[1] in accents and len(m[0]) == 1 else f"{m[0]}^{grp(m[1])}"
    if t == "mfrac" and len(m) == 2:
        return f"{grp(m[0])} / {grp(m[1])}"
    if t == "msqrt":
        return f"√({''.join(m)})"
    if t == "mroot" and len(m) == 2:
        return f"{m[1]}√({m[0]})"
    if t == "mtable":
        return "; ".join(m)
    if t == "mtr":
        return "  ".join(m)
    if t == "mo":
        s = "".join(m)
        return f" {s} " if s in "=<>≤≥≈≠→←⇒+−×·∈" and s else s
    if t == "mtext":
        return "".join(m)
    out = "".join(m)
    return re.sub(r"\s{2,}", " ", out)


# ---------- HTML -> Markdown ----------
def inline(n):
    if isinstance(n, str):
        return re.sub(r"\s+", " ", n)
    if skipped(n):
        return ""
    t = n.tag
    if t == "math":
        s = unicodedata.normalize("NFKC", math(n)).strip()
        return f"`{s}`" if s else ""
    if t == "br":
        return "  \n"
    if t == "svg":
        return ""
    body = "".join(inline(k) for k in n.kids)
    if t in ("strong", "b"):
        return f"**{body.strip()}**" if body.strip() else ""
    if t in ("em", "i"):
        return f"*{body.strip()}*" if body.strip() else ""
    if t == "code":
        return f"`{body}`"
    if t == "a":
        href = n.attrs.get("href", "")
        return f"[{body}]({href})" if href and not href.startswith("#") else body
    if t == "img":
        return f"![{n.attrs.get('alt', '')}]({urljoin(BASE_URL, n.attrs.get('src', ''))})"
    return body


def cell(n):
    return inline(n).strip().replace("|", "\\|").replace("\n", " ")


def table(n):
    rows = []
    for tr in walk(n, "tr"):
        rows.append([cell(c) for c in tr.kids if isinstance(c, Node) and c.tag in ("td", "th")])
    if not rows:
        return ""
    w = max(len(r) for r in rows)
    rows = [r + [""] * (w - len(r)) for r in rows]
    lines = ["| " + " | ".join(rows[0]) + " |", "|" + "---|" * w]
    lines += ["| " + " | ".join(r) + " |" for r in rows[1:]]
    return "\n".join(lines)


def walk(n, tag):
    for k in n.kids:
        if isinstance(k, Node):
            if k.tag == tag:
                yield k
            elif k.tag != "table":
                yield from walk(k, tag)


def blocks(n, out, depth=0):
    """Append Markdown blocks for node n's children to out."""
    buf = []

    def flush():
        s = re.sub(r"[ \t]+", " ", "".join(buf)).strip()
        if s:
            out.append(s)
        buf.clear()

    for k in n.kids:
        if isinstance(k, str) or k.tag in ("strong", "em", "b", "i", "code", "a", "span", "img", "br", "sub", "sup") or (k.tag == "math" and k.attrs.get("display") != "block"):
            buf.append(inline(k))
            continue
        if skipped(k):
            continue
        flush()
        t = k.tag
        if re.fullmatch(r"h[1-6]", t):
            out.append("#" * int(t[1]) + " " + inline(k).strip())
        elif t == "p" and "meta" in k.classes:
            key, val = (inline(c).strip() for c in (k.kids + ["", ""])[:2]) if len(k.kids) >= 2 else ("", "")
            if val:
                out.append(f"**{key}** {val}")
        elif t == "p":
            s = inline(k).strip()
            if s:
                out.append(s)
        elif t == "math":
            out.append("```\n" + unicodedata.normalize("NFKC", math(k)).strip() + "\n```")
        elif t == "pre":
            code = "".join(x if isinstance(x, str) else "".join(_text(x)) for x in k.kids)
            out.append("```\n" + code.rstrip("\n") + "\n```")
        elif t in ("ul", "ol"):
            i = 1
            for li in (c for c in k.kids if isinstance(c, Node) and c.tag == "li"):
                sub = []
                blocks(li, sub, depth + 1)
                mark = f"{i}." if t == "ol" else "-"
                pad = "   " if t == "ol" else "  "
                first, *rest = sub or [""]
                item = f"{mark} {first}" + "".join("\n\n" + "\n".join(pad + line for line in r.split("\n")) for r in rest)
                out.append(item)
                i += 1
        elif t == "table":
            out.append(table(k))
        elif t == "svg":
            out.append(raw(k))
        elif t == "figcaption":
            s = inline(k).strip()
            if s:
                out.append(f"*{s}*" if not s.startswith("*") else s)
        elif t == "blockquote":
            sub = []
            blocks(k, sub, depth)
            out.append("\n".join("> " + line for line in "\n\n".join(sub).split("\n")))
        elif t == "hr":
            out.append("---")
        elif "callout" in k.classes or t == "aside":
            sub = []
            blocks(k, sub, depth)
            out.append("\n".join("> " + line if line else ">" for line in "\n\n".join(sub).split("\n")))
        else:
            blocks(k, out, depth)
    flush()


def _text(n):
    for k in n.kids:
        if isinstance(k, str):
            yield k
        else:
            yield from _text(k)


def to_markdown(page_html, url):
    root = parse(page_html)
    art = root.find("article") or root.find("main") or root
    out = []
    blocks(art, out)
    md = "\n\n".join(b for b in out if b.strip())
    md = re.sub(r"\n{3,}", "\n\n", md)
    return md.strip() + f"\n\n---\n\nExported from {url}\n"


# ---------- PDF via headless Chrome ----------
def find_chrome():
    for name in (os.environ.get("CHROME"), "chromium", "chromium-browser", "google-chrome", "google-chrome-stable"):
        if name and shutil.which(name):
            return shutil.which(name)
    return None


def serve(root):
    class Quiet(SimpleHTTPRequestHandler):
        def log_message(self, *a):
            pass

    handler = partial(Quiet, directory=str(root))
    httpd = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=httpd.serve_forever, daemon=True).start()
    return httpd


def main():
    dist = Path(sys.argv[1] if len(sys.argv) > 1 else "dist")
    site = os.environ.get("SITE_URL", "")
    guides = sorted(p for p in dist.glob("*.html") if 'class="flow-chapter"' in p.read_text(encoding="utf-8"))
    global BASE_URL
    for p in guides:
        BASE_URL = f"{site}/{p.name}" if site else ""
        md = to_markdown(p.read_text(encoding="utf-8"), f"{site}/{p.name}" if site else p.name)
        p.with_suffix(".md").write_text(md, encoding="utf-8")
    print(f"Markdown: {len(guides)} guides")

    chrome = find_chrome()
    if not chrome:
        print("PDF: skipped (no Chrome/Chromium found; set CHROME=/path/to/chrome)")
        return
    httpd = serve(dist)
    port = httpd.server_address[1]
    flags = ["--headless=new", "--disable-gpu", "--no-pdf-header-footer", "--virtual-time-budget=8000", "--run-all-compositor-stages-before-draw"]
    if os.environ.get("CI") or os.geteuid() == 0:
        flags.append("--no-sandbox")
    made = 0
    for p in guides:
        out = p.with_suffix(".pdf").resolve()
        r = subprocess.run([chrome, *flags, f"--print-to-pdf={out}", f"http://127.0.0.1:{port}/{p.name}"],
                           capture_output=True, text=True, timeout=180)
        if out.exists() and out.stat().st_size > 0:
            made += 1
        else:
            print(f"PDF failed for {p.name}:\n{r.stderr[-800:]}")
    httpd.shutdown()
    print(f"PDF: {made}/{len(guides)} guides")


if __name__ == "__main__":
    main()
