# Protein Pocket Geometry Analyzer — Algorithm ROI, Rubric Reconciliation & Implementation Guide

> **Reconciled against:** [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md) and [plan-discussion.md](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/plan-discussion.md)

---

## 1. Rubric Audit: Where the Original Plan Needs More DSA Depth

Reading [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md) reveals one overriding grading criterion:

> *"If your chosen topic is too simple, you should extend its scope or investigate more challenging algorithmic problems. Extensions should strengthen the DSA content, not merely add more GUI features... The goal is not just to build something that works, but to understand why it works, how it works, and how to make it more efficient."*

Comparing the original [plan-discussion.md](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/plan-discussion.md) against the guidelines exposes **four concrete gaps** we should close right now:

| Guideline Requirement | Risk in Basic Plan | High-ROI Algorithmic Upgrade (Closes the Gap) |
|---|---|---|
| **Depth beyond basic form** (§1, §5) | A naive `HashMap<(i32,i32,i32), Vec<usize>>` grid + single radius query can look "too simple" (mostly wrapping stdlib `HashMap`). | Upgrade Grid to **Compact CSR (Counting-Sort) Cell List + Cell-AABB Sphere Pruning**, and benchmark it directly against the Naive Hash Grid to prove cache/memory gains. |
| **Identify limitations & develop meaningful improvements** (§1) | Treating KD-Tree as a single fixed textbook implementation. | Compare **Cyclic Split (`depth % 3`)** vs. **Longest-Spread Split** + **Leaf-Bucket Tuning ($B = 1, 8, 16, 32$)** on elongated proteins and skewed clouds. |
| **Complex query workloads & classic DSA breadth** (§1, §2) | Only supporting fixed-radius search ($r$-ball). | Add **$k$-Nearest Neighbors ($k$-NN) via Bounded Max-Heap** (branch-and-bound dynamic radius shrinking!) + **Pocket Contact Graph & Sub-Cavity Clustering via Union-Find (DSU) / BFS**. |
| **Large datasets & realistic constraints** (§1) | Only testing small 2,000-atom pockets; static-only analysis. | Test a real PDB scaling ladder up to **100k–300k atoms** (ribosome/capsid) + synthetic $N = 10^6$, and analyze **dynamic updates** ($O(1)$ Grid move vs. $O(N \log N)$ KD-Tree rebuild). |

---

## 2. Re-Evaluated Algorithm Recommendation (Depth-First ROI)

With the rubric's emphasis on **algorithmic depth and technical defense**, the best two-algorithm pairing remains **Balanced 3D KD-Tree** + **Upgraded Uniform Spatial Grid (Compact CSR Cell List)**—but our recommendation on **which one you should take** shifts slightly depending on how much algorithmic "heavy lifting" you want to own personally:

### Recommended Split Options

1. **Best for Maximum DSA Depth Ownership → *You* take the Upgraded Balanced 3D KD-Tree** (teammate takes Brute Force + Uniform Spatial Grid + GUI).
   - **Why:** In the live defense, you will be grilled on complexity, worst-case degradation, and optimizations. Owning the **Flat-Array KD-Tree** with **Quickselect construction**, **Cyclic vs. Longest-Spread splitting**, **exact Radius Search**, and **Max-Heap $k$-NN branch-and-bound pruning** gives you undeniable textbook DSA rigor (~220 LOC in Rust) that maps directly onto CLRS-level concepts (divide-and-conquer, heaps, trees, order statistics).
2. **Best for Balanced Workload + Domain Story → *You* take the Upgraded Compact CSR Spatial Grid + Contact Graph (DSU)** (teammate takes Brute Force + KD-Tree + GUI).
   - **Why:** Upgrading the grid from a naive `HashMap` to a **2-pass Counting-Sort / Prefix-Sum CSR Cell List** + **Cell-AABB sphere pruning** + **Pocket Contact Graph (Union-Find)** turns a "simple grid" into a serious systems-and-algorithms contribution (~200 LOC total) while tying directly into real molecular dynamics engines (GROMACS/OpenMM) and leaving you bandwidth for slides and the 20-page report.

### ROI Comparison of Candidate Algorithms (Rubric-Weighted)

