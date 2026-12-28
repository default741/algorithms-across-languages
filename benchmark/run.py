"""Measure every implementation and write benchmark/results/.

Usage: python3 benchmark/run.py [--pilot | --extras]

Steps: copy the sources to a local folder, time clean builds, check that all programs
give the same model at every data size, then measure training time, total run time and
peak memory. The method is described in docs/reports/benchmark-method.md.

--pilot measures each program once per size and writes nothing.
"""

import argparse
import json
import os
import platform
import random
import re
import shutil
import statistics
import subprocess
import time
from datetime import date
from pathlib import Path

from common import (
    BUILD,
    CPU,
    ENTRIES,
    EXPECTED,
    ROOT,
    TOOLCHAINS,
    Entry,
    difference,
    empty_folder,
    environment,
    expand,
    run,
)

RESULTS = ROOT / "benchmark" / "results"
WORK = BUILD / "benchmark"
SOURCE = WORK / "source"

EPOCHS, LEARNING_RATE = 500, 0.1
COPIES = (1, 10, 100, 1000)
SIDE_COPIES = 100  # the only size for compiler, checks and cpu variants
CORE = 2  # programs are pinned to this logical processor
SEED = 20261228

BUILDS = 5
PROCESSES, SLOW_PROCESSES = 10, 5
SLOW_FIT_NS = 2_000_000_000
WARMUP_NS, MEASURE_NS = 300_000_000, 700_000_000
TOTAL_RUNS, SLOW_TOTAL_RUNS = 20, 5
MEMORY_RUNS = 3
LONG_WARMUP_FITS = 5000

COMMENTS = {
    "python": ("#",),
    "ruby": ("#",),
    "crystal": ("#",),
    "nim": ("#",),
}


def data_file(copies: int) -> Path:
    """Return the CSV with the rows of the shared file repeated ``copies`` times."""
    path = WORK / f"housing_x{copies}.csv"
    if not path.exists():
        header, rows = (ROOT / "shared" / "housing.csv").read_text(encoding="utf-8").split("\n", 1)
        path.write_text(header + "\n" + rows * copies, encoding="utf-8")
    return path


def folder(entry: Entry) -> Path:
    """Return where the copied sources of an entry are."""
    return SOURCE / entry.folder


def program(entry: Entry) -> list[str]:
    """Return the command that runs an entry on the pinned processor."""
    return ["taskset", "-c", str(CORE), *expand(entry.run, WORK / "bin" / entry.key, SOURCE)]


def build(entry: Entry) -> float:
    """Build an entry from nothing and return the time in seconds."""
    out = empty_folder(WORK / "bin" / entry.key)
    # Crystal and V keep caches outside the build folder.
    for cache in (Path.home() / ".cache" / "crystal", Path("/tmp") / f"v_{os.getuid()}"):
        shutil.rmtree(cache, ignore_errors=True)
    start = time.perf_counter()
    for command in entry.build:
        run(expand(command, out, SOURCE), folder(entry))
    return time.perf_counter() - start


def fit(entry: Entry, copies: int, warmup: int, repeats: int) -> dict:
    """Run an entry and return its output, after checking the model."""
    options = [str(EPOCHS), str(LEARNING_RATE), str(warmup), str(repeats)]
    result = json.loads(run([*program(entry), str(data_file(copies)), *options], folder(entry)))
    if result["rows"] != EXPECTED["rows"] * copies:
        raise RuntimeError(f"{entry.name}: wrong number of rows")
    if difference(result) > EXPECTED["relative_tolerance"]:
        raise RuntimeError(f"{entry.name}: the model at {copies} copies does not agree")
    return result


def sizes(entry: Entry) -> tuple[int, ...]:
    """Return the data sizes at which an entry is measured."""
    return COPIES if entry.group in ("main", "extra") else (SIDE_COPIES,)


def total_time(entry: Entry, copies: int) -> float:
    """Return the seconds from starting a program until it ends, for one fit."""
    command = [*program(entry), str(data_file(copies)), str(EPOCHS), str(LEARNING_RATE)]
    start = time.perf_counter()
    subprocess.run(
        command, cwd=folder(entry), env=environment(), stdout=subprocess.DEVNULL, check=True
    )
    return time.perf_counter() - start


def peak_memory(entry: Entry, copies: int) -> int:
    """Return the peak resident memory in KiB, as reported by GNU time."""
    # GNU time is a small process. Reading the value from Python directly would report at
    # least the size of the Python process itself.
    command = [*program(entry), str(data_file(copies)), str(EPOCHS), str(LEARNING_RATE)]
    done = subprocess.run(
        ["/usr/bin/time", "-f", "%M", *command],
        cwd=folder(entry),
        env=environment(),
        capture_output=True,
        text=True,
        check=True,
    )
    return int(done.stderr.split()[-1])


