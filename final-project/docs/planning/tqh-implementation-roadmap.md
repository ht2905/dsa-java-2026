---
title: TQH Step-by-Step Implementation Roadmap (Domain, Preprocessor, KD-Tree & Contact Graph)
doc-type: guide
created: 2026-11-29
tags:
  - dsa-final-project
  - kd-tree
  - structural-biology
  - rust
---

# Step-by-Step Implementation Roadmap (Your Track)

> [!NOTE]
> **Context:** Your teammate (NPL) owns the repo skeleton, Brute Force oracle, and the **Upgraded Uniform Spatial Grid** (Naive `HashMap` vs. Compact CSR Counting-Sort + Cell-AABB sphere pruning). You own the **structural biology domain framing**, the **Python data preprocessor + synthetic cloud generator**, the **Upgraded Balanced 3D KD-Tree**, the **Pocket Contact Graph + Union-Find (DSU)** module, and the **Complexity Analysis**.
>
> **Active Code Repo:** `~/projects/protein-pocket-analyzer` (`data/raw/` already contains `1HSG.pdb`, `4HHB.pdb`, `1C1G.pdb`, `1AON.pdb`, and `4V5D.cif.gz`).
> **Target Completion:** **Mon, 14/12/2026** (15 days from 29/11/2026).

---

## 0. Big-Picture Workflow & Ownership Split

Before touching code, here is how your pieces snap together with NPL's pieces:

```mermaid
flowchart LR
    A["Raw RCSB Files<br/>(.pdb & .cif.gz)"] --> B["Python Preprocessor<br/>(You: clean + extract ligand)"]
    S["Synthetic Generator<br/>(You: 4 point clouds)"] --> C["Normalized CSVs<br/>(id,x,y,z,residue_id,is_ligand)"]
    B --> C
    C --> D["Shared Rust Contract<br/>(Atom, SpatialIndex, QueryStats)"]
    D --> E["Brute Force Oracle<br/>(NPL: exact ground truth)"]
    D --> F["Upgraded Uniform Grid<br/>(NPL: CSR + Cell-AABB)"]
    D --> G["Upgraded 3D KD-Tree<br/>(You: Arena + Spread + k-NN)"]
    E --> H["Contact Graph + Union-Find<br/>(You: ~50 LOC in Rust)"]
    F --> H
    G --> H
    H --> I["Benchmarks E1-E8 &<br/>Streamlit + Plotly 3D GUI"]
```

| Track | Owner | Core Deliverables |
|---|---|---|
| **Domain & Data Pipeline** | **You (TQH)** | Biological framing, Python preprocessor (`gemmi`), normalized CSVs for 5 RCSB structures, 4 deterministic synthetic 3D point clouds |
| **Core Spatial Algorithm** | **You (TQH)** | Flat-arena 3D KD-Tree (`src/kdtree.rs`), Quickselect build, `Cyclic` vs. `LongestSpread` split, leaf bucket $B$, exact Radius Search, Max-Heap $k$-NN |
| **Graph & Clustering Extension** | **You (TQH)** | Pocket Contact Graph + Union-Find / Disjoint-Set Union (`src/contact_graph.rs`) |
| **Baseline & Grid Algorithm** | **NPL** | Repo skeleton, Brute Force oracle (`src/brute_force.rs`), Naive vs. Compact CSR Grid + Cell-AABB pruning (`src/grid.rs`), shared test/benchmark harness |
| **GUI, Benchmarks & Report** | **Shared** | Rust CLI (JSON/CSV) + Python Streamlit/Plotly 3D GUI; E1–E8 experiments; ~20-page technical report |

---

## Part 1: Domain Knowledge (Translating Structural Biology into DSA)

You do not need to teach your IT lecturer a full biochemistry course—you only need to explain **five biological facts** that directly justify *why* we are using 3D spatial data structures and *why* different algorithms behave the way they do.

### 1.1 Proteins as 3D Point Clouds (Ångströms)

- **Plain English:** A protein is a folded 3D chain of amino acids made up of thousands to hundreds of thousands of atoms. A structure file from the **RCSB Protein Data Bank (PDB)** is essentially a giant spreadsheet giving each atom an `(x, y, z)` coordinate in 3D space.
- **Scientific Terminology:** Atomic coordinates are measured in **Ångströms ($\text{\AA}$)**, where $1\text{ \AA} = 10^{-10}\text{ m}$ (roughly the width of a single hydrogen atom, and slightly shorter than a typical carbon–carbon covalent bond of $\sim 1.5\text{ \AA}$).
- **Why it matters for DSA:** Every biological question like *"which atoms touch this drug?"* reduces cleanly to a **3D Euclidean proximity query** on a point cloud $P = \{p_1, \dots, p_N\} \subset \mathbb{R}^3$.

