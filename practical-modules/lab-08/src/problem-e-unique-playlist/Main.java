import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.util.HashMap;
import java.util.Map;
import java.util.StringTokenizer;

/**
 * Problem E: Find a Playlist Without Repeated Songs (DSA Lab 08 - Hashing Applications)
 *
 * Problem Summary:
 * Given a playlist of N song IDs, find the longest contiguous segment with no
 * repeated song IDs. Break ties in length by choosing the earliest starting
 * position. Print "length start end" using 1-based positions.
 *
 * Design Decisions:
 * - A sliding window [left..right] paired with a HashMap<Integer, Integer>
 *   storing each song's most recent 0-based index lets left jump directly past
 *   an in-window duplicate without rescanning intermediate elements.
 * - Checking (previous != null && previous >= left) ensures left never moves
 *   backward when encountering a stale occurrence outside the current window.
 * - Updating best strictly on (windowLength > best.length()) preserves the
 *   earliest starting position when multiple segments tie for maximum length.
 *
 * Complexity Analysis:
 * - Time Complexity: Expected O(N), where N is the playlist length — each song
 *   performs a constant number of expected O(1) HashMap lookups/updates, and
 *   both left and right advance monotonically.
 * - Space Complexity: O(N) for the input array and O(U) for the HashMap, where
 *   U <= N is the number of distinct song IDs.
 */
public class Main {

    record Segment(int length, int start, int end) {}

    static Segment longest(int[] songs) {
        Map<Integer, Integer> last = new HashMap<>();
        int left = 0;
        Segment best = new Segment(0, 0, 0);

        for (int right = 0; right < songs.length; right++) {
            int song = songs[right];
            Integer previous = last.get(song);
            if (previous != null && previous >= left) {
                left = previous + 1;
            }
            last.put(song, right);

            int windowLength = right - left + 1;
            if (windowLength > best.length()) {
                best = new Segment(windowLength, left + 1, right + 1);
            }
        }
        return best;
    }

    public static void main(String[] args) throws IOException {
        FastScanner in = new FastScanner();
        int n = in.nextInt();
        int[] songs = new int[n];
        for (int i = 0; i < n; i++) {
            songs[i] = in.nextInt();
        }

        Segment best = longest(songs);
        System.out.println(best.length() + " " + best.start() + " " + best.end());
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