def count_lines(entry: Entry, patterns: list[str]) -> tuple[int, int]:
    """Count code lines in files, and code lines in Zig's inline tests.

    Blank lines, comments and Python docstrings are left out.
    """
    code = tests = 0
    prefixes = COMMENTS.get(entry.language, ("//",))
    for path in sorted(p for pattern in patterns for p in folder(entry).glob(pattern)):
        in_block = in_test = False
        for line in map(str.strip, path.read_text(encoding="utf-8").splitlines()):
            if in_block:
                in_block = not (line.endswith('"""') or "*/" in line)
                continue
            if not line or line.startswith(prefixes):
                continue
            if line.startswith("/*"):
                in_block = "*/" not in line
                continue
            if entry.language == "python" and line.startswith('"""'):
                in_block = not (len(line) > 3 and line.endswith('"""'))
                continue
            in_test = in_test or (
                entry.language == "zig" and re.match(r'test( "|  *\{)', line) is not None
            )
            if in_test:
                tests += 1
            else:
                code += 1
            # Zig tests are top-level blocks, so a brace in the first column ends one.
            if in_test and line == "}" and path.suffix == ".zig":
                in_test = False
    return code, tests


def disk_size(path: Path) -> int:
    """Return the size of a file or folder in bytes, without following links."""
    done = subprocess.run(["du", "-sb", str(path)], capture_output=True, text=True, check=True)
    return int(done.stdout.split()[0])


def runtime_size(entry: Entry) -> int:
    """Return the installed size of the runtime that a program needs, or 0."""
    if entry.language == "java":
        java = Path(shutil.which("java")).resolve()
        return disk_size(java.parents[1])
    if entry.language == "ruby":
        # The static library is only for embedding Ruby in other programs.
        static = sum(p.stat().st_size for p in (TOOLCHAINS / "ruby").rglob("*.a"))
        return disk_size(TOOLCHAINS / "ruby") - static
    if entry.language == "python":
        python = Path(shutil.which("python3")).resolve()
        return disk_size(python) + disk_size(Path(os.__file__).parent)
    return 0


def describe_machine() -> dict:
    """Record the hardware and software, without host or user names."""
    cpu = re.search(r"model name\s*: (.+)", Path("/proc/cpuinfo").read_text())
    memory = re.search(r"MemTotal:\s+(\d+)", Path("/proc/meminfo").read_text())
    system = re.search(r'PRETTY_NAME="(.+)"', Path("/etc/os-release").read_text())
    return {
        "date": date.today().isoformat(),
        "processor": cpu[1],
        "memory_visible_gib": round(int(memory[1]) / 2**20, 1),
        "system": system[1],
        "kernel": platform.release(),
        "virtual_machine": "WSL2" if "microsoft" in platform.release() else "unknown",
        "pinned_logical_processor": CORE,
        "cpu_target": CPU,
        "versions": {
            entry.name: " ".join(run(entry.version, ROOT).splitlines()[0].split())
            for entry in ENTRIES.values()
            if entry.group == "main"
        },
        "clang": run(["clang", "--version"], ROOT).splitlines()[0],
        "build_commands": {
            entry.key: [" ".join(command).replace("{cpu}", CPU) for command in entry.build]
            for entry in ENTRIES.values()
        },
        "run_commands": {entry.key: " ".join(entry.run) for entry in ENTRIES.values()},
    }


def in_random_rounds(jobs: list, rounds: dict, generator: random.Random) -> list:
    """Repeat jobs in rounds, in a new random order each time.

    Spreading the runs of a program over the whole session keeps a slow phase of the
    machine from affecting only one language.
    """
    order = []
    for index in range(max(rounds.values())):
        batch = [job for job in jobs if index < rounds[job]]
        generator.shuffle(batch)
        order += batch
    return order


def measure(entries: list[Entry], first_fits: dict) -> dict:
    """Take all timed measurements and return the raw samples."""
    generator = random.Random(SEED)
    training: dict = {}
    jobs = [(entry.key, copies) for entry in entries for copies in sizes(entry)]
    slow = {job for job in jobs if first_fits[job] > SLOW_FIT_NS}

    rounds = {job: SLOW_PROCESSES if job in slow else PROCESSES for job in jobs}
    for number, (key, copies) in enumerate(order := in_random_rounds(jobs, rounds, generator)):
        nanoseconds = first_fits[key, copies]
        warmup = min(100, max(1, round(WARMUP_NS / nanoseconds)))
        repeats = min(200, max(2, round(MEASURE_NS / nanoseconds)))
        result = fit(ENTRIES[key], copies, warmup, repeats)
        training.setdefault(f"{key}@{copies}", []).append(result["train_ns"])
        if number % 50 == 0:
            print(f"training: {number} of {len(order)}", flush=True)

    total: dict = {}
    jobs = [
        job for job in jobs if job[1] in (1, 1000) and ENTRIES[job[0]].group in ("main", "extra")
    ]
    rounds = {job: SLOW_TOTAL_RUNS if job in slow else TOTAL_RUNS for job in jobs}
    print("total run time", flush=True)
    for key, copies in in_random_rounds(jobs, rounds, generator):
        total.setdefault(f"{key}@{copies}", []).append(total_time(ENTRIES[key], copies))

    print("peak memory", flush=True)
    memory: dict = {}
    for key, copies in in_random_rounds(jobs, dict.fromkeys(jobs, MEMORY_RUNS), generator):
        memory.setdefault(f"{key}@{copies}", []).append(peak_memory(ENTRIES[key], copies))
    return {"train_ns": training, "total_seconds": total, "peak_memory_kib": memory}