### 1.2 Binding Pockets, Ligands, and Meaningful Radii

- **Plain English:** Many drugs work by fitting into a concave "lock" on a protein's surface, called a **binding pocket**. When a protein structure is solved *with* a drug or small molecule sitting inside that pocket, we call it a **holo (ligand-bound) structure**. The small molecule is recorded as `HETATM` (heteroatom) lines, while the protein itself is recorded as `ATOM` lines.
- **Reproducible Pocket Definition:** To avoid hand-picking coordinates arbitrarily, we compute the **geometric centroid** (the average `(x, y, z)` position) of the bound ligand's heavy atoms and use that point as our query center $q$. Every protein `ATOM` within radius $r$ of $q$ forms the pocket.
- **What each query radius means biologically:**
  - **$r = 3.5\text{–}4.5\text{ \AA}$ (Direct Contact Shell):** Captures **non-covalent atomic interactions** (hydrogen bonds, salt bridges, and Van der Waals / hydrophobic contacts). This is the cutoff we use to build the **Pocket Contact Graph**.
  - **$r = 8.0\text{–}12.0\text{ \AA}$ (Binding Pocket Shell):** Captures the full first- and second-shell **binding pocket** surrounding a drug molecule—the standard neighborhood analyzed in structure-based drug design.
  - **$r = 2.0\text{ \AA}$ and $r = 20.0\text{ \AA}$ (Stress-Test Radii):** Small radius tests extreme pruning efficiency; large radius tests how gracefully each index degrades when a query sphere swallows a big fraction of the protein.

### 1.3 Van der Waals Steric Exclusion (The Core Algorithmic Insight)

- **Plain English:** Unlike stars in a galaxy or arbitrary GPS pings, two atoms in a real protein **cannot occupy the same spot**. Each atom has a physical "personal space bubble" that pushes other atoms away. Because of this, you can never pack 10,000 atoms into a tiny $5\text{ \AA} \times 5\text{ \AA} \times 5\text{ \AA}$ cube.
- **Scientific Terminology:** **Van der Waals steric exclusion** enforces a physical minimum interatomic distance ($\sim 1.0\text{–}1.5\text{ \AA}$), which imposes a hard **bounded local packing density** inside any fixed volume $h^3$.
- **Why this is gold for your report & defense:**
  - It explains why NPL's **Uniform Spatial Grid** achieves $O(1 + K)$ expected query time on real proteins when cell size $h \approx r$: each grid cell can physically hold only a bounded constant number of atoms!
  - It also explains why **real PDB files alone are not enough** for a rigorous DSA evaluation: because real proteins never form pathological pileups, we *must* include a **Clustered Gaussian synthetic cloud** (Experiment E4) to break the Grid's uniform-density assumption and demonstrate where your **KD-Tree** decisively wins.

### 1.4 Real-World File Quirks You Must Clean

Raw structural biology files contain real-world noise that will break naive distance calculations if you do not clean them first:

| Quirk | Plain-English Meaning | What Your Preprocessor Does |
|---|---|---|
| **`.pdb` vs. `.cif` (mmCIF)** | Legacy `.pdb` uses fixed 5-digit atom serial numbers, so it overflows above **99,999 atoms**. Giant complexes like ribosomes exist *only* in **mmCIF (`.cif`)**. | Parse both `.pdb` and `.cif.gz` in Python using `gemmi`, outputting one unified clean CSV schema for Rust. |
| **Crystallographic Waters (`HOH`)** | X-ray structures include frozen water molecules floating around the protein. Leaving them in inflates atom counts with non-protein solvent. | Drop all residues named `HOH` (or `WAT`). |
| **Alternate Conformations (`altLoc`)** | Sometimes an amino acid side chain wiggles between two positions (`A` and `B`), so the file lists the same atom twice at nearly identical spots. | Keep only `altLoc` in `{' ', 'A'}` so every physical atom appears once. |
| **Multi-Model NMR (`MODEL 1`)** | NMR structures stack 10–20 snapshots of the same protein into one file. | Keep only the first model (`MODEL 1`). |
| **Hydrogen Atoms (`H`)** | X-ray crystallography usually cannot see hydrogens, while NMR/cryo-EM sometimes includes them. Mixing both makes atom density inconsistent across structures. | Keep **heavy atoms only** (exclude element `H` / `D`) and document this choice explicitly in Report §1 & §5. |
| **Negative Coordinates** | PDB coordinates can be negative (e.g., `-14.230`). | Remind NPL to use `(coord / h).floor() as i32` (never `as i32`, which truncates toward zero and merges cells `-0.5` and `+0.5` into cell `0`). |

