---
title: TQH Rust Bare-Skeleton Handoff & Current Project Status (For Gemini Web)
doc-type: guide
created: 2026-12-14
tags:
  - dsa-final-project
  - kd-tree
  - rust
  - handoff
---

# Protein Pocket Analyzer — Current Project Status & Rust Skeleton Handoff

> [!NOTE]
> **Purpose of this document:** A self-contained snapshot of the `protein-pocket-analyzer` repository so you (Gemini Web) can help **TQH** brainstorm and implement their share of the DSA final project in **Rust**—this is **TQH's first ever Rust program**, and **we are short on time**.
>
> **Active Repo:** `protein-pocket-analyzer` (Rust `edition = "2024"`, **zero external crates** in `Cargo.toml`)
> **Active Branch:** `3d-kd-tree` (unpushed, branched from `main` at commit `896557b`)
> **Teammate:** Nguyen Phuoc Loc (**NPL**) — owns Brute Force oracle, Uniform Grid (CSR), Dynamic HashGrid, PDB parser, synthetic datagen, and benchmark harness.
> **Your Track (TQH):** Upgraded Balanced 3D KD-Tree (`src/kdtree.rs`), Pocket Contact Graph + Union-Find DSU (`src/contact_graph.rs`), KD-Tree & Contact Graph experiments/ablations (E1, E4, E7, E8), and Complexity Analysis.

---

## 1. What NPL Has Already Built (Repo Ground Truth)

NPL has already completed and pushed the core repository infrastructure on `main` (`896557b`). All 57 existing tests pass under strict CI.

### Current Repository Tree

```text
protein-pocket-analyzer/
├── .github/workflows/ci.yml      # Runs fmt --check, clippy -D warnings, test --all-targets
├── Cargo.toml                    # edition = "2024", [dependencies] is EMPTY (pure std Rust)
├── data/raw/                     # 1HSG.pdb, 4HHB.pdb, 1C1G.pdb, 1AON.pdb, 4V5D.cif.gz
├── scripts/download_pdb_ladder.sh
├── src/
│   ├── lib.rs                    # Public module exports & re-exports
│   ├── main.rs                   # Placeholder ("Hello, world!")
│   ├── point.rs                  # [NPL] Point3 (f32) + dist_sq
│   ├── index.rs                  # [NPL] QueryStats + SpatialIndex trait
│   ├── brute.rs                  # [NPL] BruteForce oracle (implements SpatialIndex)
│   ├── grid.rs                   # [NPL] UniformGrid: compact CSR + AABB cell pruning
│   ├── hashgrid.rs               # [NPL] HashGrid + DynamicIndex trait (insert/remove)
│   ├── pdb.rs                    # [NPL] Legacy fixed-column .pdb parser (ATOM/HETATM)
│   ├── datagen.rs                # [NPL] Seeded xorshift64 Rng, uniform_points, clustered_points, random_queries
│   ├── bench.rs                  # [NPL] Shared benchmark harness (CSV_HEADER, bench_index_opts, bench_dynamic_vs_static)
│   ├── bin/bench.rs              # [NPL] CLI sweep binary (currently only runs BruteForce in run_all!)
│   ├── bin/bench_dynamic.rs      # [NPL] CLI sweep comparing HashGrid vs UniformGrid
│   ├── kdtree.rs                 # [TQH STUB] Scaffolded todo!() skeleton (on branch 3d-kd-tree)
│   └── contact_graph.rs          # [TQH STUB] Scaffolded todo!() skeleton (on branch 3d-kd-tree)
└── tests/
    ├── equivalence.rs            # [NPL] Independent oracle tests for BruteForce & UniformGrid
    ├── dynamic.rs                # [NPL] Dynamic HashGrid tests (16 tests)
    ├── bench_harness.rs          # [NPL] Harness unit tests (6 tests)
    └── pdb_real.rs               # [NPL] Loads data/raw/1HSG.pdb
```

### Exact Public Contracts You Must Match (Verbatim from NPL's Code)

Do **not** change NPL's existing signatures—build `KdTree` and `contact_graph` directly against these exact types:

```rust
// src/point.rs
#[derive(Clone, Copy, Debug, PartialEq, Default)]
pub struct Point3 {
    pub x: f32,
    pub y: f32,
    pub z: f32,
}
impl Point3 {
    pub const fn new(x: f32, y: f32, z: f32) -> Self { Self { x, y, z } }
}
pub fn dist_sq(a: Point3, b: Point3) -> f32 { /* (dx*dx + dy*dy + dz*dz) */ }
```

