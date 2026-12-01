# Balanced 3D KD-Tree — Plain-English Visual Walkthrough (Your Track)

> **What this is:** A zero-jargon walkthrough of the 3 core operations in your **Upgraded Balanced 3D KD-Tree** (`src/kdtree.rs`), drawn on a **2D slice** `(x, y)` so you can actually *see* what is happening. Moving to real 3D protein coordinates `(x, y, z)` uses the exact same code—it just adds one extra axis (`z`).

---

## The Shared Toy Pocket (Same 6 Atoms as Your Teammate's Grid)

Imagine 6 protein atoms sitting on a flat table (`16 Å × 12 Å`), and a drug molecule centered at **`q = (6.5, 6.5)`**:

| Atom | Coordinates `(x, y)` | Squared Distance to `q = (6.5, 6.5)` | Inside `r = 2.5 Å` (`r² = 6.25`)? |
| --- | --- | ---: | --- |
| `A0` | `(8.5, 6.5)` | `4.00` | **Yes** (2nd closest) |
| `A1` | `(2.0, 2.0)` | `40.50` | No |
| `A2` | `(5.5, 6.0)` | `1.25` | **Yes** (closest!) |
| `A3` | `(14.5, 7.5)` | `65.00` | No |
| `A4` | `(3.0, 9.5)` | `21.25` | No |
| `A5` | `(9.5, 5.0)` | `11.25` | No |

Our two questions for `q = (6.5, 6.5)`:
1. **Radius Search (`r = 2.5 Å`):** Which atoms are within `2.5 Å`? → **`{A2, A0}`**
2. **$k$-NN Search (`k = 2`):** Which 2 atoms are closest? → **`[A2, A0]`**

---

## Sheet 1: Building the Tree & Storing It in One Flat Array

![Balanced KD-Tree — Build & Flat Memory Arena](./01-build-and-arena.svg)

### Plain-English Intuition

Think of a KD-Tree as **playing 20 Questions with walls**:
- **Step 1 (Root Split):** Instead of checking all 6 atoms every time, draw one straight wall (`x = 8.5`) that splits the room in half: 3 atoms on the left, 3 atoms on the right.
  - How do we find the middle atom without doing a slow full sort? **Quickselect** (`slice::select_nth_unstable_by` in Rust). It puts the median in the middle and shoves smaller values left and bigger values right in linear `O(N)` time.
- **Step 2 (Why `LongestSpread` beats `Cyclic`):**
  - A textbook "Cyclic" KD-Tree blindly alternates `x → y → z → x → y → z` no matter what the atoms look like.
  - On our right group `{A0, A5, A3}`, the atoms are stretched out horizontally (`6.0 Å` wide × `2.5 Å` tall). Cutting horizontally (`y`) would make two long, skinny strips that almost every query circle would accidentally cross!
  - **`LongestSpread`** measures the widest side first and cuts *that* side (`x = 9.5`), keeping every box chunky and square-ish. On elongated fibrous proteins like Tropomyosin (`1C1G`), this cuts the number of visited nodes dramatically.
- **Step 3 (Why a Flat `Vec<KdNode>` Arena + Leaf Buckets?):**
  - Instead of creating thousands of tiny heap-allocated `Box<Node>` objects scattered all over RAM (slow pointer chasing), we dump every node into **one contiguous `Vec<KdNode>`**. Parent nodes just store integer indices like `left: 2, right: 5`.
  - We also stop splitting once a box has `<= B` atoms (`B = 2` here; `B = 16` in real benchmarks). Scanning 16 atoms sitting right next to each other in CPU L1 cache is way faster than chasing 4 more levels of tree branches.

---

## Sheet 2: Exact Radius Search & Hyperplane Pruning

![Balanced KD-Tree — Exact Radius Search & Hyperplane Pruning](./02-radius-search.svg)

### Plain-English Intuition

