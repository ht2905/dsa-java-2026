// Editorial Textbook Clean — Typst + CeTZ library for DSA & Algorithm Illustrations.
// Paired with skills/algorithm-illustrations/SKILL.md.
//
// Usage:
//   #import "/home/ht2905/.gemini/config/skills/algorithm-illustrations/resources/dsa_kit.typ": *
//   (or relative import when copied alongside a standalone project)
//
// Compile:
//   typst compile diagram.typ diagram.svg
//   typst compile --ppi 240 diagram.typ diagram.png
//   typst compile diagram.typ diagram.pdf

#import "@preview/cetz:0.3.4"

// ---------------------------------------------------------------------------
// 1. Typography & Colorblind-Safe Editorial Palette
// ---------------------------------------------------------------------------

#let sans_fonts = ("Fira Sans", "Liberation Sans", "Noto Sans", "DejaVu Sans")
#let mono_fonts = ("Fira Code", "Cascadia Mono", "DejaVu Sans Mono")

#let c_ink = rgb("#111827")
#let c_muted = rgb("#4B5563")
#let c_subtle = rgb("#9CA3AF")
#let c_rule = rgb("#E5E7EB")

// Semantic roles: (fill, stroke, text)
// Calibrated on Okabe-Ito / Tol muted tones for high legibility on pure #FFFFFF.
#let roles = (
  base: (fill: rgb("#F8FAFC"), stroke: rgb("#334155"), text: rgb("#0F172A")),
  node: (fill: rgb("#FFFBF2"), stroke: rgb("#B45309"), text: rgb("#111827")),
  blue: (fill: rgb("#E8F3FA"), stroke: rgb("#0072B2"), text: rgb("#004C78")),
  teal: (fill: rgb("#E6F6F1"), stroke: rgb("#008764"), text: rgb("#00523D")),
  amber: (fill: rgb("#FEF3E2"), stroke: rgb("#C26A00"), text: rgb("#7C3D00")),
  purple: (fill: rgb("#F3EEFD"), stroke: rgb("#6B46C1"), text: rgb("#4C1D95")),
  danger: (fill: rgb("#FDF2F2"), stroke: rgb("#C81E1E"), text: rgb("#991B1B")),
  ghost: (fill: rgb("#F3F4F6"), stroke: rgb("#9CA3AF"), text: rgb("#6B7280")),
)

#let role_style(role) = roles.at(role, default: roles.base)

// ---------------------------------------------------------------------------
// 2. Sheet, Storyboard Row, Pitfall & Complexity Layout Helpers
// ---------------------------------------------------------------------------

