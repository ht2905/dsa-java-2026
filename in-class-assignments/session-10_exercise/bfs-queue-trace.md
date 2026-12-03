# Session 10 Exercise — BFS Queue Trace & DFS Implementation

Reference slides: [lecture-11_graphs.pdf](../../lecture-slides/lecture-11_graphs.pdf) (Slides 11–12, 17–19, and 22–23).

## Graph from the Slides (Slides 19 & 23)

- **Vertices ($|V| = 9$):** `A, B, C, D, E, F, G, H, I`
- **Undirected Edges ($|E| = 8$):** `A–B`, `A–C`, `A–D`, `A–E`, `B–F`, `F–H`, `D–G`, `G–I`
- **Start vertex:** `A`
- **Neighbor tie-breaking:** alphabetical order (`A` → `I`), matching Table 13.3 on Slide 18.

```text
      B --- F --- H
     /
    / C
   / /
  A
   \ \
    \ D --- G --- I
     \
      E
```

---

## 1. Queue Contents During Breadth-First Search (Slide 22–23)

Following the slide's BFS algorithm:

1. Start at `A`, mark it visited, and set `current = A`.
2. While `current` has an unvisited neighbor, mark that neighbor visited and insert it at the rear of the queue.
3. When `current` has no unvisited neighbors:
   - If the queue is empty, stop (`Done`).
   - Otherwise, remove the front vertex from the queue, set `current` to it, and repeat.

| Step | Event | Current Vertex | Queue (Front → Rear) |
| :--- | :--- | :--- | :--- |
| 1 | Visit A | A | *(empty)* |
| 2 | Visit B | A | B |
| 3 | Visit C | A | BC |
| 4 | Visit D | A | BCD |
| 5 | Visit E | A | BCDE |
| 6 | Remove B | B | CDE |
| 7 | Visit F | B | CDEF |
| 8 | Remove C | C | DEF |
| 9 | Remove D | D | EF |
| 10 | Visit G | D | EFG |
| 11 | Remove E | E | FG |
| 12 | Remove F | F | G |
| 13 | Visit H | F | GH |
| 14 | Remove G | G | H |
| 15 | Visit I | G | HI |
| 16 | Remove H | H | I |
| 17 | Remove I | I | *(empty)* |
| 18 | Done | — | *(empty)* |

- **BFS Visit Order:** `A B C D E F G H I`
- **Level-by-level expansion:** Level 0 `{A}` → Level 1 `{B, C, D, E}` → Level 2 `{F, G}` → Level 3 `{H, I}`.
- **Complexity:**
  - **Time:** $O(|V| + |E|)$ with an adjacency list; $O(|V|^2)$ with an adjacency matrix (scanning an entire row of length $|V|$ per vertex).
  - **Space:** $O(|V|)$ for the `visited` flags and queue (plus $O(|V|^2)$ or $O(|V| + |E|)$ for storing the graph itself).

---

## 2. Depth-First Search Implementation (Slides 17–19)

Implemented in [GraphDFS.java](GraphDFS.java) using the slide's `Vertex` class (`char label`, `boolean visited`), symmetric adjacency matrix (`int[][] adjMatrix`), and an explicit stack (`ArrayDeque<Integer>`).

- **DFS Visit Order:** `A B F H C D G I E`
- **Stack Trace:** Reproduces Slide 18 (Table 13.3) verbatim (`A` → `AB` → `ABF` → `ABFH` → `ABF` → `AB` → `A` → `AC` → `A` → `AD` → `ADG` → `ADGI` → `ADG` → `AD` → `A` → `AE` → `A` → empty → `Done`).
- **Complexity:**
  - **Time:** $O(|V|^2)$ with this adjacency matrix representation ($O(|V| + |E|)$ if refactored to an adjacency list).
  - **Space:** $O(|V|)$ for the stack and `visited` flags, plus $O(|V|^2)$ for the adjacency matrix.
