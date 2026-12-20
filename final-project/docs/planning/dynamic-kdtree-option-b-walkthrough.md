---
title: "DynamicKdTree (Option B): Plain-English Implementation Walkthrough"
doc-type: guide
created: 2026-12-20
tags:
  - dsa-final-project
  - kd-tree
  - dynamic-updates
  - implementation-guide
---

# `DynamicKdTree` (Option B): Plain-English Implementation Walkthrough

Your flat-arena [KdTree](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/src/kdtree.rs) is fast because every node and atom index sits packed tightly in contiguous arrays (`Vec<KdNode>` and `Vec<u32>`). Trying to splice new atoms into the middle of those arrays—or delete atoms out of them—would either break sibling slice ranges or force an $O(N \log N)$ rebuild on every single edit.

**Option B (Tombstones + Delta Buffer + Periodic Rebuild)** solves this without touching your static `KdTree`'s fast array layout. Think of it like a **printed phonebook with two helpers**:
- The **printed book** is your static `KdTree`—fast to search, never edited in place.
- When someone leaves, you **cross out their line in pencil** (a **tombstone**) instead of reprinting the book.
- When someone new arrives, you write them on a **short sticky note taped to the cover** (the **pending buffer**).
- To answer a lookup, you check the printed book (ignoring crossed-out lines) *and* glance at the sticky note.
- Once the sticky note gets too long—or too many lines are crossed out—you **reprint a clean book** in one batch and throw away the sticky note.