#let dsa_sheet(
  title: "",
  subtitle: none,
  lang: none,
  width: 245mm,
  margin: (x: 10mm, y: 8.5mm),
  body,
) = {
  set page(width: width, height: auto, margin: margin, fill: white)
  set text(font: sans_fonts, size: 8.8pt, fill: c_ink)
  set par(leading: 0.52em)
  // Disable coding ligatures in raw code so exact syntax (->, !=, ==, <=) stays unambiguous
  show raw: set text(font: mono_fonts, size: 7.9pt, features: (calt: 0))

  // Editorial header
  grid(
    columns: (1fr, auto),
    column-gutter: 6mm,
    align: (left + bottom, right + top),
    stack(
      dir: ttb,
      spacing: 1.8mm,
      text(size: 14.5pt, weight: "bold", fill: c_ink, tracking: -0.01em)[#title],
      ..if subtitle != none { (text(size: 9pt, fill: c_muted)[#subtitle],) } else { () },
    ),
    if lang != none {
      box(
        inset: (x: 2.5mm, y: 1.1mm),
        stroke: 0.6pt + rgb("#CBD5E1"),
        radius: 1.2pt,
      )[
        #text(font: mono_fonts, size: 7.5pt, weight: "semibold", fill: c_muted)[#lang]
      ]
    },
  )
  v(2.6mm)
  line(length: 100%, stroke: 0.9pt + c_ink)
  v(3.2mm)

  body
}

#let code_block(src, lang: none, accent: rgb("#0072B2")) = {
  block(
    width: 100%,
    inset: (left: 2.6mm, right: 1mm, y: 0.6mm),
    stroke: (left: 1.6pt + accent),
  )[
    #set par(leading: 0.48em)
    #set text(font: mono_fonts, size: 7.7pt, features: (calt: 0))
    #raw(src, lang: lang, block: true)
  ]
}

#let step_row(
  tag: "",
  code: none,
  lang: none,
  note: none,
  code_width: 55mm,
  note_width: 54mm,
  accent: rgb("#0072B2"),
  divider: true,
  diagram,
) = {
  let has_left = tag != "" or code != none
  let has_note = note != none

  let cols = if has_left and has_note {
    (code_width, 1fr, note_width)
  } else if has_left {
    (code_width, 1fr)
  } else if has_note {
    (1fr, note_width)
  } else {
    (1fr,)
  }

  let left_cell = [
    #if tag != "" {
      text(size: 7.5pt, weight: "bold", fill: accent, tracking: 0.06em)[#upper(tag)]
      if code != none { v(1.5mm) }
    }
    #if code != none {
      code_block(code, lang: lang, accent: accent)
    }
  ]

  let diag_cell = align(center + horizon)[#diagram]

  let note_cell = [
    #set text(size: 8.3pt, fill: c_ink)
    #set par(leading: 0.52em)
    #note
  ]

  let cells = if has_left and has_note {
    (left_cell, diag_cell, note_cell)
  } else if has_left {
    (left_cell, diag_cell)
  } else if has_note {
    (diag_cell, note_cell)
  } else {
    (diag_cell,)
  }

  block(width: 100%, breakable: false, inset: (y: 1.5mm))[
    #grid(
      columns: cols,
      column-gutter: 5mm,
      align: (left + horizon, center + horizon, left + horizon),
      ..cells,
    )
  ]

  if divider {
    v(1.8mm)
    line(length: 100%, stroke: 0.5pt + c_rule)
    v(1.8mm)
  }
}

#let pitfall_block(title: "What if you miss a step or change the order?", items: ()) = {
  v(1.5mm)
  block(
    width: 100%,
    breakable: false,
    inset: (left: 3.2mm, right: 2mm, y: 2mm),
    stroke: (left: 2pt + rgb("#C81E1E")),
  )[
    #text(size: 7.5pt, weight: "bold", fill: rgb("#C81E1E"), tracking: 0.06em)[PITFALLS & INVARIANT CHECK]
    #h(2.5mm)
    #text(size: 8.5pt, weight: "semibold", fill: c_ink)[#title]
    #v(1.5mm)
    #set text(size: 8.2pt, fill: c_ink)
    #set par(leading: 0.5em)
    #for item in items [
      #grid(
        columns: (auto, 1fr),
        column-gutter: 2mm,
        text(weight: "bold", fill: rgb("#C81E1E"))[•],
        item,
      )
      #v(0.8mm)
    ]
  ]
}

