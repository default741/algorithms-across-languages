# Limitations and future work

## The language comparison

- **One machine.** All times come from one laptop, with Linux in a virtual machine. Close
  results, such as those of Java, C and Odin, could change places elsewhere.
- **One task.** The program loops over arrays of numbers. It says little about text, networks,
  parallel code or large programs.
- **One version per language**, written with AI assistance. An expert may find a faster one.
- **Repeated data.** The larger files repeat the same 98 rows.
- **No numerical libraries.** The study compares languages, not the tools that people would use
  for machine learning in them.
- **Subjective parts.** Ease of development, tools and ecosystem are opinions.
- **A moment in time.** V, Zig and Odin change quickly.

## The original V library

### Input

- **Text becomes 0.** A cell such as `yes` is converted to 0 without a warning. For this
  reason `housing_data.csv`, which has text columns, could not be used directly.
- **Empty cells are inconsistent.** An empty cell inside a row becomes 0. If Excel leaves
  out the last cells of a row, the program stops with a message.
- **First sheet only**, and only if it is stored as `sheet1.xml`.
- **XML codes are not decoded.** A heading with `&` appears as `&amp;`.
- **No CSV files.**

### Model

- **Fixed number of steps.** Training does not stop early when it has converged.
- **Manual learning rate.** If it is too high, the program reports that training diverged
  but does not suggest a value.
- **Linear only**, with no regularization, category encoding or significance tests.
- **R² on training data.** Cross-validation exists only in the evaluation program.
- **Three-decimal helpers.** `utils.sqrt` and `Series.fstd` round their results, which
  is too coarse for very small numbers.

### Plotting

- **One feature at a time.** With several features, only the first is on the axis.
- **Python and a Chromium-based browser are needed.**

### Verification

- The tests were run on Windows 11 and Ubuntu 26.04, not on macOS.
- There is no continuous integration yet.

## Future work

For the comparison:

1. Repeat the benchmark on another machine, without a virtual machine.
2. Add versions with numerical libraries, such as NumPy, to show what they gain.
3. Repeat it with several threads.
4. Follow V's development, to see whether safe array access becomes faster.

For the V library:

1. Report text and empty cells as errors, with their position in the sheet.
2. Read CSV files, and turn yes/no columns into 0 and 1, so the public housing data can be
   used with its real prices.
3. Stop training when the error no longer improves.
4. Add a train/test split to the main program.
5. Run all tests automatically on Windows, Linux and macOS.
6. Solve the least-squares problem directly as an alternative to gradient descent.
