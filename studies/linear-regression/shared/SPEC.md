# Specification for every implementation

All ten programs do the same work in the same order. The arithmetic follows the
`--scale` mode of the original V library in `v-regress/src/linear_regression`.

## Command line

```text
regress DATA.csv [EPOCHS] [LEARNING_RATE] [WARMUP] [REPEATS]
```

Defaults: 500 epochs, learning rate 0.1, 0 warm-up fits, 1 repeat.

The program reads the file once. It then runs `WARMUP` fits without recording their
times, followed by `REPEATS` fits, each timed with a monotonic clock. It prints one line
of JSON:

```json
{"rows":98,"features":3,"weights":[...],"bias":...,"rmse":...,"r2":...,"train_ns":[...]}
```

Numbers are printed with enough digits to read back the same 64-bit value. The model
printed is the one from the last fit.

## Input

A CSV file with one header line, then one row per line. Every value is a decimal number.
There are no quotes. The last column is the target, and the others are features.

These are errors: a missing file, fewer than two columns, no data rows, a row with the
wrong number of values, and text that is not a number. The program prints a message to
standard error and exits with status 1.

## The fit (the timed part)

All numbers are 64-bit floating point. All data is stored by column. Let *n* be the
number of rows. Every sum starts at 0.0 and adds the rows in order.

1. **Measure each feature.** mean = Σx / n. variance = Σ(x − mean)² / n.
   deviation = √variance, or 1 if the variance is 0.
2. **Scale each feature** into a new array: z = (x − mean) / deviation.
3. **Start.** bias = mean of y. For each feature in order:
   - m = Σz / n
   - v = Σ(z − m)(z − m) / n
   - c = Σ(z − m)(y − mean of y) / n
   - weight = c / v, or 0 if v is 0
   - bias = bias − weight × m
4. **Train** for a fixed number of epochs. There is no early stopping. In each epoch:
   1. prediction = bias for every row. Then, for each feature in order, add z × weight.
   2. residual = y − prediction.
   3. For each feature: gradient = −2 × Σ(z × residual) / n.
      Then weight = weight − rate × gradient.
   4. bias = bias − rate × (−2 × Σresidual / n).
5. **Convert back.** For each feature in order: weight = weight / deviation, then
   bias = bias − weight × mean.

The arrays for scaled features, predictions and residuals are allocated once per fit and
reused in every epoch.

## After the fit (not timed)

Predictions use the converted weights and the original features, adding in the same order
as in step 4.1.

- RMSE = √(Σ(y − prediction)² / n)
- R² = 1 − Σ(y − prediction)² / Σ(y − mean of y)², or 0 if all targets are equal

## Rules

- Standard library only, one thread.
- No compiler option or function that changes the order or precision of the arithmetic.
  This rules out fast-math modes, fused multiply-add, and the built-in `sum` of Python and
  Ruby, which corrects rounding errors and so does extra work.
- Code should be idiomatic within these limits.

## Required tests

1. The shared CSV loads as 98 rows and 3 features, with the right first and last values.
2. Each kind of input error is reported.
3. Data that follows y = 2a − 3b + 5 exactly gives back those coefficients.
4. A constant feature gets weight 0.
5. The shared CSV gives the values in [expected.json](expected.json).