*(Where the analogy diverges: in code, every atom keeps a permanent external `u32` slot ID that never changes even after a reprint, matching `HashGrid`'s `DynamicIndex` contract in [src/hashgrid.rs](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/src/hashgrid.rs#L19-L24).)*

---

## 1. Key Terms & Jargon Decoder

| Term | Plain-English Meaning | Why It Matters Here |
|---|---|---|
| **Tombstone** | A "deleted" flag left behind instead of physically erasing an entry from the tree. | Makes `remove()` take $O(1)$ time instead of rebuilding the whole KD-Tree on every deletion. |
| **Pending / Delta Buffer** | A tiny unsorted `Vec<u32>` holding newly inserted atoms that haven't been built into the KD-Tree yet. | Makes `insert()` take $O(1)$ time; queries just linearly scan this small buffer in addition to the tree. |
| **External Slot ID vs. Tree Local Index** | External ID = the permanent `u32` handle returned to the caller (`0, 1, 2, ...`). Local index = the atom's temporary position inside the current compacted `KdTree`. | After a rebuild, dead gaps are compacted out, so local indices shift—`tree_ids[local_i]` maps them back to the caller's permanent external ID. |
| **Free List (LIFO)** | A stack (`Vec<u32>`) of freed external IDs so future `insert()` calls reuse old slots instead of growing `points` forever. | Matches [HashGrid](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/src/hashgrid.rs#L42-L46) so both dynamic structures pass the exact same test suite. |
| **Ghost-ID Revival** | A subtle bug where a freed ID gets reused by `insert()`, accidentally "waking up" its old tombstone still sitting inside `tree`. | Prevented by tracking `tree_alive[local_i]` per *tree entry*, not just checking `points[id].is_some()`. |
| **`swap_remove(pos)`** | Removes an item from a `Vec` in $O(1)$ by overwriting it with the last element and shrinking length by 1. | Lets you remove an atom from `pending` in $O(1)$ without shifting the rest of the array. |
| **Amortized Cost** | Average cost per operation over a long sequence, spreading an occasional expensive `rebuild()` across all the cheap $O(1)$ edits that came before it. | Explains why periodic rebuilding is mathematically fast even though a single rebuild costs $O(N \log N)$. |

---

## 2. Concrete Worked Trace (4 Atoms, 5 Operations)

Suppose we start with 4 atoms at external IDs `0, 1, 2, 3` (`A, B, C, D`), then delete ID `1`, immediately insert a new atom `E` (which reuses ID `1`!), run a radius query near `B`'s old position, and finally trigger a rebuild.

```text
Initial state (built from [A, B, C, D]):
  points      = [Some(A), Some(B), Some(C), Some(D)]
  free        = []
  tree_ids    = [0, 1, 2, 3]          // local_i -> external id
  tree_alive  = [T, T, T, T]          // is local_i still live in `tree`?
  pending     = []                    // external ids waiting for next rebuild
  slot_loc    = [InTree(0), InTree(1), InTree(2), InTree(3)]
  deleted_in_tree = 0
```

| Step | Operation | What Changes | State Snapshot |
|---|---|---|---|
| **1** | `remove(1)` *(delete B)* | `slot_loc[1]` is `InTree(1)` $\implies$ mark `tree_alive[1] = F`, `deleted_in_tree = 1`, `points[1] = None`, `slot_loc[1] = Free`, push `1` to `free`. | `tree_alive = [T, F, T, T]`<br>`free = [1]`, `pending = []` |
| **2** | `insert(E)` *(new atom far from B)* | Pop `1` from `free`. Set `points[1] = Some(E)`, push `1` to `pending`, set `slot_loc[1] = Pending(0)`. **Notice:** `tree_alive[1]` stays `F`! | `points[1] = Some(E)`<br>`tree_alive = [T, F, T, T]`<br>`pending = [1]`, `free = []` |
| **3** | `radius_query(B, r=1.0)` | 1. `tree` finds local index `1` (where `B` used to be), sees `tree_alive[1] == F` $\implies$ **skipped!**<br>2. Scan `pending = [1]` (`E`), distance to `B` $> 1.0$ $\implies$ **skipped!** | Returns `[]` *(exact match; no ghost B, no duplicate ID 1)* |
| **4** | `remove(1)` *(delete E before rebuild)* | `slot_loc[1]` is `Pending(0)` $\implies$ `pending.swap_remove(0)`, set `points[1] = None`, `slot_loc[1] = Free`, push `1` to `free`. (`deleted_in_tree` stays `1`!) | `pending = []`, `free = [1]`<br>`deleted_in_tree = 1` |
| **5** | `rebuild()` *(when threshold trips)* | Gather live `(id, p)`: `(0, A), (2, C), (3, D)`. Build fresh `KdTree` on 3 points. Reset `tree_ids = [0, 2, 3]`, `tree_alive = [T, T, T]`, `pending = []`, `deleted_in_tree = 0`. Update `slot_loc` for `0, 2, 3`. | `tree_ids = [0, 2, 3]`<br>`tree_alive = [T, T, T]`<br>`slot_loc = [InTree(0), Free, InTree(1), InTree(2)]` |

---

## 3. Data Layout & Step-by-Step Implementation

Create `src/dynamic_kdtree.rs` wrapping your existing `KdTree` (zero changes to `KdTree`'s flat arena):

```rust
#[derive(Clone, Copy, Debug)]
enum SlotLoc {
    Free,
    InTree(usize),  // local index inside `self.tree`
    Pending(usize), // position inside `self.pending`
}

pub struct DynamicKdTree {
    points: Vec<Option<Point3>>, // external id -> live point or None
    slot_loc: Vec<SlotLoc>,      // external id -> where it currently lives
    free: Vec<u32>,              // LIFO stack of freed external ids
    tree: KdTree,                // static flat-arena tree over committed points
    tree_ids: Vec<u32>,          // tree local index -> external id
    tree_alive: Vec<bool>,       // tree local index -> false if tombstoned
    pending: Vec<u32>,           // external ids inserted since last rebuild
    deleted_in_tree: usize,      // count of `false` entries in `tree_alive`
    config: KdTreeConfig,        // SplitPolicy + leaf_capacity
    rebuild_ratio: f32,          // e.g. 0.25 (rebuild when tombstones >= 25%)
}
```

### 3.1 `insert(p: Point3) -> u32` — $O(1)$ until rebuild

1. **Validate first (before mutating anything):** Assert `p.x.is_finite() && p.y.is_finite() && p.z.is_finite()`. If it panics on `NaN`/`Inf`, the tree remains untouched (matches `tests/dynamic.rs::failed_insert_leaves_grid_unchanged`).
2. **Assign a slot ID:** Pop from `self.free`; if empty, use `self.points.len() as u32` and push a new slot to `points` and `slot_loc`.
3. **Record in `pending`:** Set `points[id] = Some(p)`, `slot_loc[id] = SlotLoc::Pending(self.pending.len())`, and `self.pending.push(id)`.
4. **Check rebuild trigger:** If `self.pending.len() >= self.pending_limit()`, call `self.rebuild()`.
5. Return `id`.

### 3.2 `remove(id: u32) -> bool` — Strictly $O(1)$ until rebuild

1. Look up `slot_loc.get(id as usize)`: if out of range or `SlotLoc::Free`, return `false`.
2. Match the atom's current location:
   - **`SlotLoc::InTree(local_i)`:** Set `self.tree_alive[local_i] = false` and `self.deleted_in_tree += 1`.
   - **`SlotLoc::Pending(pos)`:** Call `self.pending.swap_remove(pos)`. If `pos < self.pending.len()`, a different atom `moved_id = self.pending[pos]` was moved into slot `pos`—update `self.slot_loc[moved_id as usize] = SlotLoc::Pending(pos)`.
3. Free the external slot: `self.points[id as usize] = None`, `self.slot_loc[id as usize] = SlotLoc::Free`, `self.free.push(id)`.
4. **Check rebuild trigger:**
   - If `self.len() == 0` (last atom deleted), clear `tree`, `tree_ids`, `tree_alive`, `pending`, and `deleted_in_tree = 0` immediately in $O(1)$ so memory is reclaimed.
   - Otherwise, if `self.deleted_in_tree >= self.delete_limit()`, call `self.rebuild()`.
5. Return `true`.

### 3.3 `radius_query(q, r, out, stats)`

```rust
fn radius_query(&self, q: Point3, r: f32, out: &mut Vec<u32>, stats: &mut QueryStats) {
    out.clear();
    if r.is_nan() || r < 0.0 || self.is_empty() || !q.x.is_finite() || !q.y.is_finite() || !q.z.is_finite() {
        return;
    }
    // 1. Query the static KD-Tree into a temporary buffer of local indices.
    let mut local_hits = Vec::new();
    self.tree.radius_query(q, r, &mut local_hits, stats);
    for local_i in local_hits {
        let li = local_i as usize;
        if self.tree_alive[li] {
            out.push(self.tree_ids[li]);
        }
    }
    // 2. Linearly scan the small pending buffer (every entry is guaranteed live).
    let r_sq = r * r;
    for &id in &self.pending {
        let p = self.points[id as usize].expect("pending holds only live atoms");
        if stats.within(p, q, r_sq) {
            out.push(id);
        }
    }
    // 3. Sort ascending by external id to match SpatialIndex contract.
    out.sort_unstable();
}
```

### 3.4 `rebuild()` — Compact & Rebalance in $O(N \log N)$

1. Iterate `id` from `0..self.points.len()`. For every `Some(p)`:
   - Record `local_i = live_pts.len()`.
   - Push `p` to `live_pts` and `id as u32` to `new_tree_ids`.
   - Set `self.slot_loc[id] = SlotLoc::InTree(local_i)`.
2. Build `self.tree = KdTree::with_config(&live_pts, self.config)`.
3. Replace `self.tree_ids = new_tree_ids`, `self.tree_alive = vec![true; live_pts.len()]`, `self.pending.clear()`, `self.deleted_in_tree = 0`.

### 3.5 Choosing `pending_limit` & `delete_limit` (Great Ablation for Report §3.6!)

Two clean policies for when `pending` triggers a rebuild (with floor `64` so tiny trees don't thrash):

| Policy | Formula | At $N = 100{,}000$ | Amortized `insert` | Query Overhead |
|---|---|---|---|---|
| **Sublinear ($\sqrt{N}$)** *(Recommended default)* | `max(64, (live as f32).sqrt() as usize)` | Rebuilds every **316** inserts | $O(\sqrt{N} \log N)$ | At most **316** extra distance checks (negligible!) |
| **Proportional ($\alpha N$)** | `max(64, (alpha * live) as usize)` (e.g. $\alpha = 0.10$) | Rebuilds every **10,000** inserts | $O(\frac{\log N}{\alpha})$ *(much faster bulk insert)* | Up to **10,000** extra distance checks before rebuild |

For deletions, a proportional trigger `delete_limit = max(64, (rebuild_ratio * tree_ids.len()) as usize)` with `rebuild_ratio = 0.25` (or `0.50`) is ideal: tombstones only slow down queries by a constant factor $\frac{1}{1 - \alpha}$ (at $\alpha = 0.25$, at most $1.33\times$ wasted checks) while keeping amortized `remove` at $O(\frac{\log N}{\alpha})$.

---

## 4. Where It Breaks: 3 Real Audit Traps

1. **Trap 1 — Ghost-ID Revival (Checking `points[id].is_some()` instead of `tree_alive[local_i]`):**
   If you delete ID `1`, then immediately `insert()` a new atom (which reuses ID `1` from `free`), `points[1]` becomes `Some(new_pos)` again. If `radius_query` only checked `points[tree_ids[local_i]].is_some()`, the old coordinate of ID `1` still sitting inside `self.tree` would falsely match queries near the *old* position—and could return ID `1` twice! Keeping `tree_alive[local_i]` eliminates this bug completely.

2. **Trap 2 — Tombstones Break Naive `knn_query`:**
   You **cannot** call `self.tree.knn_query(q, k, ...)` and filter tombstones afterward: if 3 of the $k$ returned atoms were tombstoned, you only have $k - 3$ live atoms left!
   - **Fix:** Add one small method on `KdTree`: `knn_query_masked(&self, q, k, alive: &[bool], out, stats)` that simply adds `if !alive[id as usize] { continue; }` inside the leaf loop of `knn_search` ([src/kdtree.rs](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/src/kdtree.rs#L244-L260)). Because dead atoms never enter the Max-Heap, branch-and-bound pruning stays 100% exact; then feed `self.pending` into the same Max-Heap before calling `into_sorted_vec()`.

3. **Trap 3 — Dishonest `QueryStats` Counters:**
   Always run `pending` distance checks through `stats.within(p, q, r_sq)` (never raw `dist_sq(p, q) <= r_sq`), and increment `stats.visit()` once if `!self.pending.is_empty()`. That keeps `dist_sq_calls` 100% apples-to-apples with `HashGrid`, `UniformGrid`, and `BruteForce`.

---

## 5. 3-Step Integration Into Your Repo

1. **Sync local repo first:** `git switch main && git pull` in `/home/ht2905/projects/SHARED/protein-pocket-analyzer`.
2. **Add & test `DynamicKdTree`:**
   - Implement `src/dynamic_kdtree.rs` implementing both `SpatialIndex` and `DynamicIndex` (and `memory_bytes()`).
   - Export `pub mod dynamic_kdtree; pub use dynamic_kdtree::DynamicKdTree;` in `src/lib.rs`.
   - Copy the randomized 5,000-step mixed `insert`/`remove`/`radius_query` oracle test from [tests/dynamic.rs](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/tests/dynamic.rs#L48-L84) and run it against `DynamicKdTree` (this immediately stress-tests slot reuse, ghost-ID safety, and rebuild boundaries!).
3. **Benchmark head-to-head:** Add a `DynamicKdTree` row to `bench_dynamic_vs_static` in [src/bench.rs](file:///home/ht2905/projects/SHARED/protein-pocket-analyzer/src/bench.rs#L270) so `bench_dynamic.csv` compares `HashGrid` vs. `UniformGrid` vs. `DynamicKdTree` on both `uniform` and `clustered` workloads.
