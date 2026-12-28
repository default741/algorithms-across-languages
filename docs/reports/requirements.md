# Requirements

These requirements come from the 2023 [slides](../coursework/README.md). Slide 2 lists
the plan, and slides 3 and 4 list what was delivered.

## Original goals

| Goal | Status | Where |
|---|---|---|
| Read data from an Excel file | Met | [Excel reading](excel-reading.md) |
| Give the slope and intercept | Met | `LinearRegression.weights` and `bias` |
| Plot the regression line | Met. The original needed fixes to run in 2026 | `py_plot`, `lr_plot.py` |
| Simple linear regression | Met, and extended to several features | [Algorithms](algorithms.md) |
| Save the model as a binary file for Python | Not built. The program sends its results to a Python script instead | [Design decisions](design-decisions.md) |

The plan also set constraints: use only functions and structs, and work on Excel data.
Both still hold.

## Added during the 2023 project

- Several features and one target
- A `DataFrame` type and a table preview
- R² as a measure of fit
- Saving the plot as a JPEG

## Added in 2026

| Requirement | How it is checked |
|---|---|
| Training can reach the least-squares solution | Comparison with NumPy in [testing and evaluation](testing-and-evaluation.md) |
| The program can be configured without editing the source | Tests of the command line options |
| Failures give a message and a non-zero exit code | Tests, and runs with a missing file and a missing Python |
| Existing function names and default settings keep working | Comparison with the original output |

## The language comparison

| Requirement | How it is checked |
|---|---|
| Ten languages, using only their standard libraries | The programs in [languages](../../languages/README.md) |
| Same data, steps, settings and number type | One [specification](../../shared/SPEC.md) |
| Results agree within a relative 10⁻⁹ before any timing | `check.py`, and again in `run.py` at every data size |
| Tests in every implementation | `check.py` runs them all |
| One script reproduces every measurement | `run.py` |
| Median and spread from repeated runs after warm-up | [Benchmark method](benchmark-method.md) |