You want every atom inside a dashed circle of radius `r = 2.5 Å` around `q = (6.5, 6.5)`:
1. **Walk straight to `q`'s room first (Near Descent):** At each wall, check `delta = q[axis] - split_val`. Negative means `q` is on the left; positive means `q` is on the right. We walk `#6 → #2 → Leaf #1` and immediately find `A2` (`d² = 1.25 <= 6.25`).
   - *Why `d² <= r²` instead of `sqrt(d²) <= r`?* Square roots are slow, and squaring both sides never changes which number is bigger.
2. **On the way back up, check if the circle pokes through the wall:**
   - The perpendicular distance from `q` to a wall is simply `|delta|`.
   - If `delta² <= r²`, your circle *does* cross that wall—so there might be valid atoms on the other side! You **must** cross over and check the far side (`#2` and `#6` both get crossed here, which is how we find `A0` at `Leaf #3`).
3. **If the wall is farther than `r`, throw away the entire far room (PRUNE!):**
   - At `#5` (`x = 9.5`), the wall is `3.0 Å` away from `q` (`delta² = 9.00 > 6.25`).
   - Since *every* atom behind that wall is at least `3.0 Å` away, it is mathematically impossible for `Leaf #4` (`A5`, `A3`) to be inside the `2.5 Å` circle. We **prune** that whole subtree without touching a single atom inside it!

---

## Sheet 3: Exact $k$-NN Search with a Bounded Max-Heap

![Balanced KD-Tree — Exact k-NN via Bounded Max-Heap](./03-knn-max-heap.svg)

### Plain-English Intuition

In Radius Search, you knew the circle size (`r = 2.5`) ahead of time. In $k$-NN (`k = 2`), **you don't know how big the circle needs to be yet!** So you let the circle *shrink on the fly*:
1. **Keep a "Top-2 Leaderboard" (Bounded Max-Heap):**
   - Why a **Max-Heap** instead of a Min-Heap? Because whenever a new atom shows up, you only need to compare it against the **worst (farthest)** atom currently on your leaderboard (`heap.peek()`).
   - At `Leaf #1`, we push `A2 (1.25)` and `A4 (21.25)`. Now the leaderboard is full (`len == 2`), and the worst distance on it is `21.25`. That `21.25` becomes our temporary circle radius!
2. **Every time you find a closer atom, kick out the worst one and shrink the circle:**
   - Because `21.25` is still huge, we cross `#6` (`delta² = 4.0 <= 21.25`) into `Leaf #3` and find `A0` at `d² = 4.00`.
   - `4.00 < 21.25`! So we **pop `A4`**, **push `A0`**, and our circle *instantly snaps tight* from `21.25` down to `4.00`!
3. **Now the shrunken circle prunes the rest of the tree:**
   - Back at `#5` (`x = 9.5`), `delta² = 9.00 > 4.00`. Since `9.00` beats our new tightened leaderboard cutoff, we **prune `Leaf #4`** (`A5`, `A3`) and finish with `[A2, A0]`.

---

## 2-Minute Live Defense Cheat Sheet (Questions Your Lecturer Will Ask)

- **"Why use a Max-Heap for finding *minimum* distances?"**
  → Because we only keep `k` items and need `O(1)` access to the *farthest* of those `k` items (`peek()`). That farthest distance is the exact pruning radius for every remaining splitting plane.
- **"Why did `LongestSpread` beat `Cyclic` on Tropomyosin (`1C1G`)?"**
  → Fibrous proteins are long and thin. `Cyclic` blindly slices the thin axes, creating needle-shaped boxes that query spheres intersect constantly. `LongestSpread` slices the long axis repeatedly until boxes become roughly cubic.
- **"When does your KD-Tree lose to your teammate's Grid?"**
  → On real proteins with uniform local density and small fixed radius `r ≈ h`, the Grid does `O(1)` direct cell lookups with no tree traversal, and supports `O(1)` single-atom updates (whereas our static KD-Tree needs an `O(N log N)` rebuild). Our KD-Tree wins on **clustered/skewed data (E4)** and **sparse $k$-NN** where the Grid wastes time expanding through empty shells.
