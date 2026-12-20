public class TestLab09 {
    public static void main(String[] args) {
        // --- oneChild tests ---
        assert Solution.oneChild(null) == 0 : "empty tree";

        TreeNode single = new TreeNode(10);
        assert Solution.oneChild(single) == 0 : "single node is a leaf";

        // 10 -> left(5 -> right(7)), right(20)
        TreeNode root1 = new TreeNode(10);
        root1.left = new TreeNode(5);
        root1.left.right = new TreeNode(7);
        root1.right = new TreeNode(20);
        assert Solution.oneChild(root1) == 1 : "only node 5 has one child";

        // Skewed chain of 4 nodes: 3 nodes have one child, leaf has 0
        TreeNode skew = new TreeNode(1);
        skew.right = new TreeNode(2);
        skew.right.right = new TreeNode(3);
        skew.right.right.right = new TreeNode(4);
        assert Solution.oneChild(skew) == 3 : "skewed chain of 4";

        // --- isValidBST tests ---
        assert Solution.isValidBST(null) : "empty tree is valid BST";
        assert Solution.isValidBST(single) : "single node is valid BST";
        assert Solution.isValidBST(root1) : "valid BST";

        // Boundary int values
        TreeNode bounds = new TreeNode(Integer.MIN_VALUE);
        bounds.right = new TreeNode(Integer.MAX_VALUE);
        assert Solution.isValidBST(bounds) : "MIN_VALUE and MAX_VALUE valid";

        // Duplicate key (invalid)
        TreeNode dup = new TreeNode(10);
        dup.left = new TreeNode(10);
        assert !Solution.isValidBST(dup) : "duplicate key invalid";

        // Deep subtree violation: 10 -> left(5 -> right(12))
        TreeNode deepBad = new TreeNode(10);
        deepBad.left = new TreeNode(5);
        deepBad.left.right = new TreeNode(12);
        assert !Solution.isValidBST(deepBad) : "deep subtree violation";

        System.out.println("All Lab 09 Java tests passed.");
    }
}
