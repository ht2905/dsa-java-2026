// Balanced 3D KD-Tree (2D Cross-Section) — Sheet 2: Exact Radius Search & Pruning
// Compile:
//   typst compile --root .. 02-radius-search.typ 02-radius-search.svg
//   typst compile --root .. --ppi 240 02-radius-search.typ 02-radius-search.png

#import "../dsa_kit.typ": *

#let sx = 0.29
#let sy = 0.25
#let pt(ox, oy, x, y) = (ox + x * sx, oy + y * sy)

#let atoms_data = (
  (id: "A0", x: 8.5, y: 6.5, dx: 0.30, dy: 0.24),
  (id: "A1", x: 2.0, y: 2.0, dx: 0.0, dy: 0.26),
  (id: "A2", x: 5.5, y: 6.0, dx: -0.34, dy: -0.22),
  (id: "A3", x: 14.5, y: 7.5, dx: 0.0, dy: 0.26),
  (id: "A4", x: 3.0, y: 9.5, dx: 0.0, dy: 0.26),
  (id: "A5", x: 9.5, y: 5.0, dx: 0.34, dy: -0.18),
)

#let draw_kd_scene(ox, oy, roles_map: (:), prune_right: false, active_split: none) = {
  import cetz.draw: *
  let w = 16 * sx
  let h = 12 * sy
  rect((ox, oy), (ox + w, oy + h), fill: white, stroke: (paint: rgb("#94A3B8"), thickness: 0.75pt))

  if prune_right {
    rect(pt(ox, oy, 9.5, 0), pt(ox, oy, 16, 12), fill: rgb("#FDF2F2"), stroke: none)
    content(pt(ox, oy, 12.8, 10.4), text(size: 7.2pt, weight: "bold", fill: rgb("#C81E1E"))[PRUNED])
  }

  let c6 = if active_split == 6 { rgb("#0072B2") } else { rgb("#94A3B8") }
  let c2 = if active_split == 2 { rgb("#008764") } else { rgb("#94A3B8") }
  let c5 = if active_split == 5 { rgb("#C81E1E") } else { rgb("#94A3B8") }
  line(pt(ox, oy, 8.5, 0), pt(ox, oy, 8.5, 12), stroke: (paint: c6, thickness: if active_split == 6 { 1.45pt } else { 0.85pt }))
  line(pt(ox, oy, 0, 6.0), pt(ox, oy, 8.5, 6.0), stroke: (paint: c2, thickness: if active_split == 2 { 1.45pt } else { 0.85pt }))
  line(pt(ox, oy, 9.5, 0), pt(ox, oy, 9.5, 12), stroke: (paint: c5, thickness: if active_split == 5 { 1.45pt } else { 0.85pt }))

  let q = pt(ox, oy, 6.5, 6.5)
  circle(q, radius: (2.5 * sx, 2.5 * sy), fill: rgb("#E8F3FA").transparentize(60%), stroke: (paint: rgb("#0072B2"), thickness: 1.05pt, dash: "dashed"))
  circle(q, radius: 0.08, fill: rgb("#0072B2"), stroke: none)
  content((q.at(0) - 0.16, q.at(1) + 0.24), text(font: mono_fonts, size: 7.1pt, weight: "bold", fill: rgb("#004C78"))[q])

  for a in atoms_data {
    let role = roles_map.at(a.id, default: "base")
    let s = role_style(role)
    let p = pt(ox, oy, a.x, a.y)
    circle(p, radius: 0.10, fill: s.stroke, stroke: (paint: white, thickness: 0.6pt))
    content((p.at(0) + a.dx, p.at(1) + a.dy), text(font: mono_fonts, size: 6.9pt, weight: "semibold", fill: s.text)[#a.id])
  }
}

#let draw_mini_tree(tx, ty, node_roles: (:), pruned_edge: false) = {
  import cetz.draw: *
  stub_node((tx, ty + 2.40), [x=8.5], role: node_roles.at("6", default: "base"), width: 1.24, height: 0.48, name: "n6")
  content((tx, ty + 2.80), text(font: mono_fonts, size: 6.6pt, fill: c_muted)[\#6])

  stub_node((tx - 1.55, ty + 1.30), [y=6.0], role: node_roles.at("2", default: "base"), width: 1.20, height: 0.46, name: "n2")
  content((tx - 2.34, ty + 1.30), text(font: mono_fonts, size: 6.5pt, fill: c_muted)[\#2])

  stub_node((tx + 1.55, ty + 1.30), [x=9.5], role: node_roles.at("5", default: "base"), width: 1.20, height: 0.46, name: "n5")
  content((tx + 2.34, ty + 1.30), text(font: mono_fonts, size: 6.5pt, fill: c_muted)[\#5])

  stub_node((tx - 2.35, ty + 0.12), [L\#0: A1], role: node_roles.at("0", default: "base"), width: 1.26, height: 0.46, name: "l0")
  stub_node((tx - 0.78, ty + 0.12), [L\#1: A2,A4], role: node_roles.at("1", default: "base"), width: 1.52, height: 0.46, name: "l1")
  stub_node((tx + 0.85, ty + 0.12), [L\#3: A0], role: node_roles.at("3", default: "base"), width: 1.26, height: 0.46, name: "l3")
  stub_node((tx + 2.42, ty + 0.12), [L\#4: A5,A3], role: node_roles.at("4", default: "base"), width: 1.52, height: 0.46, name: "l4")

  graph_edge("n6.s", "n2.n", directed: true, role: if node_roles.at("2", default: "base") != "base" { "blue" } else { "base" })
  graph_edge("n6.s", "n5.n", directed: true, role: if node_roles.at("5", default: "base") != "base" { "amber" } else { "base" })
  graph_edge("n2.s", "l0.n", directed: true, role: if node_roles.at("0", default: "base") != "base" { "amber" } else { "base" })
  graph_edge("n2.s", "l1.n", directed: true, role: if node_roles.at("1", default: "base") != "base" { "teal" } else { "base" })
  graph_edge("n5.s", "l3.n", directed: true, role: if node_roles.at("3", default: "base") != "base" { "teal" } else { "base" })
  if pruned_edge {
    broken_arrow("n5.s", "l4.n", cross_t: 0.52)
  } else {
    graph_edge("n5.s", "l4.n", directed: true)
  }
}

#dsa_sheet(
  title: "Balanced KD-Tree — 2. Exact Radius Search & Hyperplane Pruning",
  subtitle: "Finding all atoms within r = 2.5 Å (r² = 6.25) of ligand center q = (6.5, 6.5) without checking unreachable branches",
  lang: "Rust (simplified)",
)[
  #step_row(
    tag: "Step 1 · Near Descent",
    lang: "rust",
    code: "// #6 (x=8.5): delta = -2.0 -> #2\n// #2 (y=6.0): delta = +0.5 -> L#1\nd2(A2) =  1.25 <= 6.25 // HIT!\nd2(A4) = 21.25 >  6.25 // miss",
    code_width: 57mm,
    note_width: 55mm,
    note: [
      *Always walk toward `q` first.* At each split, `delta = q[axis] - split_val` tells which side holds `q`. We land in `Leaf #1`, compare squared distances (no slow `sqrt()`!), and record `A2` (`1.25 <= 6.25`) as our first hit.
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.3, 11.2)
      draw_kd_scene(0.0, 0.15, roles_map: ("A2": "teal", "A4": "ghost"), active_split: 2)
      draw_mini_tree(8.1, 0.25, node_roles: ("6": "blue", "2": "blue", "1": "teal"))
    }),
  )

  #step_row(
    tag: "Step 2 · Cross Boundary",
    lang: "rust",
    code: "// Back at #2 (y=6.0):\n//   0.25 <= 6.25 -> CROSS L#0\n//   L#0: d2(A1)=40.5 -> miss\n// Back at #6 (x=8.5):\n//   4.00 <= 6.25 -> CROSS #5",
    code_width: 57mm,
    note_width: 55mm,
    accent: rgb("#C26A00"),
    note: [
      *Does the query circle cross the wall?* On the way back up, `delta^2` is the squared distance from `q` to the split line. Both `y=6.0` (`0.25 <= 6.25`) and `x=8.5` (`4.00 <= 6.25`) touch the dashed circle, so we *must* inspect their far sides to guarantee 100% exactness.
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.3, 11.2)
      draw_kd_scene(0.0, 0.15, roles_map: ("A2": "teal", "A1": "ghost", "A4": "ghost"), active_split: 6)
      line(pt(0.0, 0.15, 6.5, 6.5), pt(0.0, 0.15, 8.5, 6.5), stroke: (paint: rgb("#C26A00"), thickness: 1.4pt))
      content((0.0 + 8 * sx, -0.10), text(font: mono_fonts, size: 6.8pt, weight: "bold", fill: rgb("#7C3D00"))[Δ(q, x=8.5) = 2.0 <= r (must cross)])
      draw_mini_tree(8.1, 0.25, node_roles: ("6": "amber", "2": "amber", "1": "teal", "0": "ghost", "5": "amber"))
    }),
  )

  #step_row(
    tag: "Step 3 · Hit & Prune",
    lang: "rust",
    code: "// #5 (x=9.5): delta = -3.0 -> L#3\n//   L#3: d2(A0) = 4.00 -> HIT!\n// Back at #5:\n//   delta^2 = 9.00 > 6.25\n//   -> PRUNE L#4!  Result: {A2,A0}",
    code_width: 57mm,
    note_width: 55mm,
    accent: rgb("#C81E1E"),
    divider: false,
    note: [
      *Instant branch elimination.* At `#5`, `Leaf #3` yields hit `A0` (`d^2 = 4.0`). Then we check the wall `x = 9.5`: it is `3.0 Å` away (`delta^2 = 9.0 > 6.25`), completely outside the circle! We prune `Leaf #4` and never even compute distances to `A5` or `A3`.
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.3, 11.2)
      draw_kd_scene(0.0, 0.15, roles_map: ("A2": "teal", "A0": "teal", "A1": "ghost", "A4": "ghost", "A5": "danger", "A3": "danger"), prune_right: true, active_split: 5)
      line(pt(0.0, 0.15, 6.5, 6.5), pt(0.0, 0.15, 9.5, 6.5), stroke: (paint: rgb("#C81E1E"), thickness: 1.4pt))
      content((0.0 + 8 * sx, -0.10), text(font: mono_fonts, size: 6.8pt, weight: "bold", fill: rgb("#991B1B"))[Δ(q, x=9.5) = 3.0 > r (prune far)])
      draw_mini_tree(8.1, 0.25, node_roles: ("6": "base", "2": "base", "1": "teal", "0": "ghost", "5": "danger", "3": "teal", "4": "ghost"), pruned_edge: true)
    }),
  )

  #pitfall_block(
    title: "Common Radius-Search bugs to avoid",
    items: (
      [*Using strict `<` instead of `<=` on `delta * delta <= r_sq`:* Misses atoms lying *exactly* on a split plane at distance `r` (fails edge-case test E1 against Brute Force).],
      [*Calling `sqrt()` inside the leaf loop:* `dx*dx + dy*dy + dz*dz <= r*r` gives the exact same boolean answer while avoiding an expensive floating-point square root on every candidate atom.],
      [*Expecting `O(log N)` when `r` is huge:* If the query sphere covers most of the protein, `delta^2 <= r^2` is true everywhere and search degrades toward `O(N)`.],
    ),
  )

  #complexity_bar(
    time: "O(log N + K) small r; O(N^(2/3) + K) general 3D; O(N) worst",
    space: "O(log N) recursion stack",
    invariant: "A far subtree is pruned only when every point inside it is provably farther than r from q.",
  )
]
