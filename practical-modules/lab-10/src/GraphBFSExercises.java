import java.util.*;

class GraphBFSExercises {
    /**
     * Computes unweighted shortest-path edge counts from source (-1 for unreachable).
     *
     * Time: O(V + E), Auxiliary Space: O(V).
     */
    public int[] bfsDistances(List<Integer>[] g, int source) {
        if (g == null || g.length == 0) {
            return new int[0];
        }
        int n = g.length;
        int[] dist = new int[n];
        Arrays.fill(dist, -1);

        ArrayDeque<Integer> q = new ArrayDeque<>();
        dist[source] = 0;
        q.add(source);

        while (!q.isEmpty()) {
            int u = q.poll();
            for (int v : g[u]) {
                if (dist[v] == -1) {
                    dist[v] = dist[u] + 1;
                    q.add(v);
                }
            }
        }
        return dist;
    }

    /**
     * Returns whether target is reachable from source in graph g.
     *
     * Time: O(V + E), Auxiliary Space: O(V).
     */
    public boolean reachable(List<Integer>[] g, int source, int target) {
        if (source == target) {
            return true;
        }
        int n = g.length;
        boolean[] visited = new boolean[n];
        ArrayDeque<Integer> q = new ArrayDeque<>();
        visited[source] = true;
        q.add(source);

        while (!q.isEmpty()) {
            int u = q.poll();
            for (int v : g[u]) {
                if (v == target) {
                    return true;
                }
                if (!visited[v]) {
                    visited[v] = true;
                    q.add(v);
                }
            }
        }
        return false;
    }
}
