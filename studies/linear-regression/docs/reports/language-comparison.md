# Language comparison

Where does each language excel, and where does it fall short? The measurements come from the
[results](results.md). They cover one small numerical program on one laptop.

**Measured** marks findings from the benchmark. **Judgement** marks opinions formed while the
ten versions were written with AI assistance. They are subjective, and someone with more
experience in a language may disagree.

## Overview

| Language | Excels at | Falls short on |
|---|---|---|
| [C](#c) | Speed, memory, build time | Most code, manual memory |
| [C++](#c-1) | Speed with a rich standard library | Slow builds for its size, complexity |
| [Java](#java) | Speed after warm-up, mature tools | Start-up, memory |
| [Odin](#odin) | Level with C, with checks on | Small ecosystem, no version 1.0 |
| [Zig](#zig) | Speed, self-contained programs | Changing interfaces, slow clean builds |
| [Nim](#nim) | Short code that runs fast | Smaller community |
| [Crystal](#crystal) | Ruby-like code at compiled speed | Slow release builds |
| [V](#v) | Readable, simple language | Slow safe array access, slowest builds |
| [Python](#python) | Easy to write, largest choice of libraries | 70 times slower in plain loops |
| [Ruby](#ruby) | Shortest code | Slowest training |

Training times below are for 98,000 rows, and total times for one run on the original 98.

## Languages compiled in advance

### C

- **Measured:** 163 ms of training, 9 MiB of memory, a 21 KiB program and the fastest build
  (0.26 s). It also needed the most code, with 342 lines.
- **Judgement:** Reading a CSV file safely took more care than the regression itself. Every
  allocation and error has to be handled by hand. Tools such as the address sanitizer help, but
  must be switched on.

### C++

- **Measured:** 189 ms with GCC. At 9,800 rows, Clang made it 15% faster, level with C. It took 236
  lines, 106 fewer than C, and 5.7 s to build.
- **Judgement:** Containers that release their own memory remove most of C's manual work. The size
  of the language is the price: there are many ways to write each step.

### Odin

- **Measured:** 169 ms, level with C, while still checking array bounds. It used the least memory
  (8.7 MiB).
- **Judgement:** Easy to pick up for anyone who knows C. The test runner also reports memory leaks.
  The language has no version 1.0 yet, and its community is small.

### Zig

- **Measured:** 188 ms, or about 5% slower with safety checks on. Its program needs no shared
  system libraries. A clean build took 12.7 s.
- **Judgement:** Memory use is visible in every function signature, and the test allocator reports
  leaks. At version 0.17, interfaces for files and clocks still change, so examples for
  older versions may not work.

### Nim

- **Measured:** 225 ms with 151 lines, the best combination of short code and speed. It built in
  1.8 s.
- **Judgement:** Reads much like Python, but is checked and compiled. Good value for small
  numerical tools. Finding help is harder than for Python.

### Crystal

- **Measured:** 264 ms with 185 lines. That is 75 times faster than Ruby, whose syntax it resembles.
  A release build took 8.7 s.
- **Judgement:** The Ruby version could be carried over almost line by line. Most types are worked
  out by the compiler.

### V

- **Measured:** 1,472 ms with normal safety, nine times slower than C. With the
  `@[direct_array_access]` attribute it took 189 ms. A clean build took 19.5 s, the longest of all.
- **Judgement:** The language is small and easy to read, and formatting and testing are built in. Its
  speed depends on details that the code does not show, such as how a loop is
  written. Modules also still change: `json` was replaced by `json2`, although V's formatter can
  update the code.

## A language compiled while running

### Java

- **Measured:** 159 ms after warm-up, level with C. A single run on the original data took 61 ms, about
  as long as Ruby's, and memory peaked at 118 MiB.
- **Judgement:** Suits long-running services, where start-up hardly counts. Records make the code
  shorter than Java's reputation suggests. Documentation and tools are excellent.

## Interpreted languages

### Python

- **Measured:** 11,475 ms, 70 times slower than C, with 178 lines. There is no build step.
- **Judgement:** The quickest to write and change. Real projects would use NumPy, which does such
  loops in compiled code. This study rules that out, so it shows the cost of plain Python loops,
  not of machine learning in Python.

### Ruby

- **Measured:** 19,934 ms, 122 times slower than C, or 13,978 ms with YJIT. It had the fewest lines
  (150).
- **Judgement:** Pleasant, compact code. Numerical work is not what Ruby is mostly used for, and it
  shows here.

## Tools and ecosystem

| Language | Tests | Formatter | Status |
|---|---|---|---|
| C, C++ | Separate | Separate | Standardized |
| Java | Separate | Separate | Long-term support releases |
| Python | In the standard library | Separate | Stable |
| Ruby | Installed with Ruby | Separate | Stable |
| Nim | In the standard library | Included | Stable (2.x) |
| Crystal | Built in | Built in | Stable (1.x) |
| Zig | Built in | Built in | Before 1.0 |
| V | Built in | Built in | Before 1.0 |
| Odin | Built in | Separate | Before 1.0 |

**Judgement:** The newer languages include their tools from the start. The older ones have more
libraries, more documentation and more people to ask.

## Which one to choose

For a program like this one, based on these measurements:

- **For a small dataset, any of them.** Every language finished the original data in under a tenth
  of a second. Choose the one you know.
- **For large data in plain loops,** a compiled language or Java. C, Odin and Java were fastest.
- **For short code and speed together,** Nim, then Crystal.
- **For a program that starts often and runs briefly,** any language compiled in advance. All
  seven finished in under 5 ms.
- **For V,** measure first. If array loops dominate, use an index and consider
  `@[direct_array_access]` for functions whose indices are known to be valid.

These conclusions do not cover other kinds of programs, parallel code or numerical libraries.