```rust
// src/index.rs
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct QueryStats {
    /// Main work metric: number of point-to-point distance computations.
    pub dist_sq_calls: u64,
    /// Secondary metric: tree nodes or grid cells touched.
    pub nodes_or_cells_visited: u64,
}

impl QueryStats {
    /// The ONLY place `dist_sq_calls` is incremented. Inclusive boundary: `dist_sq(a, b) <= r_sq`.
    pub fn within(&mut self, a: Point3, b: Point3, r_sq: f32) -> bool {
        self.dist_sq_calls += 1;
        dist_sq(a, b) <= r_sq
    }

    /// Records one visited node or cell.
    pub fn visit(&mut self) {
        self.nodes_or_cells_visited += 1;
    }
}

pub trait SpatialIndex {
    /// Builds the index. Point `i` of `points` has atom index `i`.
    fn build(points: &[Point3]) -> Self
    where
        Self: Sized;

    /// Clears `out`, then fills it with the indices of all points `p` with
    /// `dist(p, q) <= r`, sorted ascending. Work is added to `stats`.
    /// A negative or NaN `r` yields an empty result.
    fn radius_query(&self, q: Point3, r: f32, out: &mut Vec<u32>, stats: &mut QueryStats);
}
```

### Non-Negotiable Repo & CI Rules

1. **Pure `std` Rust only (`edition = "2024"`):** `Cargo.toml` has zero dependencies. Do not add crates unless strictly needed.
2. **Strict CI gates (`.github/workflows/ci.yml`):** Every commit must pass:
   - `cargo fmt --all -- --check`
   - `cargo clippy --all-targets -- -D warnings`
   - `cargo test --all-targets`
3. **Counting contract:** Inside `radius_query`, every leaf point distance check **must** call `stats.within(p, q, r_sq)`, and every visited KD-Tree node should call `stats.visit()`. Never call `dist_sq()` directly in `radius_query` (otherwise `dist_sq_calls` undercounts!).
4. **Output contract:** `radius_query` must `out.clear()` first, handle `r.is_nan() || r < 0.0` by returning empty with zero work, use inclusive `<= r_sq`, and sort `out` ascending (`out.sort_unstable()`).

---

## 2. Critical Deltas vs. Original Nov 29 Roadmap

If you recall or compare against `tqh-implementation-roadmap.md`, note these **actual codebase differences** introduced by NPL:

| Original Nov 29 Plan | Actual Codebase on `main` (`896557b`) | Impact on TQH |
|---|---|---|
| `f64` coordinates, `usize` atom IDs | `Point3` uses **`f32`**, atom IDs are **`u32`** | Use `f32::total_cmp` in Quickselect and Max-Heap; cast indices `u32 <-> usize` carefully; assert `u32::try_from(points.len()).is_ok()`. |
| `SpatialIndex` returned `QueryResult` & included `knn_query` | `SpatialIndex` only has `build(&[Point3])` and `radius_query(..., out: &mut Vec<u32>, stats: &mut QueryStats)` | Implement `SpatialIndex` for `KdTree` as-is; expose `knn_query` as an inherent method `KdTree::knn_query` (and optionally a `BruteForce::knn_query` oracle helper in tests). |
| `QueryStats` had `branches_or_cells_pruned` | `QueryStats` only has `dist_sq_calls` and `nodes_or_cells_visited` | Track node visits via `stats.visit()`; don't break `QueryStats` unless agreed with NPL. |
| Python preprocessor (`gemmi`) for all 5 PDBs | NPL already wrote pure-Rust `src/pdb.rs` (handles `MODEL 1`, `altLoc` `' '/'A'`, `HOH` skip) | `1HSG`, `4HHB`, `1C1G`, `1AON` already load in Rust! Note: `src/pdb.rs` does **not** parse `4V5D.cif.gz`, does **not** drop hydrogens, and does **not** compute ligand centroids yet. |
| Python synthetic CSV generator | NPL already wrote `src/datagen.rs` (`uniform_points`, `clustered_points`, `random_queries`) | Reuse `src/datagen.rs` directly in Rust! Only missing `needle_points` (anisotropic rod) for E7 ablation. |
| Benchmark runner | `src/bin/bench.rs` exists, but `run_all()` currently only calls `BruteForce` | Wiring `UniformGrid`, `HashGrid`, and `KdTree` into `run_all()` is a 3-line change once `KdTree` passes tests. |

---

