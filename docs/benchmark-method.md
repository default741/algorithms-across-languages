# Benchmark method

This report explains how the ten languages were compared. The numbers are in
[results](results.md), and their meaning is discussed in the
[language comparison](language-comparison.md).

## Question

How does linear regression, written from scratch, fare on the same dataset in different
languages, and where does each language excel or fall short?

## What was kept equal

| Aspect | Choice |
|---|---|
| Data | The 98-row, three-feature sample file, as CSV in `shared/housing.csv` |
| Work | One [specification](../../shared/SPEC.md): scaling, starting estimate, 500 epochs at a learning rate of 0.1, no early stopping |
| Numbers | 64-bit floating point, with additions in the same order |
| Libraries | Standard library only, one thread |
| Processor target | `x86-64-v2` for all languages that are compiled before running |
| Correctness | No timing is taken unless weights and bias match the original V library within a relative 10⁻⁹ |

The settings come from the scaled mode of the original V project. The CSV holds the same
values as the original Excel file, which `scripts/make_shared_data.py --check` confirms. A
CSV was needed because C and C++ have no way to read Excel files in their standard
libraries.

Two details needed care:

- **Summation.** The built-in `sum` of Python (since 3.12) and Ruby corrects rounding errors
  for decimal numbers. That is extra work and gives slightly different digits, so all
  programs use plain loops.
- **Processor target.** Compilers do not agree on a default. Zig targets the processor it
  runs on and Odin targets `x86-64-v2`, while GCC targets the oldest 64-bit processors. A
  shared target prevents this from deciding the ranking. Java compiles while it runs and
  always uses what the processor offers, so it is also measured with that limited.

## Build settings

Each language uses its documented setting for optimized builds. The full commands are in
[languages.toml](../../benchmark/languages.toml).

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

## What was measured

**Training time** covers scaling, the starting estimate, all epochs and the conversion back.
It leaves out reading the file and starting the program. Each program times itself with a
monotonic clock. A process first runs warm-up fits for about 0.3 seconds, at least one,
then timed fits for about 0.7 seconds, at least two. There are 10 processes per language
and size, or 5 if one fit takes over two seconds.

**Total run time** is measured from outside, from starting the program until it ends, for
one fit without warm-up. It includes starting the runtime, reading the CSV file and
printing. There are 20 runs, or 5 for slow ones.

**Peak memory** is the largest resident memory of a run, as reported by GNU `time`. There
are 3 runs.

**Build time** is measured 5 times, with all caches of the compiler emptied, on all
processor cores.

**Size** is that of the executable as built, including symbols. For Java, Python and Ruby
the installed size of the runtime is listed as well.

**Lines of code** leave out blank lines, comments, documentation and tests.

## Statistics

Results are medians with the interquartile range, which holds the middle half of the
values. Fits in one process are not independent of each other, so each process counts once,
by its median. Using several processes as well as several fits follows the advice of
Georges et al. [1] and Kalibera and Jones [2].

The runs of all programs are mixed in a new random order in each round. A slow phase of
the machine then affects all languages, not just one. Training, total run time and memory
runs are pinned to one logical processor.

All samples are kept in `benchmark/results/raw.json`. The tables and figures are generated
from it by `benchmark/report.py`. A second full run is in `raw_repeat.json`, and
`benchmark/compare.py` compares the two.

## Threats to validity

- **One machine.** The laptop ran Linux in a virtual machine (WSL2) under Windows. Its clock
  speed can change with temperature and could not be read from inside.
- **One small program.** Loops over arrays of numbers dominate. The results say little about
  other kinds of software.
- **One version per language.** They were written with AI assistance (Claude). An expert could
  find faster idiomatic code. Only V was tuned further, because its result needed an
  explanation. This is described in [results](results.md).
- **Versions change quickly.** Zig, V and Odin have not reached version 1.0.

## References

1. A. Georges, D. Buytaert and L. Eeckhout. Statistically rigorous Java performance
   evaluation. OOPSLA 2007. <https://dri.es/files/oopsla07-georges.pdf>
2. T. Kalibera and R. Jones. Rigorous benchmarking in reasonable time. ISMM 2013.
   <https://kar.kent.ac.uk/33611/>
