# Benchmark setup

This report covers what is specific to linear regression. How times, memory and sizes are measured
is the same for all studies, and is explained in the
[benchmark method](../../../../docs/benchmark-method.md).

## What was kept equal

| Aspect | Choice |
|---|---|
| Data | The 98-row, three-feature sample file, as CSV in `shared/housing.csv` |
| Work | One [specification](../../shared/SPEC.md): scaling, starting estimate, 500 epochs at a learning rate of 0.1, no early stopping |
| Numbers | 64-bit floating point, with additions in the same order |
| Libraries | Standard library only, one thread |
| Correctness | No timing is taken unless weights and bias match the original V library within a relative 10⁻⁹ |

The settings come from the scaled mode of the original V project. The CSV holds the same
values as the original Excel file, which `scripts/make_shared_data.py --check` confirms. A
CSV was needed because C and C++ have no way to read Excel files in their standard
libraries.

**Summation needed care.** The built-in `sum` of Python (since 3.12) and Ruby corrects rounding errors
for decimal numbers. That is extra work and gives slightly different digits, so all programs use
plain loops.

## Build settings

Each language uses its documented setting for optimized builds. The full commands are in
[study.toml](../../study.toml).

| Language | Setting | Array bounds checked |
|---|---|---|
| C, C++ | GCC, `-O3` | No |
| V | `-prod`, compiled by GCC | Yes |
| Zig | `ReleaseFast` | No |
| Nim | `-d:release`, compiled by GCC | Yes |
| Crystal | `--release` | Yes |
| Odin | `-o:speed` | Yes |
| Java | OpenJDK defaults | Yes |
| Python, Ruby | Defaults | Yes |

The checks are part of what each language offers by default, so they were left as they
are. A side measurement switches them on or off where the language allows it. Others
repeat C and C++ with Clang, and all compiled languages with wider vectors.

Extra rows show Ruby with its YJIT compiler, the original V library, and V with the
`@[direct_array_access]` attribute.

## Data sizes

One fit on 98 rows takes a fraction of a millisecond in the fastest languages. The same
rows were therefore also repeated 10, 100 and 1,000 times. These larger files are **scaled
copies**, not new data. Repeating every row leaves the best fit unchanged, so the model
must stay the same, which is checked too.

## What is timed

**Training time** covers scaling, the starting estimate, all epochs and the conversion back. It
leaves out reading the file and starting the program.

Java gets a second measurement at 98 rows, after 5,000 warm-up fits. The usual warm-up is planned
from the first fit, which is slow in Java because nothing is compiled yet.

## Limits of this comparison

- **One small program.** Loops over arrays of numbers dominate. The results say little about other
  kinds of software.
- **One version per language.** They were written with AI assistance (Claude). An expert could find
  faster idiomatic code. Only V was tuned further, because its result needed an explanation. This is
  described in [results](results.md).
