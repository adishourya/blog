// Bundle entry point: every page of the site is a `document` emitted from here.
// Build with ./build.sh (typst compile --features html,bundle --format bundle main.typ dist/).

#import "lib/template.typ": page-shell, long-date
#import "lib/site.typ": site-title, site-tagline, site-fonts
// This blog's fonts (lib/site.typ) instead of the shared template's default.
#let page-shell = page-shell.with(fonts: site-fonts)
#import "lib/guides.typ": outline-of, chapters-of, chapter-path, chapter-body, guide-flow, pad2, plain, progress-bar, toc, chapter-nav, guide-sidebar, resume-box, guide-cards
#import "posts/_posts.typ": guides

// Download links for a guide's Markdown and PDF copies (made by export.py after the build).
#let export-links(slug, base: "") = html.span(class: "export-links")[
  #html.a(href: base + slug + ".pdf", download: slug + ".pdf")[PDF] · #html.a(href: base + slug + ".md", download: slug + ".md")[Markdown]
]

// Each guide's outline (contents, chapters, statuses), read from its headings once.
#let outlines = guides.map(g => outline-of(g.body))

#asset("style.css", read("assets/theme.css") + "\n" + read("assets/art.css"))

// Files a guide ships with (images etc.), listed in its registry entry as `assets:` (paths relative
// to posts/). Assets must be registered here, at the top level.
#for g in guides {
  for p in g.at("assets", default: ()) { asset(p, read("posts/" + p, encoding: none)) }
}

// ---------- Home ----------
#document("index.html", title: site-title)[
  #page-shell(path: "index.html")[
    #html.section(class: "hero")[
      #html.div[
        #html.h1(class: "hero-title")[#site-title]
        #html.p(class: "hero-lede")[#site-tagline]
      ]
      #resume-box(guides, outlines)
    ]
    #html.section(class: "home-section")[
      #html.p(class: "eyebrow")[All guides]
      #guide-cards(guides, outlines)
    ]
  ]
]

// ---------- About ----------
#document("about.html", title: "About")[
  #page-shell(path: "about.html", title: "About me", description: "Who writes these guides.")[
    #include "posts/about.typ"
  ]
]

// ---------- Style guide (unlisted: not on the home page, reachable at /dummy) ----------
#document("dummy.html", title: "How to write a post")[
  #page-shell(
    path: "dummy.html",
    title: "How to write a post",
    info: (("page", [style guide]), ("updated", [#long-date(datetime(year: 2026, month: 11, day: 20))])),
    description: "A tour of everything a post on this blog can use.",
    accent: "mint",
    noindex: true,
  )[
    #include "posts/dummy.typ"
  ]
]

// ---------- Articles: a contents page each, plus one page per chapter that has text ----------
#for (g, o) in guides.zip(outlines) {
  document(g.slug + ".html", title: g.title)[
    #page-shell(
      path: g.slug + ".html",
      title: g.title,
      info: (("source", g.source), ("progress", progress-bar(o, guide: g.slug)), ("export", export-links(g.slug))),
      description: g.summary,
      accent: g.at("color", default: "sky"),
      sidebar: guide-sidebar(g.slug, o, g.title),
    )[
      #o.intro.join()
      #o.after.join()
      #guide-flow(g.slug, o)
    ]
  ]

  for c in chapters-of(o).filter(c => c.has-text) {
    let info = (
      ("article", html.a(href: "../" + g.slug + ".html")[#g.title]),
      ("chapter", [#pad2(c.num)]),
    )
    if c.pages != none { info.push(("pages", [#g.source, pp. #c.pages])) }
    info.push(("export", export-links(g.slug, base: "../")))
    document(chapter-path(g.slug, c), title: plain(c.title))[
      #page-shell(
        path: chapter-path(g.slug, c),
        title: c.title,
        info: info,
        description: g.title + ", chapter " + str(c.num) + ": " + plain(c.title),
        accent: g.at("color", default: "sky"),
        base: "../",
        sidebar: guide-sidebar(g.slug, o, g.title, current: c.num),
        resume: (guide: g.title, chapter: pad2(c.num) + " · " + plain(c.title), slug: g.slug, num: c.num),
      )[
        #chapter-body(c)
        #chapter-nav(g.slug, o, c)
      ]
    ]
  }
}
