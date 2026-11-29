// =====================================================================
//  posts/dummy.typ — a tour of everything a post can use.
//  Rendered (unlisted) at /dummy. Copy what you need into a chapter file.
//
//  Chapters live in a guide's outline (posts/<guide>/index.typ): a `==` heading
//  starts a chapter, `===` a section. On the chapter page, `===` becomes <h2>.
//  Headings: `=` → <h2>, `==` → <h3>, `===` → <h4>.
// =====================================================================

#import "../lib/components.typ": *

// ---------------------------------------------------------------------
// callout: the one box for everything. Default: neutral panel, green heading.
// ---------------------------------------------------------------------
#callout(title: "From the Guide")[
  This page is a working example. Each section shows one feature, and the
  Typst source sits in `posts/dummy.typ`. Read the two side by side.
]

= Text basics

Plain paragraphs need nothing special. Use *bold*, _italic_, `inline code`,
and #link("https://typst.app/docs")[links]. A blank line starts a new paragraph.
Smart quotes and dashes work: "quotes", 'single', en–dash, em---dash.

Lists:
- Unordered items use `-`
- They can nest
  - like this
+ Ordered items use `+`
+ and number themselves

Term lists use `/ Term: description`:
/ Reynolds number: ratio of inertial to viscous forces, $"Re" = U L \/ nu$.
/ Strouhal number: dimensionless shedding frequency, $"St" = f D \/ U$.

#quote(block: true, attribution: [L. F. Richardson])[
  Big whirls have little whirls that feed on their velocity,
  and little whirls have lesser whirls, and so on to viscosity.
]

= Headings

Each level is a little smaller and quieter than the one above. The page title comes from the
registry, so `=` (like "Headings" just above) is the biggest heading you write.

== `==`: one step smaller

=== `===`: smaller again

==== `====`: body-sized, in the body colour

===== `=====`: muted small caps

Anything deeper looks like `=====` (HTML stops at `<h6>`).

= Math

Inline math goes between dollars with no inner spaces: the velocity is
$bold(u) = nabla phi$. Put spaces inside the dollars for a display equation:

$ (partial bold(u)) / (partial t) + (bold(u) dot nabla) bold(u)
  = -1/rho nabla p + nu nabla^2 bold(u) $

Aligned, multi-line derivations use `&` and `\`:

$ psi(r, theta) &= U (r - R^2 / r) sin theta \
  u_r &= 1/r (partial psi)/(partial theta) = U (1 - R^2/r^2) cos theta $

Math is exported as native MathML, so it is crisp at any zoom and needs no JavaScript.

= Callout boxes

There is one box, `#callout`. It draws a neutral panel with a thin border, and the title is
a small coloured heading at the top. By default the heading is Everforest green:

#callout(title: "Takeaway")[
  `#callout(title: "Takeaway")[...]`. The title is optional; leave it out for a plain panel.
  This is the look from the mockups: neutral panel, green heading.
]

== Colour

`color` changes only the colour of the heading; the panel stays the same. Use a palette
name, `"green"` (default), `"coral"`, `"sun"`, `"mint"`, `"sky"` or `"grape"`, which
follows light and dark mode automatically:

#callout(title: "Definition — Stream function", color: "sky")[
  For 2-D incompressible flow, $psi$ is defined by
  $u = partial_y psi$, $v = -partial_x psi$, so $nabla dot bold(u) = 0$ holds automatically.
]

#callout(title: "Theorem — Kelvin's circulation theorem", color: "grape")[
  In an inviscid, barotropic fluid with conservative body forces, the circulation
  around a material loop is constant: $ (D Gamma) / (D t) = 0 $
]

#callout(title: "Remark", color: "mint")[
  `color: "mint"`, good for asides that are worth reading but not essential.
]

#callout(title: "Careful", color: "coral")[
  `color: "coral"` for warnings and common mistakes.
]

A hex string (`"#0f766e"`) or any Typst colour (`rgb(...)`, `olive`, `teal`) works too, but it
stays the same in dark mode, so prefer the palette names.

== Fill and border colour

`fill` gives the panel an exact background colour, and `stroke` sets the border colour. The text switches to dark or light automatically so it stays readable on your fill.
`fill: none` makes the panel transparent:

#callout(title: "Exact colours", color: "#0f766e", fill: "#ccfbf1", stroke: "#0f766e")[
  `color: "#0f766e", fill: "#ccfbf1", stroke: "#0f766e"`
]

#callout(title: "Transparent", color: "sky", fill: none)[
  `color: "sky", fill: none`: just the border and heading.
]

== Border style

`border` is `"solid"` (default), `"dashed"`, `"dotted"`, `"left"` or `"none"`:

#callout(title: "Dashed", color: "mint", border: "dashed")[
  `border: "dashed"`: softer, for optional detours.
]

#callout(color: "sky", border: "left")[
  `border: "left"`, no title: only a coloured bar on the left. A quiet side note, good for
  citations or fun-fact tangents.
]

#callout(title: "No border", color: "sun", border: "none")[
  `border: "none"`: only the panel.
]

== Suggested uses

