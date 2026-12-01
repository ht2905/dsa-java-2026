// Upgraded Uniform Spatial Grid (2D Cross-Section) — Sheet 2: Radius + Cell-AABB Pruning
// Compile:
//   typst compile --root .. 02-radius-aabb-pruning.typ 02-radius-aabb-pruning.svg
//   typst compile --root .. --ppi 240 02-radius-aabb-pruning.typ 02-radius-aabb-pruning.png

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

#let draw_grid_query(ox, oy, cell_fills: (:), pruned_cells: (), roles_map: (:), show_box: false) = {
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
  // Highlight 3x3 candidate bounding box cx in 0..=2, cy in 0..=2
  if show_box {
    rect((ox, oy), (ox + 3 * cw, oy + 3 * ch), fill: none, stroke: (paint: rgb("#C26A00"), thickness: 1.35pt))
  }
  for c in pruned_cells {
    let (cx, cy, fx, fy) = c
    cross_mark((ox + (cx + fx) * cw, oy + (cy + fy) * ch), size: 0.16, color: rgb("#C81E1E"))
  }

  // Query circle q = (6.5, 6.5), r = 2.5
  let q = pt(ox, oy, 6.5, 6.5)
  circle(q, radius: (2.5 * sx, 2.5 * sy), fill: rgb("#E8F3FA").transparentize(55%), stroke: (paint: rgb("#0072B2"), thickness: 1.1pt, dash: "dashed"))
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
  title: "Upgraded Spatial Grid — 2. Radius Search & Cell-AABB Corner Pruning",
  subtitle: "Skipping corner cells before memory lookup by testing the exact box-to-point distance (q = (6.5, 6.5), r = 2.5 Å, r² = 6.25)",
  lang: "Rust (simplified)",
)[
  #step_row(
    tag: "Step 1 · Candidate Box",
    lang: "rust",
    code: "q_cell = (1, 1)  // floor(6.5/4)\nspan   = ceil(r / h) = 1\n// Candidate 3x3 box:\n//   cx in 0..=2, cy in 0..=2\n// (cell (3,1) is never touched!)",
    code_width: 57mm,
    note_width: 55mm,
    accent: rgb("#C26A00"),
    note: [
      *Only check the local neighborhood.* Since `r = 2.5 <= h = 4.0`, the circle can reach at most `1` cell away in any direction (`span = 1`). That immediately ignores column `3` (`A3`) and narrows the whole protein down to a `3 × 3` box (or `3 × 3 × 3 = 27` cells in 3D).
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.3, 11.2)
      draw_grid_query(
        0.0, 0.15,
        cell_fills: ("0,0": rgb("#FEF3E2").transparentize(55%), "0,1": rgb("#FEF3E2").transparentize(55%), "0,2": rgb("#FEF3E2").transparentize(55%), "1,0": rgb("#FEF3E2").transparentize(55%), "1,1": rgb("#E8F3FA"), "1,2": rgb("#FEF3E2").transparentize(55%), "2,0": rgb("#FEF3E2").transparentize(55%), "2,1": rgb("#FEF3E2").transparentize(55%), "2,2": rgb("#FEF3E2").transparentize(55%)),
        roles_map: ("A3": "ghost"),
        show_box: true,
      )
      content((8.05, 2.35), text(size: 7.5pt, weight: "bold", fill: rgb("#7C3D00"))[Why a bounding box wastes work:])
      content((8.05, 1.85), text(size: 7.3pt, fill: c_ink)[A circle/sphere is round, but the grid box])
      content((8.05, 1.48), text(size: 7.3pt, fill: c_ink)[has square corners that stick far outside `r`.])
      content((8.05, 0.92), text(font: mono_fonts, size: 7.1pt, weight: "semibold", fill: rgb("#004C78"))[In 3D: sphere = π/6 ≈ 52.4% of cube])
      content((8.05, 0.54), text(size: 7.1pt, fill: c_muted)[Almost half the 3D box volume is dead corners!])
    }),
  )

  #step_row(
    tag: "Step 2 · AABB Pruning",
    lang: "rust",
    code: "// Closest point in cell to q:\nclx = q.x.clamp(cx*h, (cx+1)*h)\ncly = q.y.clamp(cy*h, (cy+1)*h)\nmin_d2 = (q.x-clx)^2 + (q.y-cly)^2\nif min_d2 > r_sq { continue; }",
    code_width: 57mm,
    note_width: 55mm,
    accent: rgb("#C81E1E"),
    note: [
      *Clamp `q` to each cell's walls.* Clamping finds the single closest corner/edge point of that cell to `q` in `O(1)` math. For `(0,0)`, the closest corner `(4,4)` is `d^2 = 12.5 > 6.25` away -> *PRUNED* before ever looking up the hash table! Same for `(0,2)` and `(2,0)`.
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.3, 11.2)
      draw_grid_query(
        0.0, 0.15,
        cell_fills: ("0,0": rgb("#FDF2F2"), "0,2": rgb("#FDF2F2"), "2,0": rgb("#FDF2F2"), "1,1": rgb("#E6F6F1"), "2,1": rgb("#E6F6F1")),
        pruned_cells: ((0, 0, 0.78, 0.25), (0, 2, 0.25, 0.25), (2, 0, 0.50, 0.50)),
        roles_map: ("A1": "danger", "A4": "danger", "A3": "ghost"),
        show_box: false,
      )
      // Draw line from q(6.5,6.5) to closest corner of (0,0) at (4,4)
      line(pt(0.0, 0.15, 6.5, 6.5), pt(0.0, 0.15, 4.0, 4.0), stroke: (paint: rgb("#C81E1E"), thickness: 1.35pt))
      circle(pt(0.0, 0.15, 4.0, 4.0), radius: 0.08, fill: rgb("#C81E1E"), stroke: none)

      // Compact AABB distance table on the right
      content((8.10, 2.95), text(size: 7.4pt, weight: "bold", fill: c_ink)[Corner-Cell AABB Test (`r² = 6.25`)])
      dp_grid(
        (5.55, 0.55),
        (
          ("(0,0)", "(4,4)", "12.5", "PRUNE"),
          ("(0,2)", "(4,8)", "8.5", "PRUNE"),
          ("(2,0)", "(8,4)", "8.5", "PRUNE"),
        ),
        col_labels: ("Cell", "Clamp", "d²", "Action"),
        highlights: ("0,3": "danger", "1,3": "danger", "2,3": "danger"),
        cell_w: 1.28,
        cell_h: 0.56,
      )
    }),
  )

  #step_row(
    tag: "Step 3 · CSR Slice Scan",
    lang: "rust",
    code: "// Surviving occupied cells:\n// (1,1) -> slice[2..3]: A2 (1.25) HIT\n// (2,1) -> slice[3..5]:\n//   A0 (4.00) HIT, A5 (11.25) miss\n// Result: {A2, A0}  (3 checks!)",
    code_width: 57mm,
    note_width: 55mm,
    accent: rgb("#008764"),
    divider: false,
    note: [
      *Read only contiguous CSR slices.* After AABB pruning, only 2 occupied cells survive: `(1, 1)` and `(2, 1)`. We read `sorted_atoms[2..3]` and `sorted_atoms[3..5]` straight from L1 cache — just *3 distance checks* total to find `{A2, A0}`!
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.3, 11.2)
      draw_grid_query(
        0.0, 0.15,
        cell_fills: ("0,0": rgb("#F3F4F6"), "0,2": rgb("#F3F4F6"), "2,0": rgb("#F3F4F6"), "1,1": rgb("#E6F6F1"), "2,1": rgb("#E6F6F1")),
        roles_map: ("A2": "teal", "A0": "teal", "A5": "amber", "A1": "ghost", "A4": "ghost", "A3": "ghost"),
      )

      content((8.25, 2.65), text(size: 7.4pt, weight: "bold", fill: c_ink)[Sequential reads in `sorted_atoms`])
      array_strip(
        (5.65, 1.55),
        ("A1", "A4", "A2", "A0", "A5", "A3"),
        cell_w: 0.86,
        cell_h: 0.62,
        highlights: ("0": "ghost", "1": "ghost", "2": "teal", "3": "teal", "4": "amber", "5": "ghost"),
        window: (2, 4),
        show_indices: true,
        index_side: "below",
      )
      content((8.25, 0.72), text(font: mono_fonts, size: 7.1pt, weight: "semibold", fill: rgb("#00523D"))[Hits: A2 (1.25), A0 (4.00)])
      content((8.25, 0.34), text(size: 7.1pt, fill: c_muted)[Skipped A1, A4 (AABB pruned) & A3 (outside box)])
    }),
  )

  #pitfall_block(
    title: "Why Uniform Grid shines on real proteins — and when it breaks",
    items: (
      [*Biological superpower (Steric Exclusion):* Real atoms cannot overlap (\~1–1.5 Å minimum spacing), so every `h^3` cell holds at most a bounded constant number of atoms -> `O(1 + K)` expected query time!],
      [*Adversarial weakness (Experiment E4):* On a clustered synthetic cloud where 10,000 points pile into one cell, the Grid degrades to `O(N)` while KD-Tree keeps subdividing cleanly.],
      [*Querying `r >> h`:* If `r = 20 Å` on an `h = 2 Å` grid, `span = 10` checks `(21)^3 = 9,261` cells — always tune `h` near your typical query radius `r`.],
    ),
  )

  #complexity_bar(
    time: "O(1 + K) avg (h ≈ r, bounded density); O(N) worst",
    space: "O(N + G) CSR arrays",
    invariant: "A cell is skipped only when its closest corner/edge point to q is strictly farther than r.",
  )
]
