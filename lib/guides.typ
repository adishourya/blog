// Guides = a table-of-contents page plus one page per chapter, built from the guide's headings.
// Shared by both blogs: keep identical in ~/code/claude_blogs and ~/code/blog.
//
// A guide's body (posts/<guide>/index.typ, which may #include one file per chapter) is an outline:
//
//   Text before the first heading      → intro, shown above the contents
//                                        (wrap parts of it in #after-contents[...] to show them below)
//   = Part I · Something               → part heading in the contents (optional)
//   == A chapter title                 → chapter: a row in the contents and its own page
//   === 1.1 A section                  → section: listed under its chapter, linked to its anchor
//   ==== deeper                        → sub-headings inside the chapter page
//
// Status is read from the text, not written by hand:
//   section   done = it has text under it; otherwise "in progress"
//   chapter   done = it has text and none of its sections is empty; otherwise "in progress"
// A chapter gets a page as soon as it has any text. `#book-pages("3–12")` anywhere in a chapter
// adds the book's page range to the chapter header.
//
// Keep #set / #show rules out of the top level of these files (they would hide the headings).

#let _sequence = [].func()
#let _space = [ ].func()

// Top-level pieces of a body, with #include-d files flattened in.
#let _pieces(c) = {
  if type(c) == content and c.func() == _sequence { c.children.map(_pieces).flatten() } else { (c,) }
}
#let _is-heading(c) = type(c) == content and c.func() == heading
#let _after-of(c) = if type(c) == content and c.func() == metadata and type(c.value) == dictionary and "after-contents" in c.value { c.value.after-contents } else { none }
#let _pages-of(c) = if type(c) == content and c.func() == metadata and type(c.value) == dictionary and "book-pages" in c.value { c.value.book-pages } else { none }
#let _is-blank(c) = {
  if type(c) != content { return c == none }
  let f = c.func()
  if f in (parbreak, linebreak, _space, metadata) { return true }
  if f == text { return c.text.trim() == "" }
  false
}

// Plain text of a heading (for page titles and descriptions).
#let plain(c) = {
  if type(c) == str { return c }
  if type(c) != content { return "" }
  if c.has("text") { return c.text }
  if c.has("children") { return c.children.map(plain).join("") }
  if c.has("body") { return plain(c.body) }
  if c.func() == _space { return " " }
  ""
}

#let pad2(n) = if n < 10 { "0" + str(n) } else { str(n) }

// Read the outline: (intro: (...), after: (...), parts: ((title, chapters: (...)), ...)).
#let outline-of(body) = {
  let intro = ()
  let after = ()
  let parts = ()
  let n = 0
  for c in _pieces(body) {
    if _is-heading(c) and c.depth == 1 {
      parts.push((title: c.body, chapters: ()))
    } else if _is-heading(c) and c.depth == 2 {
      if parts.len() == 0 { parts.push((title: none, chapters: ())) }
      n += 1
      parts.at(-1).chapters.push((num: n, title: c.body, body: (), sections: (), pages: none, has-text: false))
    } else if parts.len() == 0 or parts.at(-1).chapters.len() == 0 {
      let a = _after-of(c)
      if a != none { after.push(a) } else if not _is-blank(c) or intro.len() > 0 { intro.push(c) }
    } else {
      let ch = parts.at(-1).chapters.len() - 1
      let p = _pages-of(c)
      if p != none { parts.at(-1).chapters.at(ch).pages = p }
      if _is-heading(c) and c.depth == 3 {
        let id = "s" + str(n) + "-" + str(parts.at(-1).chapters.at(ch).sections.len() + 1)
        parts.at(-1).chapters.at(ch).sections.push((title: c.body, id: id, has-text: false))
        parts.at(-1).chapters.at(ch).body.push((heading: c, id: id))
      } else {
        parts.at(-1).chapters.at(ch).body.push(c)
        if not _is-heading(c) and not _is-blank(c) {
          parts.at(-1).chapters.at(ch).has-text = true
          let s = parts.at(-1).chapters.at(ch).sections.len()
          if s > 0 { parts.at(-1).chapters.at(ch).sections.at(s - 1).has-text = true }
        }
      }
    }
  }
  // chapter status
  parts = parts.map(p => (..p, chapters: p.chapters.map(c => (
    ..c, done: c.has-text and c.sections.all(s => s.has-text),
  ))))
  (intro: intro, after: after, parts: parts)
}

#let chapters-of(o) = o.parts.map(p => p.chapters).flatten()
#let chapter-path(slug, c) = slug + "/" + pad2(c.num) + ".html"

// A chapter's page body: its content, with headings moved up two levels (=== → <h2>) and
// sections given anchors for the contents links.
//   shift: how many levels headings move up — 1 on a chapter page (=== → <h2>),
//          0 inside the guide's front page, where the chapter title itself is the <h2>.
#let _chapter-piece(x, shift) = {
  if type(x) == dictionary {
    html.elem("h" + str(3 - shift), attrs: (id: x.id))[#x.heading.body]
  } else if _is-heading(x) {
    html.elem("h" + str(calc.min(x.depth - shift, 6)))[#x.body]
  } else { x }
}
#let chapter-body(c, shift: 1) = {
  // Number figures per chapter, so both copies of a chapter (its page and the front page) agree.
  for k in (image, table, raw) { counter(figure.where(kind: k)).update(0) }
  for x in c.body { _chapter-piece(x, shift) }
}