| Algorithm | Build | Avg Query (3D) | Worst Query | Space | Rust LOC | Depth Upgrades Included | Rubric Fit |
|---|---|---|---|---|---|---|---|
| **Balanced 3D KD-Tree (Upgraded)** | $O(N \log N)$ | $O(\log N + K)$ small $r$; $O(N^{2/3} + K)$ general | $O(N)$ | $O(N)$ | ~220 | Flat `Vec` arena, Quickselect, Cyclic vs. Spread split, Leaf bucket $B$, **Max-Heap $k$-NN** | **#1 Highest DSA Depth** |
| **Compact CSR Spatial Grid (Upgraded)** | $O(N)$ | $O(1 + K)$ when $h \approx r$ & bounded density | $O(N)$ | $O(N + G)$ | ~180 | Naive `HashMap` vs. **2-pass CSR prefix-sum array**, **Cell-AABB pruning**, $h$-tuning, $O(1)$ dynamic update analysis | **#1 Highest Domain + Systems Depth** |
| **VP-Tree (Vantage-Point Tree)** | $O(N \log N)$ | $O(\log N + K)$ small $r$ | $O(N)$ | $O(N)$ | ~180 | Metric-space triangle-inequality pruning ($|d(q,v) - \mu| \le r$), Max-Heap $k$-NN | **Strong Alternative** (swappable for KD-Tree) |
| **3D Octree** | $O(N \log D)$ | Data-dependent | $O(N)$ | $O(N)$ | ~260 | Adaptive 8-way subdivision, max-depth cap | **Lower ROI** (more boilerplate for same pruning power as KD-Tree) |

---

## 3. Shared Data Contract (Agree on This Day 1)

Lock down this shared interface in `src/lib.rs` so both teammates' algorithms, the brute-force oracle, the benchmark suite, and the Python GUI snap together cleanly.

```rust
#[derive(Debug, Clone, Copy)]
pub struct Atom {
    pub id: u32,
    pub x: f64,
    pub y: f64,
    pub z: f64,
    pub residue_id: i32,
}

#[derive(Debug, Clone, Default)]
pub struct QueryStats {
    pub distance_checks: usize,
    pub cells_or_nodes_visited: usize,
    pub branches_or_cells_pruned: usize,
}

#[derive(Debug, Clone)]
pub struct QueryResult {
    pub atom_indices: Vec<usize>,
    pub stats: QueryStats,
}

pub trait SpatialIndex {
    fn name(&self) -> &'static str;
    fn radius_query(&self, atoms: &[Atom], center: [f64; 3], radius: f64) -> QueryResult;
    fn knn_query(&self, atoms: &[Atom], center: [f64; 3], k: usize) -> QueryResult;
}
```

> **Exactness Rule:** Always compare squared Euclidean distance (`dx*dx + dy*dy + dz*dz <= r*r`) in the hot loop. Verify 100% set equality against `BruteForce` on both `radius_query` and `knn_query` (tie-breaking on equal distances handled by sorting on `(dist_sq, atom_idx)`).

---

## 4. Implementation Blueprint A: Upgraded Balanced 3D KD-Tree

### Algorithmic Depth Features (Why This Scores High)
1. **Flat `Vec<KdNode>` Arena:** Eliminates `Box` pointer chasing and Rust lifetime complexity; improves L1/L2 cache locality.
2. **In-Place Quickselect Construction ($O(N \log N)$):** Uses `slice::select_nth_unstable_by` with `f64::total_cmp` (safe against float edge cases).
3. **Limitation → Improvement Experiment (Split Heuristic):** Compare `SplitStrategy::Cyclic` (`depth % 3`) vs. `SplitStrategy::LongestSpread` (split along the axis with maximum `max - min` extent in the current subset). On elongated fibrous proteins or skewed synthetic clouds, `LongestSpread` keeps bounding boxes cubical and cuts visited nodes dramatically.
4. **Two Query Algorithms:**
   - **Exact Radius Search:** Prune far subtree whenever `delta * delta > r_sq`.
   - **Exact $k$-NN Search (Max-Heap Branch-and-Bound):** Maintain a `BinaryHeap` of the $k$ closest atoms seen so far. The heap top gives the current tightest search radius `best_r_sq`. Whenever `heap.len() == k && delta * delta >= best_r_sq`, prune the entire far subtree!

### Clean Rust Implementation Sketch (`src/kdtree.rs`)

