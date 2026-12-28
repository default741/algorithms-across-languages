# One Algorithm, Ten Languages: Linear Regression from Scratch

**Abde Manaaf Ghadiali** (main author)

*December 2026. This study grew out of v-regress, a team project in the V language for Advanced
Software Paradigms (CSCI 6221), a graduate course at George Washington University, in autumn
2023.*

## Abstract

How does linear regression, written from scratch, fare in different programming languages? The
same algorithm was implemented in V, Zig, Nim, Crystal, Odin, C, C++, Java, Python and Ruby,
with standard libraries only and one written specification. All ten programs produce the same
model, equal in every bit, so differences in speed do not come from different arithmetic. On 98,000 rows, Java, C and Odin train in 159 to 169 milliseconds. Python takes 70 times
as long as C, and Ruby 122 times. V takes nine times as long as C although it uses the same C
compiler, because its safe array access hides loops from the optimizer. A documented attribute
removes most of that gap. On the original 98 rows the picture changes: every language finishes
within a tenth of a second, and Java, among the fastest trainers, takes as long as Ruby. The paper describes the
method, the results and their limits.

## 1. Problem

Comparisons of programming languages are easy to get wrong. Programs that seem alike may do
different work, use different compiler settings, or call libraries written in another language.
The fastest language is then simply the one that was asked to do the least.

This study asks a narrow question and tries to answer it fairly: how does linear regression,
written from scratch, fare on the same dataset in ten languages, and where does each one excel or
fall short?

Linear regression suits the purpose. It is small enough to write by hand in every language, its
correct result can be calculated, and its core, loops over arrays of numbers, is found in much
scientific software.

## 2. Background: the V project

The study builds on a linear regression library in V from 2023. Its original version trained
poorly on data with several features. Its gradient calculation had a bug, and house sizes in the
thousands next to bedroom counts in single digits made training stall. Correcting the code and
scaling the features fixed this. The error (RMSE) fell from $3,834 to $1,347, and the weights now
match an exact solution computed with NumPy.

That corrected algorithm is the starting point here, and its results are the reference that every
other program must match.

## 3. Languages

| Group | Languages | Reason |
|---|---|---|
| Less common | V, Zig, Nim, Crystal, Odin | Newer languages that promise the speed of C with more comfort |
| Common, compiled in advance | C, C++ | The usual reference for speed |
| Common, compiled while running | Java | A different way to reach high speed |
| Common, interpreted | Python, Ruby | Widely used, and easy to write |

V and Nim translate to C, so they share GCC with the C and C++ programs. Crystal resembles Ruby,
and Nim resembles Python, which allows direct comparisons of style and speed.

## 4. Method

### The algorithm

The model predicts a price as a weighted sum of features plus a constant, the bias:

> ŷ = w₁x₁ + … + wₖxₖ + b

Each program scales every feature to mean 0 and deviation 1. It starts from an estimate based on
the covariance of each feature with the target. It then runs 500 steps, called epochs, of batch
gradient descent at a learning rate of 0.1, and converts the weights back to the original units.
There is no early stopping.

### Keeping it fair

![Structure of the study](images/study_architecture.svg)

*Figure 1. Structure of the study.*

- **Same work.** A specification fixes every step and the order of every addition. All numbers have
  64 bits. Arrays are allocated once and reused.
- **Same tools.** Only standard libraries are allowed, on one thread. The built-in `sum` of Python
  and Ruby is not used, because it corrects rounding errors [1, 2] and so does extra work.
- **Same processor target.** Compilers differ in which processor they assume. All languages compiled
  in advance were built for `x86-64-v2`.
- **Documented settings.** Each language uses its own recommended setting for optimized builds, such
  as `-O3` for C or `-prod` for V. Safety checks that these settings keep were left on.
- **Correct first.** A program is timed only if its weights and bias match the original V library
  within a relative 10⁻⁹.

### Data

The dataset has 98 rows with three features (size, bedrooms and bathrooms) and a price. One fit on
it takes a fraction of a millisecond in fast languages. The rows were therefore also repeated 10,
100 and 1,000 times. These scaled copies add work but no information, and the model must stay the
same.

