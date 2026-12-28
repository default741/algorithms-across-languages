package regress;

import java.nio.file.Path;
import java.util.Arrays;

/** Command line program; see shared/SPEC.md. */
public final class Main {

    private Main() {}

    public static void main(String[] args) {
        if (args.length < 1 || args.length > 5) {
            fail("usage: regress DATA.csv [EPOCHS] [LEARNING_RATE] [WARMUP] [REPEATS]");
        }
        try {
            run(args);
        } catch (Dataset.InvalidDataException | IllegalArgumentException e) {
            fail(e.getMessage());
        }
    }

    private static void run(String[] args) throws Dataset.InvalidDataException {
        int epochs = args.length > 1 ? Integer.parseInt(args[1]) : 500;
        double learningRate = args.length > 2 ? Double.parseDouble(args[2]) : 0.1;
        int warmup = args.length > 3 ? Integer.parseInt(args[3]) : 0;
        int repeats = args.length > 4 ? Integer.parseInt(args[4]) : 1;
        if (epochs < 0 || !(learningRate > 0.0) || warmup < 0 || repeats < 1) {
            throw new IllegalArgumentException("invalid option value");
        }

        Dataset data = Dataset.load(Path.of(args[0]));
        Model model = null;
        long[] times = new long[repeats];
        for (int i = -warmup; i < repeats; i++) {
            long start = System.nanoTime();
            model = Model.fit(data, epochs, learningRate);
            long elapsed = System.nanoTime() - start;
            if (i >= 0) {
                times[i] = elapsed;
            }
        }

        Model.Metrics metrics = model.evaluate(data);
        // Java prints the shortest text that reads back as the same double.
        System.out.println(
                "{\"rows\":" + data.rows()
                        + ",\"features\":" + data.features()
                        + ",\"weights\":" + Arrays.toString(model.weights())
                        + ",\"bias\":" + model.bias()
                        + ",\"rmse\":" + metrics.rmse()
                        + ",\"r2\":" + metrics.r2()
                        + ",\"train_ns\":" + Arrays.toString(times)
                        + "}");
    }

    private static void fail(String message) {
        System.err.println(message);
        System.exit(1);
    }
}
