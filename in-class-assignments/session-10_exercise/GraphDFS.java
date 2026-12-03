import java.util.ArrayDeque;
import java.util.Deque;
import java.util.Iterator;

/**
 * Depth-First Search (DFS) implementation for the Session 10 Exercise,
 * matching the vertex model (Slide 11), adjacency matrix (Slide 12),
 * stack-based DFS algorithm (Slide 17), and example graph (Slides 18-19).
 */
public class GraphDFS {
    private static final int MAX_VERTICES = 20;
    private static final int NO_UNVISITED_NEIGHBOR = -1;

    static class Vertex {
        final char label;
        boolean visited;

        Vertex(char label) {
            this.label = label;
            this.visited = false;
        }
    }

    static class Graph {
        private final Vertex[] vertices;
        private final int[][] adjMatrix;
        private int vertexCount;

        Graph(int maxVertices) {
            this.vertices = new Vertex[maxVertices];
            this.adjMatrix = new int[maxVertices][maxVertices];
            this.vertexCount = 0;
        }

        void addVertex(char label) {
            vertices[vertexCount++] = new Vertex(label);
        }

        void addEdge(int start, int end) {
            // Undirected graph: record both directions in the symmetric adjacency matrix.
            adjMatrix[start][end] = 1;
            adjMatrix[end][start] = 1;
        }

        private int getUnvisitedNeighbor(int vertexIndex) {
            // Scanning from 0 to vertexCount - 1 breaks ties alphabetically (A -> I),
            // matching Table 13.3 on Slide 18.
            for (int col = 0; col < vertexCount; col++) {
                if (adjMatrix[vertexIndex][col] == 1 && !vertices[col].visited) {
                    return col;
                }
            }
            return NO_UNVISITED_NEIGHBOR;
        }

        private String formatStackBottomToTop(Deque<Integer> stack) {
            // ArrayDeque.descendingIterator() iterates from bottom (oldest) to top (newest).
            StringBuilder sb = new StringBuilder();
            Iterator<Integer> it = stack.descendingIterator();
            while (it.hasNext()) {
                sb.append(vertices[it.next()].label);
            }
            return sb.toString();
        }

        void depthFirstSearch(int startIndex) {
            Deque<Integer> stack = new ArrayDeque<>();
            StringBuilder visitOrder = new StringBuilder();

            System.out.printf("%-12s %s%n", "Event", "Stack");
            System.out.println("----------------------");

            vertices[startIndex].visited = true;
            stack.push(startIndex);
            visitOrder.append(vertices[startIndex].label);
            System.out.printf("%-12s %s%n", "Visit " + vertices[startIndex].label, formatStackBottomToTop(stack));

            while (!stack.isEmpty()) {
                int current = stack.peek();
                int nextNeighbor = getUnvisitedNeighbor(current);

                if (nextNeighbor == NO_UNVISITED_NEIGHBOR) {
                    int popped = stack.pop();
                    System.out.printf("%-12s %s%n", "Pop " + vertices[popped].label, formatStackBottomToTop(stack));
                } else {
                    vertices[nextNeighbor].visited = true;
                    stack.push(nextNeighbor);
                    visitOrder.append(' ').append(vertices[nextNeighbor].label);
                    System.out.printf("%-12s %s%n", "Visit " + vertices[nextNeighbor].label, formatStackBottomToTop(stack));
                }
            }

            System.out.printf("%-12s %s%n", "Done", "");
            System.out.println();
            System.out.println("DFS Visit Order: " + visitOrder);

            // Reset flags so the graph can be searched again without rebuilding it.
            for (int i = 0; i < vertexCount; i++) {
                vertices[i].visited = false;
            }
        }
    }

    public static void main(String[] args) {
        Graph graph = new Graph(MAX_VERTICES);

        // Vertices A (0) through I (8) from Slide 19
        for (char label = 'A'; label <= 'I'; label++) {
            graph.addVertex(label);
        }

        // Undirected edges from Slide 19
        graph.addEdge(0, 1); // A - B
        graph.addEdge(0, 2); // A - C
        graph.addEdge(0, 3); // A - D
        graph.addEdge(0, 4); // A - E
        graph.addEdge(1, 5); // B - F
        graph.addEdge(5, 7); // F - H
        graph.addEdge(3, 6); // D - G
        graph.addEdge(6, 8); // G - I

        graph.depthFirstSearch(0);
    }
}