```rust
use std::cmp::Ordering;
use std::collections::BinaryHeap;
use crate::{Atom, QueryResult, QueryStats, SpatialIndex};

#[derive(Debug, Clone, Copy)]
pub enum SplitStrategy {
    Cyclic,
    LongestSpread,
}

enum KdNode {
    Leaf { start: usize, end: usize },
    Internal { axis: u8, split_val: f64, left: usize, right: usize },
}

#[derive(Debug, Clone, Copy)]
struct HeapEntry {
    dist_sq: f64,
    atom_idx: usize,
}

impl PartialEq for HeapEntry {
    fn eq(&self, other: &Self) -> bool {
        self.dist_sq.total_cmp(&other.dist_sq) == Ordering::Equal && self.atom_idx == other.atom_idx
    }
}
impl Eq for HeapEntry {}
impl PartialOrd for HeapEntry {
    fn partial_cmp(&self, other: &Self) -> Option<Ordering> { Some(self.cmp(other)) }
}
impl Ord for HeapEntry {
    // Max-heap by dist_sq so peek() gives the farthest of the current k best neighbors
    fn cmp(&self, other: &Self) -> Ordering {
        self.dist_sq.total_cmp(&other.dist_sq).then_with(|| self.atom_idx.cmp(&other.atom_idx))
    }
}

pub struct KdTree {
    nodes: Vec<KdNode>,
    indices: Vec<usize>,
    root: Option<usize>,
    leaf_capacity: usize,
    strategy: SplitStrategy,
}

impl KdTree {
    pub fn build(atoms: &[Atom], leaf_capacity: usize, strategy: SplitStrategy) -> Self {
        let mut indices: Vec<usize> = (0..atoms.len()).collect();
        let mut nodes = Vec::new();
        let root = if atoms.is_empty() {
            None
        } else {
            Some(Self::build_rec(atoms, &mut indices, 0, atoms.len(), 0, leaf_capacity, strategy, &mut nodes))
        };
        Self { nodes, indices, root, leaf_capacity, strategy }
    }

    fn choose_axis(atoms: &[Atom], slice: &[usize], depth: usize, strategy: SplitStrategy) -> u8 {
        match strategy {
            SplitStrategy::Cyclic => (depth % 3) as u8,
            SplitStrategy::LongestSpread => {
                let mut min = [f64::INFINITY; 3];
                let mut max = [f64::NEG_INFINITY; 3];
                for &idx in slice {
                    let a = &atoms[idx];
                    let p = [a.x, a.y, a.z];
                    for d in 0..3 {
                        if p[d] < min[d] { min[d] = p[d]; }
                        if p[d] > max[d] { max[d] = p[d]; }
                    }
                }
                let spans = [max[0] - min[0], max[1] - min[1], max[2] - min[2]];
                if spans[0] >= spans[1] && spans[0] >= spans[2] { 0 }
                else if spans[1] >= spans[2] { 1 }
                else { 2 }
            }
        }
    }

    fn build_rec(
        atoms: &[Atom],
        indices: &mut [usize],
        start: usize,
        end: usize,
        depth: usize,
        leaf_capacity: usize,
        strategy: SplitStrategy,
        nodes: &mut Vec<KdNode>,
    ) -> usize {
        if end - start <= leaf_capacity {
            let id = nodes.len();
            nodes.push(KdNode::Leaf { start, end });
            return id;
        }
        let slice = &mut indices[start..end];
        let axis = Self::choose_axis(atoms, slice, depth, strategy);
        let mid_off = (end - start) / 2;
        let (_, median_atom, _) = slice.select_nth_unstable_by(mid_off, |&a, &b| {
            Self::coord(&atoms[a], axis).total_cmp(&Self::coord(&atoms[b], axis))
        });
        let split_val = Self::coord(&atoms[*median_atom], axis);
        let mid = start + mid_off;

        let left = Self::build_rec(atoms, indices, start, mid, depth + 1, leaf_capacity, strategy, nodes);
        let right = Self::build_rec(atoms, indices, mid, end, depth + 1, leaf_capacity, strategy, nodes);

        let id = nodes.len();
        nodes.push(KdNode::Internal { axis, split_val, left, right });
        id
    }

    #[inline]
    fn coord(a: &Atom, axis: u8) -> f64 {
        match axis { 0 => a.x, 1 => a.y, _ => a.z }
    }

    fn radius_rec(
        &self, node_idx: usize, atoms: &[Atom], center: [f64; 3], r_sq: f64,
        out: &mut Vec<usize>, stats: &mut QueryStats,
    ) {
        stats.cells_or_nodes_visited += 1;
        match self.nodes[node_idx] {
            KdNode::Leaf { start, end } => {
                for &idx in &self.indices[start..end] {
                    stats.distance_checks += 1;
                    let a = &atoms[idx];
                    let (dx, dy, dz) = (a.x - center[0], a.y - center[1], a.z - center[2]);
                    if dx * dx + dy * dy + dz * dz <= r_sq {
                        out.push(idx);
                    }
                }
            }
            KdNode::Internal { axis, split_val, left, right } => {
                let delta = center[axis as usize] - split_val;
                let (near, far) = if delta <= 0.0 { (left, right) } else { (right, left) };
                self.radius_rec(near, atoms, center, r_sq, out, stats);
                if delta * delta <= r_sq {
                    self.radius_rec(far, atoms, center, r_sq, out, stats);
                } else {
                    stats.branches_or_cells_pruned += 1;
                }
            }
        }
    }

    fn knn_rec(
        &self, node_idx: usize, atoms: &[Atom], center: [f64; 3], k: usize,
        heap: &mut BinaryHeap<HeapEntry>, stats: &mut QueryStats,
    ) {
        stats.cells_or_nodes_visited += 1;
        match self.nodes[node_idx] {
            KdNode::Leaf { start, end } => {
                for &idx in &self.indices[start..end] {
                    stats.distance_checks += 1;
                    let a = &atoms[idx];
                    let (dx, dy, dz) = (a.x - center[0], a.y - center[1], a.z - center[2]);
                    let d_sq = dx * dx + dy * dy + dz * dz;
                    if heap.len() < k {
                        heap.push(HeapEntry { dist_sq: d_sq, atom_idx: idx });
                    } else if let Some(&worst) = heap.peek() {
                        if d_sq < worst.dist_sq {
                            heap.pop();
                            heap.push(HeapEntry { dist_sq: d_sq, atom_idx: idx });
                        }
                    }
                }
            }
            KdNode::Internal { axis, split_val, left, right } => {
                let delta = center[axis as usize] - split_val;
                let (near, far) = if delta <= 0.0 { (left, right) } else { (right, left) };
                self.knn_rec(near, atoms, center, k, heap, stats);

                let worst_d_sq = if heap.len() < k { f64::INFINITY } else { heap.peek().unwrap().dist_sq };
                if delta * delta <= worst_d_sq {
                    self.knn_rec(far, atoms, center, k, heap, stats);
                } else {
                    stats.branches_or_cells_pruned += 1;
                }
            }
        }
    }
}

impl SpatialIndex for KdTree {
    fn name(&self) -> &'static str { "kd-tree" }

    fn radius_query(&self, atoms: &[Atom], center: [f64; 3], radius: f64) -> QueryResult {
        let mut atom_indices = Vec::new();
        let mut stats = QueryStats::default();
        if let Some(root) = self.root {
            self.radius_rec(root, atoms, center, radius * radius, &mut atom_indices, &mut stats);
        }
        QueryResult { atom_indices, stats }
    }

    fn knn_query(&self, atoms: &[Atom], center: [f64; 3], k: usize) -> QueryResult {
        let mut heap = BinaryHeap::with_capacity(k);
        let mut stats = QueryStats::default();
        if k > 0 {
            if let Some(root) = self.root {
                self.knn_rec(root, atoms, center, k, &mut heap, &mut stats);
            }
        }
        let atom_indices = heap.into_sorted_vec().into_iter().map(|e| e.atom_idx).collect();
        QueryResult { atom_indices, stats }
    }
}
```

