# Algorithm

All ten languages use the algorithm described here, with scaling switched on. The
[specification](../../shared/SPEC.md) lists the exact steps. Links to code point to the original
V library.

## The model

For features *x₁ … xₖ* the prediction is

> ŷ = w₁x₁ + … + wₖxₖ + b

Training looks for the weights *w* and bias *b* with the smallest mean squared error:

> MSE = (1/n) Σ (yᵢ − ŷᵢ)²

## Gradient descent

The partial derivatives of the MSE are

> ∂MSE/∂wⱼ = −(2/n) Σ xᵢⱼ (yᵢ − ŷᵢ)  and  ∂MSE/∂b = −(2/n) Σ (yᵢ − ŷᵢ)

Each epoch computes them over all rows, then moves every coefficient a small step
against its derivative. The step size is the learning rate. The code is `train` and
`calculate_gradients` in
[linear_regression.v](../../v-regress/src/linear_regression/linear_regression.v). One epoch takes
time proportional to rows × features. The [results](results.md#training-time) agree: from
980 rows up, ten times as many rows take about ten times as long in every language.

In the original code the sum for *wⱼ* was not reset between features, so it also
contained the sums for *w₁ … wⱼ₋₁*. A test now compares each derivative with a numerical
estimate, which does not share the formula.

## The starting point

By default each weight starts at

> wⱼ = cov(xⱼ, y) / var(xⱼ)

With one feature this is the least-squares solution, so there is nothing left to train.
That is why the original one-feature result was good.

With several features the formula treats each one as if it were alone. In the sample
data the number of bedrooms has a correlation of 0.13 with size. Bigger houses cost
more, so bedrooms get credit for size and start at +4,387 dollars each. The best fit,
which accounts for size, is −229.

## Why training stalled without scaling

House sizes are in the thousands, and bedrooms are single digits. The error therefore
changes very steeply along one weight and barely at all along the others. The condition
number measures this difference: it is the ratio of the largest to the smallest
curvature.

| Three-feature data | Condition number | Largest stable learning rate |
|---|---|---|
| Raw | 2.07 × 10⁹ | 1.90 × 10⁻⁸ |
| Scaled | 2.14 | 0.717 |

The steepest direction limits the learning rate for all of them. The original value of
10⁻⁸ was already close to the limit, and with it the bedroom weight moves by less than
0.02 in 500 epochs. A higher rate would not have helped: training would diverge.

## Scaling

With `--scale`, each feature is shifted to mean 0 and divided by its standard deviation:

> zⱼ = (xⱼ − meanⱼ) / sdⱼ

Training runs on *z* with a learning rate of 0.1. The result is then converted back:

> wⱼ = wⱼ(scaled) / sdⱼ  and  b = b(scaled) − Σ wⱼ · meanⱼ

The measured effect is in [testing and evaluation](../../v-regress/docs/evaluation.md).

## R²

> R² = 1 − Σ (yᵢ − ŷᵢ)² / Σ (yᵢ − mean(y))²

It is 1 for perfect predictions and 0 for a model no better than the mean. If every
target is the same, R² is undefined and the code stores 0.

## Square root

`utils.sqrt` uses the Newton-Raphson method. From an estimate *z* it computes the next one
as (z + number / z) / 2, and stops when two estimates differ by less than 0.001. Zero
needs its own case, because the first step would divide zero by zero.
