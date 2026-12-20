---
title: Balanced 3D KD-Tree Dynamic Update Solutions & Rubric Gap Check
doc-type: plan
created: 2026-12-20
tags:
  - dsa-final-project
  - kd-tree
  - dynamic-updates
  - rubric-audit
---

# Balanced 3D KD-Tree: Dynamic Update Solutions & Rubric Gap Check

> [!IMPORTANT]
> **Premise Check Against the Official Rubric (`final-project_guidelines.md`):**
> Your balanced 3D KD-Tree is **not** strictly required by the rubric to support `insert`/`remove`. In [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md#L21-L27), *"dynamic updates"* is listed as **one of six optional directions** for demonstrating technical depth—and your project is a custom topic, not one of the catalog's CRUD topics (e.g., A01/A05).
>
> Your teammate (NPL) added `DynamicIndex` (`insert`/`remove`) on `HashGrid` ([src/hashgrid.rs](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/src/hashgrid.rs#L19-L24)) while leaving his static CSR `UniformGrid` without `insert`/`remove` ([src/bench.rs](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/src/bench.rs#L261-L266)). You therefore have a **choice**: keep `KdTree` static and frame the trade-off explicitly, **or** wrap it in a clean ~70–100 LOC dynamization layer so it also implements `DynamicIndex`.

---

## Part 1: Why Static KD-Trees Dislike Updates — and 4 Concrete Solutions

### 1.1 Why Your Intuition Is Right

A flat-arena, Quickselect-balanced 3D KD-Tree ([src/kdtree.rs](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/src/kdtree.rs)) is inherently a **static** structure for two structural reasons:

1. **No $O(1)$ tree rotations:** In a 1D AVL or Red-Black tree, every node compares the same key, so rotating a child above its parent preserves the BST ordering invariant. In a 3D KD-Tree, parent and child split on **different axes** (e.g., $x$ vs. $y$, or arbitrary `LongestSpread` axes). Rotating a $y$-split child above an $x$-split parent breaks the spatial half-space invariant for every descendant.
2. **Contiguous flat-arena slicing:** Your leaves store slice ranges `indices[start..end]` inside one shared `Vec<u32>`, and nodes live in pre-order inside `Vec<KdNode>`. Inserting into a leaf or deleting from a leaf cannot shift `indices` in $O(1)$ without breaking all sibling slice ranges.

### 1.2 Comparison of 4 Solutions

| Option | Insert | Remove | Radius Query (small $r$) | Space | Effort in Rust | Best For |
|---|---|---|---|---|---|---|
| **A. Keep Static + Benchmark Rebuild** | Full rebuild $O(N \log N)$ | Full rebuild $O(N \log N)$ | $O(\log N + K)$ | $O(N)$ | ~15 LOC (bench row) | Tightest deadline; mirrors NPL's static `UniformGrid` |
| **B. Tombstones + Delta Buffer + Rebuild** *(Recommended if implementing `DynamicIndex`)* | $O(1)$ worst; $O(\frac{\log N}{\alpha})$ amortized | $O(1)$ worst; $O(\frac{\log N}{\alpha})$ amortized | $O(\log N + \Delta + K)$ | $O(N)$ | ~70–90 LOC | Clean `DynamicIndex` parity with `HashGrid`, fast bulk queries, great amortized analysis |
| **C. Bentley–Saxe Logarithmic Method** *(Highest DSA prestige)* | $O(\log^2 N)$ amortized | $O(1)$ tombstone; $O(\log N)$ amortized rebuild | $O(\log^2 N + K)$ | $O(N)$ | ~100–120 LOC | Textbook static-to-dynamic transform; zero edits to `KdTree` internals |
| **D. Scapegoat / `ikd-Tree` Subtree Rebuild** | $O(\log^2 N)$ amortized | $O(\log^2 N)$ amortized | $O(\log N + K)$ | $O(N)$ | ~250+ LOC | Discussion / Future Work in Report §3.2 & §3.7 (overkill to code now) |

---

### 1.3 Detailed Breakdown of Each Solution

#### Option A — Keep `KdTree` Static & Quantify the Trade-Off (Lowest Risk)

- **How it works:** Leave [src/kdtree.rs](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/src/kdtree.rs) static, matching NPL's static CSR `UniformGrid`. Add `KdTree` as a 3rd row in [src/bin/bench_dynamic.rs](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/src/bin/bench_dynamic.rs) (with empty `avg_insert_us`/`avg_remove_us`, showing its `build_ms` rebuild cost alongside `UniformGrid` and `HashGrid`).
- **Why it works for the rubric:** In structural biology, static crystal structures (PDB/mmCIF) are queried hundreds of times without atom insertion/deletion; dynamic updates arise in molecular dynamics (MD) trajectories or interactive ligand editing. Showing **when** `HashGrid` ($O(1)$ update, slower query / more RAM) beats static `UniformGrid` ($O(N+C)$ rebuild) and static `KdTree` ($O(N \log N)$ rebuild, best on clustered/anisotropic clouds and $k$-NN) directly fulfills [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md#L56-L61) §3.4 (*computational and memory trade-offs*).

#### Option B — Tombstones + Auxiliary Delta Buffer + Periodic Rebuild (*Recommended if You Want `DynamicIndex`*)

Wrap your existing `KdTree` in a thin `DynamicKdTree` struct that implements `DynamicIndex` (same slot-reuse `u32` ID contract as `HashGrid` in [src/hashgrid.rs](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/src/hashgrid.rs#L42-L46)):

```rust
pub struct DynamicKdTree {
    points: Vec<Option<Point3>>, // slot `id` -> Some(p) or None (tombstone)
    free: Vec<u32>,              // LIFO free list of reusable ids
    tree: KdTree,                // static flat-arena tree over committed points
    tree_ids: Vec<u32>,          // maps tree local index -> external slot id
    pending: Vec<u32>,           // newly inserted slot ids not yet in `tree`
    deleted_in_tree: usize,      // tombstones still sitting inside `tree`
    rebuild_ratio: f32,          // e.g. 0.25 (or buffer cap max(64, sqrt(N)))
}
```

- **`insert(p)`:** Allocate a slot `id` (reusing `free.pop()` or pushing to `points`), push `id` into `pending` ($O(1)$). If `pending.len() >= buffer_limit` (e.g., $\max(64, \lfloor \sqrt{N} \rfloor)$ or $\alpha N$), call `rebuild()`.
- **`remove(id)`:** Set `points[id] = None`, push `id` to `free` ($O(1)$). Increment `deleted_in_tree` (or `swap_remove` from `pending` if it was only in the buffer). If `deleted_in_tree > alpha * tree_ids.len()`, call `rebuild()`.
- **`radius_query(q, r)` / `knn_query(q, k)`:**
  1. Query `self.tree` and map each local index `i` to `slot_id = self.tree_ids[i]`, skipping any slot where `self.points[slot_id].is_none()` (tombstone filter).
  2. Linearly scan `self.pending` (skipping tombstones) and check `stats.within(p, q, r_sq)`.
  3. Sort `out` (or merge into the $k$-NN Max-Heap).
- **`rebuild()`:** Compact all live `(slot_id, Point3)` pairs into a fresh `KdTree::with_config(...)`, clear `pending`, reset `deleted_in_tree = 0`.
- **Why this is the engineering sweet spot:**
  - **Zero changes** to your battle-tested `KdTree` core or its flat-arena cache locality.
  - Passes the exact same randomized mixed-op test suite as `HashGrid` ([tests/dynamic.rs](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/tests/dynamic.rs)).
  - Gives you a clean **amortized complexity proof** and a **rebuild-threshold ablation** ($\alpha \in \{0.05, 0.15, 0.25, 0.50\}$) for Report §3.4 & §3.6.

#### Option C — Bentley–Saxe Logarithmic Method (*Highest DSA Prestige*)

A classic static-to-dynamic transformation (Bentley & Saxe, 1980) for any **decomposable search problem** (both radius search and $k$-NN are decomposable—the answer over $A \cup B$ is the union/top-$k$ merge of answers over $A$ and $B$):

- **Structure:** Maintain an array of slots `levels: Vec<Option<KdTree>>` where slot $i$ is either empty or holds a balanced `KdTree` of size $2^i$ (at most $\lceil \log_2(N+1) \rceil$ trees).
- **Insert (`O(\log^2 N)` amortized):** Like incrementing a binary counter: collect the new point plus all contiguous non-empty trees from level $0, 1, \dots, k-1$ until the first empty level $k$, and build one balanced `KdTree` of size $2^k$ at level $k$ in $O(2^k \log 2^k)$ time. Each point moves up at most $O(\log N)$ levels, paying $O(\log N)$ per level $\implies O(\log^2 N)$ amortized insert.
- **Remove (`O(1)` tombstone + global compaction):** Mark the point's slot as `None` (tombstone); when total live points drop below half of total stored points, rebuild into minimal binary-counter levels.
- **Query:** Run `radius_query` (or `knn_query`) on every non-empty level ($\le \log_2 N$ trees) and merge results ($O(\log^2 N + K)$ for small $r$).
- **Why consider it:** Visually intuitive (binary counter analogy), zero edits to `KdTree`, and impresses DSA graders—at the cost of slightly slower queries than Option B due to querying $O(\log N)$ trees instead of 1 tree + tiny buffer.

#### Option D — Scapegoat / `ikd-Tree` Partial Subtree Rebuilding

Track `subtree_size` and `deleted_size` at every internal node; insert points into leaves directly, and rebuild *only* the highest unbalanced ancestor when $\max(|L|, |R|) > \alpha \cdot |T|$ (e.g., $\alpha = 0.7$) or `deleted_size > 0.5 * |T|`.

- **Recommendation:** **Do not implement this under a tight deadline**—it breaks the flat-arena slice layout (`indices[start..end]`) and requires node reclamation/re-allocation (~250+ LOC). Instead, cite it (Galperin & Rivest 1993 Scapegoat Trees; Cai et al. 2021 `ikd-Tree`) in **Report §3.2 (Theoretical Background)** and **§3.7 (Future Work)**.

> [!TIP]
> **Recommended Decision:**
> - If you are short on time (remember: **GUI + 20-page Report are still completely unbuilt**), choose **Option A** now and only add **Option B** after the GUI and report draft exist.
> - If you specifically want `KdTree` in `bench_dynamic.rs` head-to-head with NPL's `HashGrid`, implement **Option B** (~80 LOC, ~2 hours including tests).

---

## Part 2: Complete Rubric Gap Analysis

Audited against [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md) and `origin/main` (`a444c7d`) of [protein-pocket-analyzer](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer).

> [!NOTE]
> **Local Checkout Note:** Your local working tree is currently checked out on `feat/mmcif-parser` (`b248ef9`), and local `main` (`896557b`) is 10 commits behind `origin/main` (`a444c7d`). All four merged PRs—including `src/contact_graph.rs`, `tests/contact_graph.rs`, and `src/bin/bench_kdtree.rs`—are **already on `origin/main`**. Run `git switch main && git pull` to sync your local workspace.

### Summary Status Table

| Rubric Deliverable / Requirement | Guidelines Ref | Current Status on `origin/main` (`a444c7d`) | Severity |
|---|---|---|---|
| **1. Core Algorithms & Tests** | §2.2, §2.5, §4.1 | **Done:** `BruteForce`, `UniformGrid` (CSR + Cell-AABB), `HashGrid` (`DynamicIndex`), `KdTree` (flat arena, `Cyclic`/`LongestSpread`, $B$, Max-Heap $k$-NN), `contact_graph.rs` (DSU), `pdb.rs` (PDB + mmCIF/`.cif.gz`), and full test suite | **Done** |
| **2. Benchmark Pipeline** | §2.5, §3.6 | **Done (code):** `bench.rs`, `bench_dynamic.rs`, and `bench_kdtree.rs` (synthetic + 5 real PDBs, KD-Tree ablation, $k$-NN, Contact Graph, `memory_bytes`). Needs final `--release` run + report charts/tables | **Low** (run & plot) |
| **3. Functional GUI + CLI Entrypoint** | §2.4, §4.2 | **Not started:** `src/main.rs` is still `"Hello, world!"`; no GUI exists yet | **Blocker / Critical** |
| **4. Technical Report (~20 body pages)** | §3.1–3.8, §4.3 | **Not started** (6 Typst diagrams + 2 HTML visuals already done in `diagrams/`) | **Blocker / Critical** |
| **5. Project Demonstration (+ Optional Slides)** | §2.6, §4.4 | **Not started** (slides not mandated by rubric, but recommended for live defense) | **Blocker / High** |
| **6. Complexity Analysis** | §2.3, §3.4 | Drafted in [tqh-implementation-roadmap.md](file:///home/ht2905/projects/dsa-java-2026/final-project/docs/planning/tqh-implementation-roadmap.md#L283-L303); needs expansion into Report §3.4 (plus `HashGrid` & optional `DynamicKdTree`) | **Medium** |

---

### Ranked Findings (Blockers First)

#### `[Blocker | Critical]` 1. Functional GUI Is Completely Missing
- **Rubric ref:** [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md#L34-L35) & [L89](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md#L89) (*"Develop a working implementation with a functional Graphical User Interface (GUI)... A simple GUI is sufficient."*).
- **Evidence:** `origin/main:src/main.rs` is still `println!("Hello, world!");`, and no Streamlit/Python/web/egui frontend exists in the repo.
- **Minimal Fix (1-day build):**
  1. Turn `src/main.rs` into a small Rust CLI that loads a `.pdb`/`.cif.gz` (or synthetic cloud), runs `BruteForce`, `UniformGrid`, `HashGrid`, or `KdTree` (`radius`, `knn`, or `contact_graph`), verifies parity against `BruteForce`, and prints JSON (`hit_indices`, `build_ms`, `query_ms`, `dist_sq_calls`, `nodes_or_cells_visited`, `memory_bytes`, `exact_match`).
  2. Build a ~120-line Python **Streamlit + Plotly 3D** app (`gui/app.py`) calling the compiled `--release` binary via `subprocess.run`:
     - Controls: dataset picker (`1HSG`, `4HHB`, `1C1G`, `1AON`, synthetic), algorithm selector, query mode (`Radius` / `k-NN` / `Contact Graph`), radius $r$ or $k$ slider, query center (ligand centroid preset or $(x,y,z)$ sliders).
     - Live 3D view: protein atoms (light gray) + matched pocket atoms (highlighted) + query point.
     - Live evidence panel: side-by-side table comparing `BruteForce` vs. `UniformGrid` vs. `KdTree` (`query_ms`, `dist_sq_calls`, `nodes_or_cells_visited`, `memory_bytes`, and `✓ Exact Match`).

#### `[Blocker | Critical]` 2. ~20-Page Technical Report Has Not Been Drafted
- **Rubric ref:** [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md#L41-L82) & [L90](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md#L90) (~20 body pages excluding cover, TOC, references, appendices; **no UML/ER/DB diagrams required**).
- **Evidence:** Only planning docs exist in `docs/planning/`. However, you already have a strong visual head start:
  - 3 KD-Tree Typst diagrams (`01-build-and-arena`, `02-radius-search`, `03-knn-max-heap`) in [diagrams/kd-tree/](file:///home/ht2905/projects/dsa-java-2026/final-project/diagrams/kd-tree/)
  - 3 Spatial Grid Typst diagrams (`01-csr-build`, `02-radius-aabb-pruning`, `03-knn-expanding-shell`) in [diagrams/spatial-grid/](file:///home/ht2905/projects/dsa-java-2026/final-project/diagrams/spatial-grid/)
  - 2 interactive HTML visualizations in [diagrams/visualizations/](file:///home/ht2905/projects/dsa-java-2026/final-project/diagrams/visualizations/)
- **Fix:** Scaffold the report in Typst or Quarto (matching your existing `.typ` diagrams) with all 8 required sections (§3.1–3.8) and split writing cleanly between you and NPL.

#### `[Blocker | High]` 3. Project Demonstration & Slides
- **Rubric ref:** [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md#L37) & [L91](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md#L91) (*"Project Demonstration: A working demonstration with technical explanations and questions..."*).
- **Are slides mandatory?** **No**—the rubric does not explicitly require a slide deck in §4.
- **Should you still make a short deck?** **Yes (strongly recommended, 8–10 slides).** During a live defense, slides let you present the problem framing, your 6 existing Typst algorithm diagrams, complexity table, and benchmark plots in 4–5 minutes before switching to the live GUI demo and Q&A.
- **Cross-member Q&A prep (§2.6):** Make sure you can explain NPL's CSR `UniformGrid` + Cell-AABB pruning + `HashGrid`, and NPL can explain your flat-arena `KdTree` + `LongestSpread` + Max-Heap $k$-NN + Contact Graph DSU.

#### `[Risk | Low]` 4. Local Branch Out of Sync & Final Release Benchmark Plots
- **Evidence:** Local checkout is on `feat/mmcif-parser`, while `origin/main` (`a444c7d`) already has `src/contact_graph.rs` and `src/bin/bench_kdtree.rs`.
- **Fix:** Run `git switch main && git pull`, then run the full `--release` benchmarks (`bench_kdtree`, `bench`, `bench_dynamic`) and generate publication-ready charts/tables for Report §3.6.

---

## Part 3: Recommended Critical Path

```mermaid
flowchart LR
    P1["1. git switch main && git pull<br/>Run --release benchmarks<br/>& generate report charts"] --> P2["2. Wire Rust CLI (src/main.rs)<br/>+ Simple Streamlit/Plotly GUI"]
    P2 --> P3["3. Optional:<br/>DynamicKdTree (Option B)"]
    P2 --> P4["4. Draft ~20-Page Report<br/>(§3.1–3.8 + charts/diagrams)"]
    P4 --> P5["5. 8–10 Defense Slides &<br/>Cross-Member Q&A Rehearsal"]
```

1. **Sync & Benchmark Data:** `git switch main && git pull`; run `cargo run --release --bin bench_kdtree`, `bench`, and `bench_dynamic` to export final CSVs and plot charts for Report §3.6.
2. **Blocker #1 (GUI):** Replace `src/main.rs` `"Hello, world!"` with a JSON CLI subcommand and wire a simple Streamlit + Plotly 3D GUI (`gui/app.py`).
3. **Optional Depth (only after GUI works):** Implement **Option B (`DynamicKdTree`)** (~80 LOC) if you want `KdTree` in `bench_dynamic.rs` head-to-head with NPL's `HashGrid`.
4. **Blocker #2 (Report):** Write the ~20-page technical report following [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md) §3.1–3.8, reusing your 6 Typst diagrams and generated benchmark plots.
5. **Blocker #3 (Defense):** Build an 8–10 slide deck for the live demo and rehearse explaining *both* your KD-Tree/Contact Graph and NPL's Grid/HashGrid.
