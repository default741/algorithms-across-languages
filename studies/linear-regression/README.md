# Linear regression in ten languages

**How does linear regression, written from scratch, fare in ten programming languages?**

The same model is trained on the same data, with the same steps, in V, Zig, Nim, Crystal,
Odin, C, C++, Java, Python and Ruby, using only standard libraries. All ten give identical
results in every bit. Their speed differs by a factor of more than 100.

![Training time by language](docs/images/timed_work.svg)

*Median time to train on 98,000 rows (scaled copies of the 98-row dataset), 500 epochs, one
processor core.*

The study grew out of [v-regress](v-regress/README.md), a linear regression library in V from 2023,
which is included here.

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

![Structure of the study](docs/images/structure.svg)

The [benchmark setup](docs/reports/benchmark-setup.md) explains the settings, and the
[benchmark method](../../docs/benchmark-method.md) how everything is measured.

## How to run

Install the languages as described in the [main README](../../README.md#setup). Then, from the root
of the repository:

```bash
python3 benchmark/check.py linear-regression             # build and test all, compare results
python3 benchmark/check.py linear-regression zig ruby    # only some languages
python3 benchmark/run.py linear-regression               # the full benchmark, about 40 minutes
python benchmark/report.py linear-regression             # tables and figures
```

## What is here

| Folder or file | Content |
|---|---|
| [languages/](languages/README.md) | One program per language, with its tests |
| `shared/` | [Specification](shared/SPEC.md), dataset as CSV, expected results |
| `variants/` | Extra programs for side measurements |
| `results/` | Raw samples of two full runs, [tables](results/tables.md), summary |
| `docs/` | [Whitepaper](docs/whitepaper.md) ([PDF](docs/whitepaper.pdf)), [reports](docs/reports/README.md), [learning guide](docs/learning-guide.md) |
| [v-regress/](v-regress/README.md) | The original V library from 2023, with its own documents |
| `study.toml`, `workload.py` | The study as the benchmark tools see it |

`scripts/make_shared_data.py --check` confirms that the CSV matches the original Excel file.

## Limitations

- One laptop, one virtual machine and one kind of program were measured. A second full run changed
  training times by 0.6% (median).
- There is one version per language. An expert may find a faster one.
- The larger datasets repeat the same 98 rows, and the prices are not real market data.
- Libraries such as NumPy were ruled out. Real projects would use them.

The [full list](docs/reports/limitations.md) includes future work.
