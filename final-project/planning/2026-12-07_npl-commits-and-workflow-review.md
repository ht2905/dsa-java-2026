---
title: Teammate Commit Review (PR #1 & PR #2) and Scientific Workflows Fit Assessment
doc-type: guide
created: 2026-12-07
tags:
  - dsa-final-project
  - rust
  - benchmarking
  - scientific-workflows
  - code-review
---

# Teammate Commit Review & `/scientific-workflows` Fit Assessment

> **Mental Model (TL;DR):** In PR #1 (`0a416ff`) and PR #2 (`77cc87f`), your teammate (NPL) built the **laboratory bench, standardized assay protocol, and positive-control oracle** for `protein-pocket-analyzer`—a zero-dependency Rust spatial index interface (`SpatialIndex`), an exact `BruteForce` baseline, an equivalence test suite, a constant-density synthetic atom generator, and a CSV benchmark harness. Adding `/scientific-workflows` tools (Snakemake, Nextflow, Apptainer, W&B/MLflow) to this 2-week DSA project would be like installing a BSL-3 automated liquid-handling robot to pipette 5 tubes; skip the heavy engines, and borrow only their three zero-overhead reproducibility habits.
>
> *Where the wet-lab analogy breaks:* Unlike physical assays that suffer reagent lot drift and biological noise, NPL's work counters (`dist_sq_calls`, `nodes_or_cells_visited`) are **bit-for-bit deterministic**—only wall-clock timing (`build_ms`, `query_ms`) has hardware/OS noise.

---

## Part 1: What Your Teammate (NPL) Did to Your Repo

### 1.1 Big-Picture Architecture

Across two pull requests merged into `main` on 2026-12-06, NPL turned an empty `cargo init` scaffold into a working, tested, zero-dependency Rust library and benchmark binary. All **23 tests** (16 unit tests + 6 harness tests + 1 equivalence suite) currently pass via `cargo test --all-targets`.

```mermaid
flowchart LR
    subgraph PR1["PR #1: Spatial Index Skeleton (0a416ff)"]
        P["src/point.rs<br/>Point3 + dist_sq"] --> I["src/index.rs<br/>SpatialIndex trait + QueryStats"]
        I --> B["src/brute.rs<br/>BruteForce oracle"]
        B --> EQ["tests/equivalence.rs<br/>Independent oracle suite"]
        CI[".github/workflows/ci.yml<br/>Rust CI enabled, Python CI removed"]
    end

    subgraph PR2["PR #2: Shared Benchmark Harness (77cc87f)"]
        DG["src/datagen.rs<br/>xorshift64 Rng + constant-density clouds"] --> BH["src/bench.rs<br/>Warm-up, median timing, verify, CSV"]
        B --> BH
        BH --> BIN["src/bin/bench.rs<br/>CLI sweep -> results/bench.csv"]
        BH --> BHT["tests/bench_harness.rs<br/>Harness & broken-index tests"]
        GI[".gitignore<br/>Added results/"]
    end

    DG -.->|"shared Rng"| EQ
```

### 1.2 PR #1 (`0a416ff` → merged `b1c9ce8`): Spatial Index Skeleton & Rust CI

**The problem it solves:** Before two teammates implement competing spatial algorithms (NPL's Uniform Grid and your 3D KD-Tree), both must obey the exact same input/output contract, distance arithmetic, and work-counting rules—otherwise benchmark comparisons are invalid.

| File | Role in Plain English | Key Technical Details |
| :--- | :--- | :--- |
| `src/point.rs` | Minimal 3D atom coordinate type (`f32`) and distance math. | `Point3 { x, y, z }` (12 bytes, `Copy`); `dist_sq(a, b)` computes $(a_x - b_x)^2 + (a_y - b_y)^2 + (a_z - b_z)^2$ to avoid expensive `sqrt` calls. |
| `src/index.rs` | The **shared contract** every spatial index must implement, plus the **work meter**. | Defines the **`SpatialIndex` trait** (`build`, `radius_query`) and **`QueryStats`** (`dist_sq_calls`, `nodes_or_cells_visited`) with `within()` and `visit()` helpers. |
| `src/brute.rs` | Linear-scan baseline ($O(N)$ build, $\Theta(N)$ query) that also acts as the ground-truth oracle. | Scans all points in index order `0..N`, so output indices are automatically sorted ascending. Handles `r < 0.0` and `r.is_nan()` by returning empty with `0` distance calls. |
| `src/lib.rs` | Crate root re-exporting public modules and core types. | Exports `BruteForce`, `Point3`, `QueryStats`, `SpatialIndex`. |
| `tests/equivalence.rs` | Automated correctness gate for every future index. | Runs an **independent `oracle()`** (with its own raw arithmetic so `BruteForce` is not tested against itself) across uniform, clustered, duplicate-heavy, and empty point sets at 7 radii (`0.0` to `1000.0`). |
| `.github/workflows/ci.yml` | GitHub Actions CI pipeline. | Removed the `if: hashFiles('Cargo.toml') != ''` guard so Rust `fmt`, `clippy -D warnings`, and `cargo test` always run. **Also deleted the entire `python:` CI job** (see Audit Trap #1 below). |

#### Concrete Worked Trace Through `SpatialIndex`

Suppose we have 3 atoms and query `q = (0, 0, 0)` with radius `r = 5.0` (so `r_sq = 25.0`):

| Atom Index (`u32`) | Coordinate `Point3` | `dist_sq(p, q)` inside `stats.within()` | `<= 25.0`? | `out` after step | `stats.dist_sq_calls` |
| :---: | :--- | :---: | :---: | :--- | :---: |
| `0` | `(3.0, 4.0, 0.0)` | $9 + 16 + 0 = 25.0$ | **Yes** (inclusive) | `[0]` | `1` |
| `1` | `(5.0, 0.1, 0.0)` | $25 + 0.01 + 0 = 25.01$ | No | `[0]` | `2` |
| `2` | `(-1.0, 0.0, 0.0)` | $1 + 0 + 0 = 1.0$ | **Yes** | `[0, 2]` | `3` |

Notice three load-bearing design choices in `src/index.rs`:
1. **Buffer reuse (`out: &mut Vec<u32>`):** The caller allocates one `Vec` and passes it into `radius_query` across thousands of queries. `radius_query` calls `out.clear()` (keeps heap capacity, resets length to `0`), eliminating per-query heap allocations from your timing measurements.
2. **Accumulating counters (`QueryStats`):** An index *never* resets `stats`; it only adds to it via `stats.within(...)` and `stats.visit()`. That lets the benchmark harness sum exact algorithmic work over 1,000 queries in one pass.
3. **Single arithmetic gateway (`stats.within`):** Because every index checks `dist_sq(a, b) <= r_sq` through `QueryStats::within`, all indices share the exact same floating-point rounding and inclusive boundary (`<=`), preventing false mismatches on boundary points like `(3, 4, 0)` at `r = 5.0`.

---

### 1.3 PR #2 (`77cc87f` → merged `8d0b03e`): Shared Benchmark Harness & Synthetic Data Generator

**The problem it solves:** Benchmarking spatial indices fairly is notoriously error-prone: compilers optimize away unused results (**dead-code elimination**), cold CPU caches distort the first run, and naive synthetic datasets that pack more atoms into a fixed box accidentally increase neighbor count $K$ as $N$ grows (confounding algorithmic scaling with output-size scaling).

| File | Role in Plain English | Key Technical Details |
| :--- | :--- | :--- |
| `src/datagen.rs` | Seeded, zero-dependency synthetic 3D point cloud generator. | Implements a deterministic **`xorshift64` PRNG** (`Rng`) and **Box-Muller transform** (`normal()`). Scales the bounding cube side as $L(N) = (N / 0.1)^{1/3}$ so global density stays fixed at **$0.1\text{ atoms}/\text{\AA}^3$** (realistic protein density!). Generates `uniform_points`, `clustered_points` (Gaussian blobs, $\sigma = 3.0\text{ \AA}$), and `random_queries`. |
| `src/bench.rs` | Generic measurement engine (`bench_index<I: SpatialIndex>`). | Runs **1 untimed warm-up pass**, then **`REPEATS = 3` timed passes** (wrapped in `std::hint::black_box` to block compiler elision) taking the **median** `build_ms` and `query_ms`, followed by an **untimed verification pass** asserting exact equality against `BruteForce` on every single query. |
| `src/bin/bench.rs` | Runnable CLI (`cargo run --release --bin bench`). | Sweeps `uniform` and `clustered` across $N \in [10^3, 10^5]$ and $r \in \{2, 4, 6, 8, 12\}\text{ \AA}$ (or a small `--quick` preset), prints live rows to `stderr`, and writes `results/bench.csv`. Warns if compiled without `--release`. |
| `tests/bench_harness.rs` | Unit tests proving the harness itself cannot lie. | Includes a deliberately sabotaged `Broken(BruteForce)` index that drops the last hit and verifies that `bench_index::<Broken>` panics with `"mismatch vs BruteForce"`. |
| `.gitignore` | Ignores generated benchmark output. | Added `results/` so CSV runs stay untracked. |

**One genuinely clever detail in `src/datagen.rs`:** Look at `random_queries()` (lines 91–115). Half of the queries are uniform across the bounding box, and **the other half are sampled from actual dataset points plus $\pm 1.0\text{ \AA}$ jitter**. Why? In a clustered point cloud, uniform random queries mostly land in empty space and return 0 neighbors—which would falsely make bad algorithms look fast. Alternating with jittered dataset points guarantees that clustered benchmarks stress-test dense neighborhoods.

---

### 1.4 Where It Breaks — Audit Traps & Integration Mismatches for Your Track

NPL's code is clean, idiomatic Rust, and well-tested. However, comparing it directly against your `tqh-implementation-roadmap.md` reveals **five concrete gotchas** you should address before building your KD-Tree and Python preprocessor:

1. **Python CI was deleted in `.github/workflows/ci.yml` (`0a416ff`):**
   - *Symptom:* Earlier, commit `1e93de1` had a `python:` job guarded by `if: hashFiles('pyproject.toml') != ''` (so it safely skipped until Python code existed). NPL deleted that entire job block when removing the Rust guard.
   - *Fix:* When you commit `pyproject.toml` for your `gemmi` preprocessor and Streamlit/Plotly GUI, restore the `python:` job in `.github/workflows/ci.yml` so `ruff` and `pytest` run automatically on PRs.
2. **Your KD-Tree MUST sort `out` ascending before returning:**
   - *Symptom:* `BruteForce` visits points in order `0..N`, so `out` is naturally sorted. A KD-Tree visits subtrees in spatial order, so `out` will be unsorted—causing `tests/equivalence.rs` and `bench_index` verification to panic even when the neighbor *set* is right.
   - *Fix:* End `KdTree::radius_query` with `out.sort_unstable();`.
3. **Never call `dist_sq()` directly inside `KdTree::radius_query`:**
   - *Symptom:* If you call `crate::point::dist_sq(p, q)` directly instead of `stats.within(p, q, r_sq)`, your `dist_sq_calls` counter stays artificially low (silent measurement bug / invalid comparison against NPL's Grid).
   - *Fix:* Use `stats.within(p, q, r_sq)` for every point-level check, and call `stats.visit()` once per KD-Tree node entered.
4. **Metadata (`residue_id`, `is_ligand`) lives outside `Point3`:**
   - *Symptom:* `Point3` only stores `(x, y, z)` (`12` bytes). This is actually *better* for CPU cache locality during spatial search than cramming strings/booleans into the coordinate array.
   - *Fix:* Keep a parallel `Vec<AtomMeta>` (Struct-of-Arrays pattern): pass `&[Point3]` to `SpatialIndex`, then look up `meta[atom_idx as usize]` for the returned `u32` indices when building the Pocket Contact Graph or GUI JSON.
5. **Benchmark harness currently only sweeps synthetic clouds (and `REPEATS = 3`):**
   - *Symptom:* `src/bin/bench.rs` only runs `uniform` and `clustered` synthetic data—it does not yet ingest your 5 real RCSB PDB structures (`data/raw/1HSG.pdb` through `4V5D.cif.gz`), nor does it cover `knn_query` (since `SpatialIndex` only defines `radius_query`). Also, `REPEATS = 3` is fine for development, but small-$N$ timings (<1 ms) can still jitter under OS scheduling.
   - *Fix:* Add a real-PDB benchmark driver (or extend `src/bin/bench.rs` to read your preprocessed CSVs), implement $k$-NN as an inherent method on `KdTree` (or an extension trait `KnnIndex`) without breaking `SpatialIndex`, and bump repeats (e.g., `7–11`) for final report numbers.

---

## Part 2: Would This Project Benefit from `/scientific-workflows`?

### 2.1 Plain-English Verdict

**No — do NOT install Snakemake, Nextflow, Podman/Apptainer containers, or W&B/MLflow in `protein-pocket-analyzer`.**

- **Grounded analogy:** `/scientific-workflows` tools are built for **industrial wet-lab automation**—a liquid-handling robot (Snakemake/Nextflow), sealed transport incubators (Apptainer `.sif` containers), and a barcoded LIMS database (W&B/MLflow) designed to process 500 clinical samples across a multi-day HPC cluster run where one failed step at hour 14 would waste thousands of dollars. Your DSA project is a **2-person bench experiment on 5 static protein files (13 MB total)** that runs end-to-end in under a minute on a laptop.
- **Where the analogy breaks:** Even a small bench experiment *does* need a clean lab notebook and untouched stock reagents—so while you should reject the heavy *software tools*, you should keep three lightweight *reproducibility habits* from `/scientific-workflows`.

### 2.2 Tool-by-Tool Evaluation Against `protein-pocket-analyzer`

| `/scientific-workflows` Tool | What Problem It Actually Solves | Fit for This Project | Better Alternative Here |
| :--- | :--- | :--- | :--- |
| **Snakemake v9** | Multi-step DAGs with expensive checkpoints, wildcard fan-out over hundreds of samples, and Slurm cluster submission. | **Overkill.** You have 3 linear steps (preprocess 5 PDBs → run Rust `bench` → generate plots) taking seconds, and adding Snakemake adds setup friction for your teammate NPL. | A 20-line `scripts/run_experiments.sh` (`set -euo pipefail`) or a `Makefile` / `justfile`. |
| **Nextflow DSL2 (`nf-core`)** | Streaming gigabyte/terabyte FASTQ/BAM/h5ad NGS pipelines across BioContainers and HPC queues. | **Wrong domain.** No sequencing data, no BioContainers, no cluster scheduling. | None needed. |
| **OCI `Dockerfile` → Podman → Apptainer `.sif`** | Freezing fragile C/C++/CUDA/Mamba scientific stacks so they run identically on rootless HPC compute nodes. | **Overkill.** Your Rust crate has **zero external crates** (`[dependencies]` is empty) and compiles to a single native binary; your Python side is pure `uv` (`gemmi`, `plotly`, `streamlit`). Requiring Podman/Apptainer would burden NPL for zero benefit. | **`Cargo.lock` + `uv.lock` + GitHub Actions CI** already give deterministic, cross-platform environments. |
| **W&B / Local MLflow** | Tracking stochastic neural-network training curves, hyperparameters, checkpoints, and GPU utilization across dozens of runs. | **Explicitly discouraged** by `/scientific-workflows` itself for deterministic benchmarks (*"Do not use W&B or MLflow to replace deterministic reports"*). Your work counts are deterministic; timing is a flat CSV table. | **`results/bench.csv`** (already built by NPL!) + a slim `results/README.md` or metadata header logging Git SHA & CPU info. |
| **Read-only raw data + Provenance habits** | Preventing accidental edits to source files and ensuring every table/figure in a report traces back to an exact commit and command. | **High value, zero cost.** Directly strengthens your DSA report's reproducibility section. | Keep `data/raw/` untouched, write derived CSVs to `data/processed/`, and record commit hash + hardware in your report run log. |

### 2.3 Three Zero-Overhead Habits to Borrow from `/scientific-workflows`

Instead of installing heavy workflow engines, adopt these three lightweight practices:

1. **Strict Raw vs. Derived Separation:** Keep the 5 RCSB structures in `data/raw/` read-only/untouched. Your Python `gemmi` preprocessor should always write clean outputs into `data/processed/` so the entire pipeline can be wiped and regenerated cleanly.
2. **One-Command Reproduction Script (`scripts/run_experiments.sh`):** Once your preprocessor, KD-Tree, and plotting script exist, chain them into one anchored Bash script (`set -euo pipefail`) that runs:
   - `uv run python scripts/preprocess_pdb.py`
   - `cargo test --all-targets`
   - `cargo run --release --bin bench -- results/bench.csv`
   - `uv run python scripts/plot_benchmarks.py`
3. **Lightweight Run Provenance:** When generating the final CSVs for your report, emit a tiny `results/run_meta.txt` alongside `results/bench.csv` capturing `git rev-parse HEAD`, `rustc --version`, `lscpu | grep "Model name"`, and the exact command line. That gives you 90% of a Snakemake provenance report in 5 lines of Bash.

### 2.4 When *Would* `/scientific-workflows` Become Worth It?

Keep this decision boundary in mind for future bioinformatics projects:

- **Stay lightweight (`uv` + `cargo` + Bash/Makefile)** when: dataset fits in RAM (<1 GB), runtime is minutes on 1 machine, dependencies are clean (`Cargo.lock` / `uv.lock`), and the pipeline has <5 linear steps.
- **Graduate to `/scientific-workflows` (Snakemake + OCI/Apptainer)** when: you scale this analyzer from 5 PDB files to **20,000+ AlphaFoldDB/PDB structures** on a Slurm HPC cluster, chain heterogeneous C++/binary tools (e.g., `fpocket`, `AutoDock Vina`, `GROMACS`), or run multi-hour jobs where resuming from a failed intermediate file saves hours of compute.

---

## Part 3: Concrete Next Steps for Your Track (TQH)

1. **Build `src/kdtree.rs` directly against NPL's `SpatialIndex` trait** (remembering `out.sort_unstable()` and routing every distance check through `stats.within(p, q, r_sq)` + `stats.visit()`), then register `KdTree` in `tests/equivalence.rs` and `src/bin/bench.rs` (`run_all`).
2. **Add your `uv` Python project (`pyproject.toml` + `uv.lock`)** for the `gemmi` preprocessor and Plotly/Streamlit GUI, and **restore the `python:` job in `.github/workflows/ci.yml`** that PR #1 removed.
3. **Extend `src/bin/bench.rs` (or add a second binary)** to benchmark `BruteForce`, `UniformGrid`, and `KdTree` on your 5 preprocessed RCSB proteins in `data/processed/`, not just synthetic clouds.
4. **Skip Snakemake/Apptainer/MLflow**—add a simple `scripts/run_experiments.sh` + `results/run_meta.txt` once all three indices are wired up.