### 1.5 Why These Exact 5 Real Proteins?

Each structure already downloaded in `data/raw/` serves a specific experimental job:

| PDB ID | Structure | Approx. Heavy Atoms | Ligand | Why It Is in Our Ladder |
|---|---|---:|---|---|
| **`1HSG`** | HIV-1 Protease + Indinavir | ~1,686 | `MK1` | **Primary GUI Demo & E1/E3/E8:** Classic, compact drug-binding pocket; instant to render in Plotly 3D. |
| **`4HHB`** | Human Deoxyhemoglobin | ~4,779 | 4 × `HEM` | **Multi-Pocket Test (E3/E5):** Globular tetramer with 4 distinct heme pockets for repeated-query ($Q$-query) benchmarks. |
| **`1C1G`** | Tropomyosin (coiled-coil) | ~9,160 | None (fibrous) | **Elongated Geometry (E7):** Long, thin rod shape—the ideal biological test to prove your KD-Tree's `LongestSpread` split beats textbook `Cyclic` splitting. |
| **`1AON`** | GroEL / GroES Chaperonin | ~58,870 | `ADP` | **Mid-Large Scaling (E2/E6/E8):** Big enough that Brute Force all-pairs Contact Graph ($O(N^2)$) crawls while your KD-Tree finishes in milliseconds. |
| **`4V5D`** | *T. thermophilus* 70S Ribosome | ~296,042 | RNA + ligands | **Large Real-World Scale (E2/E5/E6):** Real macromolecular complex in `.cif.gz` format—tests memory footprint and cache locality at ~300k atoms. |

---

## Part 2: Step-by-Step Action Plan

Follow these 7 steps in order. Do not jump ahead to benchmarking or GUI work until the earlier step's verification gate passes.

### Step 1: Lock the Shared Rust Contract with NPL (Day 1)

Before writing any algorithm code, agree with NPL on the exact shared types in `src/lib.rs` so your KD-Tree, his Grid, his Brute Force oracle, and the Contact Graph all plug into the same test harness without friction:

- **Shared Structs & Trait:**
  - `Atom { id: u32, x: f64, y: f64, z: f64, residue_id: i32 }`
  - `QueryStats { distance_checks: usize, cells_or_nodes_visited: usize, branches_or_cells_pruned: usize }`
  - `QueryResult { atom_indices: Vec<usize>, stats: QueryStats }`
  - `SpatialIndex` trait with `name()`, `radius_query(atoms, center, radius)`, and `knn_query(atoms, center, k)`.
- **Three Non-Negotiable Math Rules:**
  1. **Squared Euclidean distance:** Always compare `dx*dx + dy*dy + dz*dz <= r*r` (inclusive `<=`) in the hot loop—never call `sqrt()` during search.
  2. **Deterministic floating-point comparison:** Always compare `f64` values using `f64::total_cmp` (avoids Rust `PartialOrd` panics on `NaN`) and break exact distance ties by `(dist_sq, atom_idx)`.
  3. **Exact parity contract:** Both `radius_query` and `knn_query` must return the **exact same atom indices** as Brute Force (verified by sorting results in tests).

> [!IMPORTANT]
> Also lock the GUI decision with NPL on Day 1: **Rust CLI binary (JSON/CSV output) + Python Streamlit & Plotly 3D** via `subprocess.run`. This avoids PyO3/`maturin` cross-machine build issues during a 15-day sprint.

---

### Step 2: Build the Python Data Preprocessor & Synthetic Cloud Generator (Days 2–3)

Create two small, clean Python scripts (run with `uv run --no-project --with gemmi --with numpy`) in `~/projects/protein-pocket-analyzer/scripts/`:

#### 2A. Real PDB/mmCIF Preprocessor (`scripts/preprocess_pdb.py`)

**What it does in plain English:** Takes each messy raw `.pdb` or `.cif.gz` file in `data/raw/`, strips out waters, hydrogens, extra NMR models, and duplicate alternate conformations, and writes two clean outputs into `data/normalized/`:

1. **`<pdb_id>_atoms.csv`** with exact columns:

   ```text
   id,x,y,z,residue_id,is_ligand
   ```

   - `is_ligand = 0` for protein `ATOM` records; `is_ligand = 1` for target bound ligand `HETATM` records (`MK1` in `1HSG`, `HEM` in `4HHB`, `ADP` in `1AON`).
   - Note: For benchmarks that query *only* protein atoms, Rust loads rows with `is_ligand == 0` into `Vec<Atom>` and reads the query center from the companion metadata file.
2. **`<pdb_id>_meta.json`** storing:
   - `pdb_id`, `atom_count`, `ligand_name`, `ligand_centroid: [x, y, z]`, and `bounding_box: {min: [x,y,z], max: [x,y,z]}`.
   - For structures without a bound drug (`1C1G`, `4V5D`), store the overall protein centroid as the default query center.

