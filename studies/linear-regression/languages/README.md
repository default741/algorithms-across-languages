# Ten implementations

Every folder holds the same program: linear regression from scratch, as defined in
[shared/SPEC.md](../shared/SPEC.md). Each has three parts, named in the style of its
language: loading the data, the regression, and a small command line program.

| Folder | Language | Test tool | Code style |
|---|---|---|---|
| [v](v) | V | `v test` (built in) | `v fmt` |
| [zig](zig) | Zig | `zig test` (built in) | `zig fmt` |
| [nim](nim) | Nim | `unittest` (standard library) | NEP 1 naming |
| [crystal](crystal) | Crystal | `crystal spec` (built in) | `crystal tool format` |
| [odin](odin) | Odin | `odin test` (built in) | Style of the core library |
| [c](c) | C17 | A small test program, with sanitizers | Four spaces, 100 columns |
| [cpp](cpp) | C++23 | A small test program, with sanitizers | Four spaces, 100 columns |
| [java](java) | Java 25 | A small test program | Google Java Style, AOSP indentation |
| [python](python) | Python 3 | `unittest` (standard library) | PEP 8, checked with Ruff |
| [ruby](ruby) | Ruby 4 | Minitest (installed with Ruby) | Ruby Style Guide |

C, C++ and Java have no test framework in their standard library, so their tests are plain
programs. The C and C++ tests are built with the address and undefined behaviour
sanitizers, which report memory errors.

All commands for building, running and testing are in
[study.toml](../study.toml). To test everything, or only some
languages, run this from the root of the repository:

```shell
python3 benchmark/check.py linear-regression
python3 benchmark/check.py linear-regression zig ruby
```

The original V library in [v-regress](../v-regress/README.md) is separate and unchanged. The V program here is a new
version that reuses its arrays, as the specification requires.
