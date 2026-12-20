import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.StringTokenizer;

/**
 * Problem D: Find Devices Still Online (DSA Lab 08 - Hashing Applications)
 *
 * Problem Summary:
 * Given N pings (time, device) in nondecreasing timestamp order and a final
 * observation time T, determine which distinct devices are online at time T.
 * A device is online if and only if its latest ping time is strictly greater
 * than T - 10. Print the count followed by the sorted online device IDs on one
 * line (or just "0" if none are online).
 *
 * Design Decisions:
 * - A HashMap<Integer, Integer> keeps only the latest ping timestamp per device
 *   ID. Since input times are nondecreasing, put(device, time) always stores
 *   the most recent ping and avoids counting repeated pings from one device.
 * - Strict comparison (entry.getValue() > t - 10) enforces that pings exactly
 *   10 time units old are excluded.
 * - Qualifying IDs are sorted numerically because HashMap iteration order is
 *   unspecified.
 *
 * Complexity Analysis:
 * - Time Complexity: Expected O(N + K log(K + 1)), where N is the number of
 *   pings and K is the number of online devices (U <= N distinct devices
 *   scanned in O(U), plus O(K log(K + 1)) to sort the K online IDs).
 * - Space Complexity: O(U + K) = O(N) for the map and online list.
 */
public class Main {

    static final int ONLINE_WINDOW = 10;

    static final class Presence {
        final Map<Integer, Integer> lastSeen = new HashMap<>();

        void ping(int time, int device) {
            lastSeen.put(device, time);
        }

        List<Integer> onlineAt(int t) {
            int cutoff = t - ONLINE_WINDOW;
            List<Integer> online = new ArrayList<>();
            for (Map.Entry<Integer, Integer> entry : lastSeen.entrySet()) {
                if (entry.getValue() > cutoff) {
                    online.add(entry.getKey());
                }
            }
            Collections.sort(online);
            return online;
        }
    }

    public static void main(String[] args) throws IOException {
        FastScanner in = new FastScanner();
        Presence presence = new Presence();

        int n = in.nextInt();
        for (int i = 0; i < n; i++) {
            int time = in.nextInt();
            int device = in.nextInt();
            presence.ping(time, device);
        }

        int finalTime = in.nextInt();
        List<Integer> online = presence.onlineAt(finalTime);

        StringBuilder out = new StringBuilder();
        out.append(online.size());
        for (int device : online) {
            out.append(' ').append(device);
        }
        out.append('\n');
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
