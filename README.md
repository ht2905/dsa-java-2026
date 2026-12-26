# Algorithms & Data Structures (IT013IU)

Coursework, Java implementations, lab reports, and exam review materials for **IT013IU – Algorithms & Data Structures** at International University – VNU-HCM (Tran Quoc Hoang, `BTBTWE24036`). All solutions use standard Java (`java.util`, `java.io`) with no external dependencies, paired with time/space complexity analysis and normal, boundary, and adversarial test cases.

## Repository Layout

```text
dsa-java-2026/
├── AGENTS.md                  # Repo conventions and workflow notes
├── final-exam-review/         # Past final exam papers (2021, 2023, 2024 HK2)
├── final-project/             # Final project rubric, plans, audits, slides, and widgets
├── in-class-assignments/      # Session exercises (04, 05, 07, 09, 10) and Lab 05 quiz
├── lecture-slides/            # Official course slide decks
├── midterm-review/            # Review handbook, Typst cheatsheets, and mock exam solutions
├── practical-modules/         # Lab specs, Java solutions, and reports (Labs 01–03, 06–10)
└── src/                       # Standalone implementations (BinarySearchDescending.java)
```

## Labs, Exercises & Final Project

| Module | Topics & Implementations |
| :--- | :--- |
| `practical-modules/lab-01/` | Array fundamentals: prefix/suffix arrays, arithmetic-progression missing element, frequency indexing, and subarray element-contribution weighting. |
| `practical-modules/lab-02/` | Sorting & search: Bubble, Selection, and Insertion sort with comparison/swap counters; binary search (lower/upper bounds); two-pointer and sliding-window subarrays. |
| `practical-modules/lab-03/` | Linear ADTs: dynamic resizing arrays, circular ring buffers, monotonic deques for sliding-window extrema, monotonic stacks (Next Greater Element), and an LRU cache (hash map + doubly linked list). |
| `practical-modules/lab-06/` | VJudge problem solving: prefix sums, binary search on the answer, difference arrays, and greedy problems. |
| `practical-modules/lab-07/` | Trees & heaps: complete binary trees, rooted trees, preorder/inorder/postorder traversals, BST insertion/search, priority queues, tree reconstruction, and distance/parity traversals. |
| `practical-modules/lab-08/` | Hashing: database bucket indexing, inventory sales aggregation, club intersection, online devices tracking, and unique playlist windows. |
| `practical-modules/lab-09/` | Final review practice: BST construction, deletions, and traversals; AVL rotations; Java driver and tests (`Solution.java`, `TestLab09.java`). |
| `practical-modules/lab-10/` | Mock final exam: Lomuto Quick Sort, Merge Sort, Shell Sort, and separate-chaining traces plus Java exercises for BSTs, binary trees, BFS, and DFS (`TestLab10.java`). |
| `in-class-assignments/` | CLRS Merge Sort, singly linked list (`SLList`), Lab 05 quiz problems, quadratic probing, and session exercises (sessions 04, 05, 07, 09, 10). |
| `final-project/` | **Protein Pocket Geometry Analyzer:** rubric, planning docs, plan audits, and Quarto presentation slides/widgets. Working Rust crate, benchmarks, and GUI live in [`ht2905/protein-pocket-analyzer`](https://github.com/ht2905/protein-pocket-analyzer). |

## Build & Run

Requires JDK 17 or newer. Compile and run standalone solutions directly with `javac` and `java`:

```bash
# Lab 02 Problem 01 (sorting comparison driver)
javac practical-modules/lab-02/src/Problem01_CalibrationOffsetOrdering.java practical-modules/lab-02/src/SortUtils.java
java -cp practical-modules/lab-02/src Problem01_CalibrationOffsetOrdering

# Lab 07 Problem A (complete binary tree)
javac practical-modules/lab-07/src/problem-a_complete-binary-tree/Main.java
java -cp practical-modules/lab-07/src/problem-a_complete-binary-tree Main

# Lab 08 Problem A (hashing)
javac practical-modules/lab-08/src/problem-a_database-buckets/Main.java
java -cp practical-modules/lab-08/src/problem-a_database-buckets Main

# Lab 10 mock exam test driver
javac practical-modules/lab-10/src/*.java
java -cp practical-modules/lab-10/src TestLab10
```

For problems that read standard input (such as quizzes or interactive command streams), redirect an input file:

```bash
java -cp in-class-assignments/lab-05-quiz/problem-01 Main < input.txt
```

## Study & Reference Materials

- [`midterm-review/review-guide/midterm-review-book.md`](midterm-review/review-guide/midterm-review-book.md): memory models (stack vs. heap), Java reference semantics, Big-O mechanics, and recursion frames.
- [`midterm-review/cheatsheets/java-shorthands.md`](midterm-review/cheatsheets/java-shorthands.md): fast I/O, lambda comparators, and collection idioms.
- [`midterm-review/cheatsheets/4-column/`](midterm-review/cheatsheets/4-column/): multi-column Typst exam cheatsheets.
- [`practical-modules/docs/lab-04/`](practical-modules/docs/lab-04/): algorithm analysis and core data-structure summary sheets.
- [`final-exam-review/sample-exams/`](final-exam-review/sample-exams/): past HK2 final exams (2021, 2023, 2024).
- Course textbook: Cormen, Leiserson, Rivest, and Stein (CLRS), *Introduction to Algorithms*.
