# Architecture

The project has two parts: a comparison of ten languages, and the V library it grew from.

## Part 1: The language comparison

![Structure of the study](../images/study_architecture.svg)

| Part | Responsibility |
|---|---|
| `shared/` | The specification, the data and the expected results |
| `languages/` | Ten programs that do not depend on each other |
| `benchmark/languages.toml` | How to build, run and test each one |
| `benchmark/check.py` | Runs all tests and compares the results |
| `benchmark/run.py` | Takes all measurements and stores every sample |
| `benchmark/report.py` | Turns the samples into tables and figures |

The scripts know a language only through `languages.toml`. To add one, write the program and
describe its commands there.

Each program prints one line of JSON, so the scripts treat all ten in the same way. Each has
the same three parts:

| Part | Responsibility |
|---|---|
| Dataset | Reads and checks the CSV file, and stores it by column |
| Regression | Scales, trains, converts back and evaluates |
| Main | Reads the options, times the fits and prints the result |

The expected results come from the V library, so the new programs are tested against the
original.

## Part 2: The V library

![Modules and data flow](../images/architecture.svg)

### Modules

| Module | Responsibility | Depends on |
|---|---|---|
| `main` | Reads the options and runs each step | all modules below except `utils` |
| `read_xlsx_v` | Turns the first sheet into rows of text | V standard library |
| `visualize_table` | Turns rows of text into a bordered table | V standard library |
| `tabular` | Stores numbers by column and computes statistics | `utils` |
| `linear_regression` | Trains, predicts, scores and scales | `tabular`, `utils` |
| `py_plot` | Sends plot data to Python and reports failures | V standard library, `lr_plot.py` |
| `utils` | Sum, mean, rounding and square root | V standard library |

Dependencies point one way, with no cycles. Each module can be tested alone.

`src/evaluate` is a second program. It uses the same modules to produce the numbers
in these documents.

### What happens in a run

1. `main` reads the options.
2. `read_xlsx_v.parse` returns the rows as text.
3. `visualize_table.display` prints the header and the first ten rows.
4. `read_ml_data` converts the text to numbers, and turns rows into columns. The last
   column becomes the target.
5. `fit_model` trains the model and stores R².
6. `py_plot.create_plot` writes the plot data to a temporary JSON file, runs
   `lr_plot.py`, and deletes the file.
7. `lr_plot.py` saves the JPEG, then opens the interactive plot.

The program stops with exit code 1 if reading, training or plotting fails, and with
exit code 2 if an option is invalid.

### Main data types

```mermaid
classDiagram
    class LinearRegression {
        weights: Series
        bias: f64
        learning_rate: f64
        iterations: int
        standardize: bool
        r_square: f64
        fit_model(x, y)
        predict(x)
        score(predicted, actual)
    }
    class DataFrame {
        data: Series[]
        shape: int[]
        column_names: string[]
        get(name)
        filter_features(names)
    }
    class Series {
        data: f64[]
        shape: int[]
        series_name: string
        fmean()
        fvariance()
        fcovariance(other)
    }
    LinearRegression --> Series : weights
    DataFrame "1" *-- "many" Series : columns
```

The diagram leaves out some fields and methods.

### The boundary between V and Python

The team chose Python's Plotly library to draw the plot. The two sides share only the JSON file, whose fields match the `PlotGraph` struct in V and the
`PlotData` class in Python. Neither side calls the other's functions.

The reasons for these choices are in [design decisions](design-decisions.md).