---

## 5. Implementation Blueprint B: Upgraded Uniform Spatial Grid (Naive vs. Compact CSR + AABB Pruning)

### Algorithmic Depth Features (Why This Is *Not* "Too Simple")
1. **Limitation → Improvement Experiment (Memory Layout):**
   - **Baseline Grid (`HashGrid`):** `HashMap<(i32, i32, i32), Vec<usize>>` — easy to write, but allocates one heap `Vec` per occupied cell (high allocator overhead & pointer chasing).
   - **Optimized Grid (`CompactGrid` — CSR / Counting-Sort Cell List):**
     - Map occupied cells to dense integer IDs `0..G` (or linearize bounded 3D indices), count atoms per cell in Pass 1, compute **prefix sums** (`offsets: Vec<usize>` of length $G + 1$), and scatter all atom indices into a **single contiguous `sorted_atoms: Vec<usize>`** in Pass 2!
     - Cell `c`'s atoms live at `&sorted_atoms[offsets[c]..offsets[c + 1]]` — **zero per-cell heap allocations** and sequential L1 cache access.
2. **Cell-AABB vs. Sphere Pruning:**
   - Before looking up a candidate cell `(cx, cy, cz)` in the $3 \times 3 \times 3$ (or larger) bounding box, compute the **exact minimum squared distance** from `center` to that cell's 3D axis-aligned bounding box `[cx*h, (cx+1)*h] × ...`.
   - If `min_box_dist_sq > r_sq`, skip the cell completely (`stats.branches_or_cells_pruned += 1`)! In 3D, a sphere occupies only $\frac{\pi}{6} \approx 52.4\%$ of its bounding cube—so corner-cell pruning eliminates nearly half of all empty/corner lookups for larger $r/h$ ratios.
