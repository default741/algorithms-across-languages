# Benchmark method

All studies are measured in the same way, by the tools in `benchmark/`. This page explains how. What
a study compares, and what it keeps equal, is described in the study itself.

## Rules for every study

- **One specification.** All programs of a study do the same work, as set out in its `SPEC.md`.
- **Correct first.** Nothing is timed until a program's result matches the expected one within the
  study's tolerance. This is checked at every input size.
- **Documented settings.** Each language uses its own documented setting for optimized builds. Safety
  checks that this setting keeps are left on.
- **One processor target.** All languages compiled in advance are built for `x86-64-v2`. Compilers do
  not agree on a default: Zig targets the processor it runs on and Odin targets `x86-64-v2`, while
  GCC targets the oldest 64-bit processors. A shared target prevents this from deciding the
  ranking. Java compiles while it runs, and uses what the processor offers.

A study can add **variants**, such as another compiler or other safety settings. They show how much
such choices matter.

## What is measured

**Timed work** is the core of the algorithm, for example the training of a model. Each program
times itself with a monotonic clock, and leaves out starting up and reading the input. A process
first does warm-up runs for about 0.3 seconds, at least one, then timed runs for about 0.7 seconds,
at least two. There are 10 processes per program and size, or 5 if one run takes over two seconds.

**Total run time** is measured from outside, from starting the program until it ends, without
warm-up. It includes starting the runtime, reading the input and printing. There are 20 runs, or 5
for slow programs.

**Peak memory** is the largest resident memory of a run, as reported by GNU `time`. There are 3
runs.

**Build time** is measured 5 times, with all caches of the compiler emptied, on all processor
cores.

**Size** is that of the executable as built, including symbols. For Java, Python and Ruby the
installed size of the runtime is listed as well.

**Lines of code** leave out blank lines, comments, documentation and tests.

## Statistics

Results are medians with the interquartile range, which holds the middle half of the
values. Fits in one process are not independent of each other, so each process counts once,
by its median. Using several processes as well as several fits follows the advice of
Georges et al. [1] and Kalibera and Jones [2].

The runs of all programs are mixed in a new random order in each round. A slow phase of
the machine then affects all languages, not just one. Training, total run time and memory
runs are pinned to one logical processor.

All samples are kept in `results/raw.json` of the study. The tables and figures are generated from it
by `benchmark/report.py`. Where a second full run exists, it is in `raw_repeat.json`, and
`benchmark/compare.py` compares the two.

## Threats to validity

- **One machine.** The measurements so far come from one laptop, which ran Linux in a virtual machine
  (WSL2) under Windows. Its clock speed can change with temperature and could not be read from
  inside.
- **Versions change quickly.** Zig, V and Odin have not reached version 1.0. Every study records the
  versions it used.
- **Studies are not comparable with each other** if they were measured on different machines, dates or
  versions.

## References

1. A. Georges, D. Buytaert and L. Eeckhout. Statistically rigorous Java performance
   evaluation. OOPSLA 2007. <https://dri.es/files/oopsla07-georges.pdf>
2. T. Kalibera and R. Jones. Rigorous benchmarking in reasonable time. ISMM 2013.
   <https://kar.kent.ac.uk/33611/>
