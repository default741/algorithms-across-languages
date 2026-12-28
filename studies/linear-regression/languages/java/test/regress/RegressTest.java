package regress;

import java.nio.file.Path;
import java.util.List;

/**
 * Tests; run from the languages/java folder. The Java standard library has no test framework, so
 * this is a plain program.
 */
public final class RegressTest {
    private static final Path SHARED_CSV = Path.of("../../shared/housing.csv");
    private static int failures = 0;

    private RegressTest() {}

    public static void main(String[] args) throws Exception {
        loadsTheSharedCsv();
        reportsInputErrors();
        recoversExactCoefficients();
        givesAConstantFeatureNoWeight();
        matchesTheExpectedResults();
        System.out.println(failures == 0 ? "5 tests passed" : "tests FAILED");
        System.exit(failures == 0 ? 0 : 1);
    }

    private static void check(boolean condition, String what) {
        if (!condition) {
            System.err.println("failed: " + what);
            failures++;
        }
    }

    private static void checkClose(double actual, double expected, double tolerance) {
        check(
                Math.abs(actual - expected) <= tolerance * Math.max(1.0, Math.abs(expected)),
                actual + " is not close to " + expected);
    }

    private static void loadsTheSharedCsv() throws Exception {
        Dataset data = Dataset.load(SHARED_CSV);
        check(data.rows() == 98 && data.features() == 3, "size of the shared data");
        check(data.columns()[0][0] == 7420, "first feature value");
        check(data.target()[97] == 78653, "last target value");
    }

    private static void reportsInputErrors() {
        try {
            Dataset.load(Path.of("no_such_file.csv"));
            check(false, "a missing file was accepted");
        } catch (Dataset.InvalidDataException expected) {
            // This is the wanted outcome.
        }
        List<List<String>> invalid =
                List.of(
                        List.of(),
                        List.of("a", "1"),
                        List.of("a,y"),
                        List.of("a,y", "1"),
                        List.of("a,y", "1,2,3"),
                        List.of("a,y", "1,x"),
                        List.of("a,y", ",2"));
        for (List<String> lines : invalid) {
            try {
                Dataset.parse(lines);
                check(false, "accepted " + lines);
            } catch (Dataset.InvalidDataException expected) {
                // This is the wanted outcome.
            }
        }
    }

    private static void recoversExactCoefficients() {
        double[] a = {100, 200, 300, 400, 500, 600};
        double[] b = {1, 3, 2, 5, 4, 6};
        double[] y = new double[a.length];
        for (int i = 0; i < y.length; i++) {
            y[i] = 2 * a[i] - 3 * b[i] + 5;
        }
        Model model = Model.fit(new Dataset(new double[][] {a, b}, y), 5000, 0.1);
        checkClose(model.weights()[0], 2, 1e-6);
        checkClose(model.weights()[1], -3, 1e-4);
        checkClose(model.bias(), 5, 1e-4);
    }

    private static void givesAConstantFeatureNoWeight() {
        Dataset data = new Dataset(new double[][] {{5, 5, 5}}, new double[] {1, 2, 3});
        Model model = Model.fit(data, 10, 0.1);
        check(model.weights()[0] == 0 && model.bias() == 2, "constant feature");
    }

    private static void matchesTheExpectedResults() throws Exception {
        Dataset data = Dataset.load(SHARED_CSV);
        Model model = Model.fit(data, 500, 0.1);
        double[] expected = {9.924387664833544, -228.53901115066864, 179.89452579813727};
        for (int j = 0; j < expected.length; j++) {
            checkClose(model.weights()[j], expected[j], 1e-9);
        }
        checkClose(model.bias(), 13645.318609406651, 1e-9);
        checkClose(model.evaluate(data).r2(), 0.995940, 1e-6);
    }
}