#let complexity_bar(time: none, space: none, invariant: none) = {
  v(2mm)
  line(length: 100%, stroke: 0.6pt + rgb("#D1D5DB"))
  v(1.8mm)
  let parts = ()
  if time != none {
    parts.push([#text(weight: "bold", fill: c_ink)[Time:] #text(font: mono_fonts, size: 8pt, fill: c_muted)[#time]])
  }
  if space != none {
    parts.push([#text(weight: "bold", fill: c_ink)[Space:] #text(font: mono_fonts, size: 8pt, fill: c_muted)[#space]])
  }
  if invariant != none {
    parts.push([#text(weight: "bold", fill: c_ink)[Invariant:] #text(fill: c_muted)[#invariant]])
  }
  text(size: 8pt)[#parts.join([#h(3.5mm)#text(fill: c_subtle)[|]#h(3.5mm)])]
}

// ---------------------------------------------------------------------------
// 3. CeTZ Drawing Primitives (call inside cetz.canvas({ ... }))
// ---------------------------------------------------------------------------

// Helper: lock identical horizontal bounds across step rows so nodes align vertically
#let align_bounds(x_min, x_max) = {
  import cetz.draw: rect
  rect((x_min, 0), (x_max, 0.01), stroke: none, fill: none)
}

// Helper: clean vector X mark at any CeTZ coordinate (tuple or named anchor)
#let cross_mark(pos, size: 0.14, color: rgb("#C81E1E"), thickness: 1.45pt) = {
  import cetz.draw: *
  get-ctx(ctx => {
    let (_, pt) = cetz.coordinate.resolve(ctx, pos)
    let (x, y, ..) = pt
    line((x - size, y - size), (x + size, y + size), stroke: (paint: white, thickness: thickness + 1.4pt, cap: "round"))
    line((x - size, y + size), (x + size, y - size), stroke: (paint: white, thickness: thickness + 1.4pt, cap: "round"))
    line((x - size, y - size), (x + size, y + size), stroke: (paint: color, thickness: thickness, cap: "round"))
    line((x - size, y + size), (x + size, y - size), stroke: (paint: color, thickness: thickness, cap: "round"))
  })
}

// Pointer / Variable Badge (head, tail, vtx, pre, tmp, left, right)
// `pos` is the center (x, y). Exposes standard CeTZ group anchors if `name` is set.
#let ptr_badge(
  pos,
  label,
  role: "blue",
  addr: none,
  width: 1.25,
  height: 0.54,
  name: none,
) = {
  import cetz.draw: *
  let s = role_style(role)
  let (x, y) = pos
  let hw = width / 2
  let hh = height / 2

  group(name: name, {
    rect(
      (x - hw, y - hh),
      (x + hw, y + hh),
      fill: s.fill,
      stroke: (paint: s.stroke, thickness: 0.95pt),
      radius: 0.08,
      name: "box",
    )
    content(
      (x, y),
      text(font: mono_fonts, size: 8.2pt, weight: "semibold", fill: s.text)[#label],
    )
    if addr != none {
      content(
        (x, y - hh - 0.22),
        text(font: mono_fonts, size: 6.7pt, fill: c_muted)[#addr],
      )
    }
    anchor("w", (x - hw, y))
    anchor("e", (x + hw, y))
    anchor("n", (x, y + hh))
    anchor("s", (x, y - hh))
    anchor("c", (x, y))
  })
}

// Singly Linked List Node: [ data | next ]
// `pos` is the center (x, y).
// `next_val`: "dot" (pointer dot anchor), "null" (clean null symbol), or custom text ("next", "0x100").
// Anchors: .w, .e, .n, .s, .dot (center of right compartment), .data_n, .data_s
#let ll_node(
  pos,
  val,
  next_val: "dot",
  label: none,
  addr: none,
  role: "node",
  width: 2.05,
  height: 0.84,
  split: 0.56,
  deleted: false,
  deleted_text: "deleted",
  name: none,
) = {
  import cetz.draw: *
  let s = if deleted { role_style("ghost") } else { role_style(role) }
  let (x, y) = pos
  let hw = width / 2
  let hh = height / 2
  let x_left = x - hw
  let x_right = x + hw
  let x_div = x_left + width * split
  let x_data = (x_left + x_div) / 2
  let x_next = (x_div + x_right) / 2
  let box_stroke = if deleted {
    (paint: s.stroke, thickness: 0.9pt, dash: "dashed")
  } else {
    (paint: s.stroke, thickness: 0.95pt)
  }

  group(name: name, {
    rect(
      (x_left, y - hh),
      (x_right, y + hh),
      fill: s.fill,
      stroke: box_stroke,
      radius: 0.06,
      name: "box",
    )
    line((x_div, y - hh), (x_div, y + hh), stroke: box_stroke)

    content(
      (x_data, y),
      text(font: mono_fonts, size: 9.2pt, weight: "semibold", fill: s.text)[#val],
    )

    if next_val == "dot" {
      circle((x_next, y), radius: 0.08, fill: s.stroke, stroke: none)
    } else if next_val == "null" {
      content(
        (x_next, y),
        text(font: sans_fonts, size: 10pt, weight: "semibold", fill: if deleted { s.text } else { c_muted })[∅],
      )
    } else if next_val != none {
      content(
        (x_next, y),
        text(font: mono_fonts, size: 7.4pt, fill: if deleted { s.text } else { c_muted })[#next_val],
      )
    }

    if label != none {
      content(
        (x, y + hh + 0.24),
        text(font: sans_fonts, size: 7.6pt, weight: "semibold", fill: if deleted { c_muted } else { c_ink })[#label],
      )
    }

    if addr != none {
      content(
        (x, y - hh - 0.24),
        text(font: mono_fonts, size: 6.8pt, fill: c_muted)[#addr],
      )
    }

    if deleted {
      // Subtle translucent cross across node + clean caption below
      let cx = 0.28
      let cy = 0.24
      line((x - cx, y - cy), (x + cx, y + cy), stroke: (paint: rgb("#C81E1E"), thickness: 1.5pt, cap: "round"))
      line((x - cx, y + cy), (x + cx, y - cy), stroke: (paint: rgb("#C81E1E"), thickness: 1.5pt, cap: "round"))
      if deleted_text != none {
        content(
          (x, y - hh - 0.26),
          text(font: sans_fonts, size: 7.4pt, weight: "semibold", fill: rgb("#C81E1E"))[#deleted_text],
        )
      }
    }

    anchor("w", (x_left, y))
    anchor("e", (x_right, y))
    anchor("n", (x, y + hh))
    anchor("s", (x, y - hh))
    anchor("data_n", (x_data, y + hh))
    anchor("data_s", (x_data, y - hh))
    anchor("dot", (x_next, y))
    anchor("c", (x, y))
  })
}

// Doubly Linked List Node: [ prev | data | next ]
// Anchors: .w, .e, .n, .s, .prev_dot, .next_dot, .c
#let dll_node(
  pos,
  val,
  prev_val: "dot",
  next_val: "dot",
  label: none,
  addr: none,
  role: "node",
  width: 2.55,
  height: 0.84,
  deleted: false,
  name: none,
) = {
  import cetz.draw: *
  let s = if deleted { role_style("ghost") } else { role_style(role) }
  let (x, y) = pos
  let hw = width / 2
  let hh = height / 2
  let x_l = x - hw
  let x_r = x + hw
  let x_d1 = x_l + width * 0.26
  let x_d2 = x_r - width * 0.26
  let x_prev = (x_l + x_d1) / 2
  let x_next = (x_d2 + x_r) / 2
  let box_stroke = if deleted {
    (paint: s.stroke, thickness: 0.9pt, dash: "dashed")
  } else {
    (paint: s.stroke, thickness: 0.95pt)
  }

  group(name: name, {
    rect((x_l, y - hh), (x_r, y + hh), fill: s.fill, stroke: box_stroke, radius: 0.06)
    line((x_d1, y - hh), (x_d1, y + hh), stroke: box_stroke)
    line((x_d2, y - hh), (x_d2, y + hh), stroke: box_stroke)
    content((x, y), text(font: mono_fonts, size: 9pt, weight: "semibold", fill: s.text)[#val])

    if prev_val == "dot" {
      circle((x_prev, y), radius: 0.075, fill: s.stroke, stroke: none)
    } else if prev_val == "null" {
      content((x_prev, y), text(font: sans_fonts, size: 9.5pt, weight: "semibold", fill: c_muted)[∅])
    }

    if next_val == "dot" {
      circle((x_next, y), radius: 0.075, fill: s.stroke, stroke: none)
    } else if next_val == "null" {
      content((x_next, y), text(font: sans_fonts, size: 9.5pt, weight: "semibold", fill: c_muted)[∅])
    }

    if label != none {
      content((x, y + hh + 0.24), text(font: sans_fonts, size: 7.5pt, weight: "semibold", fill: c_ink)[#label])
    }
    if addr != none {
      content((x, y - hh - 0.24), text(font: mono_fonts, size: 6.8pt, fill: c_muted)[#addr])
    }

    anchor("w", (x_l, y))
    anchor("e", (x_r, y))
    anchor("n", (x, y + hh))
    anchor("s", (x, y - hh))
    anchor("prev_dot", (x_prev, y))
    anchor("next_dot", (x_next, y))
    anchor("c", (x, y))
  })
}

// Compact Named Node (e.g., "... -> Node B" tail continuation)
#let stub_node(pos, label, role: "node", width: 1.45, height: 0.72, name: none) = {
  import cetz.draw: *
  let s = role_style(role)
  let (x, y) = pos
  let hw = width / 2
  let hh = height / 2

  group(name: name, {
    rect(
      (x - hw, y - hh),
      (x + hw, y + hh),
      fill: s.fill,
      stroke: (paint: s.stroke, thickness: 0.9pt),
      radius: 0.06,
    )
    content((x, y), text(font: sans_fonts, size: 8pt, weight: "medium", fill: s.text)[#label])
    anchor("w", (x - hw, y))
    anchor("e", (x + hw, y))
    anchor("n", (x, y + hh))
    anchor("s", (x, y - hh))
    anchor("c", (x, y))
  })
}

// Pointer Arrow: solid, emphasized ("new"), or dashed; straight or quadratic curved.
// Accepts numeric tuples (x, y) OR CeTZ named anchors ("nodeA.e").
#let ptr_arrow(
  from,
  to,
  role: "base",
  style: "solid",
  bend: 0,
  label: none,
  label_side: "above",
) = {
  import cetz.draw: *
  let paint = if role == "base" { c_ink } else { role_style(role).stroke }
  let thickness = if style == "new" { 1.35pt } else { 0.95pt }
  let dash = if style == "dashed" { "dashed" } else { none }
  let st = (paint: paint, thickness: thickness, dash: dash)
  let mk = (end: ">", fill: paint, scale: 0.62)

  get-ctx(ctx => {
    let (ctx, p1) = cetz.coordinate.resolve(ctx, from)
    let (_, p2) = cetz.coordinate.resolve(ctx, to)
    let (x1, y1, ..) = p1
    let (x2, y2, ..) = p2

    if bend == 0 {
      line((x1, y1), (x2, y2), stroke: st, mark: mk)
      if label != none {
        let dy = if label_side == "above" { 0.24 } else { -0.24 }
        content(
          ((x1 + x2) / 2, (y1 + y2) / 2 + dy),
          text(size: 7.2pt, fill: paint, weight: "medium")[#label],
        )
      }
    } else {
      let ctrl = ((x1 + x2) / 2, (y1 + y2) / 2 + bend)
      bezier((x1, y1), (x2, y2), ctrl, stroke: st, mark: mk)
      if label != none {
        let apex = ((x1 + x2) / 2, (y1 + y2) / 2 + bend * 0.5 + (if bend >= 0 { 0.24 } else { -0.24 }))
        content(apex, text(size: 7.2pt, fill: paint, weight: "medium")[#label])
      }
    }
  })
}

// Severed / Overwritten Pointer Arrow (dashed muted stroke + crisp vermilion X)
#let broken_arrow(from, to, bend: 0, cross_t: 0.5) = {
  import cetz.draw: *
  let st = (paint: c_subtle, thickness: 0.95pt, dash: (2.5pt, 2pt))
  let mk = (end: ">", fill: c_subtle, scale: 0.58)

  get-ctx(ctx => {
    let (ctx, p1) = cetz.coordinate.resolve(ctx, from)
    let (_, p2) = cetz.coordinate.resolve(ctx, to)
    let (x1, y1, ..) = p1
    let (x2, y2, ..) = p2

    if bend == 0 {
      line((x1, y1), (x2, y2), stroke: st, mark: mk)
      let cx = x1 + (x2 - x1) * cross_t
      let cy = y1 + (y2 - y1) * cross_t
      cross_mark((cx, cy), size: 0.14)
    } else {
      let cx_ctrl = (x1 + x2) / 2
      let cy_ctrl = (y1 + y2) / 2 + bend
      bezier((x1, y1), (x2, y2), (cx_ctrl, cy_ctrl), stroke: st, mark: mk)
      let u = 1 - cross_t
      let px = u * u * x1 + 2 * u * cross_t * cx_ctrl + cross_t * cross_t * x2
      let py = u * u * y1 + 2 * u * cross_t * cy_ctrl + cross_t * cross_t * y2
      cross_mark((px, py), size: 0.14)
    }
  })
}

// Motion / Iteration Jump Arc (dashed bezier showing pointer advancement or swap)
#let jump_arc(
  from,
  to,
  height: 0.72,
  direction: "above",
  role: "base",
  label: none,
) = {
  import cetz.draw: *
  let paint = if role == "base" { c_muted } else { role_style(role).stroke }
  get-ctx(ctx => {
    let (ctx, p1) = cetz.coordinate.resolve(ctx, from)
    let (_, p2) = cetz.coordinate.resolve(ctx, to)
    let (x1, y1, ..) = p1
    let (x2, y2, ..) = p2
    let sign = if direction == "above" { 1 } else { -1 }
    let y_base = if direction == "above" { calc.max(y1, y2) } else { calc.min(y1, y2) }
    let c1 = (x1 + (x2 - x1) * 0.25, y_base + sign * height)
    let c2 = (x1 + (x2 - x1) * 0.75, y_base + sign * height)
    bezier(
      (x1, y1),
      (x2, y2),
      c1,
      c2,
      stroke: (paint: paint, thickness: 0.9pt, dash: (3pt, 2pt)),
      mark: (end: ">", fill: paint, scale: 0.58),
    )
    if label != none {
      content(
        ((x1 + x2) / 2, y_base + sign * (height * 0.78 + 0.22)),
        text(size: 7.2pt, fill: paint, weight: "medium")[#label],
      )
    }
  })
}

// Weighted or Unweighted Graph / Tree Edge with clean white-backed weight label
#let graph_edge(
  from,
  to,
  weight: none,
  directed: true,
  role: "base",
  style: "solid",
  bend: 0,
) = {
  import cetz.draw: *
  let paint = if role == "base" { c_ink } else { role_style(role).stroke }
  let thickness = if style == "new" { 1.35pt } else { 0.9pt }
  let dash = if style == "dashed" { (3pt, 2pt) } else { none }
  let st = (paint: paint, thickness: thickness, dash: dash)
  let mk = if directed { (end: ">", fill: paint, scale: 0.58) } else { none }

  get-ctx(ctx => {
    let (ctx, p1) = cetz.coordinate.resolve(ctx, from)
    let (_, p2) = cetz.coordinate.resolve(ctx, to)
    let (x1, y1, ..) = p1
    let (x2, y2, ..) = p2

    if bend == 0 {
      line((x1, y1), (x2, y2), stroke: st, mark: mk)
      if weight != none {
        content(
          ((x1 + x2) / 2, (y1 + y2) / 2),
          frame: "rect",
          fill: white,
          stroke: none,
          padding: 0.8mm,
          text(font: mono_fonts, size: 7.2pt, weight: "semibold", fill: paint)[#weight],
        )
      }
    } else {
      let ctrl = ((x1 + x2) / 2, (y1 + y2) / 2 + bend)
      bezier((x1, y1), (x2, y2), ctrl, stroke: st, mark: mk)
      if weight != none {
        content(
          ((x1 + x2) / 2, (y1 + y2) / 2 + bend * 0.5),
          frame: "rect",
          fill: white,
          stroke: none,
          padding: 0.8mm,
          text(font: mono_fonts, size: 7.2pt, weight: "semibold", fill: paint)[#weight],
        )
      }
    }
  })
}

// Contiguous Array / Slice Strip with indices, role highlights, and optional window bracket
#let array_strip(
  origin,
  values,
  cell_w: 1.0,
  cell_h: 0.8,
  highlights: (:),
  show_indices: true,
  index_base: 0,
  index_side: "above",
  window: none,
) = {
  import cetz.draw: *
  let (ox, oy) = origin
  let n = values.len()

  for (i, val) in values.enumerate() {
    let key = str(i + index_base)
    let role = highlights.at(key, default: "base")
    let s = role_style(role)
    let x0 = ox + i * cell_w
    let x1 = x0 + cell_w
    let xc = (x0 + x1) / 2
    let yc = oy + cell_h / 2

    rect(
      (x0, oy),
      (x1, oy + cell_h),
      fill: s.fill,
      stroke: (paint: s.stroke, thickness: 0.85pt),
    )
    content(
      (xc, yc),
      text(font: mono_fonts, size: 9pt, weight: "semibold", fill: s.text)[#val],
    )
    if show_indices {
      let iy = if index_side == "above" { oy + cell_h + 0.22 } else { oy - 0.22 }
      content((xc, iy), text(font: mono_fonts, size: 6.8pt, fill: c_muted)[#(i + index_base)])
    }
  }

  if window != none {
    let (lo, hi) = window
    let x_lo = ox + (lo - index_base) * cell_w + 0.04
    let x_hi = ox + (hi - index_base + 1) * cell_w - 0.04
    let wy = oy + cell_h + (if show_indices and index_side == "above" { 0.44 } else { 0.16 })
    line((x_lo, wy - 0.1), (x_lo, wy), (x_hi, wy), (x_hi, wy - 0.1), stroke: (paint: rgb("#0072B2"), thickness: 1.1pt))
  }
}

// Array Index Pointer (stacks cleanly via `level: 0, 1, ...`)
#let array_ptr(
  origin,
  index,
  label,
  side: "below",
  cell_w: 1.0,
  cell_h: 0.8,
  index_base: 0,
  role: "blue",
  level: 0,
) = {
  import cetz.draw: *
  let (ox, oy) = origin
  let xc = ox + (index - index_base + 0.5) * cell_w
  let paint = role_style(role).stroke
  let bw = calc.max(0.74, label.len() * 0.17 + 0.34)
  if side == "below" {
    let y_tip = oy - 0.06
    let y_badge = oy - 0.72 - level * 0.62
    ptr_badge((xc, y_badge), label, role: role, width: bw, height: 0.44)
    line((xc, y_badge + 0.24), (xc, y_tip), stroke: (paint: paint, thickness: 0.95pt), mark: (end: ">", fill: paint, scale: 0.58))
  } else {
    let y_tip = oy + cell_h + 0.06
    let y_badge = oy + cell_h + 0.72 + level * 0.62
    ptr_badge((xc, y_badge), label, role: role, width: bw, height: 0.44)
    line((xc, y_badge - 0.24), (xc, y_tip), stroke: (paint: paint, thickness: 0.95pt), mark: (end: ">", fill: paint, scale: 0.58))
  }
}

// Tree / Graph Circular Node
#let tree_node(
  pos,
  val,
  role: "base",
  radius: 0.4,
  sub: none,
  sub_side: "below",
  name: none,
) = {
  import cetz.draw: *
  let s = role_style(role)
  let (x, y) = pos
  group(name: name, {
    circle(
      (x, y),
      radius: radius,
      fill: s.fill,
      stroke: (paint: s.stroke, thickness: 0.95pt),
      name: "circ",
    )
    content((x, y), text(font: mono_fonts, size: 8.8pt, weight: "semibold", fill: s.text)[#val])
    if sub != none {
      let sy = if sub_side == "below" { y - radius - 0.22 } else { y + radius + 0.22 }
      content((x, sy), text(font: mono_fonts, size: 6.9pt, fill: c_muted)[#sub])
    }
    anchor("c", (x, y))
    anchor("n", (x, y + radius))
    anchor("s", (x, y - radius))
    anchor("w", (x - radius, y))
    anchor("e", (x + radius, y))
  })
}

// Stack / Call-Stack Column (bottom-to-top items)
#let stack_view(
  origin,
  items,
  width: 2.3,
  cell_h: 0.58,
  highlights: (:),
  title: none,
) = {
  import cetz.draw: *
  let (ox, oy) = origin
  let n = items.len()
  for (i, item) in items.enumerate() {
    let role = highlights.at(str(i), default: "base")
    let s = role_style(role)
    let y0 = oy + i * cell_h
    rect(
      (ox, y0),
      (ox + width, y0 + cell_h),
      fill: s.fill,
      stroke: (paint: s.stroke, thickness: 0.85pt),
    )
    content(
      (ox + width / 2, y0 + cell_h / 2),
      text(font: mono_fonts, size: 8pt, weight: "medium", fill: s.text)[#item],
    )
  }
  if title != none {
    content(
      (ox + width / 2, oy + calc.max(n, 1) * cell_h + 0.26),
      text(font: sans_fonts, size: 7.5pt, weight: "bold", fill: c_muted)[#title],
    )
  }
}

// 2D DP / Matrix Grid
// `data` is an array of row arrays; `highlights` keys are "r,c" (0-indexed).
#let dp_grid(
  origin,
  data,
  row_labels: none,
  col_labels: none,
  highlights: (:),
  cell_w: 0.95,
  cell_h: 0.68,
) = {
  import cetz.draw: *
  let (ox, oy) = origin
  let nrows = data.len()
  let ncols = if nrows > 0 { data.at(0).len() } else { 0 }

  if col_labels != none {
    for (c, lbl) in col_labels.enumerate() {
      content(
        (ox + (c + 0.5) * cell_w, oy + nrows * cell_h + 0.26),
        text(font: mono_fonts, size: 7.2pt, weight: "semibold", fill: c_muted)[#lbl],
      )
    }
  }

  for (r, row) in data.enumerate() {
    let y0 = oy + (nrows - 1 - r) * cell_h
    if row_labels != none {
      content(
        (ox - 0.36, y0 + cell_h / 2),
        text(font: mono_fonts, size: 7.2pt, weight: "semibold", fill: c_muted)[#row_labels.at(r)],
      )
    }
    for (c, val) in row.enumerate() {
      let role = highlights.at(str(r) + "," + str(c), default: "base")
      let s = role_style(role)
      let x0 = ox + c * cell_w
      rect(
        (x0, y0),
        (x0 + cell_w, y0 + cell_h),
        fill: s.fill,
        stroke: (paint: s.stroke, thickness: 0.8pt),
      )
      content(
        (x0 + cell_w / 2, y0 + cell_h / 2),
        text(font: mono_fonts, size: 8.2pt, weight: "semibold", fill: s.text)[#val],
      )
    }
  }
}
