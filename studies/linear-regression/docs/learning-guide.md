# Learning guide: linear regression

This guide explains the terms behind linear regression, from basic to advanced. You need no
background in machine learning. Programming, testing and benchmarking terms are in the
[general learning guide](../../../docs/learning-guide.md).

Each entry has a short definition, a plain explanation and its use in this project. "This project"
includes the original V library in [v-regress](../v-regress/README.md).

1. [Data and files](#1-data-and-files)
2. [Statistics](#2-statistics)
3. [Linear regression](#3-linear-regression)
4. [Training](#4-training)
5. [Evaluation](#5-evaluation)

One small dataset is used throughout. It follows the rule *y = 2x + 1*:

| x | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| **y** | 3 | 5 | 7 | 9 |

## 1. Data and files

### Feature and target

**Definition:** The target is the value to predict. A feature is a value used to predict it.

**In plain words:** Features are the clues, and the target is the answer.

**In this project:** House size, bedrooms and bathrooms are features. The price is the target
and must be the last column.

### Series and DataFrame

**Definition:** A Series is one named column of numbers. A DataFrame is a table made of them.

**In plain words:** They are a column and a sheet in a spreadsheet. The names come from the
Python library pandas.

**In this project:** Both are defined in `tabular`. The `shape` of a DataFrame is its number of
rows and columns, such as `[98, 3]`.

### Column-oriented storage

**Definition:** Keeping all values of a column together, rather than all values of a row.

**In plain words:** To average house sizes, it is easier to have a list of sizes than a pile
of cards with one house each.

**In this project:** Excel stores rows and training needs columns, so `read_ml_data` converts them.

### XLSX

**Definition:** The Excel file format: a ZIP archive that contains XML files.

**In plain words:** Rename a copy to `.zip`, and you can open it and look inside.

**In this project:** `read_xlsx_v` unpacks the archive and reads the XML. See
[Reading Excel files](../v-regress/docs/excel-reading.md).

### XML and parsing

**Definition:** XML is text with nested tags. Parsing turns text into a structure that a
program can use.

**In plain words:** Parsing `<c r="A2"><v>300</v></c>` gives "cell A2 contains 300".

**In this project:** `xml.v` builds a tree of tags, in which each tag knows its parent.

### Shared strings

**Definition:** A table in an Excel file that stores each distinct text once.

**In plain words:** Instead of writing "furnished" 500 times, the file writes it once and
refers to it by number.

**In this project:** For a cell of type `s`, the reader looks up its number in this table.

## 2. Statistics

### Mean

**Definition:** The sum of the values divided by how many there are.

**In plain words:** The average.

**In this project:** `Series.fmean`. In the example, the mean of x is 2.5 and the mean of y is 6.

### Variance and standard deviation

**Definition:** Variance is the mean squared distance from the mean. Standard deviation is its
square root.

**In plain words:** They tell how spread out the values are. Standard deviation is in the same
unit as the data, which makes it easier to read.

**In this project:** `fvariance` and `fstd`. The variance of x in the example is 1.25. Both divide
by *n*, not by *n − 1*, so they are *population* values.

### Covariance

**Definition:** The mean product of two values' distances from their means.

**In plain words:** It is positive if two things tend to rise together, and negative if one falls
when the other rises.

**In this project:** `fcovariance`. In the example it is 2.5, and covariance divided by variance
gives the slope: 2.5 / 1.25 = 2.

### Correlation

**Definition:** Covariance rescaled to lie between −1 and 1.

**In plain words:** It measures how closely two things follow a straight line, whatever their
units.

**In this project:** Size and bedrooms have a correlation of 0.13. This is enough to mislead the
starting estimate, as shown in [Starting estimate](#starting-estimate).

## 3. Linear regression

### Model

**Definition:** A rule that turns features into a prediction.

**In plain words:** A recipe whose quantities are learned from examples.

**In this project:** The recipe is *prediction = weight₁ × feature₁ + … + bias*.

### Linear regression

**Definition:** Finding the straight line, or its equivalent for several features, that best fits
the data.

**In plain words:** Draw the line that passes as close as possible to all points.

**In this project:** This is the only model. For the example it finds *y = 2x + 1*.

![A fitted regression line](../v-regress/docs/images/fit_one_feature.jpeg)

### Weight and bias

**Definition:** A weight is how much the prediction changes when a feature grows by one. The bias
is the prediction when all features are zero.

**In plain words:** The weight is the slope of the line, and the bias is where it starts. Bias is
also called the *intercept*, and has nothing to do with prejudice here.

**In this project:** The one-feature data gives a weight of 9.91, so each extra square foot adds
about 9.91 dollars.

### Residual

**Definition:** The actual value minus the predicted value.

**In plain words:** How far off one prediction is, and in which direction.

**In this project:** `calculate_gradients` starts by computing one residual per row.

### MSE and RMSE

**Definition:** Mean squared error (MSE) is the mean of the squared residuals. RMSE is its square
root.

**In plain words:** Squaring makes all errors positive and makes large ones count more. RMSE is
back in the unit of the target.

**In this project:** Training lowers the MSE. The documents report RMSE: the scaled model is
typically off by 1,347 dollars.

### R²

**Definition:** The share of the target's variation that the model explains.

**In plain words:** 1 is perfect. 0 is no better than always guessing the average. A model can
also be worse than that and score below 0.

**In this project:** `score` computes it. A high R² is not proof of a good model: the original
scored 0.967 with a bedroom weight of the wrong sign.

### Least squares

**Definition:** The weights and bias with the lowest possible squared error.

**In plain words:** The best answer this kind of model can give. It can be calculated directly.

**In this project:** NumPy calculates it, and the result is used to check the V code.

## 4. Training

### Gradient

**Definition:** A list of numbers saying how fast the error changes with each coefficient.

**In plain words:** On a hillside in fog, it is the slope under your feet.

**In this project:** `calculate_gradients` returns one number per weight and one for the bias.

### Gradient descent

**Definition:** Lowering the error by repeated small steps against the gradient.

**In plain words:** Feel which way is downhill, take a step, and repeat until you reach the valley.

```mermaid
flowchart LR
    A[Start with some weights] --> B[Predict]
    B --> C[Compute residuals]
    C --> D[Compute gradient]
    D --> E[Take a small step]
    E --> B
    E --> F[Stop after the last epoch]
```

**In this project:** Two steps on the example data, from zero with a learning rate of 0.05:

| Step | Gradient (weight, bias) | New weight | New bias | MSE |
|---|---|---|---|---|
| Start | | 0 | 0 | 41 |
| 1 | −35, −12 | 1.75 | 0.6 | 1.129 |
| 2 | −5.75, −2.05 | 2.038 | 0.703 | 0.043 |

*Batch* gradient descent uses all rows in every step, as this project does.

### Learning rate

**Definition:** The number that the gradient is multiplied by to get the size of a step.

**In plain words:** With tiny steps you hardly move. With huge ones you jump across the valley
and may land higher than you started.

**In this project:** 0.00000001 without scaling and 0.1 with it.

### Epoch

**Definition:** One pass over all the training data.

**In plain words:** One round of practice with every example.

**In this project:** With batch gradient descent, one epoch is one step. The default is 500.

### Divergence

**Definition:** Training in which the error grows instead of shrinking.

**In plain words:** Each jump across the valley lands higher than the last.

**In this project:** The program detects results that are no longer finite and suggests a smaller
learning rate or `--scale`.

### Starting estimate

**Definition:** The weights and bias before the first step.

**In plain words:** Where on the hillside you begin.

**In this project:** Each weight starts at covariance / variance. This is exact for one feature. With
several, bedrooms get credit for the fact that larger houses have more of them, and
start at +4,387 dollars. The best value is −229. `--zero-init` starts from zero instead.

### Feature scaling

**Definition:** Bringing features to a similar range. *Standardization* does this by subtracting the
mean and dividing by the standard deviation.

**In plain words:** Size runs into thousands and bedrooms from 2 to 5. After scaling, both are mostly
between −2 and 2, so one step size suits both.

**In this project:** `--scale` switches it on. The weights are converted back afterwards, so they
still mean dollars per square foot.

### Condition number

**Definition:** The ratio between the largest and the smallest curvature of the error.

**In plain words:** Near 1, the valley is a round bowl, and every step leads to the bottom. If it is
large, the valley is a long, narrow canyon. The steps must be small enough for the steep
walls, so progress along the flat floor is extremely slow.

**In this project:** It is about 2,070,000,000 for the raw three-feature data and 2.14 after scaling.
This is why scaling helps so much:

![Training error with and without scaling](../v-regress/docs/images/convergence.svg)

### Newton-Raphson method

**Definition:** A way to solve an equation by improving a guess repeatedly.

**In plain words:** For the square root of 2, take a guess, then average it with 2 divided by the
guess. From 1.5 this gives 1.4167 and then 1.4142.

**In this project:** `utils.sqrt` uses it.

## 5. Evaluation

### Numerical gradient check

**Definition:** Comparing a gradient formula with an estimate made by changing each value slightly.

**In plain words:** To check a slope, take one tiny step each way and measure the height
difference.

**In this project:** This test finds the original gradient bug.

### Overfitting

**Definition:** Fitting the training data so closely that predictions on new data get worse.

**In plain words:** Memorising the answers instead of understanding the subject.

**In this project:** A linear model with three features and 98 rows has little room to overfit.
Cross-validation checks this.

### Cross-validation

**Definition:** Splitting the data into parts, called folds, and predicting each part with a model
trained on the others.

**In plain words:** Every row gets a turn as an exam question the model has not seen.

**In this project:** There are five folds. The scaled three-feature model has an RMSE of 1,428 dollars
in cross-validation and 1,347 on its training data. The small gap suggests little
overfitting.

## Where to go next

- [Algorithm](reports/algorithm.md) has the formulas behind sections 3 and 4.
- [Language comparison](reports/language-comparison.md) shows what each language does well.
- The [whitepaper](whitepaper.md) tells the whole story.
