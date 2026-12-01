# Upgraded Uniform Spatial Grid — Plain-English Visual Walkthrough (Teammate's Track)

> **What this is:** A zero-jargon walkthrough of the 3 core operations in the **Upgraded Uniform Spatial Grid** (`src/grid.rs`), drawn on a **2D slice** `(x, y)` using the exact same 6 toy atoms as the KD-Tree walkthrough. Moving to real 3D protein coordinates `(x, y, z)` simply adds the third grid index `cz`.

---

## The Shared Toy Pocket (Same 6 Atoms as the KD-Tree Track)

Imagine 6 protein atoms sitting on a `16 Å × 12 Å` grid with cell size **`h = 4.0 Å`** (a `4 × 3` grid of squares), and a query at **`q = (6.5, 6.5)`**:

| Atom | Coordinates `(x, y)` | Grid Cell `(floor(x/4), floor(y/4))` | Squared Distance to `q` | Inside `r = 2.5 Å` (`r² = 6.25`)? |
| --- | --- | --- | ---: | --- |
| `A0` | `(8.5, 6.5)` | `(2, 1)` | `4.00` | **Yes** (2nd closest) |
| `A1` | `(2.0, 2.0)` | `(0, 0)` | `40.50` | No |
| `A2` | `(5.5, 6.0)` | `(1, 1)` | `1.25` | **Yes** (closest!) |
| `A3` | `(14.5, 7.5)` | `(3, 1)` | `65.00` | No |
| `A4` | `(3.0, 9.5)` | `(0, 2)` | `21.25` | No |
| `A5` | `(9.5, 5.0)` | `(2, 1)` | `11.25` | No |

Notice that `A0` and `A5` sit at **opposite ends** of the raw input array (`atoms[0]` and `atoms[5]`), yet physically live in the **same grid cell `(2, 1)`**.

---

## Sheet 1: Compact CSR Build (Why We Upgraded from Naive `HashMap<Cell, Vec>`)

![Upgraded Spatial Grid — Compact CSR Build](./01-csr-build.svg)

### Plain-English Intuition

A **Naive HashGrid** (`HashMap<(i32,i32,i32), Vec<usize>>`) is like storing every cell's atoms in its own separate cardboard shoebox scattered around a giant warehouse. On a 300,000-atom ribosome (`4V5D`), that means tens of thousands of separate heap allocations—slow to build and full of CPU cache misses when reading.

**Compact CSR (Compressed Sparse Row)** fixes this by packing *all* atoms onto **one single contiguous bookshelf** (`sorted_atoms`) in 2 fast linear passes (`O(N)` total):
1. **Step 1 (Cell Hash):** Snap every atom to its grid square using `(coord / h).floor() as i32`.
   - *Watch out:* Always use `.floor()`, never raw `as i32`! Raw casting truncates toward zero, so `-0.5` and `+0.5` both turn into `0`, silently corrupting proteins with negative PDB coordinates.
2. **Step 2 (Pass 1 — Count & Prefix Sum):**
   - Walk the atoms once and just *count* how many land in each occupied cell: `counts = [1, 1, 1, 2, 1]`.
   - Take a running sum to get `offsets = [0, 1, 2, 3, 5, 6]`. Now every cell knows its exact reserved parking spots! For example, cell `c3 = (2, 1)` owns slice **`[3..5]`**.
3. **Step 3 (Pass 2 — Scatter):**
   - Copy `offsets` into a temporary `cursor` array. Walk the atoms one more time and drop each atom into its cell's next open slot, then bump `cursor[cid] += 1`.
   - Magic result: `A0` and `A5` (which were far apart in raw input) now sit **right next to each other** at `sorted_atoms[3..5]`—zero per-cell `Vec` allocations, pure sequential L1 cache reads!

---

## Sheet 2: Exact Radius Search & Cell-AABB Corner Pruning

![Upgraded Spatial Grid — Radius Search & Cell-AABB Corner Pruning](./02-radius-aabb-pruning.svg)

### Plain-English Intuition

