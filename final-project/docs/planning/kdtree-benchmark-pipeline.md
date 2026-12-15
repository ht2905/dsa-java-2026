# 3D KD-Tree Protein Benchmark Suite — Stage-by-Stage Pipeline

A plain-English blueprint of what flows through each stage of the benchmark suite, what happens at each step, and what gets measured.

---

## Pipeline Overview

**Gather Inputs** $\rightarrow$ **Warm Up** $\rightarrow$ **Time Build** $\rightarrow$ **Time Queries** $\rightarrow$ **Verify Exactness** $\rightarrow$ **Run Ablations & Contact Graph** $\rightarrow$ **Record Results**

---

## Stage 1: Gather Inputs

- **Enters:** Raw protein structure files (atomic coordinates), random seeds, dataset sizes, synthetic shape choices (uniform cube, clustered pockets, elongated needle), search radii, neighbor counts, and tree settings (split rule and leaf bucket size).
- **Action:** Read valid protein atom coordinates (ignoring water molecules and alternate atom positions), generate matching synthetic 3D point clouds, and sample one shared list of query points so every spatial index faces the exact same workload.
- **Exits:** Clean 3D atom coordinate lists, shared query point lists, and the full list of benchmark configurations to run.
- **Measured:** Atom count and query count.

---

## Stage 2: Warm Up the Machine

- **Enters:** One atom list, its shared query list, one search radius (or neighbor count), and one index configuration.
- **Action:** Build the index once and run the entire query list once into a reusable result buffer, then discard the outputs. This warms CPU caches and pre-allocates the result buffer before any clock starts.
- **Exits:** Warmed CPU caches and an already-allocated result buffer.
- **Measured:** Nothing (untimed).

---

## Stage 3: Time Index Construction

- **Enters:** The atom list and the index configuration (for example, Brute Force, Uniform Grid, or a 3D KD-Tree with a specific split rule and leaf capacity).
- **Action:** Build the spatial index from scratch across three repeated trials, timing each build independently, and keep the finished index along with the middle (median) build time to filter out operating-system noise.
- **Exits:** A constructed spatial index ready for searching, plus its build-time and memory records.
- **Measured:** Median build time (milliseconds), total node count, and index memory footprint (bytes).

---

## Stage 4: Time Search Queries and Count Work

- **Enters:** The built spatial index, the shared query list, the search radius (or neighbor count), and the reusable result buffer.
- **Action:** Run every query in the list across three repeated passes, timing each full pass and taking the median time. During one pass, count every point-to-point squared-distance calculation, every tree node (or grid cell) touched, and every neighbor returned.
- **Exits:** Query timing records, deterministic work counts, and hit totals.
- **Measured:** Median total query time (milliseconds), total squared-distance calculations, total nodes or cells visited, and average neighbors found per query.

---

## Stage 5: Verify Exactness Against the Oracle

- **Enters:** The built spatial index, the raw atom list, the shared query list, and the search radius (or neighbor count).
- **Action:** Build a simple Brute Force reference scanner, run every query on both the spatial index and the Brute Force oracle, and compare their sorted neighbor lists one by one. Halt immediately if any query disagrees. Because this runs after timing, it never slows down the clock.
- **Exits:** A pass confirmation guaranteeing zero missed or extra neighbors.
- **Measured:** Nothing (untimed correctness gate).

---

## Stage 6: Run Ablations and Protein Contact Graph

- **Enters:** Verified spatial indices (Brute Force, Uniform Grid, and KD-Tree variants), real protein atom lists, synthetic needle/clustered datasets, and the atomic contact cutoff radius.
- **Action:**
  1. Repeat Stages 2 through 5 across KD-Tree design variants (cyclic axis splitting versus longest-spread splitting, and multiple leaf bucket sizes) to isolate the effect of each design choice.
  2. Query every protein atom's neighbors within the contact cutoff, keep unique pairs to form an undirected contact graph, and group connected atoms into clusters using Union-Find.
- **Exits:** Variant comparison records and protein contact-graph cluster summaries.
- **Measured:** Contact edge count, average and maximum atom degree, connected-component count, component sizes, and work or time differences across KD-Tree variants.

---

## Stage 7: Record and Summarize Results

- **Enters:** Verified timing numbers, work counts, memory footprints, and contact-graph summaries from every completed run.
- **Action:** Write one structured row per index, dataset, and search parameter into a saved results table so the numbers can be inspected, plotted, and checked against theoretical complexity bounds.
- **Exits:** Saved benchmark CSV tables ready for charts and the final report.
- **Measured:** Nothing new; aggregates and preserves all metrics collected in Stages 1, 3, 4, and 6.

---

## Quick Metric Summary

| Stage | What Gets Measured |
|---|---|
| Stage 1: Gather Inputs | Atom count, query count |
| Stage 2: Warm Up | Nothing (untimed) |
| Stage 3: Time Build | Median build time (ms), node count, index memory (bytes) |
| Stage 4: Time Queries | Median query time (ms), squared-distance calls, nodes/cells visited, average neighbors per query |
| Stage 5: Verify Exactness | Nothing (untimed pass/fail gate) |
| Stage 6: Ablations & Contact Graph | Edge count, average/max degree, component count, component sizes, variant deltas |
| Stage 7: Record Results | Saves all collected metrics to structured tables |
