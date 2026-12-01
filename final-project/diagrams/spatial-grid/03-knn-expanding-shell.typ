// Upgraded Uniform Spatial Grid (2D Cross-Section) — Sheet 3: Expanding-Shell k-NN
// Compile:
//   typst compile --root .. 03-knn-expanding-shell.typ 03-knn-expanding-shell.svg
//   typst compile --root .. --ppi 240 03-knn-expanding-shell.typ 03-knn-expanding-shell.png

#import "../dsa_kit.typ": *

#let sx = 0.29
#let sy = 0.25
#let pt(ox, oy, x, y) = (ox + x * sx, oy + y * sy)

#let atoms_data = (
  (id: "A0", x: 8.5, y: 6.5, dx: 0.34, dy: 0.16),
  (id: "A1", x: 2.0, y: 2.0, dx: 0.0, dy: 0.25),
  (id: "A2", x: 5.5, y: 6.0, dx: -0.34, dy: -0.20),
  (id: "A3", x: 14.5, y: 7.5, dx: 0.0, dy: 0.25),
  (id: "A4", x: 3.0, y: 9.5, dx: 0.0, dy: 0.25),
  (id: "A5", x: 9.5, y: 5.0, dx: 0.36, dy: -0.10),
)

#let draw_shell_grid(ox, oy, cell_fills: (:), roles_map: (:), show_stop_wall: false) = {
  import cetz.draw: *
  let cw = 4 * sx
  let ch = 4 * sy
  for cx in range(4) {
    for cy in range(3) {
      let key = str(cx) + "," + str(cy)
      let fill_col = cell_fills.at(key, default: white)
      rect(
        (ox + cx * cw, oy + cy * ch),
        (ox + (cx + 1) * cw, oy + (cy + 1) * ch),
        fill: fill_col,
        stroke: (paint: rgb("#94A3B8"), thickness: 0.75pt),
      )
    }
  }
  if show_stop_wall {
    line((ox + 3 * cw, oy), (ox + 3 * cw, oy + 3 * ch), stroke: (paint: rgb("#C81E1E"), thickness: 1.55pt))
    content((ox + 3.5 * cw, oy + 2.55 * ch), text(size: 7.0pt, weight: "bold", fill: rgb("#C81E1E"))[STOP])
  }

  let q = pt(ox, oy, 6.5, 6.5)
  circle(q, radius: 0.08, fill: rgb("#0072B2"), stroke: none)
  content((q.at(0) - 0.14, q.at(1) + 0.24), text(font: mono_fonts, size: 7.0pt, weight: "bold", fill: rgb("#004C78"))[q])

  for a in atoms_data {
    let role = roles_map.at(a.id, default: "base")
    let s = role_style(role)
    let p = pt(ox, oy, a.x, a.y)
    circle(p, radius: 0.095, fill: s.stroke, stroke: (paint: white, thickness: 0.6pt))
    content((p.at(0) + a.dx, p.at(1) + a.dy), text(font: mono_fonts, size: 6.8pt, weight: "semibold", fill: s.text)[#a.id])
  }
}

#dsa_sheet(
  title: "Upgraded Spatial Grid — 3. Expanding-Shell k-NN Search",
  subtitle: "Finding the k = 2 nearest atoms to q = (6.5, 6.5) by peeling concentric grid rings outward until no outer ring can beat the heap",
  lang: "Rust (simplified)",
)[
  #step_row(
    tag: "Step 1 · Layer 0 (Center)",
    lang: "rust",
    code: "// Start at q_cell = (1, 1)\n// Layer 0 has 1 atom: A2 (1.25)\nheap.push((1.25, A2))\n// heap.len() == 1 < k (2)\n// -> MUST expand to Layer 1!",
    code_width: 57mm,
    note_width: 55mm,
    note: [
      *Start inside `q`'s own cell.* Layer `0` is just cell `(1, 1)`. We find `A2` (`d^2 = 1.25`) and push it onto our Max-Heap. Because we need `k = 2` neighbors and only have `1` so far, we cannot stop yet — expand outward!
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.3, 11.2)
      draw_shell_grid(
        0.0, 0.15,
        cell_fills: ("1,1": rgb("#E8F3FA")),
        roles_map: ("A2": "teal"),
      )
      stack_view((5.85, 0.85), ("A2  (d²=1.25)", "(empty slot)"), width: 2.85, cell_h: 0.66, highlights: ("0": "teal", "1": "ghost"), title: "Max-Heap (1 of 2 filled)")
      content((7.95, 0.35), text(font: mono_fonts, size: 7.0pt, weight: "semibold", fill: rgb("#004C78"))[worst_d_sq = +∞ (keep expanding)])
    }),
  )

  #step_row(
    tag: "Step 2 · Layer 1 (Ring)",
    lang: "rust",
    code: "// Scan 8-cell ring around (1,1):\n// A1(40.5), A4(21.25), A0(4.0),\n// A5(11.25) -> keep best 2!\n// heap = [A0 (4.0), A2 (1.25)]\nworst_d_sq = 4.00",
    code_width: 57mm,
    note_width: 55mm,
    accent: rgb("#C26A00"),
    note: [
      *Peel the 1st ring around `(1, 1)`.* Layer `1` checks all 8 surrounding cells (26 in 3D). After testing `A1`, `A4`, `A0`, and `A5`, our Max-Heap keeps the 2 closest: `A2 (1.25)` and `A0 (4.00)`. Now our worst distance is tightened to `4.00`.
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.3, 11.2)
      draw_shell_grid(
        0.0, 0.15,
        cell_fills: ("1,1": rgb("#E6F6F1"), "0,0": rgb("#FEF3E2"), "0,1": rgb("#FEF3E2"), "0,2": rgb("#FEF3E2"), "1,0": rgb("#FEF3E2"), "1,2": rgb("#FEF3E2"), "2,0": rgb("#FEF3E2"), "2,1": rgb("#FEF3E2"), "2,2": rgb("#FEF3E2")),
        roles_map: ("A2": "teal", "A0": "teal", "A1": "amber", "A4": "amber", "A5": "amber"),
      )
      stack_view((5.85, 0.85), ("A2  (d²=1.25)", "A0  (d²=4.00)"), width: 2.85, cell_h: 0.66, highlights: ("0": "teal", "1": "teal"), title: "Max-Heap (k = 2 full!)")
      ptr_badge((10.0, 1.84), "peek()", role: "teal", width: 1.40, height: 0.46, name: "p1")
      ptr_arrow("p1.w", (8.75, 1.84), role: "teal", style: "new")
      content((7.95, 0.35), text(font: mono_fonts, size: 7.0pt, weight: "semibold", fill: rgb("#00523D"))[worst_d_sq = 4.00 (r_now = 2.0 Å)])
    }),
  )

  #step_row(
    tag: "Step 3 · Early Stop!",
    lang: "rust",
    code: "// Before scanning Layer 2 (cx=3):\n// Nearest wall is x = 12.0:\n//   dx = 12.0 - 6.5 = 5.5\n//   min_shell_d2 = 30.25 > 4.00\n// -> STOP! Return [A2, A0]",
    code_width: 57mm,
    note_width: 55mm,
    accent: rgb("#C81E1E"),
    divider: false,
    note: [
      *Guaranteed exact early exit.* Before entering Layer `2`, we compute the shortest distance from `q` to Layer `2`'s inner wall (`x = 12.0`). Since `5.5^2 = 30.25 > 4.00`, no atom in Layer `2` (or beyond!) can ever beat `A0`. We stop and skip `A3` completely!
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.3, 11.2)
      draw_shell_grid(
        0.0, 0.15,
        cell_fills: ("1,1": rgb("#E6F6F1"), "2,1": rgb("#E6F6F1"), "3,0": rgb("#FDF2F2"), "3,1": rgb("#FDF2F2"), "3,2": rgb("#FDF2F2")),
        roles_map: ("A2": "teal", "A0": "teal", "A1": "ghost", "A4": "ghost", "A5": "ghost", "A3": "danger"),
        show_stop_wall: true,
      )
      // Distance segment from q(6.5,6.5) to x=12.0
      line(pt(0.0, 0.15, 6.5, 6.5), pt(0.0, 0.15, 12.0, 6.5), stroke: (paint: rgb("#C81E1E"), thickness: 1.35pt))

      content((8.15, 2.58), text(size: 7.5pt, weight: "bold", fill: c_ink)[Final 2-NN Answer (closest first)])
      array_strip((6.05, 1.50), ("A2 (1.25)", "A0 (4.00)"), cell_w: 2.10, cell_h: 0.66, highlights: ("0": "teal", "1": "teal"), show_indices: true, index_side: "below")
      content((8.15, 0.72), text(font: mono_fonts, size: 7.0pt, fill: rgb("#991B1B"))[Layer 2 skipped: 30.25 > 4.00])
      content((8.15, 0.34), text(size: 7.1pt, fill: c_muted)[Matches KD-Tree & Brute Force 100%!])
    }),
  )

  #pitfall_block(
    title: "Subtle bugs in Expanding-Shell k-NN",
    items: (
      [*Stopping as soon as `heap.len() == k`:* WRONG! If `q` sits near the corner of cell `(1, 1)`, an atom in neighboring Layer `1` can be much closer than an atom at the far corner of Layer `0`. Always wait until `min_shell_d2 > worst_d_sq`!],
      [*Sparse/outlier queries:* If `q` is placed far out in empty space (no atoms nearby), shells expand through empty cells (`O(L^3)` empty lookups in 3D) — a great contrast where KD-Tree jumps straight to the nearest populated leaf.],
      [*Forgetting to guard against `k > N`:* Cap the loop when all occupied cells have been visited (or `layer` exceeds the grid's max bounding span) so you never loop forever!],
    ),
  )

  #complexity_bar(
    time: "O(k log k) avg (dense pocket); O(N + L^3) sparse worst",
    space: "O(k) bounded Max-Heap",
    invariant: "Terminate at layer L only when heap.len() == k and min_dist_sq(q, shell L) > heap.peek().dist_sq.",
  )
]
