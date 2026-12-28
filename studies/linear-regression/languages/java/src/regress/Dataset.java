package regress;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

/**
 * A table of features and one target, stored by column.
 *
 * @param columns one array per feature
 * @param target the values to predict
 */
public record Dataset(double[][] columns, double[] target) {

    /** Thrown if a file is missing or malformed. */
    public static final class InvalidDataException extends Exception {
        private static final long serialVersionUID = 1L;

        InvalidDataException(String message) {
            super(message);
        }
    }

    /** Loads a CSV file whose last column is the target. */
    public static Dataset load(Path path) throws InvalidDataException {
        List<String> lines;
        try {
            lines = Files.readAllLines(path);
        } catch (IOException e) {
            throw new InvalidDataException("cannot read " + path);
        }
        return parse(lines);
    }

    /** Parses CSV lines whose last column is the target. */
    static Dataset parse(List<String> lines) throws InvalidDataException {
        int width = lines.isEmpty() ? 0 : lines.getFirst().split(",", -1).length;
        if (width < 2) {
            throw new InvalidDataException("expected at least two columns");
        }
        List<String> rows = lines.stream().skip(1).filter(line -> !line.isEmpty()).toList();
        if (rows.isEmpty()) {
            throw new InvalidDataException("no data rows");
        }

        double[][] columns = new double[width - 1][rows.size()];
        double[] target = new double[rows.size()];
        for (int i = 0; i < rows.size(); i++) {
            String[] fields = rows.get(i).split(",", -1);
            try {
                if (fields.length != width) {
                    throw new NumberFormatException();
                }
                for (int j = 0; j < width - 1; j++) {
                    columns[j][i] = Double.parseDouble(fields[j]);
                }
                target[i] = Double.parseDouble(fields[width - 1]);
            } catch (NumberFormatException e) {
                throw new InvalidDataException("data row " + (i + 1) + " is malformed");
            }
        }
        return new Dataset(columns, target);
    }

    public int rows() {
        return target.length;
    }

    public int features() {
        return columns.length;
    }
}