**How `gemmi` makes this tiny (~40 lines):** `gemmi.read_structure(path)` transparently reads `.pdb`, `.cif`, and `.cif.gz` with the exact same API (`structure[0]` gives `MODEL 1`, `atom.altloc in ('\x00', ' ', 'A')` filters alternate locations, `atom.is_hydrogen()` drops hydrogens, and `residue.name != 'HOH'` drops water).

#### 2B. Deterministic Synthetic Point-Cloud Generator (`scripts/generate_synthetic.py`)

**What it does in plain English:** Uses a fixed random seed (e.g., `seed = 42`) so both you and NPL get bit-for-bit identical test files in `data/synthetic/`:

1. **Uniform 3D Cube (`uniform_<N>.csv`):** $N \in \{10^3, 10^4, 10^5, 10^6\}$ points spread evenly inside a cube whose volume scales with $N$ to keep density constant (mimics uniform steric packing). Best-case environment for NPL's Grid; clean scaling curves for E2 & E6.
2. **Clustered Gaussian Mixture (`clustered_<N>.csv`):** $N \in \{10^4, 10^5\}$ points where 90% of atoms are packed into 8 tight Gaussian blobs ($\sigma = 1.0\text{ \AA}$) and 10% are sparse outliers scattered across a $500\text{ \AA}$ box. **Designed specifically for E4:** causes massive atom pileups in a handful of Grid cells while your KD-Tree adapts cleanly by placing more splits inside dense clusters.
3. **Anisotropic Needle (`needle_<N>.csv`):** $N \in \{10^4, 10^5\}$ points stretched into a thin rod ($x \in [0, 1000],\; y, z \in [0, 10]$). **Designed specifically for E7:** exposes why `Cyclic` splitting creates terrible skinny boxes while `LongestSpread` slices along $x$ repeatedly until boxes are roughly cubical.
4. **Edge-Case Unit Fixtures (`edge_cases/`):** Tiny hand-crafted CSVs for E1 correctness tests:
   - `empty.csv` ($N = 0$)
   - `single.csv` ($N = 1$)
   - `duplicates.csv` (multiple atoms at exact same `(x, y, z)`, so $d = 0$)
   - `negative_coords.csv` (atoms spanning `[-50.0, +50.0]` on all axes)
   - `exact_boundary.csv` (atoms sitting at exact distance $d = 5.0\text{ \AA}$ from origin to test `<=` vs. `<` and tie-breaking)

**Step 2 Verification Gate:** Inspect row counts and `meta.json` for all 5 PDBs (confirm `1HSG` has ~1,686 protein heavy atoms and a valid `MK1` centroid; `4V5D` has ~290k–300k heavy atoms; zero `NaN` values in any CSV).

---

### Step 3: Build the Main Algorithm — Upgraded Balanced 3D KD-Tree (Days 4–6)

Write `src/kdtree.rs` in Rust. Here is every piece of your algorithm in plain English, paired with its exact computer-science name and why it earns top marks on the rubric.

#### 3.1 The Mental Model: What Is a 3D KD-Tree?

Imagine all the atoms of a protein floating inside a rectangular room.

1. Pick an axis ($x$, $y$, or $z$) and find the **median atom** along that axis.
2. Put up a flat wall (**splitting hyperplane**) right at that median coordinate, dividing the atoms into two equal halves: **left** ($\le$ split value) and **right** ($\ge$ split value).
3. Repeat recursively on each half-room until a room contains at most $B$ atoms (**leaf bucket capacity**), at which point stop dividing and just store that small list of atoms in a **leaf node**.

#### 3.2 Upgrade 1 — Flat `Vec<KdNode>` Arena (Memory Layout)

- **Plain English:** In textbook Java/C++, each tree node holds heap pointers (`Box<Node>`) to its left and right children. Following pointers jumps randomly around RAM (bad for the CPU cache) and fights Rust's borrow checker. Instead, we store **all nodes in one flat array (`Vec<KdNode>`)** and refer to children by their integer slot number (`left: usize, right: usize`). Similarly, we store a single permutation array `indices: Vec<usize>` of atom IDs, so every leaf just stores a tiny slice range `(start, end)` instead of allocating its own `Vec`.
- **Scientific Terminology:** **Arena-allocated flat tree** with contiguous index slices—eliminates per-node heap allocations, reduces pointer chasing, and improves **L1/L2 CPU cache locality**.

#### 3.3 Upgrade 2 — In-Place Quickselect Construction ($O(N \log N)$)

