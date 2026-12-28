# Learning guide

This guide explains the general terms used in this repository: programming, testing, how languages
run, and benchmarking. You need no background in any of the languages.

Each study explains the terms of its own algorithm. The examples below come from the first study,
[linear regression](../studies/linear-regression/docs/learning-guide.md).

Each entry has a short definition, a plain explanation and its use in this project.

1. [Programming basics](#1-programming-basics)
2. [Software paradigms](#2-software-paradigms)
3. [How languages run](#3-how-languages-run)
4. [Testing](#4-testing)
5. [Benchmarking](#5-benchmarking)

## 1. Programming basics

### V

**Definition:** A compiled, statically typed programming language, also called Vlang.

**In plain words:** A compiler turns the source code into a program before it runs.
*Statically typed* means that the kind of every value, such as text or number, is known
and checked at that point.

**In this project:** Everything except plotting is written in V.

### Module

**Definition:** A named group of code with its own public functions.

**In plain words:** A module is like a department in a company. Others use its services
without knowing how the work is done inside.

**In this project:** Each folder in `src`, such as `tabular`, is a module. Functions marked
`pub` can be used from outside.

### Struct

**Definition:** A type that groups related values, called fields.

**In plain words:** It is like a form with named boxes to fill in.

**In this project:** `LinearRegression` groups the weights, the bias, the learning rate and
other settings.

### Method

**Definition:** A function attached to a type.

**In plain words:** Instead of `mean(series)`, you write `series.fmean()`.

**In this project:** `fit_model`, `predict` and `score` are methods of `LinearRegression`.

### Mutable and immutable

**Definition:** A mutable value can change after it is created. An immutable one cannot.

**In plain words:** Immutable is written in pen, mutable in pencil.

**In this project:** V values are immutable unless marked `mut`. In
`fit_model(mut x, mut y)`, the `mut` warns the reader that the arguments could be changed.

### Result type

**Definition:** A return type that holds either a value or an error. V writes it as `!T`.

**In plain words:** The function hands you a box that contains the answer or a note saying
what went wrong. You must deal with both cases.

**In this project:** `read_xlsx_v.parse` returns `![][]string`. If the file is missing, `main`
prints the error and stops:

```v
run(options) or {
	eprintln(err)
	exit(1)
}
```

### Exit code

**Definition:** A number a program returns when it ends. Zero means success.

**In plain words:** It tells other programs whether things went well, without them having to
read the text on the screen.

**In this project:** 0 is success, 1 is a failure while running, and 2 is an invalid option.

### Floating-point number

**Definition:** The usual way for computers to store numbers with decimals.

**In plain words:** Only a limited number of digits fits, so results can be off by a tiny
amount. That is harmless until something makes it bigger, such as repeated rounding.

**In this project:** Numbers use the 64-bit type `f64`. The original code rounded the weights to
three decimals after every step. A change of 0.0004 was rounded away each time, so
training could stand still.

### NaN

**Definition:** "Not a number", the result of an undefined calculation such as 0 / 0.

**In plain words:** It spreads: any calculation with NaN gives NaN. Every comparison
with it is false.

**In this project:** The original `sqrt(0)` computed 0 / 0. The loop waited for a comparison
that could never be true, so it never ended.

### JSON

**Definition:** A text format for structured data, readable by most languages.

**In plain words:** It is a common language for programs that would not otherwise understand
each other.

**In this project:** V writes the plot data as JSON, and the Python script reads it.

## 2. Software paradigms

A *paradigm* is a general way of organising a program. Most programs mix several.

### Procedural programming

**Definition:** Writing a program as steps that change its state.

**In plain words:** A recipe: do this, then that, and repeat until done.

**In this project:** `run` in `main.v` and the training loop.

### Functional programming

**Definition:** Building programs from functions that transform values, with few changes to state.

**In plain words:** An assembly line: each station takes something in and passes something new on.

**In this project:** `tags.filter(it.name == 'si').map(it.text())` keeps the text tags, then takes the
text from each.

### Higher-order function

**Definition:** A function that takes or returns another function.

**In plain words:** You hand someone a rule as well as the data: "read on until *this* is true".

**In this project:** `parse_until` in the XML parser receives a function that decides where to stop.

### Inheritance and composition

**Definition:** With inheritance, a type is a special kind of another type. With composition, it
contains other types.

**In plain words:** A car *is* a vehicle, but it *has* an engine.

**In this project:** V has no inheritance. A `DataFrame` contains `Series`, and `XMLParser` embeds a
`Parser`, which lets it use the parser's fields and methods directly.

### Interprocess communication

**Definition:** The exchange of data between running programs.

**In plain words:** Two people in separate rooms pass notes.

**In this project:** V starts Python and leaves the note in a JSON file.

## 3. How languages run

### Compiled language

**Definition:** A language that is translated into processor instructions before the program
runs.

**In plain words:** A book translated in advance. Translating takes time, but reading it is
fast.

**In this project:** C, C++, V, Zig, Nim, Crystal and Odin work this way. V and Nim are first
translated to C, which GCC then compiles.

### Interpreted language

**Definition:** A language whose programs are carried out by another program, the
interpreter, step by step.

**In plain words:** A live interpreter at a meeting. You can start at once, but every sentence
takes longer.

**In this project:** Python and Ruby. For each addition the interpreter must find out what kind
of values it has, and then add them.

### Just-in-time (JIT) compiler

**Definition:** A compiler that translates parts of a program while it runs, once they have been
used often.

**In plain words:** The live interpreter writes down the sentences that keep coming back, and
from then on reads them out.

**In this project:** Java always uses one. Ruby has one called YJIT, which must be switched on.

### Runtime

**Definition:** The software that must be installed or built in for a program to run.

**In plain words:** A record needs a record player.

**In this project:** Java, Python and Ruby programs need theirs installed. The compiled programs
carry a small one inside, or none.

### Garbage collection

**Definition:** Automatic release of memory that a program no longer uses.

**In plain words:** Someone clears the empty plates, so you do not have to. It is convenient, but
the waiter needs room and time to work.

**In this project:** Java, Python, Ruby and Crystal manage memory automatically. In C, Zig and
Odin the program releases its memory itself.

### Boxed number

**Definition:** A number stored as an object with extra information, reached through a
reference.

**In plain words:** Each number sits in its own labelled box, rather than next to the others on a
shelf.

**In this project:** Python lists hold references to boxed numbers. An array in C holds the
numbers themselves.

### Bounds check

**Definition:** A test, at every access, that an index lies inside the array.

**In plain words:** Checking that the shelf exists before you put something on it.

**In this project:** Reading past the end of an array stops a V, Nim, Crystal, Odin or Java
program with an error. In C it silently gives a wrong value or crashes.

### Optimizing compiler

**Definition:** A compiler that rewrites a program so that it runs faster but gives the same
result.

**In plain words:** A cook who reads the whole recipe first and prepares things in a better
order.

**In this project:** `-O3` asks GCC for this. The compiler needs to see the whole loop. In V, a
function call inside the loop hid it, as explained in [results](../studies/linear-regression/docs/reports/results.md).

### SIMD and vectorization

**Definition:** SIMD instructions do the same calculation on several numbers at once. A compiler
that uses them has *vectorized* the loop.

**In plain words:** Stamping four letters with one wide stamp.

**In this project:** Loops that treat each row separately can be vectorized. Sums cannot, because
adding in a different order would change the last digits, and the rules forbid that.

### Floating-point order

**Definition:** With limited digits, (a + b) + c can differ slightly from a + (b + c).

**In plain words:** Rounding happens after every step, so the order of the steps matters.

**In this project:** All ten programs add in the same order. Their results are therefore equal in
every bit, not just close.

## 4. Testing

### Unit test

**Definition:** Code that checks a small part of a program automatically.

**In plain words:** A checklist that runs itself.

**In this project:** V tests are in files ending in `_test.v`. Run them with `v test src`.

### Regression test

**Definition:** A test that makes sure a fixed bug does not come back.

**In plain words:** The word has nothing to do with linear regression. Here it means *going
backwards*.

**In this project:** Several tests are marked `Regression test` and describe the original bug.

### Checking the tests

**Definition:** Putting a bug into the code on purpose to see whether a test fails. This is the idea
behind *mutation testing*.

**In plain words:** You test a smoke alarm with smoke.

**In this project:** Six original bugs were put back one at a time, and the tests failed each time.

### Baseline

**Definition:** A recorded result used for comparison.

**In plain words:** The "before" photo.

**In this project:** The output of the original code is saved in
[original_output.txt](../studies/linear-regression/v-regress/docs/results/original_output.txt).

## 5. Benchmarking

### Benchmark

**Definition:** A measurement of how a program performs, under conditions that can be repeated.

**In plain words:** A race with the same track, distance and rules for everyone.

**In this project:** `benchmark/run.py` runs all measurements of a study. Its rules are in the
[benchmark method](benchmark-method.md).

### Warm-up

**Definition:** Runs before the measurement whose times are thrown away.

**In plain words:** A runner warms up before the race.

**In this project:** Java is slow at first, until its JIT compiler has done its work. All
languages get the same warm-up.

### Median and interquartile range

**Definition:** The median is the middle value. The interquartile range holds the middle half of
the values.

**In plain words:** Line up all results by size. The median stands in the middle. The range shows
how far the people around the middle stand apart.

**In this project:** All times are given this way. One very slow run hardly affects them, while it
would pull an average up.

### Monotonic clock

**Definition:** A clock that only moves forward.

**In plain words:** A stopwatch, rather than a wall clock that someone may adjust.

**In this project:** Every program uses one to time its training.

### Peak memory

**Definition:** The largest amount of memory a program used at any moment.

**In plain words:** The size of table you need for the busiest moment of the meal.

**In this project:** GNU `time` reports it for each program.

### Scaled copies

**Definition:** The same rows repeated to make a larger file.

**In plain words:** Photocopying a form 1,000 times to test the speed of a clerk. It gives more
work, not more information.

**In this project:** The original 98 rows are repeated up to 1,000 times. The fitted model stays
the same.

### Confounding factor

**Definition:** Something other than what you study that affects the result.

**In plain words:** One runner is faster, but also had the wind behind them.

**In this project:** C and Zig use different compilers, so C is also built with Clang, which is
based on the same technology as Zig's compiler. That shows how much the compiler matters.

## Where to go next

- [Benchmark method](benchmark-method.md) shows how these ideas are applied.
- [Linear regression: learning guide](../studies/linear-regression/docs/learning-guide.md) explains the
  algorithm of the first study.
