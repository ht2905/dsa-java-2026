// Balanced 3D KD-Tree (2D Cross-Section) — Sheet 1: Build & Flat Arena
// Compile:
//   typst compile --root .. 01-build-and-arena.typ 01-build-and-arena.svg
//   typst compile --root .. --ppi 240 01-build-and-arena.typ 01-build-and-arena.png

#import "../dsa_kit.typ": *

#let sx = 0.29
#let sy = 0.25
#let pt(ox, oy, x, y) = (ox + x * sx, oy + y * sy)

#let draw_pocket_frame(ox, oy) = {
  import cetz.draw: *
  let w = 16 * sx
  let h = 12 * sy
  rect((ox, oy), (ox + w, oy + h), fill: white, stroke: (paint: rgb("#94A3B8"), thickness: 0.75pt))
  content((ox + w / 2, oy - 0.24), text(size: 6.8pt, fill: c_muted)[x (Å)  [0 .. 16]])
  content((ox - 0.30, oy + h / 2), angle: 90deg, text(size: 6.8pt, fill: c_muted)[y (Å)])
}

#let atoms_data = (
  (id: "A0", x: 8.5, y: 6.5, dx: -0.34, dy: 0.24),
  (id: "A1", x: 2.0, y: 2.0, dx: 0.0, dy: 0.26),
  (id: "A2", x: 5.5, y: 6.0, dx: -0.34, dy: -0.22),
  (id: "A3", x: 14.5, y: 7.5, dx: 0.0, dy: 0.26),
  (id: "A4", x: 3.0, y: 9.5, dx: 0.0, dy: 0.26),
  (id: "A5", x: 9.5, y: 5.0, dx: 0.34, dy: -0.18),
)

