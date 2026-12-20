import java.util.*;

class TreeExercises {
    /**
     * Sums node values at even depths (0, 2, 4, ...), with root at depth 0.
     *
     * Time: O(n), Auxiliary Space: O(h) recursion stack.
     */
    public int sumAtEvenDepth(TreeNode root) {
        return sumAtEvenDepth(root, 0);
    }

    private int sumAtEvenDepth(TreeNode node, int depth) {
        if (node == null) {
            return 0;
        }
        int contrib = (depth % 2 == 0) ? node.data : 0;
        return contrib + sumAtEvenDepth(node.left, depth + 1) + sumAtEvenDepth(node.right, depth + 1);
    }

    /**
     * Checks whether two binary trees have identical structure and equal node values.
     *
     * Time: O(min(n_a, n_b)), Auxiliary Space: O(min(h_a, h_b)) recursion stack.
     */
    public boolean checkIdentical(TreeNode a, TreeNode b) {
        if (a == null && b == null) {
            return true;
        }
        if (a == null || b == null || a.data != b.data) {
            return false;
        }
        return checkIdentical(a.left, b.left) && checkIdentical(a.right, b.right);
    }
}
