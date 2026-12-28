# Algorithms across languages

The same algorithms, written from scratch in different programming languages, then checked and
benchmarked. The first study is linear regression in ten languages.

**How does linear regression, written from scratch, fare in ten programming languages?**

The same model is trained on the same data, with the same steps, in V, Zig, Nim, Crystal,
Odin, C, C++, Java, Python and Ruby, using only standard libraries. All ten give identical
results in every bit. Their speed differs by a factor of more than 100.

![Training time by language](docs/images/language_training_time.svg)

*Median time to train on 98,000 rows (scaled copies of the 98-row dataset), 500 epochs, one
processor core.*

The project began in autumn 2023 as v-regress, a linear regression library in V and a team project for
Advanced Software Paradigms (CSCI 6221), a graduate course at George Washington University.
That library is still here, in `src`.

## Main results

| Language | Training, 98,000 rows | Whole run, 98 rows | Peak memory | Clean build | Code lines |
|---|---:|---:|---:|---:|---:|
| Java | 159 ms | 61.2 ms | 118 MiB | 0.55 s | 237 |
| C | 163 ms | 1.8 ms | 8.9 MiB | 0.26 s | 342 |
| Odin | 169 ms | 1.8 ms | 8.7 MiB | 3.1 s | 301 |
| Zig | 188 ms | 1.7 ms | 9.0 MiB | 12.7 s | 217 |
| C++ | 189 ms | 2.4 ms | 10.9 MiB | 5.7 s | 236 |
| Nim | 225 ms | 1.9 ms | 12.2 MiB | 1.8 s | 151 |
| Crystal | 264 ms | 4.2 ms | 14.0 MiB | 8.7 s | 185 |
| V | 1,472 ms | 3.7 ms | 28.8 MiB | 19.5 s | 234 |
| Python | 11,475 ms | 36.2 ms | 53.1 MiB | none | 178 |
| Ruby | 19,934 ms | 57.6 ms | 43.0 MiB | none | 150 |

Memory is for 98,000 rows. Measured on an AMD Ryzen 7 7745HX laptop with Ubuntu 26.04 under
WSL2.

- **Java, C and Odin train equally fast,** within 7% of each other.
- **On the original 98 rows, speed hardly matters.** Every language finishes in under a tenth of
  a second. Java, among the fastest trainers, is then as slow as Ruby, because it has to
  start up first.
- **V was nine times slower than C,** although it uses the same C compiler. Its safe array access
  hides the loop from the optimizer. V's documented attribute for skipping the checks brings it
  to 189 ms, level with Zig and C++.
- **Nim offers the best mix of short code and speed:** as short as Ruby, and 89 times faster.

These results hold for this program, these versions and this laptop. The
[language comparison](docs/reports/language-comparison.md) describes the strengths and
weaknesses of each language.

## How the comparison works

All programs follow one [specification](shared/SPEC.md): scale the features, start from an
estimate, run 500 steps of gradient descent, and convert the result back. The order of every
addition is fixed. No timing is taken until a program's model matches the original V library.

![Structure of the study](docs/images/study_architecture.svg)

The [benchmark method](docs/reports/benchmark-method.md) explains the settings, the repetitions
and the limits of the approach.

## Setup

The benchmark runs on Linux. It was tested on Ubuntu 26.04 under WSL2, on a 64-bit x86
processor. Install the system packages, and then the pinned toolchains for V, Zig, Nim,
Crystal, Odin and Ruby. They go into `~/v-regress-toolchains` and are checked against their
published checksums:

```bash
git clone https://github.com/default741/algorithms-across-languages.git
cd algorithms-across-languages
sudo apt update
sudo apt install -y build-essential clang pkg-config unzip libpcre2-dev libgc-dev \
    libevent-dev zlib1g-dev libssl-dev libyaml-dev libffi-dev rustc openjdk-25-jdk-headless \
    python3-venv
bash benchmark/install_toolchains.sh
```

The toolchains need about 2 GB of disk space, including the downloads.

## How to run

```bash
python3 benchmark/check.py             # build and test all ten, and compare their results
python3 benchmark/check.py zig ruby    # only some languages
python3 benchmark/run.py               # the full benchmark, about 40 minutes
```

The benchmark writes `benchmark/results/raw.json`. Leave the computer alone while it runs. To
turn the samples into [tables](docs/results/language-benchmark.md) and figures:

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
python benchmark/report.py
```

Drawing the figures needs Chrome, Edge or Chromium. This step only reads `raw.json`, so it can also be
done on another computer.

## The original V library

`src` holds the V library and its command line program, which also read Excel files, print
the data as a table and draw a plot. It runs on Windows and Linux.

![Regression plot for the one-feature sample data](docs/images/fit_one_feature.jpeg)

You need [V 0.5.3](https://github.com/vlang/v/releases) or later. The plot also needs Python 3.11
or later, the packages in `requirements.txt`, and Chrome, Edge or Chromium. On Linux, the copy of V
installed above works too: `export PATH=~/v-regress-toolchains/v:$PATH`.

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

The original code trained poorly on data with several features. Adding feature scaling fixed
this and cut the error (RMSE) from $3,834 to $1,347. The
[evaluation](docs/reports/testing-and-evaluation.md) tells that story.

## Testing

```bash
python3 benchmark/check.py    # the ten languages
v test src                    # the original V library
pytest                        # its plotting script
ruff check .                  # Python style
```

The last two need `requirements-dev.txt`. To reproduce the evaluation of the V library:

```bash
v run src/evaluate
python scripts/check_reference.py
python scripts/make_figures.py
```

## Project structure

```text
languages/    one folder per language, each with its tests
shared/       specification, dataset as CSV, expected results
benchmark/    toolchain installer, checker, benchmark, results
src/          the original V library and its command line program
tests/        tests of the V library's plotting script
scripts/      data conversion, NumPy check, figures, whitepaper PDF
docs/         whitepaper, reports, learning guide, results, coursework
```

## Limitations

- One laptop, one virtual machine and one kind of program were measured. A second full run changed
  training times by 0.6% (median).
- There is one version per language. An expert may find a faster one.
- The larger datasets repeat the same 98 rows, and the prices are not real market data.
- Libraries such as NumPy were ruled out. Real projects would use them.

The [full list](docs/reports/limitations-and-future-work.md) includes future work.

## Documents

- [Whitepaper](docs/whitepaper.md) ([PDF](docs/whitepaper.pdf))
- [Reports](docs/reports/README.md)
- [Learning guide](docs/learning-guide.md)
- [Original coursework](docs/coursework/README.md)

## Credits

- **Original V project (2023):** Abde Manaaf Ghadiali, Gehna Ahuja, Venkatesh Shanmugam and Vikra
  Krishnasamy.
- **Excel reader:** based on [fanlia/read_xlsx_v](https://github.com/fanlia/read_xlsx_v), MIT
  licence.
- **Data:** the features match a CC0 dataset on Kaggle. See the [notices](THIRD_PARTY_NOTICES.md).
- **AI assistance:** the 2026 revision and the language comparison were made with Claude.

Released under the [MIT licence](LICENSE).