- **Plain English:** To split a room into two equal halves, you do *not* need to sort all atoms in that room ($O(N \log N)$ per level, which would make the whole build $O(N \log^2 N)$). You only need to find the middle element and put smaller values on its left and larger values on its right. That takes linear time $O(N)$ per level!
- **Scientific Terminology:** **Order-statistic partitioning (Quickselect)** via Rust's `slice::select_nth_unstable_by` using `f64::total_cmp`. By the Master Theorem, $T(N) = 2T(N/2) + O(N) = O(N \log N)$ expected build time.

#### 3.4 Upgrade 3 — `Cyclic` vs. `LongestSpread` Split & Leaf Bucket $B$

This is your **"identify limitations → develop meaningful improvements"** story for the rubric:

- **Limitation of Textbook `Cyclic` (`depth % 3`):** Always rotating $x \to y \to z \to x$ ignores the actual shape of the protein. On an elongated fibrous protein like tropomyosin (`1C1G`, 10× longer in one direction) or the Anisotropic Needle cloud, `Cyclic` keeps slicing the already-thin axes, producing tall, skinny "spaghetti boxes" whose walls intersect almost every query sphere—ruining pruning!
- **Improvement (`LongestSpread`):** At each internal node, scan the current slice once ($O(m)$ time, same asymptotic cost as Quickselect) to compute `max - min` along $x$, $y$, and $z$, and **split along whichever axis has the largest span**. This keeps sub-boxes roughly cubical, maximizing pruning efficiency.
- **Leaf Bucket Capacity ($B$):** Stopping recursion when `end - start <= leaf_capacity` (testing $B \in \{1, 8, 16, 32\}$) shrinks the tree height and node count by $B\times$, trading a tiny sequential loop over contiguous atoms (very CPU-cache-friendly) for far fewer tree-traversal branches.

#### 3.5 Query 1 — Exact Fixed-Radius Search (`radius_query`)

**Plain English:** Given a query center $q$ and radius $r$ (precompute $r^2$ once):

1. At an internal node with wall at `split_val` along `axis`, compute the signed distance from $q$ to the wall: `delta = q[axis] - split_val`.
2. **Always search the near side first** (the side $q$ actually stands on).
3. **Hyperplane Pruning Test:** Could the query sphere of radius $r$ poke through the wall into the far side?
   - If `delta * delta <= r_sq`: **Yes**, the sphere crosses the wall—you must also search the far subtree.
   - If `delta * delta > r_sq`: **No**, the sphere cannot possibly reach anything on the far side—**prune the entire far subtree** (`stats.branches_or_cells_pruned += 1`)!
4. At a leaf node, loop over `indices[start..end]`, increment `stats.distance_checks`, and push any atom with `dx*dx + dy*dy + dz*dz <= r_sq`.

```mermaid
flowchart TD
    Q["Visit Node (q, r_sq)"] --> L{"Is Leaf?"}
    L -->|"Yes"| Scan["Scan atoms in indices[start..end]<br/>Check dist_sq <= r_sq"]
    L -->|"No (Internal)"| Delta["delta = q[axis] - split_val<br/>Pick near & far child"]
    Delta --> Near["Recurse on near child first"]
    Near --> Prune{"delta * delta <= r_sq?"}
    Prune -->|"Yes (sphere crosses wall)"| Far["Recurse on far child"]
    Prune -->|"No (sphere stays on near side)"| Skip["Prune far subtree<br/>(branches_or_cells_pruned += 1)"]
```

#### 3.6 Query 2 — Exact $k$-NN Search via Bounded Max-Heap (`knn_query`)

This is your signature CLRS-level upgrade (**Trees + Priority Queues + Branch-and-Bound**):

- **Plain English:** In fixed-radius search, you know the bubble size $r$ in advance. In **$k$-Nearest Neighbors ($k$-NN)**, you do not know how big the bubble needs to be—you just want the $k$ closest atoms.
  - Keep a **"top-$k$ leaderboard"** implemented as a **Max-Heap** (`std::collections::BinaryHeap`) ordered by `dist_sq`.
  - Why a **Max**-Heap instead of a Min-Heap? Because the *largest* (farthest) distance among your current $k$ winners sits right at the root (`heap.peek()`). That worst winner acts as a **dynamic shrinking radius** `worst_d_sq`!
  - Whenever you find a closer atom (`d_sq < worst_d_sq`), you kick out the old $k$-th place atom (`heap.pop()`) and insert the new one (`heap.push()`), shrinking your search bubble tighter and tighter.
