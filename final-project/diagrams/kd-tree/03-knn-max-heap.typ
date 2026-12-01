// Balanced 3D KD-Tree (2D Cross-Section) — Sheet 3: k-NN with Bounded Max-Heap
// Compile:
//   typst compile --root .. 03-knn-max-heap.typ 03-knn-max-heap.svg
//   typst compile --root .. --ppi 240 03-knn-max-heap.typ 03-knn-max-heap.png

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

#let draw_knn_scene(ox, oy, radius_r, circle_role: "amber", roles_map: (:), prune_right: false) = {
  import cetz.draw: *
  let w = 16 * sx
  let h = 12 * sy
  rect((ox, oy), (ox + w, oy + h), fill: white, stroke: (paint: rgb("#94A3B8"), thickness: 0.75pt))

  if prune_right {
    rect(pt(ox, oy, 9.5, 0), pt(ox, oy, 16, 12), fill: rgb("#FDF2F2"), stroke: none)
    content(pt(ox, oy, 12.8, 10.4), text(size: 7.1pt, weight: "bold", fill: rgb("#C81E1E"))[PRUNED])
  }

  line(pt(ox, oy, 8.5, 0), pt(ox, oy, 8.5, 12), stroke: (paint: rgb("#94A3B8"), thickness: 0.85pt))
  line(pt(ox, oy, 0, 6.0), pt(ox, oy, 8.5, 6.0), stroke: (paint: rgb("#94A3B8"), thickness: 0.85pt))
  line(pt(ox, oy, 9.5, 0), pt(ox, oy, 9.5, 12), stroke: (paint: if prune_right { rgb("#C81E1E") } else { rgb("#94A3B8") }, thickness: if prune_right { 1.4pt } else { 0.85pt }))

  let q = pt(ox, oy, 6.5, 6.5)
  let cs = role_style(circle_role)
  let rx = calc.min(radius_r * sx, 2.05)
  let ry = calc.min(radius_r * sy, 1.40)
  circle(q, radius: (rx, ry), fill: cs.fill.transparentize(55%), stroke: (paint: cs.stroke, thickness: 1.1pt, dash: "dashed"))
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

