# Design decisions

## The language comparison

**A written specification.** The steps and the order of every addition are fixed in
[SPEC.md](../../shared/SPEC.md). Without this, small differences in the arithmetic could be
mistaken for differences between languages. It paid off: all results are equal in every bit.

**A new V version next to the old library.** The library allocates new arrays in every epoch.
The specification reuses them. Changing the library would have altered the original work, so
the V program in `languages/v` is separate. Both were measured.

**CSV instead of Excel.** C and C++ cannot read Excel files with their standard libraries.

**Idiomatic code, within the rules.** Each program follows the habits of its language. C++ uses
algorithms such as `inner_product`, Ruby uses blocks, and Zig passes allocators. None was
tuned by hand, with one exception: V is also shown with an attribute that explains its result.

**Raw samples are kept.** The tables and figures are generated from them. Numbers cannot drift
apart from the measurements, and others can analyse them in their own way.

## Kept from 2023

**Structs with methods, no classes.** V has no inheritance. Behaviour is attached to
structs, and larger types are built from smaller ones: a `DataFrame` holds `Series`, and
a `LinearRegression` holds its weights as a `Series`.

**Storage by column.** Training and statistics both work on one feature at a time, so a
`DataFrame` stores columns rather than rows. The Excel reader returns rows, and
`read_ml_data` converts them once.

**A starting estimate from covariance.** By default training starts from
`cov(x, y) / var(x)` for each feature. For one feature this is already the exact
answer. For several it is only a rough start. See [algorithms](algorithms.md).

**Python for plotting.** Using Plotly avoided writing a plotting library. The cost is a
second language to install, so `--no-plot` makes it optional.

## Changed in 2026

**One folder per module.** This is the layout the V documentation describes. The module
and function names did not change.

**Scaling is optional.** Turning it on by default would change the results of existing
code. It is a field on the model, so the signature of `init_model` stays the same.

**Coefficients are always in original units.** With scaling, training works on changed
features, but the weights are converted back. Users can compare runs, and `predict`
takes ordinary data in both cases.

**Rounding only at the edges.** `predict` and `r_square` still round to three decimals.
Training and the stored weights now use full precision.

**Plot data travels in a file.** The original put every number on the command line,
which failed on Windows at 545 points. A file has no such limit, and the numbers never
pass through a shell.

**`create_plot` next to `plot_graph`.** `plot_graph` returns nothing, so it cannot
report failure to its caller. Changing that would break existing code. The new
`create_plot` returns an error, and `plot_graph` calls it and prints the problem.

**The table is built as text first.** `display` prints what `render` returns, so tests can
check the exact table.

## Bugs fixed

| # | Original behaviour | Now |
|---|---|---|
| 1 | Each gradient also included the sums of the features before it | Each gradient uses its own feature |
| 2 | Weights were rounded after every step, losing small updates | Full precision during training |
| 3 | R² described the weights before the last update | R² describes the returned weights |
| 4 | `sqrt(0)` never ended, nor did `fstd` on a constant column | Both return 0 |
| 5 | A short table or an unknown column name crashed the program | The range is limited, and unknown names are skipped |
| 6 | Table columns were as wide as the widest one before them, with a stray space at the end of rows | Each column fits its own content |
| 7 | With several features, the plotted line ignored all but the first | The line holds the others at their means, and predictions use the whole model |
| 8 | Large plots exceeded the command line limit, and failed plots ended with exit code 0 | Data goes through a file, and failure gives exit code 1 |

Two related problems were fixed in the same functions. `filter_features` could label
columns with the wrong names if they were requested in a different order. A constant
feature now gets weight 0 explicitly; before, it did so only because rounding turned an
invalid number into 0.

## Patterns that were not used

The project has one model and one data source. Interfaces for interchangeable models or
readers would add code without a second case to justify them.