- **Branch-and-Bound Pruning:**
  1. Always visit the **near child first** so the heap fills up quickly with close atoms (tightening `worst_d_sq` early).
  2. Before visiting the **far child**, check:
     - If `heap.len() < k`: we do not have $k$ atoms yet, so we *must* search the far side.
     - If `heap.len() == k` and `delta * delta <= worst_d_sq`: the far side *might* contain a closer atom (or an exact tie), so search it.
     - If `heap.len() == k` and `delta * delta > worst_d_sq`: **prune the entire far subtree!** No atom behind that wall can beat our current $k$-th closest neighbor.
  3. At the end, convert the heap into a sorted vector (`heap.into_sorted_vec()`) so results come out in ascending `(dist_sq, atom_idx)` order.

> [!TIP]
> **Tie-Breaking Subtlety for Exact Parity:** In `knn_rec`, when `heap.len() == k`, compare `(d_sq, idx)` against `worst` using `HeapEntry::cmp` (not just `d_sq < worst.dist_sq`), and use `delta * delta <= worst_d_sq` (inclusive `<=`). That guarantees that if two atoms tie at the exact same distance on the $k$-th boundary, your KD-Tree always picks the smaller `atom_idx`—matching Brute Force 100% deterministically.

---

### Step 4: Build the Pocket Contact Graph + Union-Find Module (Day 7)

