"""Turn benchmark/results/raw.json into tables and figures.

Writes docs/results/language-benchmark.md, benchmark/results/summary.csv and three
figures in docs/images/. Needs the packages in requirements-dev.txt.

Usage: python benchmark/report.py
"""

import csv
import json
import math
import statistics
import tomllib
from pathlib import Path

import plotly.graph_objects as go

ROOT = Path(__file__).resolve().parents[1]
IMAGES = ROOT / "docs" / "images"
RAW = json.loads((ROOT / "benchmark" / "results" / "raw.json").read_text(encoding="utf-8"))
CONFIG = tomllib.loads((ROOT / "benchmark" / "languages.toml").read_text(encoding="utf-8"))
CONFIG.pop("cpu")
VARIANTS = {variant["key"]: variant for variant in CONFIG.pop("variant")}
SIZES = {1: "98", 10: "980", 100: "9,800", 1000: "98,000"}

INK, MUTED, GRID = "#191919", "#666666", "#ebebeb"
KINDS = {
    "compiled": ("Compiled before running", "#257de0"),
    "jit": ("Compiled while running", "#f47230"),
    "interpreted": ("Interpreted", "#00b894"),
}

LONG_WARMUP = "5,000"

Spread = tuple[float, float, float]


def name(key: str) -> str:
    """Return the display name of a language or variant."""
    return (CONFIG.get(key) or VARIANTS[key])["name"]


def kind(key: str) -> str:
    """Return how an entry is executed."""
    if key == "ruby-yjit":
        return "jit"
    return CONFIG[VARIANTS[key]["language"] if key in VARIANTS else key]["kind"]


def spread(values: list[float]) -> Spread:
    """Return the median and the first and third quartiles."""
    low, middle, high = statistics.quantiles(values, n=4, method="inclusive")
    return middle, low, high


def training(key: str, copies: int) -> Spread:
    """Return the training time in milliseconds.

    Fits in one process are not independent, so each process counts once, by its median.
    """
    processes = RAW["train_ns"][f"{key}@{copies}"]
    return spread([statistics.median(fits) / 1e6 for fits in processes])


def java_settled() -> str:
    """Return Java's training time at 98 rows after a long warm-up."""
    processes = RAW["java_long_warmup_ns"]
    return with_range(spread([statistics.median(fits) / 1e6 for fits in processes]))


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


def main_keys() -> list[str]:
    """Return the ten languages, fastest first at the largest size."""
    return sorted(CONFIG, key=lambda key: training(key, 1000)[0])


def extra_keys() -> list[str]:
    """Return the variants that were measured like the main ten."""
    return [key for key, variant in VARIANTS.items() if variant["group"] == "extra"]


def training_table(keys: list[str]) -> str:
    """Return training times at every size, and the ratio to C at the largest."""
    base = training("c", 1000)[0]
    rows = [
        [
            name(key),
            *(with_range(training(key, copies)) for copies in SIZES),
            f"{training(key, 1000)[0] / base:.1f}×",
        ]
        for key in keys
    ]
    return table(["Language", *(f"{rows} rows" for rows in SIZES.values()), "Relative to C"], rows)


def resources_table(keys: list[str]) -> str:
    """Return total run time and peak memory."""
    rows = []
    for key in keys:
        times = [with_range(spread(RAW["total_seconds"][f"{key}@{n}"]), 1000) for n in (1, 1000)]
        memory = [RAW["peak_memory_kib"][f"{key}@{n}"] for n in (1, 1000)]
        rows.append([name(key), *times, *(digits(statistics.median(m) / 1024) for m in memory)])
    header = [
        "Total, 98 rows (ms)",
        "Total, 98,000 rows (ms)",
        "Memory, 98 rows",
        "Memory, 98,000 rows",
    ]
    return table(["Language", *header], rows)