### Measurements

Each program was started 10 times for each data size, or 5 times if one fit took over two seconds.
Every process first ran warm-up fits and then several timed ones. Each process counts once, by its
median, and the tables show the median of these. This follows published advice on benchmarking [3,
4]. The programs ran in random order on one processor core.

The machine was a laptop with an AMD Ryzen 7 7745HX, running Ubuntu 26.04 in a virtual machine
(WSL2). The versions were V 0.5.3, Zig 0.17.1, Nim 2.4.4, Crystal 1.22.3, Odin dev-2026-12a, GCC
15.2, OpenJDK 25, Python 3.14.4 and Ruby 4.0.10.

## 5. Results

### The models are identical

All ten languages gave the same weights, bias, RMSE and R², equal in every bit, at every data size.
The RMSE is $1,346.98 and R² is 0.996.

### Training time

Java, C and Odin lie within 7% of each other, too close to name a winner on one machine. Ruby's
optional YJIT compiler makes it 1.4 times faster, which still leaves it behind Python.

![Training time by language](images/language_training_time.svg)

*Figure 2. Median training time on 98,000 rows, with three extra settings.*

| Language | Training, 98,000 rows (ms) | Relative to C | Whole run, 98 rows (ms) | Peak memory (MiB) | Code lines |
|---|---:|---:|---:|---:|---:|
| Java | 159 | 1.0× | 61.2 | 118 | 237 |
| C | 163 | 1.0× | 1.8 | 8.9 | 342 |
| Odin | 169 | 1.0× | 1.8 | 8.7 | 301 |
| Zig | 188 | 1.2× | 1.7 | 9.0 | 217 |
| C++ | 189 | 1.2× | 2.4 | 10.9 | 236 |
| Nim | 225 | 1.4× | 1.9 | 12.2 | 151 |
| Crystal | 264 | 1.6× | 4.2 | 14.0 | 185 |
| V | 1,472 | 9.0× | 3.7 | 28.8 | 234 |
| Python | 11,475 | 70× | 36.2 | 53.1 | 178 |
| Ruby | 19,934 | 122× | 57.6 | 43.0 | 150 |

*Table 1. Main results. Memory is for 98,000 rows. Lines leave out tests, comments and blank lines.*

### Small data changes the order

For a single run on the original 98 rows, starting the program counts for more than training. The
languages compiled in advance finish in under 5 ms. Java needs 61 ms, because it must start its
runtime and compile the code first. Python needs 36 ms, and Ruby 58 ms. None of this would be noticed by a person
waiting for the result.

### Building

A clean build took 0.26 s in C, 0.55 s in Java and 1.8 s in Nim. It took 12.7 s in Zig and 19.5 s in V,
the longest. Later builds are faster, since compilers keep intermediate results.

### Repeatability

The whole benchmark was repeated from a fresh copy with newly installed tools. All models were again
identical. Training times changed by 0.6% (median), and by at most 3.4% on 98,000 rows, where the
order of the languages stayed the same. Java and Ruby swapped places in the whole run on 98 rows, so
they cannot be ranked there.

## 6. Analysis

### Why V was nine times slower than C

V produces C code, which GCC then optimizes, so its result was a surprise. The generated code showed
the reason. In V 0.5.3 each safe array access calls a function that copies the array's description.
GCC cannot look inside the call, and so cannot optimize the loop around it.

V documents an attribute, `@[direct_array_access]`, that skips the checks in chosen functions [5].
With it, training took 189 ms, level with Zig and C++. The price is that a wrong index is no longer
caught.

This does not mean that safety must be slow. Checks cost only 1% in Odin and 5% in Zig.
What matters is whether the compiler can see through them.

### What limits the fastest programs

Allowing wider vector instructions changed the times of the compiled languages by at most 7%. A
likely reason is the sums, which make up 196 million additions per fit. Each must wait for the
previous one, since another order would change the last digits. This would also explain why several
languages end up at nearly the same speed. It was not tested separately.

