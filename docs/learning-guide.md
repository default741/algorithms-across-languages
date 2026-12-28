# Learning guide

This guide explains the terms used in v-regress, from basic to advanced. You need no
background in machine learning, benchmarking or any of the ten languages.

Sections 1 to 7 follow the original V program in `src`. Sections 8 and 9 cover the
[comparison of ten languages](reports/language-comparison.md).

Each entry has a short definition, a plain explanation and its use in this project.

1. [Programming basics](#1-programming-basics)
2. [Data and files](#2-data-and-files)
3. [Statistics](#3-statistics)
4. [Linear regression](#4-linear-regression)
5. [Training](#5-training)
6. [Testing and evaluation](#6-testing-and-evaluation)
7. [Software paradigms](#7-software-paradigms)
8. [How languages run](#8-how-languages-run)
9. [Benchmarking](#9-benchmarking)

One small dataset is used throughout. It follows the rule *y = 2x + 1*:

| x | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| **y** | 3 | 5 | 7 | 9 |

## 1. Programming basics

### V

**Definition:** A compiled, statically typed programming language, also called Vlang.

**In plain words:** A compiler turns the source code into a program before it runs.
*Statically typed* means that the kind of every value, such as text or number, is known
and checked at that point.

**In this project:** Everything except plotting is written in V.

### Module

**Definition:** A named group of code with its own public functions.

**In plain words:** A module is like a department in a company. Others use its services
without knowing how the work is done inside.

**In this project:** Each folder in `src`, such as `tabular`, is a module. Functions marked
`pub` can be used from outside.

### Struct

**Definition:** A type that groups related values, called fields.

**In plain words:** It is like a form with named boxes to fill in.

**In this project:** `LinearRegression` groups the weights, the bias, the learning rate and
other settings.

### Method

**Definition:** A function attached to a type.

**In plain words:** Instead of `mean(series)`, you write `series.fmean()`.

**In this project:** `fit_model`, `predict` and `score` are methods of `LinearRegression`.

### Mutable and immutable

**Definition:** A mutable value can change after it is created. An immutable one cannot.

**In plain words:** Immutable is written in pen, mutable in pencil.

**In this project:** V values are immutable unless marked `mut`. In
`fit_model(mut x, mut y)`, the `mut` warns the reader that the arguments could be changed.

### Result type

**Definition:** A return type that holds either a value or an error. V writes it as `!T`.

**In plain words:** The function hands you a box that contains the answer or a note saying
what went wrong. You must deal with both cases.

**In this project:** `read_xlsx_v.parse` returns `![][]string`. If the file is missing, `main`
prints the error and stops:

```v
run(options) or {
	eprintln(err)
	exit(1)
}
```

### Exit code

**Definition:** A number a program returns when it ends. Zero means success.

**In plain words:** It tells other programs whether things went well, without them having to
read the text on the screen.

**In this project:** 0 is success, 1 is a failure while running, and 2 is an invalid option.

### Floating-point number

**Definition:** The usual way for computers to store numbers with decimals.

**In plain words:** Only a limited number of digits fits, so results can be off by a tiny
amount. That is harmless until something makes it bigger, such as repeated rounding.

**In this project:** Numbers use the 64-bit type `f64`. The original code rounded the weights to
three decimals after every step. A change of 0.0004 was rounded away each time, so
training could stand still.

### NaN

**Definition:** "Not a number", the result of an undefined calculation such as 0 / 0.

**In plain words:** It spreads: any calculation with NaN gives NaN. Every comparison
with it is false.

**In this project:** The original `sqrt(0)` computed 0 / 0. The loop waited for a comparison
that could never be true, so it never ended.

## 2. Data and files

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
[Reading Excel files](reports/excel-reading.md).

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

### JSON

**Definition:** A text format for structured data, readable by most languages.

**In plain words:** It is a common language for programs that would not otherwise understand
each other.

**In this project:** V writes the plot data as JSON, and the Python script reads it.

## 3. Statistics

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

## 4. Linear regression

### Model

**Definition:** A rule that turns features into a prediction.

**In plain words:** A recipe whose quantities are learned from examples.

**In this project:** The recipe is *prediction = weight₁ × feature₁ + … + bias*.

### Linear regression

**Definition:** Finding the straight line, or its equivalent for several features, that best fits
the data.

**In plain words:** Draw the line that passes as close as possible to all points.

**In this project:** This is the only model. For the example it finds *y = 2x + 1*.

![A fitted regression line](images/fit_one_feature.jpeg)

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

## 5. Training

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

![Training error with and without scaling](images/convergence.svg)

### Newton-Raphson method

**Definition:** A way to solve an equation by improving a guess repeatedly.

**In plain words:** For the square root of 2, take a guess, then average it with 2 divided by the
guess. From 1.5 this gives 1.4167 and then 1.4142.

**In this project:** `utils.sqrt` uses it.

## 6. Testing and evaluation

### Unit test

**Definition:** Code that checks a small part of a program automatically.

**In plain words:** A checklist that runs itself.

**In this project:** V tests are in files ending in `_test.v`. Run them with `v test src`.

### Regression test

**Definition:** A test that makes sure a fixed bug does not come back.

**In plain words:** The word has nothing to do with linear regression. Here it means *going
backwards*.

**In this project:** Several tests are marked `Regression test` and describe the original bug.

### Numerical gradient check

**Definition:** Comparing a gradient formula with an estimate made by changing each value slightly.

**In plain words:** To check a slope, take one tiny step each way and measure the height
difference.

**In this project:** This test finds the original gradient bug.

### Checking the tests

**Definition:** Putting a bug into the code on purpose to see whether a test fails. This is the idea
behind *mutation testing*.

**In plain words:** You test a smoke alarm with smoke.

**In this project:** Six original bugs were put back one at a time, and the tests failed each time.

### Baseline

**Definition:** A recorded result used for comparison.

**In plain words:** The "before" photo.

**In this project:** The output of the original code is saved in
[original_output.txt](results/original_output.txt).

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

## 7. Software paradigms

A *paradigm* is a general way of organising a program. Most programs mix several.

### Procedural programming

**Definition:** Writing a program as steps that change its state.

**In plain words:** A recipe: do this, then that, and repeat until done.

**In this project:** `run` in `main.v` and the training loop.

### Functional programming

**Definition:** Building programs from functions that transform values, with few changes to state.

**In plain words:** An assembly line: each station takes something in and passes something new on.

**In this project:** `tags.filter(it.name == 'si').map(it.text())` keeps the text tags, then takes the
text from each.

### Higher-order function

**Definition:** A function that takes or returns another function.

**In plain words:** You hand someone a rule as well as the data: "read on until *this* is true".

**In this project:** `parse_until` in the XML parser receives a function that decides where to stop.

### Inheritance and composition

**Definition:** With inheritance, a type is a special kind of another type. With composition, it
contains other types.

**In plain words:** A car *is* a vehicle, but it *has* an engine.

**In this project:** V has no inheritance. A `DataFrame` contains `Series`, and `XMLParser` embeds a
`Parser`, which lets it use the parser's fields and methods directly.

### Interprocess communication

**Definition:** The exchange of data between running programs.

**In plain words:** Two people in separate rooms pass notes.

**In this project:** V starts Python and leaves the note in a JSON file.

## 8. How languages run

### Compiled language

**Definition:** A language that is translated into processor instructions before the program
runs.

**In plain words:** A book translated in advance. Translating takes time, but reading it is
fast.

**In this project:** C, C++, V, Zig, Nim, Crystal and Odin work this way. V and Nim are first
translated to C, which GCC then compiles.

### Interpreted language

**Definition:** A language whose programs are carried out by another program, the
interpreter, step by step.

**In plain words:** A live interpreter at a meeting. You can start at once, but every sentence
takes longer.

**In this project:** Python and Ruby. For each addition the interpreter must find out what kind
of values it has, and then add them.

### Just-in-time (JIT) compiler

**Definition:** A compiler that translates parts of a program while it runs, once they have been
used often.

**In plain words:** The live interpreter writes down the sentences that keep coming back, and
from then on reads them out.

**In this project:** Java always uses one. Ruby has one called YJIT, which must be switched on.

### Runtime

**Definition:** The software that must be installed or built in for a program to run.

**In plain words:** A record needs a record player.

**In this project:** Java, Python and Ruby programs need theirs installed. The compiled programs
carry a small one inside, or none.

### Garbage collection

**Definition:** Automatic release of memory that a program no longer uses.

**In plain words:** Someone clears the empty plates, so you do not have to. It is convenient, but
the waiter needs room and time to work.

**In this project:** Java, Python, Ruby and Crystal manage memory automatically. In C, Zig and
Odin the program releases its memory itself.

### Boxed number

**Definition:** A number stored as an object with extra information, reached through a
reference.

**In plain words:** Each number sits in its own labelled box, rather than next to the others on a
shelf.

**In this project:** Python lists hold references to boxed numbers. An array in C holds the
numbers themselves.

### Bounds check

**Definition:** A test, at every access, that an index lies inside the array.

**In plain words:** Checking that the shelf exists before you put something on it.

**In this project:** Reading past the end of an array stops a V, Nim, Crystal, Odin or Java
program with an error. In C it silently gives a wrong value or crashes.

### Optimizing compiler

**Definition:** A compiler that rewrites a program so that it runs faster but gives the same
result.

**In plain words:** A cook who reads the whole recipe first and prepares things in a better
order.

**In this project:** `-O3` asks GCC for this. The compiler needs to see the whole loop. In V, a
function call inside the loop hid it, as explained in [results](reports/results.md).

### SIMD and vectorization

**Definition:** SIMD instructions do the same calculation on several numbers at once. A compiler
that uses them has *vectorized* the loop.

**In plain words:** Stamping four letters with one wide stamp.

**In this project:** Loops that treat each row separately can be vectorized. Sums cannot, because
adding in a different order would change the last digits, and the rules forbid that.

### Floating-point order

**Definition:** With limited digits, (a + b) + c can differ slightly from a + (b + c).

**In plain words:** Rounding happens after every step, so the order of the steps matters.

**In this project:** All ten programs add in the same order. Their results are therefore equal in
every bit, not just close.

## 9. Benchmarking

### Benchmark

**Definition:** A measurement of how a program performs, under conditions that can be repeated.

**In plain words:** A race with the same track, distance and rules for everyone.

**In this project:** `benchmark/run.py` runs all measurements. Its rules are in the
[benchmark method](reports/benchmark-method.md).

### Warm-up

**Definition:** Runs before the measurement whose times are thrown away.

**In plain words:** A runner warms up before the race.

**In this project:** Java is slow at first, until its JIT compiler has done its work. All
languages get the same warm-up.

### Median and interquartile range

**Definition:** The median is the middle value. The interquartile range holds the middle half of
the values.

**In plain words:** Line up all results by size. The median stands in the middle. The range shows
how far the people around the middle stand apart.

**In this project:** All times are given this way. One very slow run hardly affects them, while it
would pull an average up.

### Monotonic clock

**Definition:** A clock that only moves forward.

**In plain words:** A stopwatch, rather than a wall clock that someone may adjust.

**In this project:** Every program uses one to time its training.

### Peak memory

**Definition:** The largest amount of memory a program used at any moment.

**In plain words:** The size of table you need for the busiest moment of the meal.

**In this project:** GNU `time` reports it for each program.

### Scaled copies

**Definition:** The same rows repeated to make a larger file.

**In plain words:** Photocopying a form 1,000 times to test the speed of a clerk. It gives more
work, not more information.

**In this project:** The original 98 rows are repeated up to 1,000 times. The fitted model stays
the same.

### Confounding factor

**Definition:** Something other than what you study that affects the result.

**In plain words:** One runner is faster, but also had the wind behind them.

**In this project:** C and Zig use different compilers, so C is also built with Clang, which is
based on the same technology as Zig's compiler. That shows how much the compiler matters.

## Where to go next

- [Algorithms](reports/algorithms.md) has the formulas behind sections 4 and 5.
- [Architecture](reports/architecture.md) shows how the modules fit together.
- [Language comparison](reports/language-comparison.md) shows what each language does well.
- The [whitepaper](whitepaper.md) tells the whole story.
