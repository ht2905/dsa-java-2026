import java.util.*;

class BSTExercises {
    /**
     * Inserts key into the BST (ignoring duplicates) and returns the root.
     *
     * Time: O(h), Auxiliary Space: O(h) recursion stack.
     */
    public TreeNode insertBST(TreeNode root, int key) {
        if (root == null) {
            return new TreeNode(key);
        }
        if (key < root.data) {
            root.left = insertBST(root.left, key);
        } else if (key > root.data) {
            root.right = insertBST(root.right, key);
        }
        return root;
    }

    /**
     * Returns the largest BST value <= key, or null if no such value exists.
     *
     * Time: O(h), Auxiliary Space: O(1).
     */
    public Integer floorBST(TreeNode root, int key) {
        Integer best = null;
        TreeNode cur = root;
        while (cur != null) {
            if (cur.data == key) {
                return cur.data;
            }
            if (cur.data < key) {
                best = cur.data;
                cur = cur.right;
            } else {
                cur = cur.left;
            }
        }
        return best;
    }
}