#dsa_sheet(
  title: "Balanced KD-Tree — 3. Exact k-NN via Bounded Max-Heap",
  subtitle: "Finding the k = 2 nearest atoms to q = (6.5, 6.5) by shrinking a dynamic search radius as better neighbors are found",
  lang: "Rust (simplified)",
)[
  #step_row(
    tag: "Step 1 · Fill Heap",
    lang: "rust",
    code: "// Near: #6 -> #2 -> Leaf #1\nheap.push((1.25, A2))\nheap.push((21.25, A4))\n// heap.len() == k (2)!\nworst = heap.peek() // 21.25",
    code_width: 57mm,
    note_width: 55mm,
    accent: rgb("#C26A00"),
    note: [
      *Why a Max-Heap (not Min-Heap)?* We only care about kicking out the *worst* (farthest) of our top-`k` picks. Putting the farthest atom (`A4`, `d^2 = 21.25`) on top gives `O(1)` access to our current search radius: `r_now^2 = 21.25`.
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.3, 11.2)
      draw_knn_scene(0.0, 0.15, 4.61, circle_role: "amber", roles_map: ("A2": "teal", "A4": "amber"))

      stack_view((5.7, 0.75), ("A2  (d²=1.25)", "A4  (d²=21.25)"), width: 2.85, cell_h: 0.68, highlights: ("0": "teal", "1": "amber"), title: "Max-Heap (k = 2)")
      ptr_badge((9.85, 1.77), "peek()", role: "amber", width: 1.45, height: 0.48, name: "pk")
      ptr_arrow("pk.w", (8.60, 1.77), role: "amber", style: "new")
      content((8.25, 0.30), text(font: mono_fonts, size: 7.2pt, weight: "semibold", fill: rgb("#7C3D00"))[worst_d_sq = 21.25 (wide circle)])
    }),
  )

  #step_row(
    tag: "Step 2 · Shrink Radius",
    lang: "rust",
    code: "// #2 & #6: d^2 <= 21.25 -> CROSS\n// #5 -> near Leaf #3 (A0):\nd2(A0) = 4.00 < worst (21.25)\nheap.pop()          // evict A4\nheap.push((4.0, A0)) // worst=4",
    code_width: 57mm,
    note_width: 55mm,
    accent: rgb("#008764"),
    note: [
      *The circle snaps tight!* Because `21.25` is huge, we cross `#6` (`4.0 <= 21.25`) into `Leaf #3` and discover `A0` at `d^2 = 4.00`. We evict `A4` (`21.25`) and push `A0`. Instantly, our dynamic search radius collapses from `21.25` down to `4.00`!
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.3, 11.2)
      draw_knn_scene(0.0, 0.15, 2.0, circle_role: "teal", roles_map: ("A2": "teal", "A0": "teal", "A4": "ghost", "A1": "ghost"))

      stack_view((5.7, 0.75), ("A2  (d²=1.25)", "A0  (d²=4.00)"), width: 2.85, cell_h: 0.68, highlights: ("0": "teal", "1": "teal"), title: "Max-Heap (updated)")
      ptr_badge((9.95, 1.77), "pop A4", role: "danger", width: 1.45, height: 0.48, name: "popb")
      broken_arrow((8.60, 1.77), "popb.w", cross_t: 0.5)
      content((8.25, 0.30), text(font: mono_fonts, size: 7.2pt, weight: "semibold", fill: rgb("#00523D"))[worst_d_sq = 4.00 (tight circle!)])
    }),
  )

  #step_row(
    tag: "Step 3 · Prune & Finish",
    lang: "rust",
    code: "// Back at #5 (x=9.5):\n// delta = -3.0 -> d^2 = 9.00\n// 9.00 > worst (4.00)\n//   -> PRUNE Leaf #4 {A5,A3}!\n// Return sorted: [A2, A0]",
    code_width: 57mm,
    note_width: 55mm,
    accent: rgb("#C81E1E"),
    divider: false,
    note: [
      *Branch-and-bound pays off.* Back at `#5`, the wall `x = 9.5` is `delta^2 = 9.00` away — strictly larger than our shrunk `worst_d_sq = 4.00`. No atom past `x = 9.5` could ever beat `A0`, so we prune `Leaf #4` and return `[A2, A0]` sorted closest-first.
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.3, 11.2)
      draw_knn_scene(0.0, 0.15, 2.0, circle_role: "teal", roles_map: ("A2": "teal", "A0": "teal", "A1": "ghost", "A4": "ghost", "A5": "danger", "A3": "danger"), prune_right: true)

      content((8.15, 2.58), text(size: 7.6pt, weight: "bold", fill: c_ink)[Final 2-NN Answer (closest first)])
      array_strip((6.05, 1.50), ("A2 (1.25)", "A0 (4.00)"), cell_w: 2.10, cell_h: 0.68, highlights: ("0": "teal", "1": "teal"), show_indices: true, index_side: "below")
      content((8.15, 0.72), text(font: mono_fonts, size: 7.1pt, fill: rgb("#991B1B"))[Skipped Leaf \#4: 9.00 > 4.00])
      content((8.15, 0.30), text(size: 7.3pt, fill: c_muted)[2 distance checks saved out of 6 atoms])
    }),
  )

  #pitfall_block(
    title: "Why Max-Heap k-NN breaks if you get one detail wrong",
    items: (
      [*Pruning before `heap.len() == k`:* Until you have collected at least `k` atoms, your search radius is still `f64::INFINITY` — you *cannot* prune any branch yet!],
      [*Visiting the far branch before the near branch:* You still get the right answer, but `worst_d_sq` stays huge for much longer, destroying your pruning speedup.],
      [*Using a Min-Heap by mistake:* A Min-Heap puts the *closest* atom at `peek()`, so you can't tell what your `k`-th worst distance is without scanning the whole heap.],
    ),
  )

  #complexity_bar(
    time: "O(log N + k log k) avg; O(N log k) worst",
    space: "O(k + log N) heap + stack",
    invariant: "Once heap.len() == k, heap.peek().dist_sq is the exact tightest upper bound on the k-th nearest atom.",
  )
]