## 3. TQH's Remaining Share (Time-Boxed Priorities)

Because we are short on time, execute strictly in priority order:

### P0 — Must-Have Core (Start Here Immediately)
1. **Implement `src/kdtree.rs` (Balanced 3D KD-Tree):**
   - Flat-arena layout: `nodes: Vec<KdNode>` + single permutation array `indices: Vec<u32>` (zero `Box<Node>` pointer chasing).
   - In-place Quickselect build (`slice::select_nth_unstable_by` with `f32::total_cmp`) -> $O(N \log N)$ expected build.
   - Configurable `SplitPolicy::Cyclic` (`depth % 3`) vs. `SplitPolicy::LongestSpread` (`max - min` per axis on current slice).
   - Configurable leaf bucket capacity `B` (`DEFAULT_LEAF_CAPACITY = 16`, supporting $B \in \{1, 8, 16, 32\}$ for E7 ablation).
   - Exact `SpatialIndex::radius_query` with hyperplane pruning (`delta * delta <= r_sq`), searching near child first, counting via `stats.visit()` and `stats.within(...)`, and sorting `out` ascending.
   - Exact `KdTree::knn_query` using `std::collections::BinaryHeap` (Max-Heap) with branch-and-bound pruning (`heap.len() < k || delta * delta <= worst_d_sq`) and deterministic tie-breaking on `(dist_sq, atom_idx)`.
   - `memory_bytes()` matching `UniformGrid::memory_bytes()`.
2. **Verify 100% Parity (`tests/equivalence.rs` + unit tests):**
   - Plug `KdTree::build`, `Cyclic`, `LongestSpread`, and $B \in \{1, 8, 16, 32\}$ into NPL's existing `run_suite` oracle in `tests/equivalence.rs`.
   - Add a `BruteForce` $k$-NN oracle test verifying exact match for `knn_query` across empty, single, duplicates, $k = 0$, $k > N$, and tie-breaking cases.

### P1 — High-Value Differentiator & Benchmarks
3. **Implement `src/contact_graph.rs` (~60 LOC):**
   - `Dsu` (Union-Find with path compression in `find` + union by rank in `union`).
   - `build_contact_graph(points, index: &dyn SpatialIndex, contact_radius: f32)` querying each atom `i`, keeping undirected edges `(i, j)` where `j > i`, uniting in `Dsu`, and returning `(edges, ContactGraphSummary)`.
   - Verify identical edge count and component sizes across `BruteForce`, `UniformGrid`, and `KdTree` on `1HSG.pdb`.
4. **Wire Benchmarks & E7 Needle Generator:**
   - Add `needle_points(n, rng)` to `src/datagen.rs` (e.g., $x \in [0, 1000],\; y, z \in [0, 10]$) for E7 (`Cyclic` vs. `LongestSpread` ablation).
   - Wire `UniformGrid` and `KdTree` into `src/bin/bench.rs` and run in `--release` mode to collect E2/E3/E4/E7/E8 CSVs.

### P2 — Stretch (Only After P0 & P1 Pass)
5. **mmCIF / Ligand Centroid Helper & GUI:**
   - Small Python script (`gemmi`) if `4V5D.cif.gz` or ligand centroid extraction is needed for the report/demo.
   - Minimal Rust CLI JSON/CSV output + Streamlit/Plotly 3D viewer for `1HSG` pocket & contact graph clusters.

---

## 4. Scaffolded Bare-Skeleton Stubs Already on Branch `3d-kd-tree`

Both `src/kdtree.rs` and `src/contact_graph.rs` are already created, exported in `src/lib.rs`, and verified to pass `cargo fmt`, `cargo clippy -- -D warnings`, and `cargo test`.

### `src/kdtree.rs` Skeleton (Current Signatures)

```rust
pub const DEFAULT_LEAF_CAPACITY: usize = 16;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum SplitPolicy {
    Cyclic,
    LongestSpread,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct KdTreeConfig {
    pub split_policy: SplitPolicy,
    pub leaf_capacity: usize,
}

enum KdNode {
    Leaf { start: usize, end: usize },
    Internal { axis: u8, split_val: f32, left: usize, right: usize },
}

pub struct KdTree {
    points: Vec<Point3>,
    nodes: Vec<KdNode>,
    indices: Vec<u32>,
    config: KdTreeConfig,
}

impl KdTree {
    pub fn with_config(points: &[Point3], config: KdTreeConfig) -> Self { todo!() }
    pub fn config(&self) -> KdTreeConfig { self.config }
    pub fn num_nodes(&self) -> usize { self.nodes.len() }
    pub fn memory_bytes(&self) -> usize { /* implemented */ }
    pub fn knn_query(&self, q: Point3, k: usize, out: &mut Vec<u32>, stats: &mut QueryStats) { todo!() }
}

impl SpatialIndex for KdTree {
    fn build(points: &[Point3]) -> Self { Self::with_config(points, KdTreeConfig::default()) }
    fn radius_query(&self, q: Point3, r: f32, out: &mut Vec<u32>, stats: &mut QueryStats) { todo!() }
}
```

