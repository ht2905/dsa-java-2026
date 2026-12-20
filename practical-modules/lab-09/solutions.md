# Lab 09 — Final Review Practice (Version 3) Solutions

## 1. Binary Search Tree

Inserted keys (left to right, duplicates `30` ignored):
`55, 30, 80, 18, 42, 68, 95, 12, 25, 35, 48, 62, 73, 88, 99, 38`

### (a) Resulting BST, Height, and Leaves

```text
                55
             /      \
           30        80
         /    \     /   \
       18     42   68    95
      / \    /  \  / \   / \
     12 25  35 48 62 73 88 99
             \
             38
```

- **Height (in edges):** `4` (longest path `55 -> 30 -> 42 -> 35 -> 38`, 4 edges).
- **Leaves:** `12, 25, 38, 48, 62, 73, 88, 99`

### (b) Traversals

- **Preorder:** `55, 30, 18, 12, 25, 42, 35, 38, 48, 80, 68, 62, 73, 95, 88, 99`
- **Inorder:** `12, 18, 25, 30, 35, 38, 42, 48, 55, 62, 68, 73, 80, 88, 95, 99`
- **Postorder:** `12, 25, 18, 38, 35, 48, 42, 30, 62, 73, 68, 88, 99, 95, 80, 55`

### (c) Consecutive Deletions (Inorder Successor)

1. **Delete `30`**: Inorder successor is `35` (minimum in right subtree of `30`). Replace `30` with `35`, and delete `35` (which promotes its right child `38`).

```text
                55
             /      \
           35        80
         /    \     /   \
       18     42   68    95
      / \    /  \  / \   / \
     12 25  38 48 62 73 88 99
```

2. **Delete `55`**: Inorder successor is `62` (minimum in right subtree of `55`). Replace `55` with `62`, and delete leaf `62`.

```text
                62
             /      \
           35        80
         /    \     /   \
       18     42   68    95
      / \    /  \    \   / \
     12 25  38 48    73 88 99
```

### (d) Search Paths & Worst-Case Cost

- **Search `38`:** `62 -> 35 -> 42 -> 38` (**Found**, 4 comparisons)
- **Search `56`:** `62 -> 35 -> 42 -> 48 -> null` (**Not found**, 4 comparisons)
- **Worst-case cost of BST search:** $O(n)$ (occurs when the BST degenerates into a skewed chain of height $n - 1$).

---

## 2. AVL Tree

Keys: `45, 20, 30, 70, 60, 10, 25, 65, 80, 75`. $\text{BF}(u) = \text{height}(\text{left}) - \text{height}(\text{right})$.

### (a) Construction with Rotations

1. **Insert `45, 20, 30`:**
   - Before rotation (unbalanced node **`45`**, $\text{BF} = +2$, **LR** case since $\text{BF}(20) = -1$):
     ```text
       45 (BF=+2)
      /
     20 (BF=-1)
      \
       30
     ```
   - **LR rotation:** Left-rotate `20`, then Right-rotate `45`:
     ```text
       30
      /  \
     20  45
     ```
2. **Insert `70, 60`:**
   - Before rotation (unbalanced node **`45`**, $\text{BF} = -2$, **RL** case since $\text{BF}(70) = +1$):
     ```text
         30
        /  \
       20  45 (BF=-2)
             \
             70 (BF=+1)
            /
           60
     ```
   - **RL rotation:** Right-rotate `70`, then Left-rotate `45`:
     ```text
         30
        /  \
       20  60
          /  \
         45  70
     ```