#let chapter-id(c) = "ch" + pad2(c.num)

// Invisible marker at the end of a chapter: once it scrolls into view, the chapter counts as read.
#let read-mark(slug, c) = html.elem("span", attrs: (class: "read-mark", data-guide: slug, data-chapter: str(c.num), aria-hidden: "true"))

// The guide's front page continues below the contents with every chapter that has text,
// so scrolling down reads the whole guide. Each chapter ends with a link back to the contents.
// The front page repeats each chapter's content, so a label (`<old_nokia>`) would exist twice
// and `@old_nokia` would fail. This copy is rebuilt without labels: they live on the chapter
// page only, and references on the front page link there.
#let _unlabel(x) = {
  if type(x) != content or not x.has("label") { return x }
  let f = x.fields()
  for k in ("label", "counter") { let _ = f.remove(k, default: none) }
  if "caption" in f and f.caption != none { f.caption = f.caption.body }
  let body = f.remove("body", default: none)
  if body == none { x.func()(..f) } else { x.func()(body, ..f) }
}

#let guide-flow(slug, o) = for c in chapters-of(o).filter(c => c.has-text) {
  html.section(class: "flow-chapter", id: chapter-id(c))[
    #html.h2(class: "flow-chapter-title")[
      #html.span(class: "flow-chapter-num")[#pad2(c.num)]
      #c.title
    ]
    #chapter-body((..c, body: c.body.map(_unlabel)), shift: 0)
    #html.p(class: "flow-chapter-end")[
      #html.a(href: "#contents")[↑ contents]
      #html.a(href: chapter-path(slug, c))[open this chapter on its own page →]
    ]
    #read-mark(slug, c)
  ]
}

#let _status(done) = if done {
  html.span(class: "toc-status done")[\[done\]]
} else {
  html.span(class: "toc-status progress")[\[in progress\]]
}

// Reading progress: "[██████░░░░] 10 / 23 chapters read". The reader's browser remembers which
// chapters they reached the end of (localStorage, see reading-js in lib/template.typ); the page
// ships an empty bar that the script fills in. Total = chapters that have text.
#let progress-bar(o, guide: none, width: 22) = {
  let total = chapters-of(o).filter(c => c.has-text).len()
  if total == 0 { return [nothing to read yet] }
  html.elem("span", attrs: (class: "read-progress", data-guide: guide, data-total: str(total), data-width: str(width)))[
    #html.span(class: "toc-bar")[\[#html.span(class: "toc-bar-fill")[]#html.span(class: "toc-bar-empty")[#("░" * width)]\]]
    #html.span(class: "read-count")[0] \/ #str(total) chapters read
  ]
}

#let toc-legend = html.p(class: "toc-legend")[
  #html.span[#_status(true) written]
  #html.span[#_status(false) not written yet, or has empty sections]
]

#let _row-cells(slug, c) = {
  html.span(class: "toc-num")[#pad2(c.num)]
  if c.has-text {
    html.a(class: "toc-title", href: "#" + chapter-id(c))[#c.title]
  } else {
    html.span(class: "toc-title")[#c.title]
  }
  html.span(class: "toc-leader", aria-hidden: true)[]
  _status(c.done)
}

// The whole table of contents: one heading per part, one ruled row per chapter;
// chapters with sections expand to show them (each with its own status and link).
#let toc(slug, o) = {
  if chapters-of(o).len() == 0 {
    html.p(class: "toc-empty")[No chapters planned yet.]
    return
  }
  html.span(id: "contents")[]
  toc-legend
  for p in o.parts [
    #if p.title != none [= #p.title]

    #html.ol(class: "toc")[
      #for c in p.chapters {
        html.elem("li", attrs: (class: "toc-item", data-guide: slug, data-chapter: str(c.num)))[
          #if c.sections.len() > 0 {
            html.elem("details")[
              #html.elem("summary", attrs: (class: "toc-row"))[#_row-cells(slug, c)]
              #html.ol(class: "toc-sections")[
                #for s in c.sections {
                  html.li(class: "toc-row toc-sec")[
                    #if s.has-text {
                      html.a(class: "toc-title", href: "#" + s.id)[#s.title]
                    } else {
                      html.span(class: "toc-title")[#s.title]
                    }
                    #html.span(class: "toc-leader", aria-hidden: true)[]
                    #_status(s.has-text)
                  ]
                }
              ]
            ]
          } else {
            html.div(class: "toc-row")[#_row-cells(slug, c)]
          }
        ]
      }
    ]
  ]
}