### `src/contact_graph.rs` Skeleton (Current Signatures)

```rust
pub struct Dsu {
    parent: Vec<u32>,
    rank: Vec<u8>,
}

impl Dsu {
    pub fn new(n: usize) -> Self { todo!() }
    pub fn find(&mut self, x: u32) -> u32 { todo!() }
    pub fn union(&mut self, a: u32, b: u32) -> bool { todo!() }
}

#[derive(Clone, Debug, PartialEq)]
pub struct ContactGraphSummary {
    pub num_atoms: usize,
    pub num_edges: usize,
    pub avg_degree: f64,
    pub max_degree: usize,
    pub num_components: usize,
    pub component_sizes: Vec<usize>,
    pub query_stats: QueryStats,
}

pub fn build_contact_graph(
    points: &[Point3],
    index: &dyn SpatialIndex,
    contact_radius: f32,
) -> (Vec<(u32, u32)>, ContactGraphSummary) {
    todo!()
}
```

---

## 5. First-Time Rust Pitfalls & Quick Commands

Keep these 5 Rust gotchas in mind while brainstorming:
1. **Floats don't implement `Ord`:** `f32` only implements `PartialOrd` (because of `NaN`). In `select_nth_unstable_by` and your Max-Heap `Ord` impl for `knn_query`, always use `a.total_cmp(&b)` instead of `partial_cmp().unwrap()`.
2. **Borrow checker + arena construction:** During recursive `build_node`, pass `&mut self.nodes` and `&mut indices[start..end]` (or pass `&points`, `&mut nodes`, `&mut indices`, `start`, `end`) as separate free-function parameters rather than `&mut self`—this avoids simultaneous mutable + immutable borrows of `self`.
3. **Reserve root slot before recursing (or build children first):** If you build `left` and `right` first, then push `KdNode::Internal { left, right, .. }` and return `nodes.len() - 1`, you don't even need placeholder slots! (Note: the root index is then `nodes.len() - 1`, or reserve index `0` first and overwrite `nodes[my_idx]` after recursing.)
4. **Inclusive boundary & `k`-NN ties:** For `radius_query`, use `delta * delta <= r_sq` (never `<`). For `knn_query`, store a small wrapper struct `HeapEntry { dist_sq: f32, idx: u32 }` implementing `Ord` by `(dist_sq.total_cmp, idx.cmp)` so `BinaryHeap` pops the *largest* `(dist_sq, idx)`—matching Brute Force ties deterministically.
5. **Remove `#![allow(...)]` at the top of both stub files** once implemented, and run the exact CI command before committing:

```bash
cargo fmt --all -- --check && cargo clippy --all-targets -- -D warnings && cargo test --all-targets
```

---

## 6. Ready-to-Paste Starter Prompt for Gemini Web

Copy the block below (along with Sections 1–5 above) into Gemini Web to start coding right away:

```text
I am building my share of a Rust DSA final project (`protein-pocket-analyzer`).
This is my FIRST EVER Rust program, and I am short on time.
Read the project snapshot above carefully—especially NPL's exact types (`Point3` uses `f32`, atom IDs are `u32`, `SpatialIndex`, `QueryStats::within`, zero external crates, Rust edition 2024, strict clippy `-D warnings`).

Let's work step-by-step on P0 (`src/kdtree.rs`) first:
1. Start ONLY with `KdTree::with_config` (flat arena + Quickselect + `Cyclic`/`LongestSpread` + leaf bucket B) and `SpatialIndex::radius_query`.
2. Explain any Rust ownership/borrowing or `f32::total_cmp` details briefly in plain English so I understand what I'm writing.
3. Keep the code clean, idiomatic, pure `std` Rust, and ready to pass `cargo clippy --all-targets -- -D warnings`.
4. After `radius_query` passes `tests/equivalence.rs`, we will do `knn_query` (Max-Heap) and then `src/contact_graph.rs` (Dsu + Contact Graph).
```
