"""Turn the raw samples of a study into tables and figures.

Reads results/raw.json of the study and writes results/tables.md, results/summary.csv and
three figures in docs/images/. Needs the packages in requirements-dev.txt.

Usage: python benchmark/report.py STUDY
"""

import csv
import json
import math
import re
import statistics
import sys

import plotly.graph_objects as go
from common import Program, Spread, Study, load_study, process_medians, spread

INK, MUTED, GRID = "#191919", "#666666", "#ebebeb"
KINDS = {
    "compiled": ("Compiled before running", "#257de0"),
    "jit": ("Compiled while running", "#f47230"),
    "interpreted": ("Interpreted", "#00b894"),
}
GROUPS = {
    "compiler": "Another compiler for the same code:",
    "checks": "Safety checks and loop styles:",
    "cpu": "Another processor target or instruction set:",
}


def digits(value: float) -> str:
    """Format a number with three significant digits and thousands separators."""
    if value >= 100:
        return f"{value:,.0f}"
    return f"{value:.1f}" if value >= 10 else f"{value:.2f}" if value >= 1 else f"{value:.3f}"


def with_range(values: Spread, factor: float = 1) -> str:
    """Format a median with its interquartile range."""
    middle, low, high = (digits(value * factor) for value in values)
    return f"{middle} ({low}–{high})"


def table(header: list[str], rows: list[list[str]]) -> str:
    """Return a Markdown table."""
    lines = [header, ["---"] + ["---:"] * (len(header) - 1), *rows]
    return "\n".join("| " + " | ".join(line) + " |" for line in lines)


def log_ticks(low: float, high: float) -> list[float]:
    """Return round values (1 and 3 times powers of ten) between two positive numbers."""
    exponents = range(math.floor(math.log10(low)), math.ceil(math.log10(high)) + 1)
    ticks = [factor * 10.0**exponent for exponent in exponents for factor in (1, 3)]
    return [tick for tick in ticks if low <= tick <= high]


