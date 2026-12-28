# v-regress

Linear regression in [V](https://vlang.io), written from scratch. It reads an Excel
file, fits a model by gradient descent, and plots the result.

![Regression plot for the one-feature sample data](docs/images/fit_one_feature.jpeg)

It began in autumn 2023 as a team project for Advanced Software Paradigms (CSCI 6221),
a graduate course at George Washington University. In 2026 it was restructured, tested,
corrected and measured. The original code is kept under the tag `coursework-original`.

## Problem and motivation

V is a young compiled language with far fewer data tools than Python. The goal was to
learn the language and its paradigms by building one useful model from start to finish,
using only structs and functions: reading files, storing data in tables, training,
scoring and plotting.

It is a learning project, not a replacement for a full library. For broader needs in V,
see the [V Scientific Library](https://github.com/vlang/vsl), which includes linear
regression and many other models.

## Features

- Reads the first sheet of an `.xlsx` file and previews it as a table
- Fits one or more features by batch gradient descent
- Optional feature scaling, with results converted back to the original units
- Reports the weights, bias and R²
- Saves the plot as a JPEG and opens an interactive version in the browser
- Small `DataFrame` and `Series` types with sum, mean, variance and covariance

## Results

Three features (size, bedrooms, bathrooms), 98 rows, 500 epochs:

| Run | Weights | Bias | R² | RMSE |
|---|---|---|---|---|
| Original code | 9.900, 4387.197, 2520.224 | −5803.171 | 0.967 | not reported |
| Current code, default settings | 9.900, 4387.199, 2520.231 | −5803.336 | 0.967 | $3,834 |
| Current code, `--scale` | 9.924, −228.539, 179.895 | 13645.319 | 0.996 | $1,347 |
| Exact least squares (NumPy) | 9.924, −228.539, 179.895 | 13645.319 | 0.996 | $1,347 |

Without scaling, gradient descent barely moves from its starting estimate. With
scaling it reaches the exact solution, even from zero:

![Training error by epoch for three setups](docs/images/convergence.svg)

R² and RMSE are measured on the training data. In 5-fold cross-validation the scaled
model scores R² 0.995 and RMSE $1,428. The [evaluation report](docs/reports/testing-and-evaluation.md)
has the details, and explains why these prices should not be read as real market data.

## Architecture

![Modules and data flow](docs/images/architecture.svg)

`main` runs each step. The other modules do not know about it, and `utils` holds the
shared arithmetic. Python is used only for plotting. See the
[architecture report](docs/reports/architecture.md).

## Installation

You need:

- **V 0.5.3** or later, from the [V releases](https://github.com/vlang/v/releases).
  Unpack it and add its folder to your `PATH`.
- **Python 3.11 or later**, only for plotting.
- **Chrome, Edge or Chromium**, which Kaleido uses to save the plot.

```shell
git clone https://github.com/default741/v-regres.git
cd v-regres
python -m venv .venv
```

Activate the environment, then install the plotting packages:

```shell
.venv\Scripts\activate          # Windows
source .venv/bin/activate       # Linux and macOS

pip install -r requirements.txt
```

If the wrong Python is picked up, set `V_REGRESS_PYTHON` to the full path of the right one.

## Usage

Run the program from the `src` folder:

```shell
cd src
v run .                                  # three features, original settings
v run . --scale                          # three features, scaled: the best fit
v run . --data data/test_data.xlsx       # one feature
v run . --data my_file.xlsx --scale      # your own data
v run . --scale --no-plot                # no Python needed
```

Your file needs a header row, numbers in every other cell, and the target in the last
column. The plot is saved to `images/plot_image.jpeg` in the current folder.

| Option | Meaning | Default |
|---|---|---|
| `--data`, `-d` | Excel file | `data/test_data_mv.xlsx` |
| `--epochs`, `-e` | Number of training steps | 500 |
| `--learning-rate`, `-l` | Step size | 0.00000001, or 0.1 with `--scale` |
| `--scale`, `-s` | Scale the features before training | off |
| `--zero-init`, `-z` | Start from zero instead of an estimate | off |
| `--no-show` | Save the plot without opening the browser | off |
| `--no-plot` | Skip the plot | off |

Part of the output of `v run . --scale --no-plot`:

```text
+-----------------+----------------+-----------------+---------------------+
| house_size_sqft | no_of_bedrooms | no_of_bathrooms | house_price_dollars |
+-----------------+----------------+-----------------+---------------------+
|            7420 |              4 |               2 |               87930 |
|            8960 |              4 |               4 |              103247 |
...
linear_regression.LinearRegression{
    weights: tabular.Series{
        data: [9.924387664833544, -228.53901115066864, 179.89452579813727]
        shape: [3, 1]
        series_name: 'initial_weights'
    }
    bias: 13645.318609406651
    learning_rate: 0.1
    iterations: 500
    zero_weight_bias: false
    num_features: 3
    r_square: 0.996
    standardize: true
}
```

To use the modules in your own code:

```v
import linear_regression as lr
import tabular

fn main() {
	mut x := tabular.DataFrame.data_frame([[1.0, 2.0, 3.0]], ['size'])
	mut y := tabular.Series.series([3.0, 5.0, 7.0], 'price')

	mut model := lr.LinearRegression.init_model(0.1, 500, false, 1)
	model.standardize = true
	model.fit_model(mut x, mut y)
	println(model.predict(mut x).data) // [3.0, 5.0, 7.0]
}
```

## Testing

From the project folder, with the virtual environment active:

```shell
v test src
pip install -r requirements-dev.txt
pytest
ruff check .
```

To reproduce the evaluation, check it against NumPy and redraw the figure:

```shell
v run src/evaluate
python scripts/check_reference.py
python scripts/make_figures.py
```

## Project structure

```text
src/
  main.v                command line program
  linear_regression/    model, training, scoring, scaling
  tabular/              DataFrame and Series
  utils/                sum, mean, round, square root
  visualize_table/      terminal table
  read_xlsx_v/          Excel reader (third-party, adapted)
  py_plot/, lr_plot.py  plotting: V side and Python side
  evaluate/             produces the figures in the documents
  data/                 sample data
tests/                  Python tests (V tests sit next to the code)
scripts/                NumPy check, figure, whitepaper PDF
docs/                   whitepaper, reports, learning guide, results, coursework
```

## Limitations

- Text in a data cell is read as 0 without a warning.
- Only the first sheet is read, and it must be stored as `sheet1.xml`.
- There is no regularization and no significance testing.

The [full list](docs/reports/limitations-and-future-work.md) includes future work.

## Documents

- [Whitepaper](docs/whitepaper.md) ([PDF](docs/whitepaper.pdf))
- [Reports](docs/reports/README.md)
- [Learning guide](docs/learning-guide.md)
- [Original coursework](docs/coursework/README.md)

## Credits

- **Team:** Abde Manaaf Ghadiali, Gehna Ahuja, Venkatesh Shanmugam and Vikra Krishnasamy.
  In the Git history, Abde Manaaf wrote most of the code, Gehna wrote the table display
  and part of the original README, and Vikra contributed to the README. Work done
  outside Git is not visible there.
- **Excel reader:** based on [fanlia/read_xlsx_v](https://github.com/fanlia/read_xlsx_v),
  MIT licence.
- **Data:** `housing_data.csv` matches a CC0 dataset on Kaggle. See the
  [notices](THIRD_PARTY_NOTICES.md).
- **AI assistance:** the 2026 revision of the code and documents was made with Claude.

Released under the [MIT licence](LICENSE).