3. **Expanding-Shell $k$-NN:** Expand cubic shells `layer = 0, 1, 2, ...` around `center`'s cell using a bounded max-heap; terminate as soon as the minimum distance to the next shell exceeds the $k$-th best distance in the heap.
4. **Dynamic Update Advantage:** Discuss (and optionally benchmark) moving a single atom in $O(1)$ amortized time vs. rebuilding a static KD-Tree in $O(N \log N)$.

### Cell-AABB Sphere Pruning Helper (Add to `src/grid.rs`)

```rust
#[inline]
fn min_cell_dist_sq(center: [f64; 3], cell: (i32, i32, i32), cell_size: f64) -> f64 {
    let mins = [
        cell.0 as f64 * cell_size,
        cell.1 as f64 * cell_size,
        cell.2 as f64 * cell_size,
    ];
    let mut dist_sq = 0.0;
    for d in 0..3 {
        let lo = mins[d];
        let hi = lo + cell_size;
        let clamped = center[d].clamp(lo, hi);
        let diff = center[d] - clamped;
        dist_sq += diff * diff;
    }
    dist_sq
}
```

> **Gotcha:** Always map coordinates via `(coord / cell_size).floor() as i32` (never `as i32` truncation, which corrupts negative PDB coordinates).

---

## 6. High-ROI Domain + Graph Extension: Pocket Contact Graph & Union-Find (DSU)

To make the project feel unmistakably like a **complete DSA system** (not just a single lookup function), add a small ~50-line post-processing module (`src/contact_graph.rs`) powered by *any* `SpatialIndex`:

1. **Build the Pocket Contact Graph:** For each atom $i$ in the pocket, call `index.radius_query(atoms, pos_i, contact_cutoff)` to create undirected edges $(i, j)$ ($i < j$).
   - Brute force builds this graph in $O(N^2)$; the spatial index builds it in $O(N \cdot \text{avg\_deg})$ — a **massive, visually dramatic speedup** (e.g., 50×–200× on a 10,000-atom structure) to showcase in the GUI and report!
2. **Find Connected Sub-Regions with Union-Find (Disjoint-Set Union with Path Compression + Union by Rank):**
   - Union every pair $(i, j)$ connected by a contact edge in $O(\alpha(N))$ amortized time.
   - Reports connected geometric clusters / pocket shells and degree distributions (atoms with highest local packing density).

This adds classic CLRS graph & disjoint-set algorithms in ~50 lines while giving you a genuinely meaningful structural-biology output.

---

## 7. Input Data Specification & Where to Find It

To satisfy both the **real-world domain demo** and the **algorithmic stress tests (E1–E8)**, you need two categories of inputs: **real 3D macromolecular structures** (from public structural biology databases) and **controlled synthetic 3D point clouds** (generated deterministically by your own benchmark script).

### 7.1 Exact Input Formats & Required Fields

Your Rust `Atom` struct (`id`, `x`, `y`, `z`, `residue_id`) only needs **3D coordinates (in Ångströms) and minimal residue metadata**.

1. **Legacy `.pdb` (Protein Data Bank) — for small/medium structures ($< 99{,}999$ atoms):**
   - Plain-text, fixed-width column format. Filter lines starting with `ATOM  ` (protein) and `HETATM` (bound ligands/cofactors/waters):

   | Field | 1-Based Columns | Rust Mapping / Usage |
   |---|---|---|
   | Record type | `1–6` | `ATOM  ` = protein atom; `HETATM` = ligand/water |
   | Atom serial | `7–11` | `Atom.id` (`u32`) |
   | AltLoc indicator | `17` | Keep `' '` or `'A'` only (avoids duplicate overlapping atoms) |
   | Residue name | `18–20` | Drop `HOH` (water); identify ligand (e.g., `MK1`, `HEM`, `ADP`) |
   | Chain ID | `22` | Optional metadata for GUI coloring / pocket filtering |
   | Residue sequence | `23–26` | `Atom.residue_id` (`i32`) |
   | `x`, `y`, `z` (Å) | `31–38`, `39–46`, `47–54` | `Atom.x`, `Atom.y`, `Atom.z` (`f64`) |

