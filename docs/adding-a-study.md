# Adding a study

A study is one algorithm in several languages. You add a folder, and change nothing else. The first
study, [linear regression](../studies/linear-regression/README.md), is a complete example.

## 1. Write the specification

Create `studies/ALGORITHM/shared/SPEC.md`. Say exactly what the programs compute, in which order,
with which number types, and what they print. Ask yourself whether two people could write programs
from it that give identical results. The [first specification](../studies/linear-regression/shared/SPEC.md)
shows the level of detail.

Put the input data and the expected results in `shared/` too.

## 2. Write the programs

Each language gets a folder in `languages/`, named by its key in
[languages.toml](../benchmark/languages.toml). A program must follow the
[contract](architecture.md#what-every-program-must-do), and bring its own tests. Start with one
language, and add others once the tools accept it.

## 3. Describe the workload

Create `workload.py` with two functions:

```python
from pathlib import Path


def write_input(path: Path, scale: int) -> None:
    """Write the input for a size."""


def difference(result: dict, scale: int) -> float:
    """Return how far a result is from the expected one. 0 means equal."""
```

`scale` is one of the sizes from `study.toml`. For results that are right or wrong, return `0.0` or
`float("inf")`.

## 4. Describe the study

Create `study.toml`. This is the smallest useful one:

```toml
title = "Sorting"
timed = "Sorting time"
executable = "sort"          # name of the built program
time_field = "sort_ns"       # field of the output that holds the times
result_fields = ["checksum"] # fields that are compared between languages
tolerance = 0
baseline = "c"

[[size]]
scale = 1
label = "1,000 numbers"

[[size]]
scale = 100
label = "100,000 numbers"

[programs.c]
build = [["gcc", "-O3", "-march={cpu}", "-o", "{out}/sort", "src/main.c"]]
run = ["{out}/sort"]
test = [["gcc", "-o", "{out}/tests", "tests/test_sort.c"], ["{out}/tests"]]
sources = ["src/*.c"]
tests = ["tests/*.c"]
```

Commands run from the program's folder. `{out}` is an empty build folder, `{cpu}` the processor target
and `{study}` the folder of the study.

Optional settings:

| Setting | Meaning | Default |
|---|---|---|
| `note` | A line for the table of times | none |
| `arguments` | Arguments between the input and the repeat counts | none |
| `whole_run_scales` | Sizes for total run time and memory | all |
| `side_scale` | The size for side measurements | the largest |
| `[[variant]]` | A program with some settings replaced, in a `group`: `extra`, `compiler`, `checks` or `cpu` | none |
| `[[long_warmup]]` | A program and size to repeat after many warm-up runs | none |

## 5. Check and measure

```bash
python3 benchmark/check.py ALGORITHM
python3 benchmark/run.py ALGORITHM --pilot    # every program once, to estimate the time
python3 benchmark/run.py ALGORITHM
python benchmark/report.py ALGORITHM
pytest
```

`pytest` also checks that Git tracks all program files and that links between documents work.

## 6. Write it up

Add a `README.md` with the question, the main results and their limits. Then add a row to the table in
the [main README](../README.md). Longer texts go in the study's `docs/` folder. If it has a
`docs/whitepaper.md`, `python scripts/build_whitepaper.py ALGORITHM` makes the PDF.
