# Limitations and future work

The limits of the original library are [listed separately](../../v-regress/docs/limitations.md).

- **One machine.** All times come from one laptop, with Linux in a virtual machine. Close
  results, such as those of Java, C and Odin, could change places elsewhere.
- **One task.** The program loops over arrays of numbers. It says little about text, networks,
  parallel code or large programs.
- **One version per language**, written with AI assistance. An expert may find a faster one.
- **Repeated data.** The larger files repeat the same 98 rows.
- **No numerical libraries.** The study compares languages, not the tools that people would use
  for machine learning in them.
- **Subjective parts.** Ease of development, tools and ecosystem are opinions.
- **A moment in time.** V, Zig and Odin change quickly.

## Future work

1. Repeat the benchmark on another machine, without a virtual machine.
2. Add versions with numerical libraries, such as NumPy, to show what they gain.
3. Repeat it with several threads.
4. Follow V's development, to see whether safe array access becomes faster.
