# Limitations and future work

## Input

- **Text becomes 0.** A cell such as `yes` is converted to 0 without a warning. For this
  reason `housing_data.csv`, which has text columns, could not be used directly.
- **Empty cells are inconsistent.** An empty cell inside a row becomes 0. If Excel leaves
  out the last cells of a row, the program stops with a message.
- **First sheet only**, and only if it is stored as `sheet1.xml`.
- **XML codes are not decoded.** A heading with `&` appears as `&amp;`.
- **No CSV files.**

## Model

- **Fixed number of steps.** Training does not stop early when it has converged.
- **Manual learning rate.** If it is too high, the program reports that training diverged
  but does not suggest a value.
- **Linear only**, with no regularization, category encoding or significance tests.
- **R² on training data.** Cross-validation exists only in the evaluation program.
- **Three-decimal helpers.** `utils.sqrt` and `Series.fstd` round their results, which
  is too coarse for very small numbers.

## Plotting

- **One feature at a time.** With several features, only the first is on the axis.
- **Python and a Chromium-based browser are needed.**

## Verification

- The tests were run on Windows 11 and Ubuntu 26.04, not on macOS.
- There is no continuous integration yet.

## Future work

In order of value:

1. Report text and empty cells as errors, with their position in the sheet.
2. Read CSV files, and turn yes/no columns into 0 and 1, so the public housing data can be
   used with its real prices.
3. Stop training when the error no longer improves.
4. Add a train/test split to the main program.
5. Run all tests automatically on Windows, Linux and macOS.
6. Solve the least-squares problem directly as an alternative to gradient descent.
