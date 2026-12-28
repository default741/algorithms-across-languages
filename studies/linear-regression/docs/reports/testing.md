# Testing

Every implementation has the same five kinds of test:

1. The shared CSV loads with the right size and values.
2. A missing file and seven kinds of malformed input are rejected.
3. Data that follows y = 2a − 3b + 5 gives back these coefficients.
4. A constant feature gets weight 0.
5. The shared data gives the expected results, within a relative 10⁻⁹.

`benchmark/check.py` runs them all. It then runs each program on the shared data, compares the
models bit by bit, and checks that a missing file gives exit status 1. The C and C++ tests are
built with sanitizers that report memory errors, and the test tools of Zig and Odin report
memory leaks.

All tests pass, and all ten models are identical in every bit. The benchmark repeats the
comparison at four data sizes and with every extra setting. The measurements are in
[results](results.md).

The tests of the original library are described in its [evaluation](../../v-regress/docs/evaluation.md).
