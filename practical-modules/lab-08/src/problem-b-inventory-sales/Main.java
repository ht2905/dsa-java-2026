import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.util.HashMap;
import java.util.Map;
import java.util.StringTokenizer;

/**
 * Problem B: Sell Items Without Negative Stock (DSA Lab 08 - Hashing Applications)
 *
 * Problem Summary:
 * Maintain current stock quantities for N initial items, then process Q sale
 * requests in arrival order. If an item has at least the requested quantity,
 * subtract the quantity and print the remaining stock; otherwise print
 * "REJECTED" without modifying the inventory. Unknown items have zero stock.
 *
 * Design Decisions:
 * - A HashMap<Integer, Integer> maps each item ID directly to its latest stock.
 * - getOrDefault(item, 0) checks availability without inserting entries for
 *   unknown items, keeping map size bounded by N.
 * - Checking quantity <= available before updating guarantees stock never goes
 *   negative while still allowing sales that bring remaining stock to 0.
 *
 * Complexity Analysis:
 * - Time Complexity: Expected O(N + Q), where N is the number of initial items
 *   and Q is the number of sale requests (expected O(1) per HashMap operation).
 * - Space Complexity: O(N) for storing the N initial items in the HashMap.
 */
public class Main {

    static final class Inventory {
        final Map<Integer, Integer> stock = new HashMap<>();

        void addItem(int item, int amount) {
            stock.put(item, amount);
        }

        String sell(int item, int quantity) {
            int available = stock.getOrDefault(item, 0);
            if (quantity <= available) {
                int remaining = available - quantity;
                stock.put(item, remaining);
                return Integer.toString(remaining);
            }
            return "REJECTED";
        }
    }

    public static void main(String[] args) throws IOException {
        FastScanner in = new FastScanner();
        Inventory inventory = new Inventory();

        int n = in.nextInt();
        for (int i = 0; i < n; i++) {
            int item = in.nextInt();
            int amount = in.nextInt();
            inventory.addItem(item, amount);
        }

        int q = in.nextInt();
        StringBuilder out = new StringBuilder();
        for (int i = 0; i < q; i++) {
            int item = in.nextInt();
            int quantity = in.nextInt();
            out.append(inventory.sell(item, quantity)).append('\n');
        }
        System.out.print(out);
    }

    static class FastScanner {
        private final BufferedReader reader = new BufferedReader(new InputStreamReader(System.in));
        private StringTokenizer tokenizer = new StringTokenizer("");

        String next() throws IOException {
            while (!tokenizer.hasMoreTokens()) {
                String line = reader.readLine();
                if (line == null) {
                    return null;
                }
                tokenizer = new StringTokenizer(line);
            }
            return tokenizer.nextToken();
        }

        int nextInt() throws IOException {
            return Integer.parseInt(next());
        }
    }
}
