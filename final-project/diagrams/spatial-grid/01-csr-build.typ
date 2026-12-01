// Upgraded Uniform Spatial Grid (2D Cross-Section) — Sheet 1: Compact CSR Build
// Compile:
//   typst compile --root .. 01-csr-build.typ 01-csr-build.svg
//   typst compile --root .. --ppi 240 01-csr-build.typ 01-csr-build.png

#import "../dsa_kit.typ": *

#let sx = 0.29
#let sy = 0.25
#let pt(ox, oy, x, y) = (ox + x * sx, oy + y * sy)

#let atoms_data = (
  (id: "A0", x: 8.5, y: 6.5, dx: 0.34, dy: 0.16),
  (id: "A1", x: 2.0, y: 2.0, dx: 0.0, dy: 0.26),
  (id: "A2", x: 5.5, y: 6.0, dx: 0.0, dy: 0.26),
  (id: "A3", x: 14.5, y: 7.5, dx: 0.0, dy: 0.26),
  (id: "A4", x: 3.0, y: 9.5, dx: 0.0, dy: 0.26),
  (id: "A5", x: 9.5, y: 5.0, dx: 0.36, dy: -0.10),
)

#let draw_grid_4x3(ox, oy, cell_fills: (:), roles_map: (:)) = {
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
  // Axis cell indices
  for cx in range(4) {
    content((ox + (cx + 0.5) * cw, oy - 0.22), text(font: mono_fonts, size: 6.6pt, fill: c_muted)[#cx])
  }
  for cy in range(3) {
    content((ox - 0.24, oy + (cy + 0.5) * ch), text(font: mono_fonts, size: 6.6pt, fill: c_muted)[#cy])
  }
  for a in atoms_data {
    let role = roles_map.at(a.id, default: "base")
    let s = role_style(role)
    let p = pt(ox, oy, a.x, a.y)
    circle(p, radius: 0.10, fill: s.stroke, stroke: (paint: white, thickness: 0.6pt))
    content((p.at(0) + a.dx, p.at(1) + a.dy), text(font: mono_fonts, size: 6.9pt, weight: "semibold", fill: s.text)[#a.id])
  }
}

#dsa_sheet(
  title: "Upgraded Spatial Grid — 1. Compact CSR Build (vs. Naive HashGrid)",
  subtitle: "Replacing scattered per-cell heap Vecs with 2-pass Counting Sort + Prefix Sums (cell size h = 4.0 Å; 3D adds cz)",
  lang: "Rust (simplified)",
)[
  #step_row(
    tag: "Step 1 · Cell Hash",
    lang: "rust",
    code: "cx = (a.x / h).floor() as i32\ncy = (a.y / h).floor() as i32\n// A0=(2,1), A1=(0,0), A2=(1,1)\n// A3=(3,1), A4=(0,2), A5=(2,1)\n// 5 occupied cells (c = 0..4)",
    code_width: 57mm,
    note_width: 55mm,
    note: [
      *Snap each atom to a grid cube.* Dividing by `h = 4.0` and taking `.floor()` maps every atom to an integer cell `(cx, cy)`. Notice `A0` and `A5` both land in cell `(2, 1)` even though they sit at opposite ends of the input array.
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.4, 11.4)
      draw_grid_4x3(
        0.0, 0.20,
        cell_fills: ("2,1": rgb("#FEF3E2"), "1,1": rgb("#E8F3FA"), "0,0": rgb("#F1F5F9"), "0,2": rgb("#F1F5F9"), "3,1": rgb("#F1F5F9")),
        roles_map: ("A0": "amber", "A5": "amber", "A2": "blue"),
      )

      // Show why Naive HashGrid is slow (pointer chasing)
      content((8.15, 3.05), text(size: 7.4pt, weight: "bold", fill: rgb("#991B1B"))[Naive HashGrid (what we upgrade from)])
      stub_node((6.35, 2.35), [c3 (2,1)], role: "amber", width: 1.55, height: 0.46, name: "hc3")
      stub_node((9.55, 2.35), [Heap Vec: A0, A5], role: "danger", width: 2.35, height: 0.46, name: "hv3")
      ptr_arrow("hc3.e", "hv3.w", role: "danger")

      stub_node((6.35, 1.55), [c2 (1,1)], role: "blue", width: 1.55, height: 0.46, name: "hc2")
      stub_node((9.55, 1.55), [Heap Vec: A2], role: "danger", width: 2.35, height: 0.46, name: "hv2")
      ptr_arrow("hc2.e", "hv2.w", role: "danger")

      content((8.15, 0.72), text(size: 7.2pt, fill: c_muted)[5 separate heap allocations -> scattered RAM,])
      content((8.15, 0.34), text(size: 7.2pt, fill: c_muted)[extra allocator overhead & CPU cache misses.])
    }),
  )

  #step_row(
    tag: "Step 2 · Pass 1 & Prefix",
    lang: "rust",
    code: "// Pass 1: count atoms per cell\ncounts = [1, 1, 1, 2, 1]\n// Prefix sum -> start offsets\noffsets[i+1] = offsets[i] + cnt\n// offsets = [0, 1, 2, 3, 5, 6]",
    code_width: 57mm,
    note_width: 55mm,
    accent: rgb("#008764"),
    note: [
      *Reserve exact slices upfront.* Pass 1 just counts how many atoms live in each occupied cell `c0..c4`. A quick running total (prefix sum) turns those counts into `offsets` — telling each cell *exactly* where its slice starts and ends in one flat array.
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.4, 11.4)
      content((2.60, 2.85), text(size: 7.4pt, weight: "bold", fill: c_ink)[Cell IDs `c0..c4` & `counts`])
      array_strip(
        (0.0, 1.75),
        ("1", "1", "1", "2", "1"),
        cell_w: 1.05,
        cell_h: 0.62,
        highlights: ("3": "amber"),
        show_indices: false,
      )
      for (i, lbl) in ("(0,0)", "(0,2)", "(1,1)", "(2,1)", "(3,1)").enumerate() {
        content((0.0 + (i + 0.5) * 1.05, 1.44), text(font: mono_fonts, size: 6.4pt, fill: c_muted)[#lbl])
        content((0.0 + (i + 0.5) * 1.05, 2.55), text(font: mono_fonts, size: 6.5pt, fill: c_muted)[c#i])
      }

      // Arrow from counts to offsets
      ptr_arrow((5.45, 2.06), (6.15, 2.06), role: "teal", style: "new")
      content((5.80, 2.42), text(size: 6.7pt, weight: "bold", fill: rgb("#00523D"))[Σ])

      content((8.85, 2.85), text(size: 7.4pt, weight: "bold", fill: rgb("#00523D"))[`offsets` (prefix sum, len G+1)])
      array_strip(
        (6.30, 1.75),
        ("0", "1", "2", "3", "5", "6"),
        cell_w: 0.84,
        cell_h: 0.62,
        highlights: ("3": "amber", "4": "amber"),
        show_indices: true,
        index_side: "below",
      )
      content((8.85, 0.72), text(font: mono_fonts, size: 7.1pt, weight: "semibold", fill: rgb("#7C3D00"))[cell c3 (2,1) owns slice [3..5]])
      content((8.85, 0.34), text(size: 7.1pt, fill: c_muted)[Total length offsets[5] = 6 atoms])
    }),
  )

  #step_row(
    tag: "Step 3 · Pass 2 Scatter",
    lang: "rust",
    code: "cursor = offsets[..G].clone()\nfor (id, atom) in atoms {\n  let slot = cursor[cid];\n  sorted_atoms[slot] = id;\n  cursor[cid] += 1;\n}",
    code_width: 57mm,
    note_width: 55mm,
    accent: rgb("#6B46C1"),
    divider: false,
    note: [
      *Pack everything into one flat array.* Pass 2 writes each atom into its cell's next open slot and bumps `cursor[cid]`. Now `A0` and `A5` sit right next to each other at `sorted_atoms[3..5]` — zero per-cell `Vec`s, sequential L1 cache reads!
    ],
    cetz.canvas(length: 9.2mm, {
      import cetz.draw: *
      align_bounds(-0.4, 11.4)
      content((2.60, 3.16), text(size: 7.3pt, weight: "bold", fill: c_muted)[Raw input `atoms[0..6]` (unsorted)])
      array_strip(
        (0.0, 1.95),
        ("A0", "A1", "A2", "A3", "A4", "A5"),
        cell_w: 0.86,
        cell_h: 0.58,
        highlights: ("0": "amber", "5": "amber", "2": "blue"),
        show_indices: true,
        index_side: "above",
      )

      content((8.35, 3.16), text(size: 7.3pt, weight: "bold", fill: rgb("#00523D"))[`sorted_atoms` (1 contiguous Vec!)])
      array_strip(
        (5.75, 1.95),
        ("A1", "A4", "A2", "A0", "A5", "A3"),
        cell_w: 0.86,
        cell_h: 0.58,
        highlights: ("3": "amber", "4": "amber", "2": "blue"),
        show_indices: true,
        index_side: "above",
      )

      // Bracket under sorted_atoms[3..5] showing cell c3 (2,1)
      let xlo = 5.75 + 3 * 0.86 + 0.04
      let xhi = 5.75 + 5 * 0.86 - 0.04
      line((xlo, 1.82), (xlo, 1.66), (xhi, 1.66), (xhi, 1.82), stroke: (paint: rgb("#C26A00"), thickness: 1.2pt))
      content(((xlo + xhi) / 2, 1.38), text(font: mono_fonts, size: 6.9pt, weight: "bold", fill: rgb("#7C3D00"))[c3 (2,1): [3..5]])

      // Curved scatter arrows showing A0 and A5 landing side-by-side
      jump_arc((0.0 + 0.5 * 0.86, 1.90), (5.75 + 3.5 * 0.86, 1.20), height: 0.65, direction: "below", role: "amber", label: "A0 -> slot 3")
      jump_arc((0.0 + 5.5 * 0.86, 1.90), (5.75 + 4.5 * 0.86, 1.20), height: 1.10, direction: "below", role: "amber", label: "A5 -> slot 4")
    }),
  )

  #pitfall_block(
    title: "Classic Spatial Grid build bugs (watch out on real PDBs!)",
    items: (
      [*Using `(coord / h) as i32` instead of `.floor() as i32`:* Rust truncates toward zero, so `-0.5` and `+0.5` both become `0`, silently merging two different cells on proteins with negative PDB coordinates!],
      [*Mutating `offsets` directly during Pass 2:* Destroys your cell start indices; always copy `offsets` into a temporary `cursor` array before scattering.],
      [*Picking cell size `h` way too small or too big:* Tiny `h` explodes memory `G` and checks tons of empty cells; huge `h` dumps all atoms into 1 cell (`O(N)` query). Sweet spot: `h ≈ r`.],
    ),
  )

  #complexity_bar(
    time: "O(N) 2-pass build",
    space: "O(N + G) flat arrays",
    invariant: "Every atom in occupied cell c sits contiguously at sorted_atoms[offsets[c]..offsets[c+1]].",
  )
]