def development_table(keys: list[str]) -> str:
    """Return compile time, sizes and lines of code."""
    rows = []
    for key in keys:
        builds = RAW["build_seconds"].get(key)
        runtime = RAW["runtime_bytes"][key]
        lines = RAW["code_lines"][key]
        rows.append(
            [
                name(key),
                with_range(spread(builds)) if builds else "none",
                digits(RAW["program_bytes"][key] / 1024),
                digits(runtime / 2**20) if runtime else "none",
                str(lines["program"]),
                str(lines["tests"]),
            ]
        )
    header = ["Clean build (s)", "Program (KiB)", "Runtime (MiB)", "Code lines", "Test lines"]
    return table(["Language", *header], rows)


def variant_table(group: str) -> str:
    """Compare the variants of a group with their languages at the side size."""
    rows = []
    for key, variant in VARIANTS.items():
        if variant["group"] == group:
            own, base = training(key, 100), training(variant["language"], 100)
            change = f"{own[0] / base[0]:.2f}×"
            rows.append([variant["name"], with_range(own), with_range(base), change])
    return table(["Variant", "Variant (ms)", "Main setting (ms)", "Ratio"], rows)


def write_summary() -> None:
    """Write every median and quartile to a CSV file."""
    path = ROOT / "benchmark" / "results" / "summary.csv"
    with path.open("w", encoding="utf-8", newline="") as file:
        writer = csv.writer(file, lineterminator="\n")
        writer.writerow(["measure", "unit", "entry", "rows", "median", "q1", "q3", "runs"])
        for label in RAW["train_ns"]:
            key, copies = label.split("@")
            values = [f"{value:.6g}" for value in training(key, int(copies))]
            runs = len(RAW["train_ns"][label])
            writer.writerow(["training time", "ms", key, 98 * int(copies), *values, runs])
        for measure, unit, samples in (
            ("total run time", "s", RAW["total_seconds"]),
            ("peak memory", "KiB", RAW["peak_memory_kib"]),
        ):
            for label, values in samples.items():
                key, copies = label.split("@")
                numbers = [f"{value:.6g}" for value in spread(values)]
                writer.writerow([measure, unit, key, 98 * int(copies), *numbers, len(values)])
        for key, values in RAW["build_seconds"].items():
            numbers = [f"{value:.6g}" for value in spread(values)]
            writer.writerow(["clean build", "s", key, "", *numbers, len(values)])


def style(figure: go.Figure, height: int) -> None:
    """Apply the shared look of all figures."""
    figure.update_layout(
        width=820,
        height=height,
        font={"family": "Segoe UI, Helvetica, Arial, sans-serif", "size": 13, "color": MUTED},
        legend={"orientation": "h", "y": 1.02, "yanchor": "bottom", "x": 0, "font": {"color": INK}},
        margin={"l": 10, "r": 30, "t": 45, "b": 55},
        plot_bgcolor="white",
    )
    figure.update_xaxes(gridcolor=GRID, zeroline=False, linecolor="#cccccc")
    figure.update_yaxes(gridcolor=GRID, zeroline=False)


def dot_figure(values: dict[str, float], title: str, ticks: list[float], file: str) -> None:
    """Draw one dot per entry on a log scale. Dots, not bars, as there is no zero."""
    order = sorted(values, key=values.__getitem__, reverse=True)
    figure = go.Figure()
    for group, (label, color) in KINDS.items():
        keys = [key for key in order if kind(key) == group]
        figure.add_scatter(
            x=[values[key] for key in keys],
            y=[name(key) for key in keys],
            mode="markers+text",
            text=[f"  {digits(values[key])}" for key in keys],
            textposition="middle right",
            textfont={"color": INK},
            name=label,
            marker={"size": 12, "color": color},
            cliponaxis=False,
        )
    low, high = min(values.values()), max(values.values())
    figure.update_xaxes(
        type="log",
        title=title,
        tickvals=ticks,
        tickformat=",",
        range=[math.log10(low / 1.6), math.log10(high * 2.6)],
    )
    figure.update_yaxes(
        categoryorder="array",
        categoryarray=[name(key) for key in order],
        automargin=True,
        tickfont={"color": INK},
    )
    style(figure, 120 + 22 * len(order))
    figure.write_image(IMAGES / file)


