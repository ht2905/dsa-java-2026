# Lab 10 — Mock Final Examination (Version 4) Solutions

## Part A — Algorithm Tracing and Reasoning

### Q1. Quick Sort – Complete Lomuto Trace

Array: `[14, 6, 3, 12, 5, 9, 1, 8]` (0-based indices `0..7`). Pivot = `arr[hi]`, $\le$ comparison, left recursion before right.

**First partition (`lo=0, hi=7`, pivot = `8`):**
- `j=0`: `14 > 8` -> no swap (`[14, 6, 3, 12, 5, 9, 1, 8]`)
- `j=1`: `6 <= 8` -> `i=0`, swap `(0,1)` -> `[6, 14, 3, 12, 5, 9, 1, 8]`
- `j=2`: `3 <= 8` -> `i=1`, swap `(1,2)` -> `[6, 3, 14, 12, 5, 9, 1, 8]`
- `j=3`: `12 > 8` -> no swap (`[6, 3, 14, 12, 5, 9, 1, 8]`)
- `j=4`: `5 <= 8` -> `i=2`, swap `(2,4)` -> `[6, 3, 5, 12, 14, 9, 1, 8]`
- `j=5`: `9 > 8` -> no swap (`[6, 3, 5, 12, 14, 9, 1, 8]`)
- `j=6`: `1 <= 8` -> `i=3`, swap `(3,6)` -> `[6, 3, 5, 1, 14, 9, 12, 8]`
- Final pivot swap `(4,7)` -> `[6, 3, 5, 1, 8, 9, 12, 14]`, **pivot index = `4`**

**Subsequent partitions:**
1. `partition(0..3)` (pivot `1`): `[1, 3, 5, 6, 8, 9, 12, 14]`, **pivot index = `0`**
2. `partition(1..3)` (pivot `6`): `[1, 3, 5, 6, 8, 9, 12, 14]`, **pivot index = `3`**
3. `partition(1..2)` (pivot `5`): `[1, 3, 5, 6, 8, 9, 12, 14]`, **pivot index = `2`**
4. `partition(5..7)` (pivot `14`): `[1, 3, 5, 6, 8, 9, 12, 14]`, **pivot index = `7`**
5. `partition(5..6)` (pivot `12`): `[1, 3, 5, 6, 8, 9, 12, 14]`, **pivot index = `6`**

**Final sorted array:** `[1, 3, 5, 6, 8, 9, 12, 14]`

---

### Q2. Merge Sort – All Merge Stages

Array: `[11, 4, 8, 2, 10, 1, 9, 3]`

1. `merge(0..0, 1..1)`: `[11] + [4] -> [4, 11]`
2. `merge(2..2, 3..3)`: `[8] + [2] -> [2, 8]`
3. `merge(0..1, 2..3)`: `[4, 11] + [2, 8] -> [2, 4, 8, 11]`
4. `merge(4..4, 5..5)`: `[10] + [1] -> [1, 10]`
5. `merge(6..6, 7..7)`: `[9] + [3] -> [3, 9]`
6. `merge(4..5, 6..7)`: `[1, 10] + [3, 9] -> [1, 3, 9, 10]`
7. `merge(0..3, 4..7)`: `[2, 4, 8, 11] + [1, 3, 9, 10] -> [1, 2, 3, 4, 8, 9, 10, 11]`

**Final sorted array:** `[1, 2, 3, 4, 8, 9, 10, 11]`

---

### Q3. Shell Sort – Every Gap Pass

Initial: `[19, 14, 7, 2, 16, 5, 11, 8]`

- **Gap = 4:**
  - `i = 4`: `[16, 14, 7, 2, 19, 5, 11, 8]`
  - `i = 5`: `[16, 5, 7, 2, 19, 14, 11, 8]`
  - `i = 6`: `[16, 5, 7, 2, 19, 14, 11, 8]`
  - `i = 7`: `[16, 5, 7, 2, 19, 14, 11, 8]`