To find all atoms within `r = 2.5 Å` of `q = (6.5, 6.5)`:
1. **Step 1 (Candidate Bounding Box):** Since `q` is in cell `(1, 1)` and `r = 2.5 <= h = 4.0`, the circle can reach at most `span = ceil(r / h) = 1` cell away. That immediately ignores column `3` (`A3`) and leaves a `3 × 3` box of 9 candidate cells (`27` cells in 3D).
2. **Step 2 (Cell-AABB Corner Pruning — The Clever Upgrade):**
   - A sphere is round, but a grid box has sharp square corners that stick way outside the sphere! In 3D, a sphere fills only **$\frac{\pi}{6} \approx 52.4\%$** of its bounding cube—meaning nearly half the cube's volume is dead corners.
   - Before touching the hash table or memory for a candidate cell, **clamp `q`** to that cell's `[min, max]` walls (`q.x.clamp(cx*h, (cx+1)*h)`). That gives the exact closest point of that cell to `q` in 3 lines of arithmetic!
   - For corner `(0, 0)`, its closest point `(4, 4)` is `d² = 12.5 > 6.25` away → **PRUNED!** Same for `(0, 2)` and `(2, 0)` (`8.5 > 6.25`). We eliminate 3 of the 4 corners before ever looking them up!
3. **Step 3 (Scan Only Surviving CSR Slices):**
   - Only 2 occupied cells survive: `(1, 1)` (`sorted_atoms[2..3] = [A2]`) and `(2, 1)` (`sorted_atoms[3..5] = [A0, A5]`).
   - We compute just **3 distances** total and return `{A2, A0}`—100% identical to Brute Force and KD-Tree!

---

## Sheet 3: Expanding-Shell $k$-NN Search

![Upgraded Spatial Grid — Expanding-Shell k-NN Search](./03-knn-expanding-shell.svg)

### Plain-English Intuition

How do you find the `k = 2` closest atoms using a grid when you don't have a fixed radius `r`? **Peel layers of an onion outward** from `q`'s cell:
1. **Step 1 (Layer 0 — Center Cell):** Check `q`'s own cell `(1, 1)`. We find `A2 (d² = 1.25)` and push it into a bounded Max-Heap. We only have `1` of `2` neighbors, so we *must* keep expanding.
2. **Step 2 (Layer 1 — First Ring):** Check the 8 cells immediately wrapping `(1, 1)` (26 cells in 3D). We test `A1, A4, A0, A5` and keep the 2 best in our Max-Heap: `[A0 (4.00), A2 (1.25)]`. Our worst distance is now `4.00`.
3. **Step 3 (Layer 2 — Guaranteed Early Stop):**
   - Before scanning Layer 2 (column `cx = 3`), measure the shortest distance from `q` to Layer 2's inner wall (`x = 12.0`).
   - That distance is `12.0 - 6.5 = 5.5 Å` → `min_shell_d² = 30.25`.
   - Since `30.25 > 4.00`, it is mathematically impossible for *any* atom in Layer 2 (or farther!) to beat `A0`. We **stop immediately**, skip `A3`, and return `[A2, A0]`.

---

## 2-Minute Live Defense Cheat Sheet (Questions Your Lecturer Will Ask)

- **"Why does a Uniform Grid get `O(1 + K)` on real proteins specifically?"**
  → **Van der Waals steric exclusion!** Real atoms cannot physically overlap (minimum spacing ~1–1.5 Å), so any fixed cube of volume `h³` can hold at most a bounded constant number of atoms.
- **"Why did you upgrade from `HashMap<CellKey, Vec<usize>>` to Compact CSR?"**
  → Naive `HashGrid` makes `G` separate heap allocations (pointer chasing + allocator overhead). Compact CSR uses 2 linear passes to pack all atoms into **one flat `Vec<usize>`**, cutting memory overhead and maximizing CPU L1 cache hits.
- **"When does your Grid lose to the KD-Tree?"**
  → On **clustered/skewed data (Experiment E4)** where thousands of points pile into a single cell (`O(N)` degradation), or on **sparse $k$-NN** where expanding shells waste time checking empty layers around an isolated query point.