2. **Modern `.cif` (mmCIF) — mandatory for large complexes ($> 99{,}999$ atoms):**
   - Legacy `.pdb` overflows its 5-digit atom serial column above 99,999 atoms, so ribosomes and viral capsids are distributed **only in `.cif`**.
   - Relevant `_atom_site` columns map 1-to-1 to the table above: `group_PDB`, `id`, `label_alt_id`, `auth_comp_id`, `auth_seq_id`, `Cartn_x`, `Cartn_y`, `Cartn_z`.
   - **Pragmatic Parser Strategy:** Write a ~40-line native `.pdb` parser in Rust (`src/lib.rs`) for the live GUI demo, plus a tiny 15-line Python preprocessor (using `gemmi` or `biopython`) that converts both `.pdb` and `.cif.gz` files into a clean normalized CSV (`id,x,y,z,residue_id,is_ligand`) for the Rust benchmark runner. This avoids wrestling with mmCIF syntax edge cases while keeping every benchmark 100% reproducible.

3. **Preprocessing & Pocket-Selection Rules (Document in Report §1 & §5):**
   - **Clean coordinates:** Strip crystallographic waters (`HOH`), keep only `altLoc` in `{' ', 'A'}`, and keep only `MODEL 1` for multi-model NMR files. Decide once whether to keep heavy atoms only (standard) or include hydrogens, and state it explicitly.
   - **Reproducible pocket definition:** Pick a **holo (ligand-bound)** structure, compute the geometric centroid of the ligand's `HETATM` atoms as your query center `[x, y, z]`, and define the binding pocket as all protein `ATOM` records within $r \in [8.0, 12.0]\text{ \AA}$ of the ligand (or centroid).
   - **Query parameters to expose in GUI & benchmarks:**
     - **Radii ($r$):** $2.0, 4.0, 6.0, 8.0, 12.0, 20.0\text{ \AA}$ (biologically: $3.5\text{–}4.5\text{ \AA}$ captures direct non-covalent atomic contacts; $8\text{–}12\text{ \AA}$ captures the binding pocket shell).
     - **$k$-NN values:** $k \in \{1, 5, 10, 20, 50, 100\}$.

### 7.2 Recommended Real Protein Scaling Ladder (Where to Download)

All structures below are free, open-access, and downloadable directly from the **RCSB Protein Data Bank** (`https://www.rcsb.org/`). Together they cover small drug pockets, elongated geometry, and multi-hundred-thousand-atom macromolecular complexes:

| PDB ID | Structure | Approx. Atoms | Format | Bound Ligand(s) | Role in Project & Experiments |
|---|---|---:|---|---|---|
| **`1HSG`** | HIV-1 Protease + Indinavir | ~1,686 | `.pdb` | `MK1` (Indinavir) | **Primary GUI Demo & E1/E3/E8:** Classic, textbook drug-binding pocket; fast to render in Plotly 3D. |
| **`4HHB`** | Human Deoxyhemoglobin | ~4,779 | `.pdb` | 4 × `HEM` (Heme) | **Multi-Pocket Test (E3/E5):** Globular tetramer with 4 distinct binding pockets. |
| **`1C1G`** | Tropomyosin (coiled-coil) | ~9,160 | `.pdb` | None (fibrous) | **Elongated Geometry (E7):** High aspect ratio—ideal for proving `LongestSpread` beats `Cyclic` in KD-Tree. |
| **`1AON`** | GroEL / GroES Chaperonin | ~58,870 | `.pdb` / `.cif` | `ADP` | **Mid-Large Scaling (E2/E6/E8):** Dramatic $O(N^2)$ vs. indexed Contact Graph speedup. |
| **`4V5D`** | *T. thermophilus* 70S Ribosome | ~296,042 | `.cif` only | RNA + ligands | **Large Real-World Scale (E2/E5/E6):** Proves Compact CSR Grid cache/memory wins on real biology. |
| **`3J3Q`** | HIV-1 Capsid (optional) | ~2,440,800 | `.cif` only | None (assembly) | **Extreme Stress Test (E2):** Optional stretch benchmark if RAM/runtime allow. |

