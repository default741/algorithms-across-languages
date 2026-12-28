# Testing and evaluation

## The ten languages

Every implementation has the same five kinds of test:

1. The shared CSV loads with the right size and values.
2. A missing file and seven kinds of malformed input are rejected.
3. Data that follows y = 2a − 3b + 5 gives back these coefficients.
4. A constant feature gets weight 0.
5. The shared data gives the expected results, within a relative 10⁻⁹.

`benchmark/check.py` runs them all. It then runs each program on the shared data, compares the
models bit by bit, and checks that a missing file gives exit status 1. The C and C++ tests are
built with sanitizers that report memory errors, and the test tools of Zig and Odin report
memory leaks.

All tests pass, and all ten models are identical in every bit. The benchmark repeats the
comparison at four data sizes and with every extra setting. The measurements are in
[results](results.md).

## The original V library

The rest of this report covers the library in `src`.

### Environment

Windows 11, V 0.5.3, Python 3.12, Plotly 7.3.0 and Kaleido 1.5.2. The V tests were also
run on the weekly build of 10 December 2026, and with V 0.5.3 on Ubuntu 26.04. macOS was not
tested.

### Tests

There are 39 V tests and 7 Python test cases. The original had none.

| Area | V tests | What they cover |
|---|---|---|
| `linear_regression` | 8 | Exact solutions, gradients, scaling, scoring, constant data |
| `tabular` | 7 | Shapes, statistics, selecting columns |
| `read_xlsx_v` | 8 | Sample files, cell references, dates, XML, missing parts |
| `main` | 5 | Options, splitting the data, the plotted line |
| `utils` | 4 | Sum, mean, rounding, square root |
| `visualize_table` | 4 | Exact layout, ranges, short rows |
| `py_plot` | 3 | Parameters, JSON, failure |
| `lr_plot.py` | 7 in Python | Arguments, traces, saving the image |

To check that the tests detect the original bugs, six of them were put back one at a
time in a copy of the code: bugs 1, 2, 4 and 6, and both parts of bug 5 in
[this list](design-decisions.md#bugs-fixed). The tests failed each time, as they should.

### Comparison with the original

The original code was built with V 0.4.3, the release from November 2023. Its output is
saved in [original_output.txt](../results/original_output.txt).

| Data | Value | Original | Current, default settings | Reason for the difference |
|---|---|---|---|---|
| One feature | Weight | 9.914 | 9.913508 | No longer rounded |
| | Bias | 3699.686 | 3700.496716 | Was computed from the rounded weight |
| | R² | 0.974 | 0.974 | None |
| Three features | Weights | 9.9, 4387.197, 2520.224 | 9.900150, 4387.199481, 2520.230699 | Rounding, and the gradient bug |
| | Bias | −5803.171 | −5803.336488 | Was computed from rounded weights |
| | R² | 0.967 | 0.967 | None |

The upgrade from V 0.4.3 to 0.5.3 caused one difference in reading files. The newer ZIP
library reports an error for a missing part, where the older one returned nothing. The
reader now treats the shared texts and styles as optional, as it did in effect before,
and a test covers this.

The table layout and the plot also changed, as described in
[design decisions](design-decisions.md#bugs-fixed). The fixes alone hardly change the fit.
Scaling does.

### Fit

500 epochs each. RMSE is in dollars. The full data is in
[final_fits.csv](../results/final_fits.csv).

| Data | Setup | R² | RMSE | Cross-validated R² | Cross-validated RMSE |
|---|---|---|---|---|---|
| One feature, 28 rows | Raw, estimated start | 0.9745 | 1,296 | 0.9712 | 1,378 |
| | Raw, zero start | 0.9342 | 2,080 | 0.9320 | 2,115 |
| | Scaled, either start | 0.9745 | 1,296 | 0.9712 | 1,378 |
| Three features, 98 rows | Raw, estimated start | 0.9671 | 3,834 | 0.9394 | 5,206 |
| | Raw, zero start | 0.9622 | 4,109 | 0.9606 | 4,193 |
| | Scaled, either start | 0.9959 | 1,347 | 0.9954 | 1,428 |

Cross-validation uses five folds. Row *i* belongs to fold *i* mod 5. The model is trained
five times, each time predicting the fold it has not seen, and the scores are computed
over all of these predictions.

On three features, scaling lowers the training RMSE by 65%, from 3,834 to 1,347.

![Training error by epoch for three setups](../images/convergence.svg)

*Three-feature data, first 50 epochs. After three epochs the raw runs improve by less than
one dollar.
The scaled run starts from zero and is within a dollar of the best possible RMSE by
epoch 50.*

### Check against NumPy

[check_reference.py](../../scripts/check_reference.py) solves the same problem directly
with `numpy.linalg.lstsq`. Every scaled fit matches it with a relative error below
10⁻⁷ in every coefficient. A difference that small is consistent with the six
decimals stored in the CSV file.

### What the results do not show

- **The prices are not market data.** The features of the three-feature file match the
  first 98 rows of a public housing dataset, but the prices do not. How they were made was
  not recorded. A nearly perfect linear fit suggests they were generated from a
  linear rule.
- **The coefficients are not causes.** The bedroom weight of −229 is small next to
  the RMSE of 1,347. No significance test was done.
- **The samples are small**, with 28 and 98 rows.
- **Speed was not measured.**