Write `src/contact_graph.rs` (~50–70 lines of Rust). This module accepts **any** `&dyn SpatialIndex` (Brute Force, NPL's Grid, or your KD-Tree) and turns raw spatial lookups into a complete structural-biology graph analysis.

#### 4.1 Building the Pocket Contact Graph

- **Plain English:** Two atoms in a protein "touch" (form a non-covalent contact) if they are within $r_{\text{contact}} = 4.0\text{ \AA}$ of each other. We represent the pocket as an **undirected graph** where every atom is a vertex and every touching pair $(i, j)$ ($i < j$) is an edge.
- **How it works:** Loop over every atom $i \in 0..N$, call `index.radius_query(atoms, pos_i, 4.0)`, and record undirected edges `(i, j)` whenever `j > i` (prevents duplicate edges and self-loops).
- **Why it is dramatic:**
  - Brute Force checks every pair: $\frac{N(N-1)}{2} = \Theta(N^2)$ distance checks. On `1AON` ($N \approx 58{,}870$), that is **~1.73 billion** distance checks!
  - Your KD-Tree or NPL's Grid only checks local neighbors: $O(N \cdot \text{avg\_deg})$ (or $O(N \log N + E)$), dropping runtime from seconds to milliseconds (**50×–200× speedup**).

#### 4.2 Finding Connected Sub-Cavities with Union-Find (DSU)

- **Plain English:** Once you have the contact edges, you want to know whether the pocket atoms form one tightly connected shell or several separate disconnected sub-clusters (e.g., separate domains or detached chains). **Union-Find (Disjoint-Set Union, DSU)** tracks which atoms belong to the same connected component in virtually constant time per edge.
- **Two Classic CLRS Optimizations (include both—they take 15 lines total):**
  1. **Path Compression (`find`):** When walking up parent pointers to find a cluster's root, point every visited node directly to the root so future lookups take 1 step.
  2. **Union by Rank (`union`):** Always attach the shorter tree under the taller tree's root so trees never become deep chains.
- **Complexity:** $O(\alpha(N))$ amortized per operation, where $\alpha(N)$ is the **inverse Ackermann function** ($\le 4$ for every physically possible dataset on Earth).
- **Outputs returned for the GUI & Report:**
  - Total edges $|E|$, average atom degree (local packing density), maximum degree (most tightly packed core atom), number of connected components, and sizes of the largest clusters.

---

### Step 5: Verify 100% Correctness Against Brute Force (Day 8)

Write unit and integration tests (`cargo test`) covering **Experiment E1** before running any timing benchmarks:

1. **Edge-case fixtures:** Run both `radius_query` and `knn_query` on `empty.csv`, `single.csv`, `duplicates.csv`, `negative_coords.csv`, and `exact_boundary.csv`. Verify zero panics and exact set/order equality with `BruteForce`.
2. **Randomized parity fuzzing:** On `1HSG`, `4HHB`, and `clustered_10k`, run 50 random query centers across radii $r \in \{2, 4, 8, 12, 20\}$ and $k \in \{1, 5, 10, 50, 100\}$ for **all KD-Tree configurations** (`Cyclic` and `LongestSpread`, $B \in \{1, 8, 16, 32\}$). Assert 100% identical atom lists against `BruteForce`.
3. **Contact Graph parity:** Verify that `build_contact_graph` produces the exact same edge count $|E|$ and connected-component sizes whether powered by `BruteForce`, `Grid`, or `KdTree`.

> [!WARNING]
> Always run timing benchmarks in release mode (`cargo run --release`), never debug mode. Debug mode disables inlining and bounds-check optimizations, which can distort Grid vs. KD-Tree speed ratios by 10×–30×.

---

### Step 6: Run Your Benchmarks & Collect Experiment Data (Days 9–10)

Coordinate with NPL so all E1–E8 runs export clean CSVs (recording **build time**, **median & p95 query latency**, **throughput**, **peak RAM**, `distance_checks`, `cells_or_nodes_visited`, and `branches_or_cells_pruned`). Your primary experiments to drive and interpret:

| Exp | What You Test | Datasets | Key Story / Hypothesis to Verify |
|---|---|---|---|
| **E1** | Correctness & edge-case parity | Edge fixtures + `1HSG` | 100% match with Brute Force on radius, $k$-NN, and Contact Graph. |
| **E4** | Uniform vs. Clustered/Skewed clouds | `uniform_100k` vs. `clustered_100k` | **Your KD-Tree's showcase win:** Grid suffers severe cell pileups on clustered blobs; KD-Tree adapts to density and wins cleanly. |
| **E7** | **KD-Tree Ablation** (`Cyclic` vs. `LongestSpread` + leaf bucket $B \in \{1, 8, 16, 32\}$) | `1C1G` (tropomyosin) + `needle_100k` | Proves your limitation→improvement story: `LongestSpread` cuts visited nodes dramatically on elongated geometry, and $B \in \{8, 16\}$ minimizes latency via cache locality. |
| **E8** | **Contact Graph + DSU Speedup** ($r = 4.0\text{ \AA}$) | `1HSG` (~1.7k) & `1AON` (~59k) | Shows massive $O(N^2)$ vs. $O(N \cdot \text{avg\_deg})$ speedup and reports real pocket cluster statistics. |
| **E2, E3, E5** | Scaling ($N$), Radius sweep ($r$), $Q$-query breakeven | 5 PDB ladder + `uniform` | Joint comparison of Brute Force vs. NPL's Compact CSR Grid vs. your Upgraded KD-Tree. |

---

### Step 7: Complexity Analysis, Report Writing & Defense Prep (Days 11–15)

#### 7.1 Complexity Reference Table (For Report §4 & Defense)

You own the formal **Complexity Analysis** section. Make sure every bound includes the **output-sensitive term $+ K$** (where $K$ is the number of returned atoms):

| Operation | Brute Force | Upgraded Uniform Grid (CSR) | Upgraded 3D KD-Tree |
|---|---|---|---|
| **Build Time** | $O(1)$ (no index) | $O(N + G)$ (2-pass counting sort) | $O(N \log N)$ (in-place Quickselect) |
| **Radius Query (Avg)** | $\Theta(N)$ | $O(1 + K)$ when $h \approx r$ & steric-bounded density | $O(\log N + K)$ for small $r$; $O(N^{2/3} + K)$ general 3D range |
| **Radius Query (Worst)** | $\Theta(N)$ | $O(N)$ (all atoms in 1 cell, or $r \gg h$) | $O(N)$ (huge $r$, or degenerate collinear/duplicate points) |
| **$k$-NN Query (Avg)** | $O(N \log k)$ (scan + max-heap) | Expanding cubic shells; data-dependent | $O(\log N + k \log k)$ for small $k$ via Max-Heap branch-and-bound |
| **Space Complexity** | $O(N)$ | $O(N + G)$ ($G$ = occupied cells) | $O(N)$ (flat arena + index permutation) |
| **Dynamic Atom Move** | $O(1)$ | $O(1)$ amortized (HashGrid); $O(N+G)$ rebuild (CSR) | $O(N \log N)$ full rebuild (static balanced tree) |
| **All-Pairs Contact Graph** | $\Theta(N^2)$ | $O(N \cdot \text{avg\_deg})$ | $O(N \log N + E)$ (small $r$) |

**Amortized $Q$-Query Breakeven Formula (include this in Report §4):**
Building an index only pays off if you run enough queries $Q$ to recover the upfront build cost:

$$T_{\text{build}} + Q \cdot T_{\text{query}}^{\text{indexed}} < Q \cdot T_{\text{query}}^{\text{brute}} \implies Q^* > \frac{T_{\text{build}}}{T_{\text{query}}^{\text{brute}} - T_{\text{query}}^{\text{indexed}}}$$

For a single one-off query ($Q = 1$), Brute Force actually wins because scanning $N$ atoms once is faster than building an $O(N \log N)$ KD-Tree! For interactive GUI exploration, $Q$-query workloads, or an $N$-query Contact Graph, the index wins by orders of magnitude.

#### 7.2 Your Report Sections (~20-Page Body Budget)

- **§1 Introduction & Problem Definition (2 pages — You):** Structural biology motivation, exact math definitions of Radius Query, $k$-NN, and Contact Graph, pocket definition, scope & non-goals.
- **§2 Theoretical Background (3 pages — You):** 3D Euclidean geometry, steric exclusion, spatial hashing + CSR, KD-Trees + Quickselect, Max-Heaps, Union-Find, and why Octree/R-Tree were not chosen.
- **§3 Algorithm Design (2 of 4 pages — You):** Pseudocode + walkthrough diagrams for your flat-arena KD-Tree (`Cyclic` vs. `LongestSpread`, leaf bucket $B$), Max-Heap $k$-NN, and Contact Graph + DSU.
- **§4 Complexity Analysis (3 pages — You lead, co-review with NPL):** Full table above, output-sensitive derivations, $Q$-query breakeven, and static-vs-dynamic update trade-offs.
- **§6 Experiments & Evaluation (2 of 4 pages — You):** E1, E4, E7, E8 plots and interpretation.
- **§7 Discussion & Conclusion (1.5 pages — You):** Decision matrix (when Grid wins vs. when KD-Tree wins), limitations (static KD-Tree; geometric proximity $\neq$ true binding affinity $\Delta G$), and future work.

#### 7.3 Five Defense Questions You Must Answer Cold

1. **Why squared Euclidean distance (`<= r * r`)?** Avoids expensive `sqrt()` in the tight inner loop while preserving exact ordering because $f(d) = d^2$ is strictly monotonic for $d \ge 0$.
2. **Why does NPL's Uniform Grid often beat your KD-Tree on real proteins, and when does your KD-Tree beat his Grid?** Real proteins have bounded local density due to Van der Waals steric exclusion, so a Grid with $h \approx r$ hits $O(1 + K)$ with no tree traversal. Your KD-Tree wins whenever point density is heavily skewed/clustered (E4), when $r$ varies wildly without rebuilding the index (Grid must pick one fixed $h$), or for exact $k$-NN on sparse/uneven clouds.
3. **Why did you use a Max-Heap (not a Min-Heap) for $k$-NN?** Because we need instant $O(1)$ access to the *farthest* of our current $k$ best neighbors (`heap.peek()`). That worst distance defines the current pruning radius; a Min-Heap would only expose the *closest* neighbor, which cannot tell us whether to evict or prune.
4. **Why does `LongestSpread` beat `Cyclic` on tropomyosin (`1C1G`)?** `1C1G` is a long coiled-coil rod. Cycling $x \to y \to z$ slices the thin axes over and over, leaving long narrow boxes that almost every query sphere intersects. Splitting the longest spread keeps bounding boxes cubical so far subtrees get pruned early.
5. **Why can a KD-Tree degrade to $O(N)$ in the worst case?** If the query radius $r$ is huge (overlapping most splitting planes), or if many points share identical coordinates on the splitting axis, the sphere crosses almost every hyperplane and cannot prune branches.

---

## Part 3: 15-Day Milestone Schedule (Ending Mon, 14/12/2026)

| Window | Checkpoint | Your Concrete Deliverables |
|---|---|---|
| **Days 1–3 (Nov 29 – Dec 1)** | **Contract & Data Ready** | Lock `src/lib.rs` trait + float rules with NPL; finish `preprocess_pdb.py` and `generate_synthetic.py`; commit normalized CSVs & `meta.json` (or generation script). |
| **Days 4–6 (Dec 2 – Dec 4)** | **KD-Tree Complete** | Implement flat-arena `src/kdtree.rs` (`Cyclic` + `LongestSpread`, leaf bucket $B$, `radius_query`, Max-Heap `knn_query`). |
| **Days 7–8 (Dec 5 – Dec 6)** | **Contact Graph + 100% Parity** | Implement `src/contact_graph.rs` (Contact Graph + Union-Find DSU); pass all E1 unit/fuzz parity tests against NPL's `BruteForce` oracle. |
| **Days 9–10 (Dec 7 – Dec 8)** | **Benchmarks Exported** | Run release-mode benchmarks for E1–E8 with NPL; verify E4 (KD-Tree beats Grid), E7 (`LongestSpread` + $B$ ablation), and E8 (Contact Graph speedup); generate report charts. |
| **Days 11–13 (Dec 9 – Dec 11)** | **GUI & Report Draft** | Help wire Rust CLI JSON output into Streamlit + Plotly 3D GUI (`1HSG` pocket + contact graph clusters); write full draft of Report §1, §2, §3 (KD-Tree/DSU), §4, §6 (E4/E7/E8), §7. |
| **Days 14–15 (Dec 12 – Dec 14)** | **Polish & Live Defense Prep** | Merge and proofread ~20-page report against Guidelines §3 (check zero UML/ER diagrams, clean figures); rehearse live demo + 5 defense Q&As with NPL. |