- **Gap = 2:**
  - `i = 2`: `[7, 5, 16, 2, 19, 14, 11, 8]`
  - `i = 3`: `[7, 2, 16, 5, 19, 14, 11, 8]`
  - `i = 4`: `[7, 2, 16, 5, 19, 14, 11, 8]`
  - `i = 5`: `[7, 2, 16, 5, 19, 14, 11, 8]`
  - `i = 6`: `[7, 2, 11, 5, 16, 14, 19, 8]`
  - `i = 7`: `[7, 2, 11, 5, 16, 8, 19, 14]`
- **Gap = 1:**
  - `i = 1`: `[2, 7, 11, 5, 16, 8, 19, 14]`
  - `i = 2`: `[2, 7, 11, 5, 16, 8, 19, 14]`
  - `i = 3`: `[2, 5, 7, 11, 16, 8, 19, 14]`
  - `i = 4`: `[2, 5, 7, 11, 16, 8, 19, 14]`
  - `i = 5`: `[2, 5, 7, 8, 11, 16, 19, 14]`
  - `i = 6`: `[2, 5, 7, 8, 11, 16, 19, 14]`
  - `i = 7`: `[2, 5, 7, 8, 11, 14, 16, 19]`

---

### Q4. Hashing – Separate Chaining ($m = 11$)

Keys: `[8, 19, 11, 30, 22, 41]`, $h(k) = k \bmod 11$.

- **Nonempty chains:**
  - Bucket `0`: `11 -> 22`
  - Bucket `8`: `8 -> 19 -> 30 -> 41`
- **Load factor:** $\alpha = \frac{n}{m} = \frac{6}{11} \approx 0.545$.
- **Lookup sequence for `41`:** compute $h(41) = 8$, traverse bucket `8`: `8 -> 19 -> 30 -> 41` (4 comparisons).

---

### Q5. Hashing – Linear Probing and Tombstones ($m = 11$)

Insert `[8, 19, 30, 41, 52]`, then delete `19`:

- **Occupied table slots:**
  - `0: 41`, `1: 52`, `8: 8`, `9: DEL`, `10: 30` (slots `2..7` empty).
- **Probe sequence to find `41` after deletion:**
  - $h(41) = 8$: probe `8` (`8 != 41`), `9` (`DEL`, continue), `10` (`30 != 41`), `0` (`41 == 41`, found!).

---

### Q6. Hashing – Quadratic Probing ($m = 11$)

$h_j(k) = ((k \bmod 11) + j^2) \bmod 11$. Keys: `[8, 19, 30, 41, 52, 63]`.

| Key | $k \bmod 11$ | Probe Indices | Final Slot |
| --- | ------------ | ------------- | ---------- |
| 8   | 8            | `8`           | `8`        |
| 19  | 8            | `8, 9`        | `9`        |
| 30  | 8            | `8, 9, 1`     | `1`        |
| 41  | 8            | `8, 9, 1, 6`  | `6`        |
| 52  | 8            | `8, 9, 1, 6, 2` | `2`      |
| 63  | 8            | `8, 9, 1, 6, 2, 0` | `0`   |

---

### Q7. Hashing – Double Hashing ($m = 11$)

$h_1(k) = k \bmod 11$, $h_2(k) = 1 + (k \bmod 10)$, $h_j(k) = (h_1(k) + j \cdot h_2(k)) \bmod 11$.

| Key | $h_1$ | $h_2$ | Probe Indices | Final Slot |
| --- | ----- | ----- | ------------- | ---------- |
| 8   | 8     | 9     | `8`           | `8`        |
| 19  | 8     | 10    | `8, 7`        | `7`        |
| 30  | 8     | 1     | `8, 9`        | `9`        |
| 41  | 8     | 2     | `8, 10`       | `10`       |
| 52  | 8     | 3     | `8, 0`        | `0`        |
| 63  | 8     | 4     | `8, 1`        | `1`        |

---

### Q8. Hashing – Rehashing and Load Factor

Keys: `[14, 19, 24, 10]`.

| Key | Bucket ($m = 5$) | Bucket ($m = 11$) |
| --- | ---------------- | ----------------- |
| 14  | `4`              | `3`               |
| 19  | `4`              | `8`               |
| 24  | `4`              | `2`               |
| 10  | `0`              | `10`              |

