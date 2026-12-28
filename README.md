# Algorithms across languages

The same algorithms, written from scratch in different programming languages, then checked and
benchmarked. How do they fare, and where does each language excel or fall short?

## Studies

| Study | Languages | Main finding |
|---|---|---|
| [Linear regression](studies/linear-regression/README.md) | V, Zig, Nim, Crystal, Odin, C, C++, Java, Python, Ruby | All ten give identical results. Java, C and Odin train fastest, and Python takes 70 times as long as C. On the small original dataset the differences hardly matter |

More algorithms and languages are planned.

![Linear regression: training time by language](studies/linear-regression/docs/images/timed_work.svg)

*From the first study: median time to train on 98,000 rows (scaled copies of a 98-row dataset). It
holds for one program on one laptop. The [whitepaper](studies/linear-regression/docs/whitepaper.md)
([PDF](studies/linear-regression/docs/whitepaper.pdf)) has the full story.*

## Principles

- **Same work.** Each study has one written specification that every program follows.
- **From scratch.** Only standard libraries are used.
- **Correct first.** Nothing is timed until its result matches the expected one.
- **Open data.** Every sample is kept, and all tables and figures are generated from them.
- **Honest limits.** Conclusions cover only what was measured, and opinions are labelled.

The [benchmark method](docs/benchmark-method.md) has the details.

## Setup

The benchmark runs on Linux. It was tested on Ubuntu 26.04 under WSL2, on a 64-bit x86
processor. Install the system packages, and then the pinned toolchains for V, Zig, Nim,
Crystal, Odin and Ruby. They go into `~/algorithms-toolchains` and are checked against their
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
python3 benchmark/check.py                       # build and test every study
python3 benchmark/check.py linear-regression     # one study
python3 benchmark/run.py linear-regression       # its full benchmark
```

Leave the computer alone while a benchmark runs. The tables and figures need a few Python packages,
and Chrome, Edge or Chromium. This step only reads the stored samples, so it can also be done on
another computer:

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
python benchmark/report.py linear-regression
```

To check the tools, the study descriptions and the links between documents, run `pytest` and
`ruff check .` in the same environment.

## Project structure

```text
studies/      one self-contained folder per algorithm
benchmark/    shared tools to install, check, measure and report
docs/         method, architecture, learning guide, how to extend the project
scripts/      builds the PDF of a whitepaper
tests/        tests of the shared tools and the structure
```

Each study holds its own programs, data, results and documents. The tools know nothing about any
particular algorithm, so studies and languages can be added without changing the others:

- [Adding a study](docs/adding-a-study.md)
- [Adding a language](docs/adding-a-language.md)
- [Architecture](docs/architecture.md)

New to the subject? Start with the [learning guide](docs/learning-guide.md).

## Credits

- **Original V project (2023):** Abde Manaaf Ghadiali, Gehna Ahuja, Venkatesh Shanmugam and Vikra
  Krishnasamy, for Advanced Software Paradigms (CSCI 6221) at George Washington University.
- **Third-party code and data:** see the [notices](THIRD_PARTY_NOTICES.md).
- **AI assistance:** the 2026 revision and the language comparison were made with Claude.

Released under the [MIT licence](LICENSE).
