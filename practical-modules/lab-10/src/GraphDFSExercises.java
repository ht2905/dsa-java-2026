import java.util.*;

class GraphDFSExercises {
    /**
     * Counts connected components in an undirected graph, including isolated vertices.
     *
     * Time: O(V + E), Auxiliary Space: O(V).
     */
    public int countComponents(List<Integer>[] g) {
        if (g == null || g.length == 0) {
            return 0;
        }
        int n = g.length;
        boolean[] visited = new boolean[n];
        int components = 0;

        for (int start = 0; start < n; start++) {
            if (!visited[start]) {
                components++;
                dfsMark(g, start, visited);
            }
        }
        return components;
    }

    private void dfsMark(List<Integer>[] g, int u, boolean[] visited) {
        visited[u] = true;
        for (int v : g[u]) {
            if (!visited[v]) {
                dfsMark(g, v, visited);
            }
        }
    }

    /**
     * Checks whether every connected component of g admits a valid 2-coloring.
     *
     * Time: O(V + E), Auxiliary Space: O(V).
     */
    public boolean isBipartite(List<Integer>[] g) {
        if (g == null || g.length == 0) {
            return true;
        }
        int n = g.length;
        int[] color = new int[n]; // 0 = uncolored, 1 / -1 = two colors
        ArrayDeque<Integer> q = new ArrayDeque<>();

        for (int start = 0; start < n; start++) {
            if (color[start] != 0) {
                continue;
            }
            color[start] = 1;
            q.add(start);
            while (!q.isEmpty()) {
                int u = q.poll();
                for (int v : g[u]) {
                    if (color[v] == 0) {
                        color[v] = -color[u];
                        q.add(v);
                    } else if (color[v] == color[u]) {
                        return false;
                    }
                }
            }
        }
        return true;
    }
}