def measure_extras(entries: list[Entry]) -> dict:
    """Measure sizes and code, and Java's smallest fits after a long warm-up.

    The usual warm-up is planned from the first fit. In Java that one is slow, because
    nothing is compiled yet, so the plan has too few warm-up fits at the smallest size.
    """
    long_warmup = [
        fit(ENTRIES["java"], 1, LONG_WARMUP_FITS, 200)["train_ns"] for _ in range(PROCESSES)
    ]
    lines, programs, runtimes = {}, {}, {}
    for entry in (entry for entry in entries if entry.group == "main"):
        code, inline_tests = count_lines(entry, entry.sources)
        tests, _ = count_lines(entry, entry.tests)
        lines[entry.key] = {"program": code, "tests": tests + inline_tests}
        programs[entry.key] = program_size(entry)
        runtimes[entry.key] = runtime_size(entry)
    return {
        "java_long_warmup_ns": long_warmup,
        "code_lines": lines,
        "program_bytes": programs,
        "runtime_bytes": runtimes,
    }


def program_size(entry: Entry) -> int:
    """Return the size of the executable, the class files or the source files."""
    out = WORK / "bin" / entry.key
    if entry.kind == "compiled":
        return disk_size(out / "regress")
    if entry.kind == "jit":
        return sum(path.stat().st_size for path in out.rglob("*.class"))
    return sum(p.stat().st_size for pattern in entry.sources for p in folder(entry).glob(pattern))


def update_extras() -> None:
    """Repeat only the quick extra measurements, using the programs already built."""
    path = RESULTS / "raw.json"
    raw = json.loads(path.read_text(encoding="utf-8")) | measure_extras(list(ENTRIES.values()))
    path.write_text(json.dumps(raw, indent=1) + "\n", encoding="utf-8")
    print("Updated the extra measurements in benchmark/results/raw.json")


def main() -> None:
    """Run the benchmark."""
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--pilot", action="store_true", help="measure once and write nothing")
    parser.add_argument(
        "--extras", action="store_true", help="repeat only the quick extra measurements"
    )
    options = parser.parse_args()
    pilot = options.pilot
    if options.extras:
        update_extras()
        return

    empty_folder(WORK)
    for name in ("languages", "src", "benchmark/v_library"):
        shutil.copytree(ROOT / name, SOURCE / name)
    shutil.copy(ROOT / "v.mod", SOURCE)
    shutil.copy(ROOT / "benchmark" / "v_iterators.patch", SOURCE / "benchmark")
    entries = list(ENTRIES.values())
    generator = random.Random(SEED)

    print("building", flush=True)
    builds: dict = {}
    main_jobs = [entry.key for entry in entries if entry.group == "main" and entry.build]
    for key in in_random_rounds(
        main_jobs, dict.fromkeys(main_jobs, 1 if pilot else BUILDS), generator
    ):
        builds.setdefault(key, []).append(build(ENTRIES[key]))
    for entry in entries:
        if entry.key not in builds:
            build(entry)

    print("checking agreement at every size", flush=True)
    first_fits, models = {}, {}
    for entry in entries:
        for copies in sizes(entry):
            result = fit(entry, copies, warmup=0, repeats=1)
            first_fits[entry.key, copies] = result["train_ns"][0]
            model = {name: result[name] for name in ("weights", "bias", "rmse", "r2")}
            models[f"{entry.key}@{copies}"] = model
            if pilot:
                milliseconds = result["train_ns"][0] / 1e6
                print(f"  {entry.name:<22} x{copies:<5} {milliseconds:>12.3f} ms")
    for copies in COPIES:
        different = {json.dumps(m) for key, m in models.items() if key.endswith(f"@{copies}")}
        print(f"  x{copies}: {len(different)} distinct model(s)")
    if pilot:
        for key, times in builds.items():
            print(f"  build {ENTRIES[key].name:<10} {times[0]:.2f} s")
        return

    raw = {"environment": describe_machine(), "models": models, "build_seconds": builds}
    raw["first_fit_ns"] = {f"{key}@{copies}": ns for (key, copies), ns in first_fits.items()}
    raw |= measure(entries, first_fits)
    raw |= measure_extras(entries)

    RESULTS.mkdir(exist_ok=True)
    (RESULTS / "raw.json").write_text(json.dumps(raw, indent=1) + "\n", encoding="utf-8")
    spread = statistics.median(map(statistics.median, raw["train_ns"]["c@1000"])) / 1e6
    print(f"Wrote benchmark/results/raw.json (C, x1000: {spread:.1f} ms)")


if __name__ == "__main__":
    main()
