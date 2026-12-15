# TQH's Section in Plain English

A plain-English algorithm skeleton for TQH's two core modules in `protein-pocket-analyzer`:

1. **Balanced 3D KD-Tree** (`src/kdtree.rs`) — flat-arena construction, fixed-radius search, and exact $k$-nearest neighbors.
2. **Pocket Contact Graph & Union-Find** (`src/contact_graph.rs`) — DSU clustering and undirected contact graph builder.

---

## 1. Balanced 3D KD-Tree (`src/kdtree.rs`)

### Mental Model & Data Layout

Instead of allocating heap nodes with `Box<Node>` pointers, the tree lives in two flat arrays:

- `points: Vec<Point3>` — an immutable copy of the input atoms; atom `i` always has coordinates `points[i]`.
- `indices: Vec<u32>` — a single permutation array of atom IDs `[0, 1, ..., n - 1]`. Every tree node owns a contiguous slice `indices[start..end]`. Partitioning just rearranges IDs in place without copying `Point3`s or allocating per-node vectors.
- `nodes: Vec<KdNode>` — a flat arena where every node is either:
  - `Leaf { start, end }` — points to the slice `indices[start..end]`.
  - `Internal { axis, split_val, left, right }` — stores the split axis (`0 = x, 1 = y, 2 = z`), the split coordinate `split_val`, and array indices `left` / `right` into `nodes`.

By reserving the parent's slot in `nodes` before recursing into its children, **the root is always at `nodes[0]`** (when the tree is non-empty).

---

### 1.1 Tree Construction (`KdTree::with_config`)

**Input:** `points: &[Point3]`, `config: KdTreeConfig { split_policy, leaf_capacity }`  
**Output:** `KdTree`

1. **Validate inputs:**
   - Assert `config.leaf_capacity > 0` (otherwise partitioning could never terminate).
   - Assert `points.len() <= u32::MAX` (atom IDs are stored as `u32`).
2. **Handle empty input:**
   - If `points` is empty, return a `KdTree` with empty `points`, `nodes`, and `indices`.
3. **Initialize arrays:**
   - Copy `points` into a `Vec<Point3>`.
   - Fill `indices` with `0, 1, ..., (n - 1)` as `u32`.
   - Create an empty `nodes` vector.
4. **Build recursively** with helper `build_node(points, indices, nodes, start, end, depth, config) -> usize`:
   - **Base case (Leaf):**
     - If `end - start <= config.leaf_capacity`:
       - Push `KdNode::Leaf { start, end }` onto `nodes` and return its index.
   - **Choose splitting axis (`0 = x, 1 = y, 2 = z`):**
     - If `SplitPolicy::Cyclic`: `axis = (depth % 3) as u8`.
     - If `SplitPolicy::LongestSpread`:
       - Scan all atom IDs in `indices[start..end]` to track `min_x, max_x, min_y, max_y, min_z, max_z`.
       - Compute spans `dx = max_x - min_x`, `dy = max_y - min_y`, `dz = max_z - min_z`.
       - Pick whichever axis has the largest span.
   - **Partition around the median (in-place Quickselect):**
     - Compute `mid = start + (end - start) / 2`.
       *(Because `end - start > leaf_capacity >= 1`, we always have `end - start >= 2`, so `start < mid < end` strictly — both halves are guaranteed non-empty.)*
     - Partition the slice `indices[start..end]` around local offset `mid - start` using `select_nth_unstable_by`, comparing two atom IDs `a` and `b` by `coord(points[a], axis).total_cmp(&coord(points[b], axis))`.
     - Read `split_val = coord(points[indices[mid]], axis)`.
       *(All atoms in `indices[start..mid]` now have coordinate $\le$ `split_val`; all atoms in `indices[mid..end]` have coordinate $\ge$ `split_val`.)*
   - **Reserve slot and recurse:**
     - Record `my_idx = nodes.len()` and push a temporary placeholder node into `nodes`.
     - `left = build_node(points, indices, nodes, start, mid, depth + 1, config)`
     - `right = build_node(points, indices, nodes, mid, end, depth + 1, config)`
     - Overwrite `nodes[my_idx] = KdNode::Internal { axis, split_val, left, right }`.
     - Return `my_idx`.

> **Rust borrow-checker tip:** Make `build_node` a free function taking `&[Point3]`, `&mut [u32]`, and `&mut Vec<KdNode>` as separate parameters so Rust can prove the borrows don't overlap.

---

### 1.2 Fixed-Radius Query (`SpatialIndex::radius_query`)

