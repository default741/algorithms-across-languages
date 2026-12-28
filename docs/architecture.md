# Architecture

This repository compares how algorithms fare in different programming languages. Each algorithm is a
**study** in its own folder. The tools that build, check and measure the programs are shared.

```mermaid
flowchart LR
    subgraph study [studies/ALGORITHM]
        spec[shared/SPEC.md]
        toml[study.toml]
        work[workload.py]
        langs[languages/*]
        results[results/]
    end
    subgraph tools [benchmark]
        check[check.py]
        run[run.py]
        report[report.py]
        common[languages.toml]
    end
    spec --> langs
    toml --> check & run
    work --> check & run
    langs --> check & run
    common --> check & run
    run --> results
    results --> report
```

## Who knows what

The parts are separated so that each can grow without changing the others.

| Part | Knows about | Does not know about |
|---|---|---|
| `benchmark/*.py` | Studies, languages and how to measure | Any particular algorithm |
| `benchmark/languages.toml` | How a language runs and where to find it | Any particular program |
| `study.toml` | How to build, run and test the study's programs | How measuring works |
| `workload.py` | How to create inputs and judge results | Languages |
| `languages/*` | The algorithm, in one language | The tools and the other languages |

A new study needs no change in `benchmark/` or in other studies. A new language needs an entry in
`languages.toml` and an installer step. After that, each study can add a program for it when it
suits.

## A study

```text
studies/ALGORITHM/
  README.md        the question, the main results and how to repeat them
  study.toml       how to build, run and test each program, and what to measure
  workload.py      creates inputs of any size and checks results
  shared/          specification, data and expected results
  languages/       one folder per language, each with its tests
  variants/        extra programs or patches, if needed
  results/         raw samples, tables and summary
  docs/            whitepaper, reports, learning guide and figures
```

## What every program must do

```text
PROGRAM INPUT [ARGUMENT ...] WARMUP REPEATS
```

It reads the input once and does the work `WARMUP` times without recording the time. Then it does
the work `REPEATS` times, timing each with a monotonic clock. It prints one line of JSON with the
result and a list of the times in nanoseconds. If the input is missing, it prints a message to
standard error and exits with status 1.

This small contract is all that connects a program to the tools. It is the same for every
language, whether compiled or not.

## The tools

| Tool | Task |
|---|---|
| `install_toolchains.sh` | Installs pinned versions of the languages, checked against their checksums |
| `check.py` | Builds the programs, runs their tests and compares the results |
| `run.py` | Takes all measurements and stores every sample |
| `report.py` | Turns the samples into tables and figures |
| `compare.py` | Compares two runs, to show how repeatable they are |
| `common.py` | Loads and validates studies, and holds what the others share |

`scripts/build_whitepaper.py` turns the whitepaper of a study into a PDF.

## Design decisions

- **Settings in one file per study.** `check.py` and `run.py` use the same build commands, so the
  program that is tested is also the one that is measured.
- **A Python file for the workload.** Inputs and correctness differ too much between algorithms for a
  settings file. Two short functions are clearer.
- **Standard library only for measuring.** Only the report and PDF scripts need other packages, so
  the benchmark runs on a machine with nothing but the languages.
- **Mistakes are found early.** A study with an unknown language, a missing file or a missing size is
  rejected when it is loaded. The tests in `tests/` load every study.
