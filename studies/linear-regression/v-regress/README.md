# v-regress

A linear regression library and command line program in V, written from scratch. It reads an Excel
file, prints it as a table, fits a model by gradient descent, and plots the result.

![Regression plot for the one-feature sample data](docs/images/fit_one_feature.jpeg)

It was made in autumn 2023 as a team project for Advanced Software Paradigms (CSCI 6221), a graduate
course at George Washington University. In 2026 it was restructured, tested and corrected. It then
became the starting point of the [comparison of ten languages](../README.md). The original code is
kept under the Git tag `coursework-original`.

## Installation

You need [V 0.5.3](https://github.com/vlang/v/releases) or later. The plot also needs Python 3.11 or
later, Chrome, Edge or Chromium, and two Python packages:

```shell
pip install -r requirements.txt
```

If the wrong Python is picked up, set `V_REGRESS_PYTHON` to the full path of the right one.

## Usage

From this folder:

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

## Results

The original code trained poorly on data with several features. Correcting it and adding feature
scaling cut the error (RMSE) from $3,834 to $1,347, and the model now matches the exact
least-squares solution. The [evaluation](docs/evaluation.md) tells that story.

## Testing

From this folder, with the packages of `requirements-dev.txt` in the root of the repository:

```shell
v test src
pytest tests
v run src/evaluate
python scripts/check_reference.py
python scripts/make_figures.py
```

The last three reproduce the evaluation, check it against NumPy and redraw its figure.

## Documents

- [Requirements](docs/requirements.md)
- [Architecture](docs/architecture.md)
- [Design decisions](docs/design-decisions.md), including the bugs that were fixed
- [Reading Excel files](docs/excel-reading.md)
- [Testing and evaluation](docs/evaluation.md)
- [Limitations and future work](docs/limitations.md)
- [Original coursework](docs/coursework/README.md)

## Credits

- **Team:** Abde Manaaf Ghadiali, Gehna Ahuja, Venkatesh Shanmugam and Vikra Krishnasamy.
- **Excel reader:** based on [fanlia/read_xlsx_v](https://github.com/fanlia/read_xlsx_v), MIT licence.
  See the [notices](../../../THIRD_PARTY_NOTICES.md).
