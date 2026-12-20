public class Solution {

    /**
     * Counts nodes having exactly one non-null child.
     *
     * Time complexity: O(n), where n is the number of nodes.
     * Auxiliary space: O(h), where h is the tree height (recursion call stack).
     */
    static int oneChild(TreeNode root) {
        if (root == null) {
            return 0;
        }
        int self = ((root.left == null) != (root.right == null)) ? 1 : 0;
        return self + oneChild(root.left) + oneChild(root.right);
    }

    /**
     * Checks whether a binary tree satisfies the strict BST property.
     * Duplicate values are invalid; all int values (including MIN/MAX_VALUE) are allowed.
     *
     * Time complexity: O(n), where n is the number of nodes.
     * Auxiliary space: O(h), where h is the tree height (recursion call stack).
     */
    static boolean isValidBST(TreeNode root) {
        return isValidBSTHelper(root, Long.MIN_VALUE, Long.MAX_VALUE);
    }

    private static boolean isValidBSTHelper(TreeNode node, long minExclusive, long maxExclusive) {
        if (node == null) {
            return true;
        }
        if (node.data <= minExclusive || node.data >= maxExclusive) {
            return false;
        }
        return isValidBSTHelper(node.left, minExclusive, node.data)
                && isValidBSTHelper(node.right, node.data, maxExclusive);
    }
}