def trade_off_figure(file: str) -> None:
    """Draw code size against training time for the ten languages."""
    figure = go.Figure()
    for group, (label, color) in KINDS.items():
        keys = [key for key in CONFIG if kind(key) == group]
        figure.add_scatter(
            x=[RAW["code_lines"][key]["program"] for key in keys],
            y=[training(key, 1000)[0] for key in keys],
            mode="markers+text",
            text=[name(key) for key in keys],
            textposition="middle right",
            textfont={"color": INK},
            name=label,
            marker={"size": 12, "color": color},
            cliponaxis=False,
        )
    figure.update_xaxes(title="Lines of code, without tests, comments and blank lines")
    figure.update_yaxes(
        type="log",
        title="Training time (ms, log scale)",
        tickformat=",",
        tickvals=[100, 300, 1000, 3000, 10000, 30000],
    )
    style(figure, 440)
    figure.update_layout(margin_l=80)
    figure.write_image(IMAGES / file)


def main() -> None:
    """Write all tables and figures."""
    keys, machine = main_keys(), RAW["environment"]
    versions = "\n".join(f"| {name(key)} | {machine['versions'][name(key)]} |" for key in keys)
    models = {json.dumps(model) for key, model in RAW["models"].items() if key.endswith("@1")}
    page = f"""# Language benchmark: measured tables

Generated by `benchmark/report.py` from
[raw.json](../../benchmark/results/raw.json). Do not edit by hand. For the meaning of
these numbers, see [results](../reports/results.md); for how they were taken, see
[benchmark method](../reports/benchmark-method.md).

Times are the median, with the interquartile range in brackets. 98 rows is the original
data. The larger sizes repeat the same rows 10, 100 and 1,000 times.

## Environment

{machine["date"]}, {machine["processor"]}, {machine["system"]} under
{machine["virtual_machine"]}, kernel {machine["kernel"]}, {machine["memory_visible_gib"]} GiB
visible to the system. Programs were pinned to one logical processor and built for
{machine["cpu_target"]}.

| Language | Version |
|---|---|
{versions}

## Training time in milliseconds

500 epochs, three features.

{training_table(keys)}

The Java result at 98 rows is not settled: some of its processes were still compiling when
the timing began. After {LONG_WARMUP} warm-up fits it is {java_settled()} ms.

Extra settings, measured in the same way:

{training_table(extra_keys())}

## Total run time and peak memory

From starting the program until it ends, for one fit. Memory is in MiB.

{resources_table([*keys, *extra_keys()])}

## Building, size and code

The program size is the executable as built, the Java class files, or the source files.
The runtime is the installed size of what must be present besides the program and the C and
C++ system libraries. It depends on how each runtime was packaged.

{development_table(keys)}

## Side measurements at 9,800 rows

Another compiler for the same code:

{variant_table("compiler")}

Safety checks and loop styles:

{variant_table("checks")}

A processor target with wider vectors (or, for Java, without them):

{variant_table("cpu")}

## Accuracy

All {sum(key.endswith("@1") for key in RAW["models"])} programs measured at 98 rows gave
{len(models)} distinct model(s), compared bit by bit.
"""
    (ROOT / "docs" / "results" / "language-benchmark.md").write_text(
        page, encoding="utf-8", newline="\n"
    )
    write_summary()

    timed = [*keys, *extra_keys()]
    dot_figure(
        {key: training(key, 1000)[0] for key in timed},
        "Training time for 98,000 rows (ms, log scale)",
        [100, 300, 1000, 3000, 10000, 30000],
        "language_training_time.svg",
    )
    dot_figure(
        {key: statistics.median(RAW["peak_memory_kib"][f"{key}@1000"]) / 1024 for key in timed},
        "Peak memory for 98,000 rows (MiB, log scale)",
        [3, 10, 30, 100, 300],
        "language_memory.svg",
    )
    trade_off_figure("language_trade_off.svg")
    print("Wrote the tables, the summary and three figures.")


if __name__ == "__main__":
    main()