### The compiler is part of the result

At 9,800 rows, building the C++ program with Clang rather than GCC made it 15% faster, on a par with C.
Part of what looks like a difference between languages is a difference between compilers.

### Speed and code size

![Lines of code and training time](images/language_trade_off.svg)

*Figure 3. Lines of code against training time on 98,000 rows.*

More code did not have to mean more speed. Nim needed 151 lines, one more than Ruby, and trained 89
times faster.

## 7. Where each language excels

The first two columns rest on the measurements. The last is a judgement formed while writing the
programs, and others may disagree.

| Language | Excels at | Falls short on | Judgement |
|---|---|---|---|
| C | Speed, memory, build time | Most code | Safe input handling takes the most care |
| C++ | Speed | Build time | Much less manual work than C, but complex |
| Java | Speed after warm-up | Start-up, memory | Mature tools, suits long-running services |
| Odin | Speed with checks on, memory | Many lines | Easy for C programmers, small community |
| Zig | Speed, self-contained programs | Clean build time | Explicit and careful, still changing |
| Nim | Short code with speed | 1.4 times slower than C | Good value for numerical tools |
| Crystal | Ruby-like code, 75 times faster than Ruby | Build time | A natural step up from Ruby |
| V | Fast with the attribute | Safe array loops, build time | Simple to read, hard to predict |
| Python | Short code, no build | Speed of plain loops | Quickest to write, best libraries |
| Ruby | Fewest lines | Slowest training | Pleasant, but not made for this |

## 8. Limitations

- **One machine.** The laptop ran Linux in a virtual machine, and its clock speed could not be read
  from inside. Close results could change places elsewhere.
- **One program.** The results apply to loops over arrays of numbers. They say little about other
  software or parallel code.
- **One version per language.** The programs were written with AI assistance. An expert may find a
  faster idiomatic version. Only V was studied further, because its result needed an explanation.
- **No numerical libraries.** Python users would normally use NumPy, which runs such loops in
  compiled code. This study measures the language, not that practice.
- **The data.** The larger files repeat 98 rows. The features match a public dataset [6], but the
  origin of the prices is not known. The study shows that the algorithm works, not that it predicts
  real house prices.

## 9. Future work

The benchmark should be repeated on other machines, without a virtual machine. Versions with several
threads, and with libraries such as NumPy, would show how far each language can go in practice.
Following V's development would show whether its safe array access improves.

## 10. Conclusions

For this algorithm, on this data and this machine:

1. The language did not affect the result, only the time to reach it.
2. Seven languages came within a factor of 1.6 of C: C itself, Java, Odin, Zig, C++, Nim and
   Crystal. Plain Python and Ruby were about two orders of magnitude slower.
3. The way a language is implemented can matter more than its category. V shares its compiler with C,
   and still needed an attribute to come close to it.
4. For small data, none of this matters. Any of the ten would do.

## Acknowledgements

The original V library was written in 2023 by Abde Manaaf Ghadiali, Gehna Ahuja, Venkatesh Shanmugam
and Vikra Krishnasamy. The 2026 revision and this study were made with AI assistance from Claude.

## References

1. Python Software Foundation. *Built-in Functions: sum.*
   <https://docs.python.org/3/library/functions.html#sum>
2. Ruby contributors. *Array#sum.* <https://docs.ruby-lang.org/en/master/Array.html>
3. A. Georges, D. Buytaert and L. Eeckhout. Statistically rigorous Java performance evaluation.
   OOPSLA 2007. <https://dri.es/files/oopsla07-georges.pdf>
4. T. Kalibera and R. Jones. Rigorous benchmarking in reasonable time. ISMM 2013.
   <https://kar.kent.ac.uk/33611/>
5. V contributors. *V Documentation.* <https://github.com/vlang/v/blob/master/doc/docs.md>
6. M Yasser H. *Housing Prices Dataset.* Kaggle, CC0.
   <https://www.kaggle.com/datasets/yasserh/housing-prices-dataset>

The code, data and all measurements are at <https://github.com/default741/algorithms-across-languages>.
