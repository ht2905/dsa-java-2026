import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.util.StringTokenizer;

/**
 * Problem A: Move a Few Database Buckets (DSA Lab 08 - Hashing Applications)
 *
 * Problem Summary:
 * Six fixed database buckets (0..5) hold records mapped by recordID % 6.
 * Database A owns buckets {0, 2, 4} and Database B owns buckets {1, 3, 5}.
 * Choose one bucket from A and one bucket from B to transfer to Database C
 * so the total number of moved records is minimized (breaking ties by smaller
 * bucket number). Print the two chosen buckets in increasing bucket-number
 * order along with their counts, followed by "MOVED <total>".
 *
 * Design Decisions:
 * - Because the hash function recordID % 6 maps every ID into a fixed range of
 *   6 buckets, a 6-element int[] counter array is sufficient — no need to store
 *   individual record IDs.
 * - Bucket counting and per-owner selection are separated into helper methods
 *   so each owner independently picks its minimum-count bucket (preventing the
 *   mistake of picking two globally smallest buckets from the same owner).
 *
 * Complexity Analysis:
 * - Time Complexity: O(N), where N is the number of record IDs. Counting visits
 *   each ID once; comparing 3 buckets per owner and ordering 2 buckets is O(1).
 * - Space Complexity: O(N) to hold the input IDs array (or O(1) auxiliary space
 *   beyond the input array for the 6 bucket counters).
 */
public class Main {

    static final int NUM_BUCKETS = 6;
    static final int[] A_BUCKETS = {0, 2, 4};
    static final int[] B_BUCKETS = {1, 3, 5};

    static int[] countBuckets(int[] ids) {
        int[] counts = new int[NUM_BUCKETS];
        for (int id : ids) {
            counts[id % NUM_BUCKETS]++;
        }
        return counts;
    }

    static int chooseBucket(int[] counts, int[] owned) {
        int bestBucket = owned[0];
        for (int i = 1; i < owned.length; i++) {
            int candidate = owned[i];
            // Strict '<' preserves the smaller bucket number on ties because owned[] is sorted
            if (counts[candidate] < counts[bestBucket]
                    || (counts[candidate] == counts[bestBucket] && candidate < bestBucket)) {
                bestBucket = candidate;
            }
        }
        return bestBucket;
    }

    public static void main(String[] args) throws IOException {
        FastScanner in = new FastScanner();
        int n = in.nextInt();
        int[] ids = new int[n];
        for (int i = 0; i < n; i++) {
            ids[i] = in.nextInt();
        }

        int[] counts = countBuckets(ids);
        int chosenA = chooseBucket(counts, A_BUCKETS);
        int chosenB = chooseBucket(counts, B_BUCKETS);

        int first = Math.min(chosenA, chosenB);
        int second = Math.max(chosenA, chosenB);
        int totalMoved = counts[first] + counts[second];

        StringBuilder out = new StringBuilder();
        out.append(first).append(' ').append(counts[first]).append('\n');
        out.append(second).append(' ').append(counts[second]).append('\n');
        out.append("MOVED ").append(totalMoved).append('\n');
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