class Report:
    """The tables and figures of one study."""

    def __init__(self, study: Study) -> None:
        """Read the raw samples of a study."""
        self.study = study
        path = study.folder / "results" / "raw.json"
        self.raw = json.loads(path.read_text(encoding="utf-8"))
        self.largest = max(study.sizes)
        self.main = sorted(study.main_programs(), key=lambda p: self.timed(p, self.largest)[0])
        self.extra = [p for p in study.programs.values() if p.group == "extra"]

    def timed(self, program: Program, scale: int) -> Spread:
        """Return the time of the timed work in milliseconds."""
        return spread(process_medians(self.raw["timed_ns"][f"{program.key}@{scale}"]))

    def memory(self, program: Program, scale: int) -> float:
        """Return the median peak memory in MiB."""
        return statistics.median(self.raw["peak_memory_kib"][f"{program.key}@{scale}"]) / 1024

    def timed_table(self, programs: list[Program]) -> str:
        """Return the times at every size, and the ratio to the baseline at the largest."""
        baseline = self.study.programs[self.study.baseline]
        base = self.timed(baseline, self.largest)[0]
        rows = [
            [
                program.name,
                *(with_range(self.timed(program, scale)) for scale in self.study.sizes),
                f"{self.timed(program, self.largest)[0] / base:.1f}×",
            ]
            for program in programs
        ]
        return table(["Language", *self.study.sizes.values(), f"Relative to {baseline.name}"], rows)

    def long_warmup_notes(self) -> str:
        """Describe the measurements that were repeated after a long warm-up."""
        notes = []
        for entry in self.study.long_warmups:
            runs = self.raw["long_warmup_ns"][f"{entry.program}@{entry.scale}"]
            name, size = self.study.programs[entry.program].name, self.study.sizes[entry.scale]
            notes.append(
                f"The {name} result at {size} is not settled, because the usual warm-up is too "
                f"short there.\nAfter {entry.runs:,} warm-up runs it is "
                f"{with_range(spread(process_medians(runs)))} ms.\n"
            )
        return "\n".join(notes)

    def resources_table(self, programs: list[Program]) -> str:
        """Return total run time and peak memory."""
        scales = self.study.whole_run_scales
        rows = []
        for program in programs:
            samples = [self.raw["total_seconds"][f"{program.key}@{scale}"] for scale in scales]
            times = [with_range(spread(seconds), 1000) for seconds in samples]
            memory = [digits(self.memory(program, scale)) for scale in scales]
            rows.append([program.name, *times, *memory])
        labels = [self.study.sizes[scale] for scale in scales]
        header = [f"{what}, {size}" for what in ("Total (ms)", "Memory (MiB)") for size in labels]
        return table(["Language", *header], rows)

    def development_table(self) -> str:
        """Return compile time, sizes and lines of code."""
        rows = []
        for program in self.main:
            builds = self.raw["build_seconds"].get(program.key)
            runtime = self.raw["runtime_bytes"][program.key]
            lines = self.raw["code_lines"][program.key]
            rows.append(
                [
                    program.name,
                    with_range(spread(builds)) if builds else "none",
                    digits(self.raw["program_bytes"][program.key] / 1024),
                    digits(runtime / 2**20) if runtime else "none",
                    str(lines["program"]),
                    str(lines["tests"]),
                ]
            )
        header = ["Clean build (s)", "Program (KiB)", "Runtime (MiB)", "Code lines", "Test lines"]
        return table(["Language", *header], rows)

    def side_tables(self) -> str:
        """Compare the variants of each side group with their languages, if there are any."""
        sections = []
        scale = self.study.side_scale
        for group, title in GROUPS.items():
            rows = []
            for variant in self.study.programs.values():
                if variant.group == group:
                    own = self.timed(variant, scale)
                    base = self.timed(self.study.programs[variant.language.key], scale)
                    ratio = f"{own[0] / base[0]:.2f}×"
                    rows.append([variant.name, with_range(own), with_range(base), ratio])
            if rows:
                header = ["Variant", "Variant (ms)", "Main setting (ms)", "Ratio"]
                sections.append(f"{title}\n\n{table(header, rows)}\n")
        if not sections:
            return ""
        return f"## Side measurements at {self.study.sizes[scale]}\n\n" + "\n".join(sections) + "\n"

    def page(self) -> str:
        """Return the page with all tables."""
        study, machine = self.study, self.raw["environment"]
        versions = table(
            ["Language", "Version"], [[p.name, machine["versions"][p.name]] for p in self.main]
        ).replace("---:", "---")
        smallest = min(study.sizes)
        results = [r for key, r in self.raw["results"].items() if key.endswith(f"@{smallest}")]
        extra = (
            f"Extra settings, measured in the same way:\n\n{self.timed_table(self.extra)}\n\n"
            if self.extra
            else ""
        )
        return f"""# {study.title}: measured tables

Generated by `benchmark/report.py` from [raw.json](raw.json). Do not edit by hand. How the
numbers were taken is explained in the [benchmark method](../../../docs/benchmark-method.md).

Times are the median, with the interquartile range in brackets.

## Environment

{machine["date"]}, {machine["processor"]}, {machine["system"]} under
{machine["virtual_machine"]}, kernel {machine["kernel"]}, {machine["memory_visible_gib"]} GiB
visible to the system. Programs were pinned to one logical processor and built for
{machine["cpu_target"]}.

{versions}

## {study.timed} in milliseconds

{study.note}

{self.timed_table(self.main)}

{self.long_warmup_notes()}
{extra}## Total run time and peak memory

From starting the program until it ends, for one run of the timed work.

{self.resources_table([*self.main, *self.extra])}

## Building, size and code

The program size is the executable as built, the Java class files, or the source files.
The runtime is the installed size of what must be present besides the program and the C and
C++ system libraries. It depends on how each runtime was packaged.

{self.development_table()}

{self.side_tables()}## Agreement

All {len(results)} programs measured at {study.sizes[smallest]} gave
{len({json.dumps(result) for result in results})} distinct result(s), compared bit by bit.
"""

    def write_summary(self) -> None:
        """Write every median and quartile to a CSV file."""
        path = self.study.folder / "results" / "summary.csv"
        timed = {key: process_medians(runs) for key, runs in self.raw["timed_ns"].items()}
        measures = (
            (self.study.timed.lower(), "ms", timed),
            ("total run time", "s", self.raw["total_seconds"]),
            ("peak memory", "KiB", self.raw["peak_memory_kib"]),
            ("clean build", "s", self.raw["build_seconds"]),
        )
        with path.open("w", encoding="utf-8", newline="") as file:
            writer = csv.writer(file, lineterminator="\n")
            writer.writerow(["measure", "unit", "program", "size", "median", "q1", "q3", "runs"])
            for measure, unit, samples in measures:
                for label, values in samples.items():
                    key, _, scale = label.partition("@")
                    size = self.study.sizes[int(scale)] if scale else ""
                    numbers = [f"{value:.6g}" for value in spread(values)]
                    writer.writerow([measure, unit, key, size, *numbers, len(values)])

    def add_points(
        self, figure: go.Figure, programs: list[Program], xs: list, ys: list, labels: list[str]
    ) -> None:
        """Add one labelled dot per program, colored by how the language runs."""
        for kind, (title, color) in KINDS.items():
            chosen = [index for index, program in enumerate(programs) if program.kind == kind]
            if not chosen:
                continue
            figure.add_scatter(
                x=[xs[index] for index in chosen],
                y=[ys[index] for index in chosen],
                mode="markers+text",
                text=[labels[index] for index in chosen],
                textposition="middle right",
                textfont={"color": INK},
                name=title,
                marker={"size": 12, "color": color},
                cliponaxis=False,
            )

    def save(self, figure: go.Figure, height: int, file: str) -> None:
        """Apply the shared look and write a figure."""
        figure.update_layout(
            width=820,
            height=height,
            font={"family": "Segoe UI, Helvetica, Arial, sans-serif", "size": 13, "color": MUTED},
            legend={
                "orientation": "h",
                "y": 1.02,
                "yanchor": "bottom",
                "x": 0,
                "font": {"color": INK},
            },
            margin={"r": 30, "t": 45, "b": 55},
            plot_bgcolor="white",
            showlegend=True,
        )
        figure.update_xaxes(gridcolor=GRID, zeroline=False, linecolor="#cccccc")
        figure.update_yaxes(gridcolor=GRID, zeroline=False)
        folder = self.study.folder / "docs" / "images"
        folder.mkdir(parents=True, exist_ok=True)
        figure.write_image(folder / file)

    def dot_figure(self, values: dict[str, float], title: str, file: str) -> None:
        """Draw one dot per program on a log scale. Dots, not bars, as there is no zero."""
        order = sorted(values, key=values.__getitem__, reverse=True)
        programs = [self.study.programs[key] for key in order]
        names = [program.name for program in programs]
        xs = [values[key] for key in order]
        low, high = min(xs) / 1.6, max(xs) * 2.6
        figure = go.Figure()
        self.add_points(figure, programs, xs, names, [f"  {digits(x)}" for x in xs])
        figure.update_xaxes(
            type="log",
            title=title,
            tickvals=log_ticks(low, high),
            tickformat=",~g",
            range=[math.log10(low), math.log10(high)],
        )
        figure.update_yaxes(
            categoryorder="array", categoryarray=names, automargin=True, tickfont={"color": INK}
        )
        figure.update_layout(margin_l=10)
        self.save(figure, 120 + 22 * len(order), file)

    def trade_off_figure(self, file: str) -> None:
        """Draw code size against the time of the timed work."""
        programs = self.main
        xs = [self.raw["code_lines"][program.key]["program"] for program in programs]
        ys = [self.timed(program, self.largest)[0] for program in programs]
        figure = go.Figure()
        self.add_points(figure, programs, xs, ys, [program.name for program in programs])
        figure.update_xaxes(title="Lines of code, without tests, comments and blank lines")
        figure.update_yaxes(
            type="log",
            title=f"{self.study.timed} (ms, log scale)",
            tickformat=",~g",
            tickvals=log_ticks(min(ys) / 2, max(ys) * 2),
        )
        figure.update_layout(margin_l=80)
        self.save(figure, 440, file)

    def write(self) -> None:
        """Write all tables and figures."""
        path = self.study.folder / "results" / "tables.md"
        # Optional parts leave extra blank lines behind.
        page = re.sub(r"\n{3,}", "\n\n", self.page())
        path.write_text(page, encoding="utf-8", newline="\n")
        self.write_summary()
        programs, size = [*self.main, *self.extra], self.study.sizes[self.largest]
        times = {program.key: self.timed(program, self.largest)[0] for program in programs}
        self.dot_figure(times, f"{self.study.timed} for {size} (ms, log scale)", "timed_work.svg")
        scale = max(self.study.whole_run_scales)
        self.dot_figure(
            {program.key: self.memory(program, scale) for program in programs},
            f"Peak memory for {self.study.sizes[scale]} (MiB, log scale)",
            "memory.svg",
        )
        self.trade_off_figure("trade_off.svg")
        print(f"Wrote the tables, the summary and three figures of {self.study.key}.")


def main() -> None:
    """Write the report of the study named on the command line."""
    if len(sys.argv) != 2:
        raise SystemExit("usage: report.py STUDY")
    Report(load_study(sys.argv[1])).write()


if __name__ == "__main__":
    main()
