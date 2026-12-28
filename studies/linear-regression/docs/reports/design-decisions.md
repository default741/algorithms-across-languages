# Design decisions

These decisions concern the linear regression study. Those behind the shared tools are in the
[architecture](../../../../docs/architecture.md), and those behind the original library in
[its own documents](../../v-regress/docs/design-decisions.md).

**A written specification.** The steps and the order of every addition are fixed in
[SPEC.md](../../shared/SPEC.md). Without this, small differences in the arithmetic could be
mistaken for differences between languages. It paid off: all results are equal in every bit.

**A new V version next to the old library.** The library allocates new arrays in every epoch.
The specification reuses them. Changing the library would have altered the original work, so
the V program in `languages/v` is separate. Both were measured.

**CSV instead of Excel.** C and C++ cannot read Excel files with their standard libraries.

**Idiomatic code, within the rules.** Each program follows the habits of its language. C++ uses
algorithms such as `inner_product`, Ruby uses blocks, and Zig passes allocators. None was
tuned by hand, with one exception: V is also shown with an attribute that explains its result.

**Raw samples are kept.** The tables and figures are generated from them. Numbers cannot drift
apart from the measurements, and others can analyse them in their own way.
