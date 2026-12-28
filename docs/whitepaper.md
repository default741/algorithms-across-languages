# v-regress: Linear Regression from Scratch in V

**Abde Manaaf Ghadiali, Gehna Ahuja, Venkatesh Shanmugam and Vikra Krishnasamy**

*This work began in autumn 2023 as a team project for Advanced Software Paradigms
(CSCI 6221), a graduate course at George Washington University. The code was revised and
evaluated in December 2026, with AI assistance from Claude.*

## Abstract

v-regress is a small linear regression library and command line program written in V, a
young compiled language. It reads an Excel file, stores the data in its own table types,
fits one or more features by gradient descent, and plots the result through Python.
A review of the original code found that its good-looking scores came from the starting
estimate, not from training. On data with three features, training barely changed the
model, and a test against an exact solution showed coefficients with the wrong sign.
Correcting the code and adding feature scaling solved this. The model now matches the
exact least-squares solution to within one part in ten million, and its training error
falls by 65%. The paper describes the design, the programming paradigms it uses, and
what the evaluation can and cannot show.

## 1. Problem

Linear regression predicts a number, such as a house price, from other numbers, such as
size. It is a standard first model in machine learning, and mature libraries exist for it
in Python and R.

V has far fewer such tools. The V Scientific Library offers linear regression among other
models [9], but the aim here was to learn by building. The question was what it takes to
create one useful model in V from start to finish: read files, hold the data, train,
score and plot. The team set two limits. The code would use only functions and structs,
and its input would be Excel data.

## 2. Approach

The model predicts a target as a weighted sum of the features plus a constant, called the
bias:

> ŷ = w₁x₁ + … + wₖxₖ + b

Training looks for the weights and bias with the smallest mean squared error (MSE), using
**batch gradient descent**. Each step computes how the error changes with every
coefficient, over all rows, and moves each one a little in the direction that lowers it.
One step over the data is an epoch, and the size of the step is set by the learning rate.

Two choices matter for the results in section 5.

- **Starting point.** By default each weight starts at cov(x, y) / var(x). This is the
  exact answer for a single feature, but only a rough guess for several, because it treats
  each feature as if it were alone.
- **Scaling.** Features can be shifted to mean 0 and divided by their standard deviation
  before training. The final weights are converted back to the original units. This option
  was added in 2026.

## 3. Design and implementation

![Modules and data flow](images/architecture.svg)

*Figure 1. Modules and data flow.*

The program has seven V modules and one Python script. `main` runs the steps, and no
other module depends on it.

- **Reading.** An `.xlsx` file is a ZIP archive of XML files, as defined by the Office
  Open XML standard [1]. The `read_xlsx_v` module unpacks it and parses the XML. It is
  adapted from an open source project [2] and is not the team's own work.
- **Storing.** `tabular` provides a `Series` for one column and a `DataFrame` for several.
  They compute the mean, variance and covariance.
- **Training.** `linear_regression` holds the model, the training loop, the score and the
  scaling. Its core is short:

```v
for _ in 0 .. lr_model.iterations {
	dw, db := calculate_gradients(x, y, lr_model.raw_predictions(x))
	for idx in 0 .. lr_model.num_features {
		lr_model.weights.data[idx] -= lr_model.learning_rate * dw[idx]
	}
	lr_model.bias -= lr_model.learning_rate * db
}
```

- **Showing.** `visualize_table` prints a preview in the terminal. `py_plot` writes the
  points and the line to a JSON file and runs a Python script, which draws them with
  Plotly [3] and saves the image with Kaleido [4].

![Plot of the one-feature sample data](images/fit_one_feature.jpeg)

*Figure 2. The program's plot for the one-feature data.*

### Problems found in the original code

The 2026 review found eight bugs. Three affected training:

1. The gradient for each feature also included the sums of the features before it.
2. Weights were rounded to three decimals after every step, which discarded small updates.
3. The score described the weights before the last update, not the final ones.

The others caused an endless loop for the square root of zero, crashes on small tables, a
misaligned table, a plot line that ignored all but one feature, and a silent failure when
a plot had many points. All eight are fixed. The names and signatures of the existing
public functions did not change.

## 4. Software paradigms

The course compares ways of organising programs. This project combines several.

| Paradigm | How it appears |
|---|---|
| **Procedural** | The program is a sequence of steps, and training is a loop that updates state |
| **Modular** | Each module has one task, a small public interface and no circular dependencies |
| **Data types with methods** | Structs have methods but no inheritance. The XML parser embeds a general `Parser` struct to reuse it |
| **Functional** | Lists are processed with `filter` and `map`. The XML parser takes functions as arguments to decide where to stop |
| **Explicit state and errors** | Variables cannot change unless marked `mut`. Functions that can fail return a result type (`!T`), and the caller must handle the error |
| **Two languages** | V does the computation, Python the drawing, with a JSON file between them |

V's rules shape this design. Its documentation states that variables and struct fields are
immutable by default, that global variables are not allowed by default, and that errors
are returned as values, not thrown as exceptions [5]. In practice, a function's signature shows whether it
changes its arguments and whether it can fail.

