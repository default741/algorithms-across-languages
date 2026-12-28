package regress;

import java.util.Arrays;

/**
 * A linear model trained by batch gradient descent, in the units of the original data. See
 * shared/SPEC.md.
 *
 * @param weights one weight per feature
 * @param bias the intercept
 */
public record Model(double[] weights, double bias) {

    /** How well a model fits a dataset. */
    public record Metrics(double rmse, double r2) {}

    /** Fits a model to a dataset. */
    public static Model fit(Dataset data, int epochs, double learningRate) {
        Trainer trainer = new Trainer(data, learningRate);
        for (int epoch = 0; epoch < epochs; epoch++) {
            trainer.runEpoch();
        }
        return trainer.toModel();
    }

    /** Computes RMSE and R² on a dataset. */
    public Metrics evaluate(Dataset data) {
        double meanY = mean(data.target());
        double residualSum = 0.0;
        double totalSum = 0.0;
        for (int i = 0; i < data.rows(); i++) {
            double prediction = bias;
            for (int j = 0; j < weights.length; j++) {
                prediction += data.columns()[j][i] * weights[j];
            }
            double residual = data.target()[i] - prediction;
            double distance = data.target()[i] - meanY;
            residualSum += residual * residual;
            totalSum += distance * distance;
        }
        return new Metrics(
                Math.sqrt(residualSum / data.rows()),
                totalSum == 0.0 ? 0.0 : 1.0 - residualSum / totalSum);
    }

    private static double mean(double[] values) {
        double total = 0.0;
        for (double value : values) {
            total += value;
        }
        return total / values.length;
    }

    /** Population covariance. With {@code x} equal to {@code y} it is the variance. */
    private static double covariance(double[] x, double meanX, double[] y, double meanY) {
        double total = 0.0;
        for (int i = 0; i < x.length; i++) {
            total += (x[i] - meanX) * (y[i] - meanY);
        }
        return total / x.length;
    }

    /** Holds the scaled features and the state that changes during training. */
    private static final class Trainer {
        private final double[] target;
        private final double learningRate;
        private final double[][] scaled;
        private final double[] means;
        private final double[] deviations;
        private final double[] predictions;
        private final double[] residuals;
        private final double[] weights;
        private double bias;

        Trainer(Dataset data, double learningRate) {
            this.target = data.target();
            this.learningRate = learningRate;
            scaled = new double[data.features()][data.rows()];
            means = new double[data.features()];
            deviations = new double[data.features()];
            predictions = new double[data.rows()];
            residuals = new double[data.rows()];
            weights = new double[data.features()];
            standardize(data.columns());
            start();
        }

        private void standardize(double[][] columns) {
            for (int j = 0; j < columns.length; j++) {
                double[] x = columns[j];
                double mean = mean(x);
                double deviation = Math.sqrt(covariance(x, mean, x, mean));
                // A constant feature would otherwise divide by zero.
                if (deviation == 0.0) {
                    deviation = 1.0;
                }
                for (int i = 0; i < x.length; i++) {
                    scaled[j][i] = (x[i] - mean) / deviation;
                }
                means[j] = mean;
                deviations[j] = deviation;
            }
        }

        /** Starts from each feature's own least-squares slope. */
        private void start() {
            double meanY = mean(target);
            bias = meanY;
            for (int j = 0; j < scaled.length; j++) {
                double[] z = scaled[j];
                double mean = mean(z);
                double variance = covariance(z, mean, z, mean);
                weights[j] = variance > 0.0 ? covariance(z, mean, target, meanY) / variance : 0.0;
                bias -= weights[j] * mean;
            }
        }

        void runEpoch() {
            int n = target.length;
            Arrays.fill(predictions, bias);
            for (int j = 0; j < scaled.length; j++) {
                addScaled(predictions, scaled[j], weights[j]);
            }
            for (int i = 0; i < n; i++) {
                residuals[i] = target[i] - predictions[i];
            }
            for (int j = 0; j < scaled.length; j++) {
                weights[j] -= learningRate * (-2.0 * dot(scaled[j], residuals) / n);
            }
            double total = 0.0;
            for (double residual : residuals) {
                total += residual;
            }
            bias -= learningRate * (-2.0 * total / n);
        }

        private static void addScaled(double[] sums, double[] values, double factor) {
            for (int i = 0; i < sums.length; i++) {
                sums[i] += values[i] * factor;
            }
        }

        private static double dot(double[] x, double[] y) {
            double total = 0.0;
            for (int i = 0; i < x.length; i++) {
                total += x[i] * y[i];
            }
            return total;
        }

        /** Converts the coefficients back to the units of the original features. */
        Model toModel() {
            double[] original = new double[weights.length];
            double originalBias = bias;
            for (int j = 0; j < weights.length; j++) {
                original[j] = weights[j] / deviations[j];
                originalBias -= original[j] * means[j];
            }
            return new Model(original, originalBias);
        }
    }
}
