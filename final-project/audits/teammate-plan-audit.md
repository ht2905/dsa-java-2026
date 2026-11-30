# Teammate Plan Audit: `DSA Project.docx` vs. `algorithm-recommendations.md`

> **Audited document:** [DSA Project.docx](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/DSA%20Project.docx) (teammate NPL's working plan, including 6 embedded diagrams/tables/timetables)
> **Baseline plan:** [algorithm-recommendations.md](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/algorithm-recommendations.md)
> **Course rubric:** [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md)
> **Timeline context:** Tentative completion around **Mon, 14/12/2026** (~15 days from 29/11/2026).

---

## 1. Executive Summary

Your teammate's plan in [DSA Project.docx](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/DSA%20Project.docx) is **structurally well-aligned** with [algorithm-recommendations.md](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/algorithm-recommendations.md): it adopts **Recommended Split Option 1** (NPL owns the skeleton, Brute Force, and Uniform Grid; you own the **KD-Tree** and complexity analysis), uses squared Euclidean distance (`||p_i - q||_2^2 <= r^2`), enforces a shared `SpatialIndex` contract and benchmark harness, combines synthetic + real protein inputs, and keeps the GUI simple.

The **main gap** is **algorithmic depth**: the teammate's doc currently stops at a basic, radius-only implementation (textbook HashMap/dense Grid + generic KD-Tree) and defers all extensions. Under [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md) §1 and §5, that risks looking too simple unless you lock in **targeted algorithmic upgrades** ($k$-NN with Max-Heap pruning, KD-Tree split/bucket ablations, Compact CSR Grid or Cell-AABB pruning, and a lightweight Contact Graph + Union-Find module), concrete Rust interfaces, a fixed PDB/synthetic dataset ladder, and a single GUI stack right now.

---

## 2. Side-by-Side Comparison Matrix

| Dimension | Teammate's Doc (`DSA Project.docx`) | Recommended Plan (`algorithm-recommendations.md`) | Status |
|---|---|---|---|
| **Role split** | NPL: skeleton, Brute Force, Uniform Grid, shared tests/harness; TQH: KD-Tree, complexity analysis, KD-Tree tests (`T019`, `image1.png`) | Option 1: You own Upgraded KD-Tree; teammate owns Brute Force + Grid + skeleton (§2) | **Aligned** |
| **Core query types** | Fixed-radius search only (`P041–P068`, `image3.png`) | Fixed-radius search **+ exact $k$-NN (Max-Heap branch-and-bound)** (§3, §4, §5) | **Gap (Critical)** |
| **Uniform Grid depth** | Hash map or dense grid (`P054`) | Naive `HashMap` vs. **Compact CSR (Counting-Sort) + Cell-AABB sphere pruning** (§5) | **Gap (Critical)** |
| **KD-Tree depth** | Generic binary tree (`P064`) | **Flat `Vec<KdNode>` arena**, Quickselect, **Cyclic vs. LongestSpread**, leaf bucket $B$, Max-Heap $k$-NN (§4) | **Gap (Critical)** |
| **Graph / domain extension** | Listed under *"Extensions — only after the core works"* (`image3.png`) | ~50 LOC **Pocket Contact Graph + Union-Find (DSU)** (`src/contact_graph.rs`) (§6) | **Deferred** |
| **Shared Rust contract** | Conceptual boxes only (`image1.png`); `QueryStats` deferred (`P017`) | Exact `Atom`, `QueryStats`, `QueryResult`, `SpatialIndex` trait + float/tie-break rules (§3) | **Needs lock-in** |
| **Input datasets** | Open questions (`P022–P029`); generic *"Selected protein-pocket datasets"* (`image4.png` E7) | Exact PDB/mmCIF rules + 5-structure ladder (`1HSG`, `4HHB`, `1C1G`, `1AON`, `4V5D`) + 4 synthetic clouds (§7) | **Missing** |
| **Experiment matrix** | E1–E7 (`image4.png`): includes Grid tuning (E6), lacks KD-Tree ablation & Contact Graph | E1–E8 (§9): adds **E7 (KD-Tree Cyclic vs. Spread + leaf bucket $B$)** and **E8 (Contact Graph speedup)** | **Partial** |
| **Performance metrics** | Build time, **median & p95 latency**, throughput, peak RAM, work counters (`P033–P036`) | Build/query time, memory, `distance_checks`, `cells_or_nodes_visited`, `branches_or_cells_pruned` (§3, §9) | **Aligned (teammate's median/p95 is a plus)** |
| **Frontend & Rust bridge** | Undecided: `"python, R, javascript"` (`P006`), R graphs (`P069`) | Single stack: **Streamlit + Plotly 3D** via PyO3 or Rust CLI JSON (`subprocess.run`) (§8) | **Undecided** |
| **20-page report plan** | `"Together: finalize GUI and report"` (`T019`); no section budget | 7-section page budget + per-section owners mapped 1-to-1 to Guidelines §3 (§9) | **Missing** |

---

## 3. Ranked Audit Findings

### Critical

#### 1. Basic Radius-Only Scope Lacks the Rubric's "Limitations → Meaningful Improvements" Depth
- **Evidence:** `DSA Project.docx` `P041–P068` and `image3.png` specify only fixed-radius search, a standard hash-map/dense grid (`P054`), and a generic binary KD-tree (`P064`). All clustering/graph features are pushed to *"Extensions — only after the core works"* (`image3.png`). Contrast with [algorithm-recommendations.md](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/algorithm-recommendations.md#L13-L20) and [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md#L16-L39) (*"If your chosen topic is too simple, you should extend its scope or investigate more challenging algorithmic problems."*).
- **Confidence:** High
- **Fix:** Keep v1 minimal so integration works early, but commit now to **one concrete algorithmic upgrade per owner** plus one small shared graph module:
  - **Your KD-Tree:** Flat `Vec<KdNode>` arena + `SplitStrategy::Cyclic` vs. `SplitStrategy::LongestSpread` + leaf-bucket $B$ tuning + **exact $k$-NN via bounded Max-Heap** (`knn_query`).
  - **NPL's Uniform Grid:** Add **Cell-AABB sphere pruning** (`min_cell_dist_sq`) and, if time permits within the 15-day window, benchmark Naive `HashMap` Grid vs. **Compact CSR Grid** (2-pass counting sort / prefix sums).
  - **Shared (~50 LOC):** Promote the neighborhood graph + clustering from `image3.png` into `src/contact_graph.rs` (**Pocket Contact Graph + Union-Find with path compression & union by rank**) to showcase an $O(N^2)$ vs. $O(N \cdot \text{avg\_deg})$ speedup.

---

### High

#### 2. `SpatialIndex` Trait, `QueryStats`, and Floating-Point Semantics Are Not Locked Down Yet
- **Evidence:** `DSA Project.docx` `image1.png` only lists conceptual labels (`Atom · Residue · Point3 · Atom ID`, `Build · Query · QueryStats · Common results`), and `P017` defers metrics: *"Note about QueryStats: Algorithms have their own types of tasks; they cannot all be reduced to a single number. ( More clearly later )"*. Contrast with [algorithm-recommendations.md](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/algorithm-recommendations.md#L46-L80).
- **Confidence:** High
- **Fix:** Send NPL the exact Rust contract from [algorithm-recommendations.md](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/algorithm-recommendations.md#L50-L78) (`Atom`, `QueryStats`, `QueryResult`, `SpatialIndex` with both `radius_query` and `knn_query`) before coding starts. Explicitly agree on three exactness rules:
  1. Squared distance check `dx*dx + dy*dy + dz*dz <= r*r` (inclusive boundary).
  2. `(coord / cell_size).floor() as i32` for negative PDB coordinates (never `as i32` truncation).
  3. `f64::total_cmp` + deterministic `(dist_sq, atom_idx)` sorting for exact brute-force parity tests.

#### 3. Input Data Specification, Preprocessing Rules, and Real-Protein Ladder Are Unspecified
- **Evidence:** `DSA Project.docx` `P022–P029` leaves *"How is the pocket defined?"* and *"How do we choose the data input?"* as open questions, and `image4.png` E7 only states *"Selected protein-pocket datasets"*. No PDB IDs, `.pdb` vs. `.cif` handling ($> 99{,}999$ atoms), water/altLoc filtering, or synthetic cloud parameters are defined. Contrast with [algorithm-recommendations.md](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/algorithm-recommendations.md#L362-L434).
- **Confidence:** High
- **Fix:** Own this immediately as the domain lead: adopt the 5-structure RCSB ladder (`1HSG`, `4HHB`, `1C1G`, `1AON`, `4V5D`), the 4 deterministic synthetic clouds (Uniform Cube, Clustered Gaussian Mixture, Anisotropic Needle, Edge-Case Fixtures), and a tiny Python preprocessor (`gemmi` or `biopython`) that outputs normalized CSVs (`id,x,y,z,residue_id,is_ligand`) with waters (`HOH`) stripped, `altLoc` in `{' ', 'A'}`, `MODEL 1` only, and pockets defined as all protein `ATOM` records within $r \in [8, 12]\text{ \AA}$ of the ligand centroid.

#### 4. Experiment Matrix Missing KD-Tree Ablation (E7) and Contact Graph Benchmark (E8)
- **Evidence:** `DSA Project.docx` `image4.png` defines E1–E7, where E6 tunes the Grid (`Different cell sizes`) and E7 is real-structure validation. There is **no KD-Tree optimization experiment** (split heuristic or leaf-bucket size) and **no all-pairs Contact Graph benchmark**. Contrast with [algorithm-recommendations.md](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/algorithm-recommendations.md#L428-L433) and [line 475](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/algorithm-recommendations.md#L475).
- **Confidence:** High
- **Fix:** Extend the shared experiment matrix with:
  - **E7b (KD-Tree Ablation):** `Cyclic` vs. `LongestSpread` split + leaf capacity $B \in \{1, 8, 16, 32\}$ on elongated tropomyosin (`1C1G`) and the synthetic Anisotropic Needle cloud.
  - **E8 (Contact Graph + DSU):** All-pairs contact graph construction ($r = 4.0\text{ \AA}$) on `1HSG` and `1AON` comparing Brute Force $O(N^2)$ vs. Uniform Grid vs. KD-Tree.

---

### Medium

#### 5. Frontend Stack Is Undecided Across Three Languages and Lacks a Rust Integration Path
- **Evidence:** `DSA Project.docx` `P006` lists `"Frontend ( UI/UX): python, R, javascript"` and `P069` mentions drawing graphs in R, with no chosen GUI framework or Rust-to-GUI communication protocol. Contrast with [algorithm-recommendations.md](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/algorithm-recommendations.md#L437-L460).
- **Confidence:** High
- **Fix:** Pick **one** low-friction stack today to fit the 15-day window: **Rust CLI binary (JSON/CSV output) + Python Streamlit & Plotly 3D GUI** (`subprocess.run` — Plan B in `algorithm-recommendations.md` §8 avoids `maturin`/PyO3 cross-machine build friction). Keep R (`ggplot2`) strictly for offline report charts if you prefer it over Python `matplotlib`.

#### 6. No Section-by-Section Plan or Schedule for the ~20-Page Technical Report
- **Evidence:** `DSA Project.docx` `T019` assigns `"finalize GUI and report"` generically to `"Together"`, and `P072–P076` notes a tentative **14/12/2026** finish without milestones. [final-project_guidelines.md](file:///home/ht2905/projects/dsa-java-2026/final-project/final-project_guidelines.md#L60-L158) requires ~20 body pages across 7 specific sections (no UML/ER/DB diagrams).
- **Confidence:** High
- **Fix:** Adopt the 7-section page budget and ownership split from [algorithm-recommendations.md](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/algorithm-recommendations.md#L464-L478) and set 3 hard checkpoints:
  - **Day 4 (Dec 3):** Rust contract locked, Brute Force oracle passing E1, normalized PDB + synthetic CSVs ready.
  - **Day 9 (Dec 8):** Upgraded Grid + Upgraded KD-Tree + Contact Graph DSU passing 100% parity tests; E1–E8 benchmark CSVs exported.
  - **Day 13 (Dec 12):** Simple Streamlit GUI wired to Rust CLI + complete 20-page report draft.
  - **Day 15 (Dec 14):** Polish figures, rehearse live defense Q&A (`algorithm-recommendations.md` §10).

#### 7. Draft Complexity Statements Omit Output-Sensitive Bounds and Rust Arena Layout
- **Evidence:** `DSA Project.docx` `P056` and `P066` describe Grid and KD-Tree query times qualitatively without the output-sensitive term $+ K$ (Grid: $O(1 + K)$ under bounded steric density with $h \approx r$; KD-Tree: $O(\log N + K)$ for small $r$ and $O(N^{2/3} + K)$ in general 3D range search). `P064` describes KD-Tree as a pointer-style binary tree rather than a flat `Vec<KdNode>` arena.
- **Confidence:** High
- **Fix:** Since you own **Complexity Analysis** (`T019`), include full output-sensitive bounds, $Q$-query amortized breakeven ($T_{\text{build}} + Q \cdot T_{\text{query}}$ vs. $Q \cdot O(N)$), and static-vs-dynamic update trade-offs in Report §4; build your KD-Tree using the flat `Vec<KdNode>` arena from [algorithm-recommendations.md](file:///home/ht2905/projects/dsa-java-2026/final-project/planning/algorithm-recommendations.md#L96-L303) to avoid Rust lifetime/pointer boilerplate.

---

### Low

#### 8. Role-Label Perspective Mismatch Between `image1.png` and `T019`
- **Evidence:** `image1.png` labels Uniform Grid `"Your core"` and KD-tree `"Teammate's core"`, whereas `T019` assigns Uniform Grid to `Me (NPL)` and KD-tree to `You (TQH)`.
- **Confidence:** High
- **Fix:** Update diagram labels to explicit initials (`Uniform Grid (NPL)` / `KD-Tree (TQH)`) before placing any architecture figure in the report or slides.

#### 9. Informal Working Notes in `DSA Project.docx`
- **Evidence:** `P009` (`"Hey bbi"`), `P070` (`"idk just reference"`), `P077` (`"Lmao killmyself"`), `P079` (`"Easy and finally ( write on this tab )"`).
- **Confidence:** High
- **Fix:** Keep `DSA Project.docx` as an internal coordination scratchpad only; draft the graded report in a clean separate document.

---

## 4. Verify / Possibly Intentional

These items are **not definite defects** — confirm them with NPL (or the lecturer) before changing course:

1. **Staging extensions after the core works (`image3.png`):** Putting clustering and neighborhood graphs behind *"only after the core works"* is sensible risk management given the 15-day window and both of you learning Rust (`P076`). Verify with NPL which 1–2 upgrades are promoted to **required** for rubric depth (recommended minimum: KD-Tree `Cyclic` vs. `LongestSpread` + Max-Heap $k$-NN + Contact Graph DSU; Compact CSR Grid as stretch if NPL has time).
2. **Deferring `QueryStats` unification (`P017`):** NPL's point that Grid cell visits and KD-Tree node visits measure different work units is algorithmically accurate. Keep `distance_checks` as the universal apples-to-apples metric, and report `cells_or_nodes_visited` and `branches_or_cells_pruned` with algorithm-specific axis labels.
3. **Starting with a Naive `HashMap` Grid before CSR:** Building `HashMap<(i32, i32, i32), Vec<usize>>` first is a reasonable v1 milestone so the shared test harness runs on Day 4—just make sure NPL plans either Cell-AABB pruning or a v2 Compact CSR comparison for E6.
4. **Rust + Python vs. Course Default Language (Java):** Your workspace notes mention Java is the course's default language, while both plans use **Rust + Python**. Confirm with the lecturer (if not already approved) that Rust + Python is allowed for the final project.
5. **Teammate's Median & p95 Latency Metrics (`P034`):** Your teammate's doc adds **median and p95 query latency** plus **throughput**, which goes *beyond* `algorithm-recommendations.md`. **Keep these** — they strengthen Section 6 of the report against OS scheduling jitter.

---

## 5. Recommended Sync Checklist for Your Next Check-In with NPL

*(Based on `image5.png` and `image6.png`, your easiest shared sync windows are **Thu right before/after DSA (Tiết 4–6, A1.208)**, **Mon morning (Tiết 1–6)**, **Tue Tiết 4–6**, or **Sun**.)*

1. **Lock the Rust contract (`src/lib.rs`):** Agree on `Atom`, `QueryStats`, `QueryResult`, and `SpatialIndex` (`radius_query` + `knn_query`) + inclusive `<= r*r` and `.floor() as i32`.
2. **Confirm depth upgrades for the rubric:** You add `Cyclic` vs. `LongestSpread` + leaf-bucket $B$ + Max-Heap $k$-NN to KD-Tree; NPL adds Cell-AABB pruning (and Compact CSR if time permits) to Uniform Grid; add ~50 LOC `contact_graph.rs` (DSU) for E8.
3. **Lock the data pipeline:** You provide the Python preprocessor + normalized CSVs for `1HSG`, `4HHB`, `1C1G`, `1AON`, `4V5D` and the 4 synthetic clouds.
4. **Lock the GUI stack:** Agree on **Rust CLI (JSON) + Python Streamlit/Plotly** (skip multi-language JS/R GUI mixing).
5. **Assign report sections & 4 milestones** working backward from **14/12/2026**.