**Input:** query point `q: Point3`, radius `r: f32`, output buffer `out: &mut Vec<u32>`, work counter `stats: &mut QueryStats`  
**Output:** `out` filled with all atom IDs `i` where $\text{dist}(p_i, q) \le r$, sorted ascending.

1. **Enforce contract & edge cases:**
   - Always call `out.clear()` first.
   - If `r.is_nan() || r < 0.0` or `self.nodes.is_empty()`, return immediately (zero `stats` work).
   - Precompute `r_sq = r * r`.
2. **Traverse from root (`node_idx = 0`)** via helper `radius_dfs(node_idx, q, r_sq, out, stats)`:
   - Record the node visit: `stats.visit()`.
   - **If `KdNode::Leaf { start, end }`:**
     - For each atom ID `idx` in `self.indices[start..end]`:
       - Check `if stats.within(self.points[idx as usize], q, r_sq)` (this **must** go through `stats.within` so `dist_sq_calls` is counted accurately and uses the shared inclusive `<= r_sq` rule).
       - If true, `out.push(idx)`.
   - **If `KdNode::Internal { axis, split_val, left, right }`:**
     - Compute signed offset from the splitting plane: `delta = coord(q, axis) - split_val`.
     - Choose traversal order:
       - If `delta <= 0.0`: `near = left`, `far = right`.
       - Else: `near = right`, `far = left`.
     - **Always recurse into `near`.**
     - **Hyperplane pruning check:** only recurse into `far` if `delta * delta <= r_sq`.
       *(Must be inclusive `<=` so atoms sitting right on the splitting plane at exact distance `r` are never missed.)*
3. **Sort results:**
   - Call `out.sort_unstable()` so output matches `BruteForce` and `UniformGrid` identically.

---

### 1.3 Exact $k$-Nearest Neighbors (`KdTree::knn_query`)

**Input:** query point `q: Point3`, count `k: usize`, output buffer `out: &mut Vec<u32>`, work counter `stats: &mut QueryStats`  
**Output:** `out` filled with up to `k` nearest atom IDs, ordered by ascending `(dist_sq, atom_idx)`.

1. **Enforce contract & edge cases:**
   - Always call `out.clear()` first.
   - If `k == 0` or `self.nodes.is_empty()`, return immediately.
2. **Define a bounded Max-Heap candidate entry:**
   - Create a small private struct `HeapEntry { dist_sq: f32, idx: u32 }`.
   - Implement `Ord` / `PartialOrd` / `Eq` / `PartialEq` comparing `self.dist_sq.total_cmp(&other.dist_sq)` first, then `self.idx.cmp(&other.idx)`.
   - Because Rust's `BinaryHeap` is a Max-Heap, `heap.peek()` is always the **worst** (farthest, or largest-ID on a tie) atom currently in the top `k`.
