# Requirements

What the study had to deliver, and how each point is checked. The requirements of the original
library are [listed separately](../../v-regress/docs/requirements.md).

| Requirement | How it is checked |
|---|---|
| Ten languages, using only their standard libraries | The programs in [languages](../../languages/README.md) |
| Same data, steps, settings and number type | One [specification](../../shared/SPEC.md) |
| Results agree within a relative 10⁻⁹ before any timing | `check.py`, and again in `run.py` at every data size |
| Tests in every implementation | `check.py` runs them all |
| One command reproduces every measurement | `run.py` |
| Median and spread from repeated runs after warm-up | [Benchmark method](../../../../docs/benchmark-method.md) |