#let draw_atoms(ox, oy, roles_map: (:)) = {
  import cetz.draw: *
  for a in atoms_data {
    let role = roles_map.at(a.id, default: "base")
    let s = role_style(role)
    let p = pt(ox, oy, a.x, a.y)
    circle(p, radius: 0.105, fill: s.stroke, stroke: (paint: white, thickness: 0.6pt))
    content((p.at(0) + a.dx, p.at(1) + a.dy), text(font: mono_fonts, size: 7.0pt, weight: "semibold", fill: s.text)[#a.id])
  }
}

#dsa_sheet(
  title: "Balanced KD-Tree — 1. Build & Flat Memory Arena",
  subtitle: "How Quickselect + LongestSpread slice 6 atoms (2D cross-section; 3D adds the z axis) into one cache-friendly array",
  lang: "Rust (simplified)",
)[
  #step_row(
    tag: "Step 1 · Root Split",
    lang: "rust",
    code: "span_x = 14.5 - 2.0 = 12.5\nspan_y =  9.5 - 2.0 =  7.5\n// LongestSpread picks x\nselect_nth(mid = 3, by x)\n// split_val = x(A0) = 8.5",
    code_width: 56mm,
    note_width: 55mm,
    note: [
      *Cut across the widest side.* The 6 atoms stretch `12.5 Å` wide vs. `7.5 Å` tall, so `LongestSpread` cuts vertically along `x`. Quickselect puts the 3 smaller-`x` atoms on the left and the 3 larger-`x` atoms on the right in `O(N)` time — no full sort needed.
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.5, 11.4)
      let ox = 0.0
      let oy = 0.2
      draw_pocket_frame(ox, oy)
      rect(pt(ox, oy, 0, 0), pt(ox, oy, 8.5, 12), fill: rgb("#E8F3FA").transparentize(65%), stroke: none)
      rect(pt(ox, oy, 8.5, 0), pt(ox, oy, 16, 12), fill: rgb("#FEF3E2").transparentize(65%), stroke: none)
      line(pt(ox, oy, 8.5, 0), pt(ox, oy, 8.5, 12), stroke: (paint: rgb("#0072B2"), thickness: 1.4pt))
      content((ox + 8.5 * sx, oy + 12 * sy + 0.22), text(font: mono_fonts, size: 7.2pt, weight: "bold", fill: rgb("#004C78"))[x = 8.5])
      draw_atoms(ox, oy, roles_map: ("A1": "blue", "A2": "blue", "A4": "blue", "A0": "amber", "A5": "amber", "A3": "amber"))

      content((8.20, 2.75), text(size: 7.5pt, weight: "bold", fill: c_ink)[`indices[0..6]` after Quickselect(mid = 3)])
      array_strip(
        (5.50, 1.50),
        ("A1", "A4", "A2", "A0", "A5", "A3"),
        cell_w: 0.90,
        cell_h: 0.66,
        highlights: ("0": "blue", "1": "blue", "2": "blue", "3": "amber", "4": "amber", "5": "amber"),
      )
      line((5.50 + 3 * 0.90, 1.32), (5.50 + 3 * 0.90, 2.34), stroke: (paint: rgb("#0072B2"), thickness: 1.3pt, dash: "dashed"))
      content((5.50 + 1.5 * 0.90, 1.06), text(size: 7.1pt, fill: rgb("#004C78"))[Left half (x < 8.5)])
      content((5.50 + 4.5 * 0.90, 1.06), text(size: 7.1pt, fill: rgb("#7C3D00"))[Right half (x >= 8.5)])
    }),
  )

  #step_row(
    tag: "Step 2 · Child Splits",
    lang: "rust",
    code: "// Left {A1,A2,A4}: sy=7.5 > sx=3.5\n//   -> cut horizontally y = 6.0\n// Right {A0,A5,A3}: sx=6.0 > sy=2.5\n//   -> cut vertically x = 9.5\n// (Cyclic would wrongly cut y!)",
    code_width: 56mm,
    note_width: 55mm,
    accent: rgb("#008764"),
    note: [
      *Why LongestSpread beats Cyclic.* Left half is tall (`7.5 Å`), so it cuts horizontally (`y = 6.0`). Right half is wide and flat (`6.0 × 2.5 Å`), so `LongestSpread` cuts vertically *again* (`x = 9.5`) instead of making thin slivers like textbook `Cyclic` splitting.
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.5, 11.4)
      let ox = 0.0
      let oy = 0.2
      draw_pocket_frame(ox, oy)
      line(pt(ox, oy, 8.5, 0), pt(ox, oy, 8.5, 12), stroke: (paint: rgb("#0072B2"), thickness: 1.1pt))
      line(pt(ox, oy, 0, 6.0), pt(ox, oy, 8.5, 6.0), stroke: (paint: rgb("#008764"), thickness: 1.4pt))
      content((ox + 1.15, oy + 6.0 * sy + 0.22), text(font: mono_fonts, size: 6.9pt, weight: "bold", fill: rgb("#00523D"))[y = 6.0])
      line(pt(ox, oy, 9.5, 0), pt(ox, oy, 9.5, 12), stroke: (paint: rgb("#6B46C1"), thickness: 1.4pt))
      content((ox + 9.5 * sx + 0.72, oy + 11.0 * sy), text(font: mono_fonts, size: 6.9pt, weight: "bold", fill: rgb("#4C1D95"))[x = 9.5])

      content(pt(ox, oy, 4.8, 1.4), text(size: 6.7pt, fill: c_muted)[Leaf \#0])
      content(pt(ox, oy, 6.0, 10.7), text(size: 6.7pt, fill: c_muted)[Leaf \#1])
      content(pt(ox, oy, 9.0, 1.4), text(size: 6.5pt, fill: c_muted)[\#3])
      content(pt(ox, oy, 13.0, 1.4), text(size: 6.7pt, fill: c_muted)[Leaf \#4])

      draw_atoms(ox, oy, roles_map: ("A1": "teal", "A2": "teal", "A4": "teal", "A0": "purple", "A5": "purple", "A3": "purple"))

      // Logical tree using clean rounded boxes so text never clips
      let tx = 8.15
      stub_node((tx, 2.95), [x = 8.5], role: "blue", width: 1.38, height: 0.54, name: "n6")
      content((tx, 3.40), text(font: mono_fonts, size: 6.8pt, fill: c_muted)[\#6 (root)])

      stub_node((tx - 1.65, 1.78), [y = 6.0], role: "teal", width: 1.35, height: 0.52, name: "n2")
      content((tx - 1.65, 1.36), text(font: mono_fonts, size: 6.7pt, fill: c_muted)[\#2])

      stub_node((tx + 1.65, 1.78), [x = 9.5], role: "purple", width: 1.35, height: 0.52, name: "n5")
      content((tx + 1.65, 1.36), text(font: mono_fonts, size: 6.7pt, fill: c_muted)[\#5])

      stub_node((tx - 2.48, 0.50), [L\#0: A1], role: "base", width: 1.30, height: 0.50, name: "l0")
      stub_node((tx - 0.85, 0.50), [L\#1: A2,A4], role: "base", width: 1.56, height: 0.50, name: "l1")
      stub_node((tx + 0.88, 0.50), [L\#3: A0], role: "base", width: 1.30, height: 0.50, name: "l3")
      stub_node((tx + 2.50, 0.50), [L\#4: A5,A3], role: "base", width: 1.56, height: 0.50, name: "l4")

      graph_edge("n6.s", "n2.n", directed: true, role: "blue")
      graph_edge("n6.s", "n5.n", directed: true, role: "blue")
      graph_edge("n2.s", "l0.n", directed: true, role: "teal")
      graph_edge("n2.s", "l1.n", directed: true, role: "teal")
      graph_edge("n5.s", "l3.n", directed: true, role: "purple")
      graph_edge("n5.s", "l4.n", directed: true, role: "purple")
    }),
  )

  #step_row(
    tag: "Step 3 · Flat Arena",
    lang: "rust",
    code: "if end - start <= 2 {\n  nodes.push(Leaf { start, end });\n  return id;\n}\n// Post-order push -> root = 6\n// Zero Box<T> heap pointers!",
    code_width: 56mm,
    note_width: 55mm,
    accent: rgb("#6B46C1"),
    divider: false,
    note: [
      *Why a flat `Vec<KdNode>` arena?* Instead of scattering tiny `Box` nodes across RAM, every node lives side-by-side in one array and references children by integer index (`left: 2, right: 5`). Leaves just store a `[start..end]` slice into `indices`, stopping when `<= 2` atoms remain.
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.5, 11.4)
      content((5.35, 2.75), text(size: 7.5pt, weight: "bold", fill: c_ink)[`nodes: Vec<KdNode>`  (post-order arena; children built before parent)])
      array_strip(
        (0.0, 1.55),
        ("L 0..1", "L 1..3", "y=6.0", "L 3..4", "L 4..6", "x=9.5", "x=8.5"),
        cell_w: 1.54,
        cell_h: 0.70,
        highlights: ("2": "teal", "5": "purple", "6": "blue"),
      )
      array_ptr((0.0, 1.55), 6, "root", side: "below", cell_w: 1.54, cell_h: 0.70, role: "blue")
      content((0.0 + 2.5 * 1.54, 1.24), text(font: mono_fonts, size: 6.7pt, fill: rgb("#00523D"))[l:0 r:1])
      content((0.0 + 5.5 * 1.54, 1.24), text(font: mono_fonts, size: 6.7pt, fill: rgb("#4C1D95"))[l:3 r:4])

      content((2.65, 0.36), text(size: 7.3pt, weight: "bold", fill: c_muted)[`indices` (reordered in-place):])
      array_strip(
        (5.20, 0.05),
        ("A1", "A2", "A4", "A0", "A5", "A3"),
        cell_w: 0.86,
        cell_h: 0.58,
        show_indices: true,
        index_side: "below",
      )
    }),
  )

  #pitfall_block(
    title: "What breaks if you cut corners during KD-Tree build?",
    items: (
      [*Sorting the whole slice at every level instead of Quickselect:* Turns an `O(N log N)` build into `O(N log^2 N)` — noticeably slower on the 300k-atom ribosome (`4V5D`).],
      [*Using `leaf_capacity = 1` instead of `B = 8..32`:* Doubles tree height and node count; scanning a tiny contiguous 16-atom leaf in L1 cache is much faster than chasing extra tree branches.],
      [*Using Rust's `partial_cmp().unwrap()` on `f64`:* Panics if any coordinate is `NaN`; always use `f64::total_cmp` for deterministic ordering.],
    ),
  )

  #complexity_bar(
    time: "O(N log N) build",
    space: "O(N) flat arena",
    invariant: "Every atom in a left subtree has coord <= split_val; every atom in a right subtree has coord >= split_val.",
  )
]