**Direct Download One-Liner (RCSB PDB):**

```bash
mkdir -p data/raw && cd data/raw
for id in 1HSG 4HHB 1C1G 1AON; do
    curl -fLO "https://files.rcsb.org/download/${id}.pdb"
done
curl -fLO "https://files.rcsb.org/download/4V5D.cif.gz"
# Optional 2.4M-atom stress test:
# curl -fLO "https://files.rcsb.org/download/3J3Q.cif.gz"
```

**Other Useful Public Repositories (Optional):**
- **BioLiP2** (`https://zhanggroup.org/BioLiP/`) or **PDBbind** (`http://www.pdbbind.org.cn/`): Curated protein–ligand complexes that already filter out biologically irrelevant crystallization buffer molecules (like `SO4`, `GOL`, `EDO`). Helpful if you want more holo drug-pocket examples.
- **AlphaFold Protein Structure Database** (`https://alphafold.ebi.ac.uk/`): Free `.pdb`/`.cif` predicted structures (note: monomers only, no co-crystallized ligands).

### 7.3 Controlled Synthetic Inputs (Generate Locally for E1, E2, E4, E7)

Real proteins have nearly uniform local packing density due to steric exclusion—so **real PDBs alone won't expose every algorithmic weakness**. Generate four deterministic (fixed-seed) synthetic datasets in Rust or Python:

| Synthetic Dataset | Size ($N$) | Distribution | Purpose (Which Algorithm It Exposes) |
|---|---|---|---|
| **Uniform 3D Cube** | $10^3 \to 10^6$ | Uniformly distributed in $[0, L]^3$ | **E2 & E6:** Clean scaling curves; best-case environment for Uniform Spatial Grid. |
| **Clustered Gaussian Mixture** | $10^4 \to 10^5$ | 5–10 tight Gaussian blobs ($\sigma = 1\text{ \AA}$) + sparse outliers in a $500\text{ \AA}$ box | **E4 (Grid Weakness):** Forces huge atom pileups in a few grid cells while KD-Tree adapts cleanly and wins. |
| **Anisotropic Needle / Slab** | $10^4 \to 10^5$ | $x \in [0, 1000],\; y, z \in [0, 10]$ | **E7 (KD-Tree Split Heuristic):** Isolates `SplitStrategy::LongestSpread` vs. `SplitStrategy::Cyclic`. |
| **Edge-Case Unit Fixtures** | $0, 1, 20, 100$ | Empty cloud, single atom, duplicate coordinates ($d = 0$), **negative coordinates**, exact boundary ties ($d = r$) | **E1 (Correctness):** Catches `.floor() as i32` sign bugs, empty-tree panics, and `<=` vs. `<` boundary mismatches. |

---

## 8. Tying Rust + Python Together (Lowest-Friction Setup)

```text
pocket-analyzer/
├── Cargo.toml            # Pure Rust + optional pyo3 feature
├── pyproject.toml        # maturin build backend + Python GUI deps (streamlit, plotly)
├── data/
│   ├── raw/              # Downloaded .pdb and .cif.gz files (RCSB PDB)
│   ├── normalized/       # Preprocessed CSVs (id,x,y,z,residue_id,is_ligand) for benchmarks
│   └── synthetic/        # Deterministic generated point clouds (uniform, clustered, needle)
├── src/
│   ├── lib.rs            # Shared Atom, QueryResult, SpatialIndex, minimal PDB/CSV parser
│   ├── brute_force.rs    # Exact reference oracle (radius + k-NN + all-pairs contact graph)
│   ├── grid.rs           # Naive HashGrid + Compact CSR Grid + Cell-AABB pruning + shell k-NN
│   ├── kdtree.rs         # Flat-array KD-Tree (Cyclic vs LongestSpread) + Max-Heap k-NN
│   ├── contact_graph.rs  # Contact graph builder + Union-Find (DSU) cluster analysis
│   └── python.rs         # Thin #[cfg(feature = "python")] PyO3 wrapper
├── benches/              # Pure-Rust benchmark runner exporting CSVs for E1–E8
└── app/
    └── gui.py            # Simple functional Streamlit + Plotly 3D viewer & comparison dashboard
```