- **Load factors:** before resize $\alpha = 4/5 = 0.80$; after resize $\alpha = 4/11 \approx 0.364$.
- **Why copying old bucket indices is incorrect:** Lookups compute $k \bmod m_{\text{new}}$. If keys stayed in their old $k \bmod m_{\text{old}}$ buckets, subsequent searches for e.g. `14` would look in bucket `3` instead of `4` and fail to find the key.

---

### Q9. BST – Insertion Trace

Keys: `[56, 33, 79, 21, 45, 68, 90, 39]`.

```text
          56
       /      \
     33        79
    /  \      /  \
   21  45    68  90
       /
      39
```

- **Comparison path for inserting `39`:** `56 (>39, go left) -> 33 (<39, go right) -> 45 (>39, go left) -> null (insert as left child of 45)`.

---

### Q10. BST – Traversals and Deletion

- **Preorder:** `56, 33, 21, 45, 39, 79, 68, 90`
- **Inorder:** `21, 33, 39, 45, 56, 68, 79, 90`
- **Postorder:** `21, 39, 45, 33, 68, 90, 79, 56`

**Delete `33` (inorder successor is `39`):**

```text
          56
       /      \
     39        79
    /  \      /  \
   21  45    68  90
```

- **Updated inorder:** `21, 39, 45, 56, 68, 79, 90`

---

### Q11. DFS and BFS – Unweighted Graph

Vertices `1..6`, edges `1-4, 1-2, 2-3, 3-6, 4-5, 5-6, 2-5`, start at `1`, increasing numeric order.

- **Recursive DFS discovery order:** `1, 2, 3, 6, 5, 4`
- **BFS queue after each pop:**
  - Pop `1`: `[2, 4]`
  - Pop `2`: `[4, 3, 5]`
  - Pop `4`: `[3, 5]`
  - Pop `3`: `[5, 6]`
  - Pop `5`: `[6]`
  - Pop `6`: `[]`
- **BFS dequeue order:** `1, 2, 4, 3, 5, 6`
- **`dist[1..6]`:** `[0, 1, 2, 1, 2, 3]`

---

### Q12. Strongly Connected Components – Kosaraju

Vertices `A..G`, edges `A->B, B->A, B->C, C->D, D->C, D->E, E->F, F->G, G->E`.

- **First-pass DFS finish order:** `G, F, E, D, C, B, A`
- **Reverse finish order:** `A, B, C, D, E, F, G`
- **Second-pass DFS on reversed edges (SCCs):**
  1. `{A, B}`
  2. `{C, D}`
  3. `{E, F, G}` (visited in order `E -> G -> F`)
- **Condensation DAG edges:** `{A, B} -> {C, D}` and `{C, D} -> {E, F, G}`.

---

### Q13. Topological Sorting – Kahn

Edges: `A->C, B->C, B->D, C->E, D->E, E->F`.

| Step | Available Set | Removed |
| ---- | ------------- | ------- |
| 1    | `{A, B}`      | `A`     |
| 2    | `{B}`         | `B`     |
| 3    | `{C, D}`      | `C`     |
| 4    | `{D}`         | `D`     |
| 5    | `{E}`         | `E`     |
| 6    | `{F}`         | `F`     |

- **Topological order:** `A, B, C, D, E, F`

---

### Q14. Prim – Step-by-Step MST

Edges: `A-B(3), A-C(2), B-C(2), B-D(5), C-D(1), D-E(4), C-E(10)`. Start at `A`.

| Step | Chosen Edge | Visited Set after Addition |
| ---- | ----------- | -------------------------- |
| 1    | `A-C (2)`   | `{A, C}`                   |
| 2    | `C-D (1)`   | `{A, C, D}`                |
| 3    | `B-C (2)`   | `{A, B, C, D}`             |
| 4    | `D-E (4)`   | `{A, B, C, D, E}`          |

- **Total MST weight:** `2 + 1 + 2 + 4 = 9`.

---

### Q15. Kruskal – Accept/Reject Trace

Sorted edges: `C-D(1), A-C(2), B-C(2), A-B(3), D-E(4), B-D(5), C-E(10)`.

