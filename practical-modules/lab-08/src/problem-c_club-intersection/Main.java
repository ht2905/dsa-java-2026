import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.StringTokenizer;

/**
 * Problem C: Find Students in Both Clubs (DSA Lab 08 - Hashing Applications)
 *
 * Problem Summary:
 * Given two lists of student IDs (length N and length M, possibly containing
 * duplicates), find the distinct student IDs that appear in both lists. Print
 * the count of shared IDs followed by those IDs in increasing numerical order
 * on a single line (or just "0" if none are shared).
 *
 * Design Decisions:
 * - Converting each list into a HashSet deduplicates IDs automatically and
 *   provides expected O(1) membership lookups for the intersection.
 * - Because HashSet does not guarantee sorted iteration order, matching IDs
 *   are collected into an ArrayList and sorted numerically before output.
 *
 * Complexity Analysis:
 * - Time Complexity: Expected O(N + M + K log(K + 1)), where K is the number of
 *   distinct shared IDs (O(N + M) for set construction and intersection, plus
 *   O(K log(K + 1)) to sort the shared IDs).
 * - Space Complexity: O(N + M) for the two sets and the result list.
 */
public class Main {

    static Set<Integer> members(int[] ids) {
        Set<Integer> set = new HashSet<>();
        for (int id : ids) {
            set.add(id);
        }
        return set;
    }

    static List<Integer> shared(Set<Integer> first, Set<Integer> second) {
        List<Integer> answer = new ArrayList<>();
        for (int id : first) {
            if (second.contains(id)) {
                answer.add(id);
            }
        }
        Collections.sort(answer);
        return answer;
    }

    public static void main(String[] args) throws IOException {
        FastScanner in = new FastScanner();
        int n = in.nextInt();
        int m = in.nextInt();

        int[] clubOne = new int[n];
        for (int i = 0; i < n; i++) {
            clubOne[i] = in.nextInt();
        }

        int[] clubTwo = new int[m];
        for (int i = 0; i < m; i++) {
            clubTwo[i] = in.nextInt();
        }

        List<Integer> common = shared(members(clubOne), members(clubTwo));

        StringBuilder out = new StringBuilder();
        out.append(common.size());
        for (int id : common) {
            out.append(' ').append(id);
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