- **Remember §2.4 of the guidelines:** *"A simple GUI is sufficient. The interface does not need to be visually impressive or professionally designed."* Streamlit + Plotly `go.Scatter3d` gives your teammate a clean, interactive 3D pocket viewer + live benchmark table in ~150 lines of Python—leaving maximum time for algorithmic rigor.
- **Fallback (Plan B):** If `maturin` causes toolchain issues on either machine, compile a tiny Rust CLI emitting JSON and call it via Python `subprocess.run`.

---

## 9. 20-Page Report Blueprint (1-to-1 with Guidelines §3)

Note the guideline rule: **~20 pages** excluding cover, TOC, references, and appendices; **no UML, ER, or DB diagrams**—every page should carry algorithmic substance, pseudocode, proofs/derivations, or real experimental data.

| Report Section (from Guidelines) | Target Pages | Primary Owner | Key Content to Include |
|---|---|---|---|
| **1. Introduction & Problem Definition** | 2 | You | Structural biology motivation, exact mathematical definitions of Radius Query, $k$-NN, and Contact Graph, pocket definition (atoms within $8\text{ \AA}$ of known ligand), scope & non-goals. |
| **2. Theoretical Background** | 3 | You | 3D Euclidean geometry, spatial hashing, CSR memory layout, KD-Trees & Quickselect, bounded Max-Heaps, Union-Find (DSU), and why alternatives (R-Tree, Octree, Morton) were or weren't chosen. |
| **3. Algorithm Design & Proposed Approach** | 4 | Both (2 each) | Shared `Atom`/`SpatialIndex` contract, pseudocode + step-by-step walkthrough diagrams for (a) Brute Force, (b) Naive vs. Compact CSR Grid + Cell-AABB pruning, (c) Cyclic vs. Spread KD-Tree + Max-Heap $k$-NN, (d) DSU Contact Graph. |
| **4. Complexity Analysis** | 3 | Both | Full table + derivations of Build Time, Query Time (best/avg/worst), Output-sensitive cost $O(\dots + K)$, Space Complexity, Amortized $Q$-query breakeven point, and Static vs. Dynamic update trade-offs. |
| **5. Implementation** | 2.5 | Teammate + You | Rust flat-arena & CSR design decisions, float-safety (`total_cmp`, `.floor() as i32`), PDB parser subset, PyO3/Python GUI integration, and concrete bugs/challenges solved. |
| **6. Experiments & Evaluation** | 4 | Both | **E1** Correctness (100% brute-force match + edge cases), **E2** Scaling ($N$ up to $10^6$ & large PDBs), **E3** Radius sweep, **E4** Uniform vs. clustered/skewed synthetic clouds, **E5** One-off vs. $Q$-query breakeven, **E6** Grid cell size $h$ & Naive vs. CSR memory/speed, **E7** KD-Tree Cyclic vs. Spread & Leaf-bucket $B$, **E8** All-pairs Contact Graph speedup ($O(N^2)$ vs. indexed). |
| **7. Discussion & Conclusion** | 1.5 | You | Decision matrix (when each structure wins/loses), surprising experimental findings, limitations (static KD-Tree, geometric proximity $\neq$ binding affinity), and future work. |
| **Total Body** | **~20 pages** | — | Zero filler; every section directly answers a rubric item. |

---

## 10. Live Defense Readiness Checklist (Individual Understanding §2.6)

Both teammates should be ready to answer these on the spot:
1. **Why squared distance (`<= r * r`)?** Avoids expensive `sqrt()` in the inner loop while preserving monotonicity for non-negative distances.
2. **Why can both Grid and KD-Tree degrade to $O(N)$ in the worst case?** Grid: all points in one cell (or $r \gg h$). KD-Tree: large query radius covering most points, or degenerate collinear/identical coordinates.
3. **Why does a Uniform Grid shine on real proteins specifically?** Van der Waals steric exclusion enforces a physical minimum interatomic distance (~$1\text{–}1.5\text{ \AA}$), bounding the maximum number of atoms inside any fixed-volume cell $h^3$.
4. **How does the Max-Heap enable pruning in KD-Tree $k$-NN?** Once the heap holds $k$ candidates, its root (`peek()`) is the *farthest* of the $k$ best neighbors; any subtree whose splitting plane is farther than that root cannot possibly contain a closer point.
5. **Why did Compact CSR outperform Naive `HashMap<CellKey, Vec<usize>>`?** Eliminates $G$ separate heap allocations and stores all atom indices contiguously, maximizing CPU cache-line utilization.
