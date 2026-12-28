# Results

Ten programs trained the same model in the same way. This report gives the main numbers and
what they show. All measurements, with their spread, are in the
[generated tables](../../results/tables.md). The [benchmark method](../../../../docs/benchmark-method.md)
explains how they were taken.

These results hold for this program, these versions and one laptop. They are not a general
ranking of languages.

## Accuracy

All ten languages gave the same weights, bias, RMSE and R², **equal in every bit**, at all four
data sizes. They also match the original V library exactly.

| Size | Bedrooms | Bathrooms | Bias | RMSE | R² |
|---|---|---|---|---|---|
| 9.924 | −228.539 | 179.895 | 13645.319 | 1,346.98 | 0.99594 |

The choice of language therefore had no effect on the quality of the model, and differences in
speed do not come from different arithmetic. They come from the languages, their compilers and
the way each program was written.

## Training time

![Training time by language](../images/timed_work.svg)

*Median time for one fit on 98,000 rows (scaled copies), 500 epochs.*

| Language | 98 rows (ms) | 98,000 rows (ms) | Relative to C |
|---|---:|---:|---:|
| Java | 0.114 * | 159 | 1.0× |
| C | 0.121 | 163 | 1.0× |
| Odin | 0.141 | 169 | 1.0× |
| Zig | 0.144 | 188 | 1.2× |
| C++ | 0.154 | 189 | 1.2× |
| Nim | 0.206 | 225 | 1.4× |
| Crystal | 0.212 | 264 | 1.6× |
| V | 1.39 | 1,472 | 9.0× |
| Python | 10.4 | 11,475 | 70× |
| Ruby | 21.0 | 19,934 | 122× |

\* After 5,000 warm-up fits. With the usual warm-up, Java took 0.228 ms, with a wide spread,
because some processes were still compiling.

**Java, C and Odin are practically level.** Their medians lie within 7% of each other. That
is too close to name a winner on one machine.

**Six of the seven languages compiled in advance are within a factor of 1.6 of C.** V is the
exception.

**Python and Ruby are about two orders of magnitude slower.** Ruby's YJIT compiler makes it 1.4
times faster (13,978 ms), which still leaves it behind Python.

## Why V was slow, and how to fix it

V translates to C and uses the same GCC as the C program, so a factor of nine was
unexpected. The generated C code showed the cause. In V 0.5.3 every safe array access is a
call to a function that also copies the array's description. GCC cannot see through the
call, and so cannot optimize the loop.

| V program | 98,000 rows (ms) | Relative to C |
|---|---:|---:|
| Original library, new arrays in every epoch | 1,931 | 11.8× |
| New version, reusing its arrays | 1,472 | 9.0× |
| New version with `@[direct_array_access]` | 189 | 1.2× |

The attribute is V's documented way to skip the checks in chosen functions. It made V 7.8
times faster, on a par with Zig and C++. The price is safety: a wrong index is no longer
caught.

Two related findings, at 9,800 rows:

- Loops over values (`for i, z in column`) took 298 ms, and loops over an index 145 ms. V calls a
  function for each element in the first form, even with the attribute.
- The option `-no-bounds-checking` helped little (134 ms). It removes the check but not the
  function call.

## What limits the fast languages

Wider vector instructions changed the times by at most 7% in the languages compiled in
advance. Java became 1.18 times slower without them.

A likely reason is the sums. Each epoch has four of them, which makes 196 million additions in
a fit on 98,000 rows. They must be done in order, since a different order would change the last
digits. The processor cannot do such a chain in parallel. This explanation fits the
measurements but was not tested on its own.

The compiler matters too. C++ took 189 ms with GCC at the largest size, and at 9,800 rows
switching to Clang cut its time by 15%, to the level of C. The C program was equally fast with both.

Bounds checks cost little where the compiler can see the loop: 5% in Zig, 1% in Odin, and no
measurable gain from switching them off in Nim.

## Total run time

For a single fit from start to finish, starting up counts as well.

| Language | 98 rows (ms) | 98,000 rows (ms) |
|---|---:|---:|
| Zig | 1.67 | 196 |
| Odin | 1.77 | 179 |
| C | 1.79 | 178 |
| Nim | 1.93 | 241 |
| C++ | 2.43 | 199 |
| V | 3.75 | 1,545 |
| Crystal | 4.20 | 287 |
| Python | 36.2 | 11,385 |
| Ruby | 57.6 | 20,163 |
| Java | 61.2 | 500 |

**On the real dataset the order changes.** Java, among the fastest trainers after warm-up, drops to
the back with Ruby, because it has to start its runtime and compile first. The two are too close to
rank: in a repeat of the benchmark Ruby was the slower one. Python finishes before both. And every
language is done in under a tenth of a second, so nobody would notice the difference.

## Memory

![Peak memory by language](../images/memory.svg)

*Peak memory for one fit on 98,000 rows.*

C, Odin and Zig need about 9 MiB. V needs 29 MiB, Ruby 43, Python 53 and Java 118. Java
reserves memory in advance for its garbage collector, so its figure is partly a choice and
could be limited with options.

## Building and size

| Language | Clean build (s) | Program (KiB) | Installed runtime (MiB) |
|---|---:|---:|---:|
| C | 0.26 | 21 | none |
| Java | 0.55 | 13 | 330 |
| Nim | 1.8 | 170 | none |
| Odin | 3.1 | 341 | none |
| C++ | 5.7 | 169 | none |
| Crystal | 8.7 | 790 | none |
| Zig | 12.7 | 4,237 | none |
| V | 19.5 | 1,824 | none |
| Python | none | 8 | 34 |
| Ruby | none | 6 | 127 |

These are builds with every cache emptied, so later builds are faster. Executables include
symbols. Without them Zig's shrinks from 4,237 to 561 KiB. It is also the only one that needs
no shared system libraries. The size of a runtime depends on how it was packaged.

## Lines of code

![Lines of code and training time](../images/trade_off.svg)

*Lines of code against training time on 98,000 rows.*

Ruby (150) and Nim (151) needed the fewest lines, and C (342) the most. Nim comes closest to
offering both: as short as Ruby, and 89 times faster.

## Repeatability

The whole benchmark was run a second time, from a fresh copy of the project with newly installed
toolchains. All models were again identical. The two runs differ little:

| Measure | Typical change | Largest change |
|---|---:|---|
| Training time | 0.6% | +19.3% (V, 98 rows), then −8.0% (V with iterator loops) |
| Total run time | 1.3% | −8.8% (Java, 98 rows) |
| Peak memory | 0.5% | +10.1% (Ruby, 98,000 rows) |
| Clean build | 1.4% | −3.4% (Java) |

The typical change is the median over all programs and sizes. At 98,000 rows no training time
changed by more than 3.4%, and the order of the languages stayed the same. V was 8.7 times slower
than C instead of 9.0, and Python 68 times instead of 70.

So differences of a few percent mean nothing here, while the main findings held in both runs. This
shows repeatability on one machine only. `python3 benchmark/compare.py linear-regression` makes the comparison.

What this means for choosing a language is discussed in the
[language comparison](language-comparison.md).