| Edge      | Decision | DSU Connectivity Explanation |
| --------- | -------- | ---------------------------- |
| `C-D (1)` | ACCEPT   | `{C}` and `{D}` are disjoint; union -> `{C,D}` |
| `A-C (2)` | ACCEPT   | `{A}` and `{C,D}` are disjoint; union -> `{A,C,D}` |
| `B-C (2)` | ACCEPT   | `{B}` and `{A,C,D}` are disjoint; union -> `{A,B,C,D}` |
| `A-B (3)` | REJECT   | `A` and `B` already in `{A,B,C,D}` |
| `D-E (4)` | ACCEPT   | `{A,B,C,D}` and `{E}` are disjoint; union -> `{A,B,C,D,E}` |
| `B-D (5)` | REJECT   | `B` and `D` already in `{A,B,C,D,E}` |
| `C-E (10)`| REJECT   | `C` and `E` already in `{A,B,C,D,E}` |

- **Final MST:** `{C-D, A-C, B-C, D-E}`, **total weight = `9`**.

---

### Q16. Dijkstra – Every Relaxation Round

Start at `A` (ties broken alphabetically).

| Extracted | `dist(A, B, C, D, E)` | `pred(A, B, C, D, E)` |
| --------- | --------------------- | --------------------- |
| Init      | `[0, ∞, ∞, ∞, ∞]`     | `[-, -, -, -, -]`     |
| `A`       | `[0, 3, 2, ∞, ∞]`     | `[-, A, A, -, -]`     |
| `C`       | `[0, 3, 2, 3, 12]`    | `[-, A, A, C, C]`     |
| `B`       | `[0, 3, 2, 3, 12]`    | `[-, A, A, C, C]`     |
| `D`       | `[0, 3, 2, 3, 7]`     | `[-, A, A, C, D]`     |
| `E`       | `[0, 3, 2, 3, 7]`     | `[-, A, A, C, D]`     |

- **Final predecessor chain:** `E <- D <- C <- A` (and `B <- A`).
- **Shortest `A`-to-`E` path:** `A - C - D - E` (cost `7`).

---

### Q17. Bellman–Ford – Directed Negative Edges

Edge relaxation order: `B->C(-1), S->A(3), A->B(4), S->B(10), C->D(2), A->D(15), B->D(5)`.

| Pass | `(S, A, B, C, D)` |
| ---- | ----------------- |
| Init | `(0, ∞, ∞, ∞, ∞)` |
| 1    | `(0, 3, 7, ∞, 12)`|
| 2    | `(0, 3, 7, 6, 8)` |
| 3    | `(0, 3, 7, 6, 8)` |
| 4    | `(0, 3, 7, 6, 8)` |

- **Negative cycle detected?** **No** (passes 3 and 4 make no changes; a 5th pass would also make no changes).

---

### Q18. Floyd–Warshall – Matrix by Intermediate Vertex

**$D^{(0)}$ (initial):**
```text
      A   B   C   D
A [   0   2  10  13 ]
B [   ∞   0  -1   ∞ ]
C [   ∞   ∞   0   3 ]
D [   ∞   3   ∞   0 ]
```

**After $k = A$:**
```text
      A   B   C   D
A [   0   2  10  13 ]
B [   ∞   0  -1   ∞ ]
C [   ∞   ∞   0   3 ]
D [   ∞   3   ∞   0 ]
```

**After $k = B$:**
```text
      A   B   C   D
A [   0   2   1  13 ]
B [   ∞   0  -1   ∞ ]
C [   ∞   ∞   0   3 ]
D [   ∞   3   2   0 ]
```

**After $k = C$:**
```text
      A   B   C   D
A [   0   2   1   4 ]
B [   ∞   0  -1   2 ]
C [   ∞   ∞   0   3 ]
D [   ∞   3   2   0 ]
```

**After $k = D$ (final):**
```text
      A   B   C   D
A [   0   2   1   4 ]
B [   ∞   0  -1   2 ]
C [   ∞   6   0   3 ]
D [   ∞   3   2   0 ]
```