3. **Insert `10, 25, 65, 80, 75`:**
   - After `10, 25, 65, 80` (still balanced; $\text{BF}(30) = 2 - 3 = -1$? Let's check: left subtree height is 1 (`20` with `10, 25`), right subtree `60` has left `45`, right `70(65, 80)` -> height 2, so $\text{BF}(30) = 1 - 2 = -1$, balanced).
   - After inserting `75` (as left child of `80`), unbalanced node **`60`** has $\text{BF}(60) = 0 - 2 = -2$ (**RR** case since $\text{BF}(70) = 1 - 2 = -1$):
     ```text
           30
         /    \
       20      60 (BF=-2)
      /  \    /  \
     10  25  45  70 (BF=-1)
                /  \
               65  80
                  /
                 75
     ```
   - **RR rotation:** Left-rotate `60`:
     ```text
            30
         /      \
       20        70
      /  \      /  \
     10  25   60    80
             /  \   /
            45  65 75
     ```

### (b) Consecutive Deletions (`10, 20, 70`)

1. **Delete `10`:** No imbalance ($\text{BF}(20) = -1$, $\text{BF}(30) = 1 - 2 = -1$).
   ```text
          30
       /      \
     20        70
       \      /  \
       25   60    80
           /  \   /
          45  65 75
   ```
2. **Delete `20`:** `25` replaces `20`. Node **`30`** becomes unbalanced ($\text{BF}(30) = 0 - 2 = -2$, **RR** case since $\text{BF}(70) = 2 - 2 = 0 \le 0$).
   - **RR rotation:** Left-rotate `30`:
     ```text
            70
          /    \
        30      80
       /  \     /
      25  60   75
         /  \
        45  65
     ```
3. **Delete `70`:** Inorder successor of `70` is `75`. Replace `70` with `75` and delete `75`. Now node **`75`** has $\text{BF}(75) = 2 - 0 = +2$ (**LR** case since $\text{BF}(30) = 0 - 1 = -1$).
   - **LR rotation:** Left-rotate `30`, then Right-rotate `75`:
     ```text
            60
          /    \
        30      75
       /  \    /  \
      25  45  65  80
     ```

---

## 3. Hash Table

Keys: `33, 44, 55, 76, 21, 34, 55 (dup), 47, 60, 73, 86, 21 (dup)`.

### (a) Linear Probing ($m = 13$, $h(k) = k \bmod 13$)

| Key | $h(k)$ | Probe Sequence | Placed Slot |
| --- | ------ | -------------- | ----------- |
| 33  | 7      | `7`            | `7`         |
| 44  | 5      | `5`            | `5`         |
| 55  | 3      | `3`            | `3`         |
| 76  | 11     | `11`           | `11`        |
| 21  | 8      | `8`            | `8`         |
| 34  | 8      | `8, 9`         | `9`         |
| 55  | 3      | *(duplicate ignored)* | —    |
| 47  | 8      | `8, 9, 10`     | `10`        |
| 60  | 8      | `8, 9, 10, 11, 12` | `12`    |
| 73  | 8      | `8, 9, 10, 11, 12, 0` | `0`  |
| 86  | 8      | `8, 9, 10, 11, 12, 0, 1` | `1` |
| 21  | 8      | *(duplicate ignored)* | —    |

**Table after (a):**
`0:73, 1:86, 2:-, 3:55, 4:-, 5:44, 6:-, 7:33, 8:21, 9:34, 10:47, 11:76, 12:60`

### (b) Delete `44`, Insert `57`

- **Delete `44`:** $h(44) = 5$. Found at slot `5`; mark slot `5` as `DEL` (tombstone).
- **Insert `57`:** $h(57) = 57 \bmod 13 = 5$. Probe `5` (sees `DEL`, can insert here after checking for duplicates if needed; since `57` is not present, place `57` in slot `5`).

**Final Table:**
`0:73, 1:86, 2:-, 3:55, 4:-, 5:57, 6:-, 7:33, 8:21, 9:34, 10:47, 11:76, 12:60`

### (c) Separate Chaining ($m = 5$, $h(k) = k \bmod 5$)

Distinct keys in order: `33, 44, 55, 76, 21, 34, 47, 60, 73, 86`

- Bucket `0`: `55 -> 60`
- Bucket `1`: `76 -> 21 -> 86`
- Bucket `2`: `47`
- Bucket `3`: `33 -> 73`
- Bucket `4`: `44 -> 34`

**Comparison:**
- *Linear probing* has better cache locality and no pointer overhead, but suffers from primary clustering (notice slots `8..12, 0, 1` forming a 7-slot cluster) and requires tombstones on deletion. Performance degrades sharply as load factor $\alpha \to 1$.
- *Separate chaining* handles $\alpha > 1$ gracefully (here $\alpha = 10/5 = 2.0$), supports trivial deletion without tombstones, and avoids clustering, at the cost of extra memory for pointers/nodes and poorer cache locality.

---

## 4. Graph Representation, BFS, and DFS ($G_1$)

Vertices: `A..H`. Edges: `A-C, A-E, B-C, B-D, C-E, D-F, E-F, E-G, F-G` (`H` is isolated).

### (a) Adjacency Matrix & Adjacency List

**Adjacency Matrix:**
```text
    A B C D E F G H
A [ 0 0 1 0 1 0 0 0 ]
B [ 0 0 1 1 0 0 0 0 ]
C [ 1 1 0 0 1 0 0 0 ]
D [ 0 1 0 0 0 1 0 0 ]
E [ 1 0 1 0 0 1 1 0 ]
F [ 0 0 0 1 1 0 1 0 ]
G [ 0 0 0 0 1 1 0 0 ]
H [ 0 0 0 0 0 0 0 0 ]
```

**Adjacency List (alphabetical):**
- `A`: `C, E`
- `B`: `C, D`
- `C`: `A, B, E`
- `D`: `B, F`
- `E`: `A, C, F, G`
- `F`: `D, E, G`
- `G`: `E, F`
- `H`: *(empty)*

### (b) BFS from `A`

| Processed | Queue after processing | Newly Discovered |
| --------- | ---------------------- | ---------------- |
| `A`       | `[C, E]`               | `C, E`           |
| `C`       | `[E, B]`               | `B`              |
| `E`       | `[B, F, G]`            | `F, G`           |
| `B`       | `[F, G, D]`            | `D`              |
| `F`       | `[G, D]`               | —                |
| `G`       | `[D]`                  | —                |
| `D`       | `[]`                   | —                |

- **Discovery order:** `A, C, E, B, F, G, D` (`H` is unreachable).
- **Shortest path `A -> G`:** `A - E - G` (length `2` edges).

### (c) Complete Recursive DFS Forest (Alphabetical)

| Vertex | Discovery | Finish | Parent |
| ------ | --------- | ------ | ------ |
| `A`    | `1`       | `14`   | `null` |
| `B`    | `3`       | `12`   | `C`    |
| `C`    | `2`       | `13`   | `A`    |
| `D`    | `4`       | `11`   | `B`    |
| `E`    | `6`       | `9`    | `F`    |
| `F`    | `5`       | `10`   | `D`    |
| `G`    | `7`       | `8`    | `E`    |
| `H`    | `15`      | `16`   | `null` |

**DFS Forest:** Two trees:
1. Chain `A -> C -> B -> D -> F -> E -> G` (back edges: `C-A`, `E-A`, `E-C`, `G-E`, `G-F`).
2. Singleton `H`.

---

## 5a. Dijkstra's Shortest Paths ($G_2$)

### (a) Execution from `A`

| Iter | Settled | `dist[A..G]` | `pred[A..G]` |
| ---- | ------- | ------------ | ------------ |
| Init | —       | `[0, ∞, ∞, ∞, ∞, ∞, ∞]` | `[-, -, -, -, -, -, -]` |
| 1    | `A`     | `[0, 8, 3, ∞, ∞, ∞, ∞]` | `[-, A, A, -, -, -, -]` |
| 2    | `C`     | `[0, 4, 3, ∞, 7, ∞, ∞]` | `[-, C, A, -, C, -, -]` |
| 3    | `B`     | `[0, 4, 3, 7, 7, ∞, ∞]` | `[-, C, A, B, C, -, -]` |
| 4    | `D`     | `[0, 4, 3, 7, 7, 12, ∞]` | `[-, C, A, B, C, D, -]` |
| 5    | `E`     | `[0, 4, 3, 7, 7, 9, ∞]` | `[-, C, A, B, C, E, -]` |
| 6    | `F`     | `[0, 4, 3, 7, 7, 9, 10]` | `[-, C, A, B, C, E, F]` |
| 7    | `G`     | `[0, 4, 3, 7, 7, 9, 10]` | `[-, C, A, B, C, E, F]` |

*(Note on tie at Iter 4: `D` and `E` both have distance `7`; `D` is settled first alphabetically.)*

### (b) Shortest Path to `G`

- **Path:** `A -> C -> E -> F -> G`
- **Total cost:** `10` (`3 + 4 + 2 + 1`).

---

## 5b. Bellman–Ford and Floyd–Warshall ($G_3$)

Edges in scan order: `B->D(4), C->B(-2), A->C(5), A->B(7), D->A(1)`.

### (a) Bellman–Ford from `A` (3 Passes)

| Pass | `A` | `B` | `C` | `D` |
| ---- | --- | --- | --- | --- |
| Init | `0` | `∞` | `∞` | `∞` |
| 1    | `0` | `7` | `5` | `∞` |
| 2    | `0` | `3` | `5` | `11` |
| 3    | `0` | `3` | `5` | `7` |

- **Negative cycle check:** A 4th pass relaxes no edge (`B->D(4): 3+4=7`, `C->B(-2): 5-2=3`, `A->C(5): 5`, `A->B(7): 7`, `D->A(1): 7+1=8 > 0`). Thus **no reachable negative cycle** exists.

### (b) Floyd–Warshall ($A, B, C, D$ order)

**$D^{(0)}$ (initial):**
```text
      A   B   C   D
A [   0   7   5   ∞ ]
B [   ∞   0   ∞   4 ]
C [   ∞  -2   0   ∞ ]
D [   1   ∞   ∞   0 ]
```

**After $k = A$:**
```text
      A   B   C   D
A [   0   7   5   ∞ ]
B [   ∞   0   ∞   4 ]
C [   ∞  -2   0   ∞ ]
D [   1   8   6   0 ]
```

**After $k = B$:**
```text
      A   B   C   D
A [   0   7   5  11 ]
B [   ∞   0   ∞   4 ]
C [   ∞  -2   0   2 ]
D [   1   8   6   0 ]
```

**After $k = C$:**
```text
      A   B   C   D
A [   0   3   5   7 ]
B [   ∞   0   ∞   4 ]
C [   ∞  -2   0   2 ]
D [   1   4   6   0 ]
```

**After $k = D$ (final):**
```text
      A   B   C   D
A [   0   3   5   7 ]
B [   5   0  10   4 ]
C [   3  -2   0   2 ]
D [   1   4   6   0 ]
```

### (c) Replacing `D->A` with Weight `-20`

- **Negative cycle:** `A -> C -> B -> D -> A`
  - **Total weight:** `5 + (-2) + 4 + (-20) = -13 < 0`.
- **Detection:**
  - **Bellman–Ford:** On the $|V|$-th (4th) relaxation pass, at least one edge still strictly improves its distance (e.g., `D->A(-20)` relaxes `dist[A]` from `0` to `7 - 20 = -13`).
  - **Floyd–Warshall:** At least one diagonal entry becomes strictly negative ($D[i][i] < 0$ for $i \in \{A, B, C, D\}$).

---

## 6. Topological Sorting ($G_4$)

Edges: `A->D, B->D, B->E, C->D, C->F, D->E, E->G, F->G`.

### (a) Kahn's Algorithm (Alphabetical)

| Step | Ready Set   | Chosen | Updated Indegrees (`A,B,C,D,E,F,G`) |
| ---- | ----------- | ------ | ----------------------------------- |
| Init | `{A, B, C}` | —      | `0, 0, 0, 3, 2, 1, 2`               |
| 1    | `{A, B, C}` | `A`    | `0, 0, 0, 2, 2, 1, 2`               |
| 2    | `{B, C}`    | `B`    | `0, 0, 0, 1, 1, 1, 2`               |
| 3    | `{C}`       | `C`    | `0, 0, 0, 0, 1, 0, 2`               |
| 4    | `{D, F}`    | `D`    | `0, 0, 0, 0, 0, 0, 2`               |
| 5    | `{E, F}`    | `E`    | `0, 0, 0, 0, 0, 0, 1`               |
| 6    | `{F}`       | `F`    | `0, 0, 0, 0, 0, 0, 0`               |
| 7    | `{G}`       | `G`    | `0, 0, 0, 0, 0, 0, 0`               |

- **Topological order (Kahn):** `A, B, C, D, E, F, G`.

### (b) DFS-Based Topological Order

- Start at `A`: `A -> D -> E -> G` (finish order: `G, E, D, A`).
- Restart at `B`: `D, E` already visited (finish: `B`).
- Restart at `C`: `D` visited, visit `F` (`G` visited) (finish: `F, C`).
- Reverse finish order: **`C, F, B, A, D, E, G`**.

**Why a directed cycle makes topological sorting impossible:**
A topological ordering requires that for every directed edge $u \to v$, $u$ appears before $v$. Along a cycle $v_1 \to v_2 \to \dots \to v_k \to v_1$, this would require $v_1$ to appear before itself (strict total order transitivity contradiction).

---

## 7. Strongly Connected Components ($G_5$)

Edges: `A->B, B->C, C->A, A->D, D->E, E->F, F->D, F->G, G->H`.

### (a) First-Pass DFS Forest (Alphabetical)

| Vertex | Discovery | Finish |
| ------ | --------- | ------ |
| `A`    | `1`       | `16`   |
| `B`    | `2`       | `5`    |
| `C`    | `3`       | `4`    |
| `D`    | `6`       | `15`   |
| `E`    | `7`       | `14`   |
| `F`    | `8`       | `13`   |
| `G`    | `9`       | `12`   |
| `H`    | `10`      | `11`   |

- Decreasing finish order: `A, D, E, F, G, H, B, C`.

### (b) Kosaraju on Transpose $G_5^T$

Transpose edges: `B->A, C->B, A->C, D->A, E->D, F->E, D->F, G->F, H->G`.

1. Start `A`: visits `A -> C -> B` -> **SCC 1: `{A, B, C}`**.
2. Next unvisited `D`: visits `D -> F -> E` -> **SCC 2: `{D, E, F}`**.
3. Next unvisited `G`: visits `G` -> **SCC 3: `{G}`**.
4. Next unvisited `H`: visits `H` -> **SCC 4: `{H}`**.

**Condensation DAG:**
`{A, B, C} -> {D, E, F} -> {G} -> {H}`

### (c) Role of Stack and Low-Link Values in Tarjan's Algorithm

- **Stack:** Holds vertices of the currently active DFS subtrees that have not yet been assigned to a completed SCC (allows $O(1)$ membership check for back/cross edges within the current SCC).
- **Low-link (`low[u]`):** Tracks the smallest discovery index reachable from `u`'s DFS subtree using at most one edge to a vertex still on the stack. When `low[u] == disc[u]`, `u` is the root of an SCC, so popping from the stack up to `u` yields that complete SCC.

---

## 8. Minimum Spanning Tree ($G_6$)

Edges: `A-B(10), B-C(6), C-D(5), E-F(4), F-G(9), G-H(8), A-E(3), B-F(1), C-G(2), D-H(11), A-F(12), B-G(7), C-H(13)`.

### (a) Prim from `A`

1. Add `A-E (3)` -> Visited `{A, E}`
2. Add `E-F (4)` -> Visited `{A, E, F}`
3. Add `B-F (1)` -> Visited `{A, B, E, F}`
4. Add `B-C (6)` -> Visited `{A, B, C, E, F}`
5. Add `C-G (2)` -> Visited `{A, B, C, E, F, G}`
6. Add `C-D (5)` -> Visited `{A, B, C, D, E, F, G}`
7. Add `G-H (8)` -> Visited `{A, B, C, D, E, F, G, H}`

### (b) Kruskal (Increasing Weight Order)

| Edge     | Weight | Decision | DSU Partition after Step |
| -------- | ------ | -------- | ------------------------ |
| `B-F`    | 1      | ACCEPT   | `{A}, {B,F}, {C}, {D}, {E}, {G}, {H}` |
| `C-G`    | 2      | ACCEPT   | `{A}, {B,F}, {C,G}, {D}, {E}, {H}` |
| `A-E`    | 3      | ACCEPT   | `{A,E}, {B,F}, {C,G}, {D}, {H}` |
| `E-F`    | 4      | ACCEPT   | `{A,B,E,F}, {C,G}, {D}, {H}` |
| `C-D`    | 5      | ACCEPT   | `{A,B,E,F}, {C,D,G}, {H}` |
| `B-C`    | 6      | ACCEPT   | `{A,B,C,D,E,F,G}, {H}` |
| `B-G`    | 7      | REJECT   | `{A,B,C,D,E,F,G}, {H}` (`B` and `G` already connected) |
| `G-H`    | 8      | ACCEPT   | `{A,B,C,D,E,F,G,H}` ($V - 1 = 7$ edges accepted; stop) |

### (c) Final MST, Total Weight, and Uniqueness

```text
    A       B ---6--- C ---5--- D
    |       |         |
    3       1         2
    |       |         |
    E --4-- F         G ---8--- H
```

- **Total weight:** `1 + 2 + 3 + 4 + 5 + 6 + 8 = 29`.
- **Must both algorithms give the same edge set?** **Yes**, because all edge weights in $G_6$ are **distinct** (`1` through `13`), which guarantees a unique Minimum Spanning Tree.