// Previous / contents / next links at the bottom of a chapter page (from inside slug/).
#let chapter-nav(slug, o, c) = {
  let live = chapters-of(o).filter(x => x.has-text)
  let i = live.position(x => x.num == c.num)
  let link-to(x, cls, label) = html.a(class: cls, href: pad2(x.num) + ".html")[
    #html.elem("small")[#label] #pad2(x.num) #x.title
  ]
  read-mark(slug, c)
  html.nav(class: "chapter-nav", aria-label: "Chapters")[
    #if i > 0 { link-to(live.at(i - 1), "prev", "← previous") } else { html.span[] }
    #html.a(class: "up", href: "../" + slug + ".html")[Contents]
    #if i + 1 < live.len() { link-to(live.at(i + 1), "next", "next →") } else { html.span[] }
  ]
}

// ---------- Field Guide layout: contents sidebar, home page ----------

// Sidebar contents for a guide. On the front page (current: none) chapters link to their place
// further down (#chNN); on a chapter page they link to the other chapter pages, and the current
// chapter lists its sections. Links carry data-spy so the page highlights the one in view.
#let guide-sidebar(slug, o, title, current: none) = {
  let front = current == none
  html.p(class: "side-guide")[#html.a(href: if front { "#top" } else { "../" + slug + ".html" })[#title]]
  for p in o.parts {
    if p.title != none { html.p(class: "side-part")[#p.title] }
    html.ol[
      #for c in p.chapters {
        let cls = (if c.done { "done" } else if c.has-text { "progress" } else { "planned" }) + if current == c.num { " current" } else { "" }
        let label = [#html.span(class: "n")[#pad2(c.num)]#html.span[#c.title]]
        html.li(class: cls)[
          #{
            if not c.has-text { html.span[#label] }
            else if front { html.elem("a", attrs: (href: "#" + chapter-id(c), data-spy: chapter-id(c)))[#label] }
            else { html.a(href: pad2(c.num) + ".html")[#label] }
          }
          #if current == c.num and c.sections.len() > 0 {
            html.ol(class: "side-secs")[
              #for s in c.sections {
                if s.has-text { html.li[#html.elem("a", attrs: (href: "#" + s.id, data-spy: s.id))[#s.title]] }
                else { html.li[#html.span[#s.title]] }
              }
            ]
          }
        ]
      }
    ]
  }
}

// One small square per chapter: filled = done, half = in progress, empty = planned.
#let chapter-squares(o) = for c in chapters-of(o) {
  html.elem("i", attrs: (class: "sq " + if c.done { "done" } else if c.has-text { "progress" } else { "planned" }, title: plain(c.title)))
}

// Static streamline line art for a card banner (no animation).
#let _fmt2(v) = str(calc.round(v, digits: 1)).replace("\u{2212}", "-")
#let card-lines(seed: 0, w: 360, h: 120) = html.elem("svg", attrs: (class: "card-art", viewBox: "0 0 " + str(w) + " " + str(h), preserveAspectRatio: "none", "aria-hidden": "true"))[
  #for i in range(6) {
    let y0 = 14 + i * 19
    let amp = 3 + calc.rem(i + seed, 3) * 2.5
    let ph = (i + seed) * 0.8
    let pts = range(0, w + 1, step: 8).map(x => str(x) + "," + _fmt2(y0 + amp * calc.sin(x / 34 + ph))).join(" ")
    html.elem("polyline", attrs: (points: pts))
  }
]

// "Pick up where you left off". The page ships a fallback (the first written chapter that isn't
// finished yet, else the last written one); the reader's browser replaces it with the place they
// actually stopped (saved by resume-js in lib/template.typ).
#let resume-box(guides, outlines) = {
  let written = guides.zip(outlines).map(((g, o)) => chapters-of(o).filter(c => c.has-text).map(c => (g: g, c: c))).flatten()
  if written.len() == 0 { return }
  let pick = written.find(x => not x.c.done)
  if pick == none { pick = written.last() }
  if pick == none { return }
  html.a(class: "resume", id: "resume", href: chapter-path(pick.g.slug, pick.c))[
    #html.p(class: "eyebrow")[Pick up where you left off]
    #html.p(class: "r-guide")[#pick.g.title]
    #html.p(class: "r-ch")[#pad2(pick.c.num) · #pick.c.title]
    #html.p(class: "r-sec")[#if pick.c.done [latest chapter] else [in progress]]
    #html.span(class: "r-bar")[#html.span(style: "width: 0%")[]]#html.span(class: "r-go")[Continue →]
  ]
}

// The guides as cards: line art, source, title, summary, chapter squares and what comes next.
#let guide-cards(guides, outlines) = html.ul(class: "guide-grid")[
  #for (i, (g, o)) in guides.zip(outlines).enumerate() {
    let nxt = chapters-of(o).find(c => not c.done)
    html.li(class: "guide-card card-" + g.at("color", default: "sky"))[
      #card-lines(seed: i)
      #html.div(class: "card-body")[
        #html.p(class: "guide-source")[#g.source]
        #html.h3[#html.a(href: g.slug + ".html")[#g.title]]
        #html.p(class: "guide-summary")[#g.summary]
        #html.p(class: "guide-squares")[#chapter-squares(o)]
        #html.p(class: "guide-next")[#if nxt != none [next: #nxt.title] else [all chapters written]]
      ]
    ]
  }
]