3. **Traverse from root (`node_idx = 0`)** via helper `knn_dfs(node_idx, q, k, &mut heap, stats)`:
   - Record the node visit: `stats.visit()`.
   - **If `KdNode::Leaf { start, end }`:**
     - For each atom ID `idx` in `self.indices[start..end]`:
       - Compute `d_sq = dist_sq(self.points[idx as usize], q)` and increment `stats.dist_sq_calls += 1`.
       - Build `cand = HeapEntry { dist_sq: d_sq, idx }`.
       - If `heap.len() < k`: push `cand`.
       - Else if `cand < *heap.peek().unwrap()`: pop the worst entry and push `cand`.
   - **If `KdNode::Internal { axis, split_val, left, right }`:**
     - Compute `delta = coord(q, axis) - split_val`.
     - Choose `near` and `far` (`delta <= 0.0` $\rightarrow$ `near = left, far = right`; else `near = right, far = left`).
     - **Always recurse into `near` first** — this tightens the heap's worst distance quickly before testing `far`.
     - **Branch-and-bound pruning check:** recurse into `far` only if:
       - `heap.len() < k` (we still haven't collected `k` atoms), **OR**
       - `delta * delta <= heap.peek().unwrap().dist_sq` (inclusive `<=` so equidistant ties across the plane are checked).
4. **Extract in ascending order:**
   - Convert the heap into a sorted ascending vector (`heap.into_sorted_vec()`), then push each `entry.idx` into `out`.

---

## 2. Pocket Contact Graph & Union-Find (`src/contact_graph.rs`)

### 2.1 Disjoint-Set Union (`Dsu`)

Stores `parent: Vec<u32>` and `rank: Vec<u8>`.

- **`Dsu::new(n)`:**
  - Assert `n <= u32::MAX`.
  - Set `parent = [0, 1, ..., n - 1]` (every atom starts in its own singleton set).
  - Set `rank = [0; n]`.
- **`Dsu::find(&mut self, x: u32) -> u32` (with path compression):**
  - Follow `parent` until reaching the root (`parent[root] == root`).
  - Compress the path so every visited node along the way points directly to `root` (either recursively: `if parent[x] != x { parent[x] = self.find(parent[x]); } parent[x]`, or in a two-pass loop to avoid deep recursion).
  - Return `root`.
- **`Dsu::union(&mut self, a: u32, b: u32) -> bool` (union by rank):**
  - `ra = self.find(a)`, `rb = self.find(b)`.
  - If `ra == rb`, they are already in the same component $\rightarrow$ return `false`.
  - Compare `rank[ra]` vs `rank[rb]`:
    - If `rank[ra] < rank[rb]`: attach `parent[ra] = rb`.
    - Else if `rank[ra] > rank[rb]`: attach `parent[rb] = ra`.
    - Else: attach `parent[rb] = ra` and increment `rank[ra] += 1`.
  - Return `true`.

---

### 2.2 Contact Graph Builder (`build_contact_graph`)

**Input:** `points: &[Point3]`, `index: &dyn SpatialIndex`, `contact_radius: f32`  
**Output:** `(edges: Vec<(u32, u32)>, summary: ContactGraphSummary)`

1. **Initialize state:**
   - `n = points.len()`.
   - `dsu = Dsu::new(n)`.
   - `edges = Vec::new()`.
   - `degrees = vec![0usize; n]`.
   - `neighbors = Vec::new()` (reused across queries to avoid repeated allocations).
   - `query_stats = QueryStats::default()`.
2. **Discover contacts and unite components:**
   - For each atom `i` in `0..n`:
     - Run `index.radius_query(points[i], contact_radius, &mut neighbors, &mut query_stats)`.
     - For each neighbor `&j` in `&neighbors`:
       - If `j > i as u32` (skips self-contact `j == i` and guarantees each undirected pair `(i, j)` is recorded once with `i < j`):
         - Push `(i as u32, j)` to `edges`.
         - Increment `degrees[i] += 1` and `degrees[j as usize] += 1`.
         - Call `dsu.union(i as u32, j)`.
3. **Compute summary statistics:**
   - `num_atoms = n`, `num_edges = edges.len()`.
   - `avg_degree = if n == 0 { 0.0 } else { (2 * num_edges) as f64 / n as f64 }`.
   - `max_degree = degrees.iter().copied().max().unwrap_or(0)`.
   - **Connected component sizes:**
     - Allocate `comp_counts = vec![0usize; n]`.
     - For each `i` in `0..n`: find `root = dsu.find(i as u32)` and increment `comp_counts[root as usize] += 1`.
     - Collect all counts `> 0` into `component_sizes`.
     - Sort `component_sizes` **descending** (`component_sizes.sort_unstable_by(|a, b| b.cmp(a))`).
     - `num_components = component_sizes.len()`.
4. **Return** `(edges, ContactGraphSummary { num_atoms, num_edges, avg_degree, max_degree, num_components, component_sizes, query_stats })`.

---

## 3. Edge Cases & Invariants Checklist

| Case | Expected Behavior |
|---|---|
| Empty `points` (`n == 0`) | `KdTree` builds with 0 nodes; `radius_query` and `knn_query` return empty `out` with 0 stats; `build_contact_graph` returns 0 edges, `avg_degree = 0.0`, `max_degree = 0`, `num_components = 0`, empty `component_sizes`. |
| `leaf_capacity == 0` | `KdTree::with_config` panics immediately. |
| `r < 0.0` or `r.is_nan()` | `radius_query` clears `out` and returns empty with 0 `stats` work. |
| Point exactly at distance `r` | Included (`delta * delta <= r_sq` for pruning, `stats.within` uses `<= r_sq`). |
| Duplicate / coincident points | `select_nth_unstable_by` with `f32::total_cmp` partitions safely; `mid` splits strictly by index (`start < mid < end`), so identical coordinates never cause infinite recursion. |
| `knn_query` with `k == 0` | Clears `out` and returns empty with 0 `stats` work. |
| `knn_query` with `k > n` | Returns all `n` atoms sorted by `(dist_sq, atom_idx)`. |
| `knn_query` equal-distance ties | Smaller `atom_idx` wins (matches a `BruteForce` sort by `(dist_sq.total_cmp, idx)`). |
| `QueryStats` accounting | `radius_query` always calls `stats.within(...)` for leaf checks and `stats.visit()` per node; `knn_query` increments `stats.dist_sq_calls` per leaf distance check and calls `stats.visit()` per node. |
