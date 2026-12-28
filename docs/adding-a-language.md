# Adding a language

This takes two steps: make the language known to the tools, and then write a program for one or more
studies. Existing studies keep working without it.

## 1. Make the language known

Add an entry to [languages.toml](../benchmark/languages.toml):

```toml
[go]
name = "Go"
kind = "compiled"              # compiled, jit or interpreted
version = ["go", "version"]    # prints the version on its first line
comment = "//"                 # what a comment line starts with
path = "go/bin"                # inside the toolchain folder; leave out if installed system-wide
```

Then make sure it can be installed. Add an `install_go` function to
[install_toolchains.sh](../benchmark/install_toolchains.sh), with a fixed version and the checksum
published by the project, and add its name to the default list. If the language comes from the
system's package manager instead, add the package to the setup section of the
[README](../README.md).

Two more places need attention for some languages:

- **Runtimes.** If programs need an installed runtime, add its size to `runtime_size` in
  [run.py](../benchmark/run.py). The benchmark stops with a message if you forget.
- **Caches.** If the compiler keeps a cache outside the build folder, add it to `build` in the same
  file. Otherwise only the first build is a clean one.

## 2. Add a program to a study

1. Read the study's `shared/SPEC.md`.
2. Create `languages/KEY/` in the study, with the program and its tests.
3. Add `[programs.KEY]` to its `study.toml`.
4. Check it: `python3 benchmark/check.py STUDY KEY`.

## 3. Measure again

Run the **whole** benchmark of the study again, not only the new language. The programs are measured
in random order in one session, so that a slow phase of the machine affects all of them alike. A
time from another day would not be a fair comparison.

Then update the texts of the study. The tables and figures are generated, but the conclusions are
not.