## 5. Evaluation

### Method

There are two sample files: 28 rows with one feature (house size), and 98 rows with three
(size, bedrooms and bathrooms). Each setup was trained for 500 epochs. The learning rate
was the original 10⁻⁸ for raw features and 0.1 for scaled ones. RMSE is the typical size
of an error, in dollars. R² is 1 for perfect predictions and 0 for a model no better than
the average.

The exact solution was computed separately with NumPy. For five-fold cross-validation, the
model was trained five times, each time predicting a fifth of the rows it had not seen.

### Results

| Data | Setup | R² | RMSE | Cross-validated RMSE |
|---|---|---|---|---|
| One feature | Raw | 0.974 | 1,296 | 1,378 |
| | Scaled | 0.974 | 1,296 | 1,378 |
| Three features | Raw | 0.967 | 3,834 | 5,206 |
| | Scaled | 0.996 | 1,347 | 1,428 |

*Table 1. Fit after 500 epochs from the default starting estimate.*

| Three features | Size | Bedrooms | Bathrooms | Bias |
|---|---|---|---|---|
| Original code | 9.900 | 4387.197 | 2520.224 | −5803.171 |
| Current code, raw | 9.900 | 4387.199 | 2520.231 | −5803.336 |
| Current code, scaled | 9.924 | −228.539 | 179.895 | 13645.319 |
| Exact solution | 9.924 | −228.539 | 179.895 | 13645.319 |

*Table 2. Coefficients in dollars per unit.*

**With one feature** the starting estimate is already exact, so training has nothing to
improve. **With three features** the raw model keeps its poor starting estimate. It values
a bedroom at +4,387 dollars, while the exact solution, which accounts for size, gives
−229. R² alone hides this: 0.967 looks good. Fixing the bugs did not change it either.
Scaling did.

![Training error by epoch for three setups](images/convergence.svg)

*Figure 3. Training error on the three-feature data, first 50 epochs.*

### Why scaling matters

House sizes are in the thousands and bedrooms are single digits, so the error is far more
sensitive to one weight than to the others. The condition number measures this imbalance.
When it is high, gradient descent performs poorly [6], and scaling the inputs is a known
remedy [7].

Here it is 2.07 × 10⁹ for the raw data and 2.14 after scaling. The largest stable learning
rate rises from 1.90 × 10⁻⁸ to 0.717. The original value of 10⁻⁸ was therefore not a
mistake. It was close to the largest value that works without scaling.

### Correctness

The scaled weights and bias match NumPy's with a relative error below 10⁻⁷. The code has
39 V tests and 7 Python test cases, while the original had none. Six of the original
bugs were put back one at a time, and the tests caught each one.

## 6. Limitations

- **The prices are not market data.** The features of the three-feature file match a public
  dataset [8], but the prices do not, and how they were made was not recorded. The nearly
  perfect fit suggests a linear rule. The results show that the algorithm works, not that
  it predicts house prices.
- **The samples are small**, and no significance test was done. The coefficients
  should not be read as causes.
- **Input checks are weak.** Text in a data cell is read as 0 without a warning, and only
  the first sheet is read.
- **The user sets the learning rate and the number of epochs.** There is no early stopping
  or regularization.
- **Only Windows was tested**, and speed was not measured.

## 7. Future work

The most useful next step is stricter input: reporting text and empty cells as errors, and
reading CSV files with yes/no columns. The public housing data could then be used with its
real prices, which would be a more demanding test. After that come early stopping, a
built-in train/test split, and automated tests on Linux and macOS.

## 8. Conclusion

V was sufficient for a complete small regression tool, with Python needed only for
plotting. The main lesson is about evaluation. The original program ran, printed a high R²
and drew a convincing line, yet its training step did almost nothing. An exact reference
solution showed this at once.

## References

1. Ecma International. *ECMA-376: Office Open XML file formats.*
   <https://ecma-international.org/publications-and-standards/standards/ecma-376/>
2. fanlia. *read_xlsx_v.* MIT licence. <https://github.com/fanlia/read_xlsx_v>
3. Plotly. *Plotly Python Graphing Library.* <https://plotly.com/python/>
4. Plotly. *Kaleido.* <https://github.com/plotly/Kaleido>
5. V contributors. *V Documentation.* <https://github.com/vlang/v/blob/master/doc/docs.md>
6. I. Goodfellow, Y. Bengio and A. Courville. *Deep Learning*, chapter 4. MIT Press, 2016.
   <https://www.deeplearningbook.org/contents/numerical.html>
7. Y. LeCun, L. Bottou, G. B. Orr and K.-R. Müller. Efficient BackProp. In *Neural
   Networks: Tricks of the Trade*. Springer, 1998.
   <https://cs231n.stanford.edu/papers/lecun-98b.pdf>
8. M Yasser H. *Housing Prices Dataset.* Kaggle, CC0.
   <https://www.kaggle.com/datasets/yasserh/housing-prices-dataset>
9. V Scientific Library contributors. *VSL.* <https://github.com/vlang/vsl>

The code, tests and data are at <https://github.com/default741/v-regres>.