/ In short (top of a chapter): `#callout(title: "In short")[...]` (default green).
/ Definition: `color: "sky"`.
/ Theorem / result: `color: "grape"`.
/ Remark or aside: `color: "mint"`, or `border: "left"` without a title.
/ Warning: `color: "coral"`.

`shadow:` from the old theme is still accepted but no longer does anything.

= Line art

`#cylinder-flow()` draws a line-art figure: the CPU mascot sitting in a stream, with streamlines of potential flow
past a cylinder, computed from $psi = U y (1 - R^2 \/ r^2)$, with a vortex street in the wake.

#figure-box(caption: [Potential flow past a cylinder, from `#cylinder-flow()`.])[
  #cylinder-flow()
]

`#flow-divider()` is a wave line for separating big sections:

#flow-divider()

The site has no animations, so both are static.

= Quick diagrams

Prefer a small diagram to a paragraph whenever something has parts and arrows:
a pipeline, a cause and its effects, a before/after. `#diagram` draws boxes and arrows
with #link("https://typst.app/universe/package/fletcher")[fletcher]. Coordinates are
(column, row), and `edge("-|>")` with no coordinates connects the previous and next node.

#figure-box(caption: [A confounder: $L$ causes both treatment $A$ and outcome $Y$.])[
  #diagram(
    node((0, 0), $L$, shape: circle),
    edge((0, 0), (1, 1), "-|>"),
    edge((0, 0), (2, 1), "-|>", bend: 20deg),
    node((1, 1), $A$, shape: circle),
    edge("-|>"),
    node((2, 1), $Y$, shape: circle),
  )
]

#figure-box(caption: [A pipeline: label edges, colour the node that matters.])[
  #diagram(
    node((0, 0), [Raw data]),
    edge("-|>", [clean]),
    node((1, 0), [Cohort]),
    edge("-|>", [weight]),
    node((2, 0), [Estimate], fill: rgb("#fff4d4")),
  )
]

```typ
#figure-box(caption: [...])[
  #diagram(
    node((0, 0), [Raw data]), edge("-|>", [clean]),
    node((1, 0), [Cohort]),  edge("-|>", [weight]),
    node((2, 0), [Estimate], fill: rgb("#fff4d4")),
  )
]
```

Images shipped with a guide go in `posts/<guide>/figs/` and are listed in the guide's
`assets:` in `posts/_posts.typ`; show one with
`#figure-box(caption: [...])[#fig("<guide>/figs/plot.png", alt: "...")]`.

= Figures drawn with Typst

Anything Typst can draw goes inside `html.frame`, which renders it as a crisp SVG.
Packages like `cetz` or `lilaq` work the same way.

#figure-box(caption: [A Typst-drawn velocity profile: laminar (parabolic) vs. turbulent (flatter).])[
  #html.frame(block(width: 12cm, inset: 4pt)[
    #let w = 10cm
    #let h = 4cm
    #let pts(f) = range(0, 41).map(i => {
      let y = i / 40
      ((f(y) * w * 0.9), (h - y * h))
    })
    #place(curve(stroke: 1.5pt + rgb("#13c2a3"),
      curve.move(pts(y => 4 * y * (1 - y)).first()),
      ..pts(y => 4 * y * (1 - y)).slice(1).map(p => curve.line(p))))
    #place(curve(stroke: (paint: rgb("#ff6b57"), thickness: 1.5pt, dash: "dashed"),
      curve.move(pts(y => calc.pow(1 - calc.abs(2 * y - 1), 1 / 7)).first()),
      ..pts(y => calc.pow(1 - calc.abs(2 * y - 1), 1 / 7)).slice(1).map(p => curve.line(p))))
    #place(line(start: (0pt, 0pt), end: (0pt, h), stroke: 1pt + gray))
    #box(height: h)
  ])
]

Images work too: `#image("figs/plot.svg")` (paths are relative to the post file).
They get inlined into the page, so prefer small SVGs.

= Code

Fenced code blocks get syntax highlighting:

```python
import numpy as np

def stream_function(x, y, U=1.0, R=1.0):
    """Potential flow past a cylinder."""
    r2 = x**2 + y**2
    return U * y * (1 - R**2 / r2)
```

```typ
#callout(title: "Stream function", color: "sky")[ ... ]
```

= Tables

#table(
  columns: 3,
  table.header[Regime][Reynolds number][What you see],
  [Creeping], [$"Re" < 1$], [Symmetric, attached flow],
  [Steady wake], [$5 < "Re" < 40$], [Two fixed recirculation bubbles],
  [Vortex street], [$40 < "Re" < 200$], [Periodic shedding, $"St" approx 0.2$],
  [Turbulent wake], [$"Re" > 10^3$], [Chaotic, broadband],
)

= Raw HTML (escape hatch)

When you need an element Typst doesn't have, write it directly:

#html.elem("details")[
  #html.elem("summary")[Click to expand a collapsible section]
  Hidden content: handy for long derivations or exercise solutions.
]

// Note: Typst's #footnote is not supported in this HTML setup yet.
// Use #callout(border: "left")[...] for asides instead.

#flow-divider()

That's the whole toolbox. To start a real guide: write its outline in `posts/<guide>/index.typ`
(`==` chapters, `===` sections) and register it in `posts/_posts.typ` (see README.md).
