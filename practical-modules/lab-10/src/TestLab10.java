import java.util.*;

public class TestLab10 {
    @SuppressWarnings("unchecked")
    private static List<Integer>[] makeGraph(int n, int[][] edges) {
        List<Integer>[] g = new List[n];
        for (int i = 0; i < n; i++) {
            g[i] = new ArrayList<>();
        }
        for (int[] e : edges) {
            g[e[0]].add(e[1]);
            g[e[1]].add(e[0]);
        }
        return g;
    }

    public static void main(String[] args) {
        // --- Q19: TreeExercises ---
        TreeExercises te = new TreeExercises();
        assert te.sumAtEvenDepth(null) == 0;
        TreeNode t1 = new TreeNode(10); // depth 0 (even)
        t1.left = new TreeNode(5);      // depth 1 (odd)
        t1.right = new TreeNode(15);    // depth 1 (odd)
        t1.left.left = new TreeNode(2); // depth 2 (even)
        t1.right.right = new TreeNode(20); // depth 2 (even)
        assert te.sumAtEvenDepth(t1) == 32 : "10 + 2 + 20 = 32";

        TreeNode t2 = new TreeNode(10);
        t2.left = new TreeNode(5);
        t2.right = new TreeNode(15);
        t2.left.left = new TreeNode(2);
        t2.right.right = new TreeNode(20);
        assert te.checkIdentical(null, null);
        assert te.checkIdentical(t1, t2);
        t2.right.right.data = 99;
        assert !te.checkIdentical(t1, t2);
        assert !te.checkIdentical(t1, null);

        // --- Q20: BSTExercises ---
        BSTExercises be = new BSTExercises();
        TreeNode bst = null;
        for (int k : new int[]{56, 33, 79, 21, 45, 68, 90, 39}) {
            bst = be.insertBST(bst, k);
        }
        bst = be.insertBST(bst, 33); // duplicate ignored
        assert be.floorBST(bst, 10) == null;
        assert be.floorBST(bst, 21) == 21;
        assert be.floorBST(bst, 40) == 39;
        assert be.floorBST(bst, 100) == 90;
        assert be.floorBST(null, 5) == null;

        // --- Q21: GraphBFSExercises ---
        GraphBFSExercises bfs = new GraphBFSExercises();
        List<Integer>[] g1 = makeGraph(5, new int[][]{{0, 1}, {1, 2}, {0, 3}}); // vertex 4 isolated
        assert Arrays.equals(bfs.bfsDistances(g1, 0), new int[]{0, 1, 2, 1, -1});
        assert bfs.reachable(g1, 0, 2);
        assert bfs.reachable(g1, 4, 4);
        assert !bfs.reachable(g1, 0, 4);

        // --- Q22: GraphDFSExercises ---
        GraphDFSExercises dfs = new GraphDFSExercises();
        assert dfs.countComponents(g1) == 2; // {0,1,2,3} and {4}
        assert dfs.isBipartite(g1); // tree + isolated vertex

        // Odd cycle (triangle) -> not bipartite
        List<Integer>[] gOdd = makeGraph(4, new int[][]{{0, 1}, {1, 2}, {2, 0}});
        assert dfs.countComponents(gOdd) == 2;
        assert !dfs.isBipartite(gOdd);

        // Even cycle (square) -> bipartite
        List<Integer>[] gEven = makeGraph(4, new int[][]{{0, 1}, {1, 2}, {2, 3}, {3, 0}});
        assert dfs.countComponents(gEven) == 1;
        assert dfs.isBipartite(gEven);

        System.out.println("All Lab 10 Java tests passed.");
    }
}
