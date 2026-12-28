"""Measure the programs of a study and write its results/raw.json.

Usage: python3 benchmark/run.py STUDY [--pilot | --extras]

Steps: copy the study to a local folder, time clean builds, check that all programs give
the expected result at every size, then measure the timed work, total run time and peak
memory. The method is described in docs/benchmark-method.md.

--pilot measures each program once per size and writes nothing.
--extras repeats only the quick extra measurements, using the programs already built.
"""

import argparse
import json
import os
import platform
import random
import re
import shutil
import subprocess
import time
from datetime import date
from pathlib import Path

from common import (
    BUILD,
    CPU,
    TOOLCHAINS,
    Command,
    Language,
    Program,
    Study,
    empty_folder,
    environment,
    expand,
    load_study,
    run,
)

CORE = 2  # programs are pinned to this logical processor
SEED = 20261228

BUILDS = 5
PROCESSES, SLOW_PROCESSES = 10, 5
SLOW_RUN_NS = 2_000_000_000
WARMUP_NS, MEASURE_NS = 300_000_000, 700_000_000
TOTAL_RUNS, SLOW_TOTAL_RUNS = 20, 5
MEMORY_RUNS = 3

Job = tuple[str, int]  # program key and scale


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


def count_lines(folder: Path, patterns: list[str], language: Language) -> tuple[int, int]:
    """Count code lines in files, and code lines in Zig's inline tests.

    Blank lines, comments and Python docstrings are left out.
    """
    code = tests = 0
    for path in sorted(p for pattern in patterns for p in folder.glob(pattern)):
        in_block = in_test = False
        for line in map(str.strip, path.read_text(encoding="utf-8").splitlines()):
            if in_block:
                in_block = not (line.endswith('"""') or "*/" in line)
                continue
            if not line or line.startswith(language.comment):
                continue
            if line.startswith("/*"):
                in_block = "*/" not in line
                continue
            if language.key == "python" and line.startswith('"""'):
                in_block = not (len(line) > 3 and line.endswith('"""'))
                continue
            in_test = in_test or (
                language.key == "zig" and re.match(r'test( "|  *\{)', line) is not None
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


def runtime_size(language: Language) -> int:
    """Return the installed size of the runtime that programs need, or 0."""
    if language.key == "java":
        java = Path(shutil.which("java")).resolve()
        return disk_size(java.parents[1])
    if language.key == "ruby":
        # The static library is only for embedding Ruby in other programs.
        static = sum(p.stat().st_size for p in (TOOLCHAINS / "ruby").rglob("*.a"))
        return disk_size(TOOLCHAINS / "ruby") - static
    if language.key == "python":
        python = Path(shutil.which("python3")).resolve()
        return disk_size(python) + disk_size(Path(os.__file__).parent)
    if language.kind != "compiled":
        raise ValueError(f"benchmark/run.py does not know the runtime of {language.name}")
    return 0


class Benchmark:
    """Builds and measures the programs of one study in a local copy of it."""

    def __init__(self, study: Study) -> None:
        """Prepare the benchmark without touching any files."""
        self.study = study
        self.workload = study.workload()
        self.work = BUILD / study.key / "benchmark"
        self.source = self.work / "source"

    def copy_sources(self) -> None:
        """Copy the study, since the project may be on a slow or shared disk."""
        empty_folder(self.work)
        ignored = shutil.ignore_patterns("docs", "results", "__pycache__", ".venv")
        shutil.copytree(self.study.folder, self.source, ignore=ignored)

    def folder(self, program: Program) -> Path:
        """Return where the copied sources of a program are."""
        return self.source / program.folder

    def input(self, scale: int) -> Path:
        """Return the input file of a size, creating it if needed."""
        path = self.work / f"input_{scale}"
        if not path.exists():
            self.workload.write_input(path, scale)
        return path

    def command(self, program: Program, scale: int, warmup: int = 0, repeats: int = 1) -> Command:
        """Return the command that runs a program on the pinned processor."""
        start = expand(program.run, self.work / "bin" / program.key, self.source)
        pinned = ["taskset", "-c", str(CORE), *start]
        return [*pinned, str(self.input(scale)), *self.study.arguments, str(warmup), str(repeats)]

    def build(self, program: Program) -> float:
        """Build a program from nothing and return the time in seconds."""
        out = empty_folder(self.work / "bin" / program.key)
        # Crystal and V keep caches outside the build folder.
        for cache in (Path.home() / ".cache" / "crystal", Path("/tmp") / f"v_{os.getuid()}"):
            shutil.rmtree(cache, ignore_errors=True)
        start = time.perf_counter()
        for command in program.build:
            run(expand(command, out, self.source), self.folder(program))
        return time.perf_counter() - start

    def timed_runs(self, program: Program, scale: int, warmup: int, repeats: int) -> dict:
        """Run a program and return its output, after checking the result."""
        command = self.command(program, scale, warmup, repeats)
        result = json.loads(run(command, self.folder(program)))
        if self.workload.difference(result, scale) > self.study.tolerance:
            raise RuntimeError(f"{program.name}: the result at {scale} does not agree")
        return result

    def total_time(self, program: Program, scale: int) -> float:
        """Return the seconds from starting a program until it ends, for one run."""
        command, folder = self.command(program, scale), self.folder(program)
        start = time.perf_counter()
        subprocess.run(
            command, cwd=folder, env=environment(), stdout=subprocess.DEVNULL, check=True
        )
        return time.perf_counter() - start

    def peak_memory(self, program: Program, scale: int) -> int:
        """Return the peak resident memory in KiB, as reported by GNU time."""
        # GNU time is a small process. Reading the value from Python directly would report
        # at least the size of the Python process itself.
        done = subprocess.run(
            ["/usr/bin/time", "-f", "%M", *self.command(program, scale)],
            cwd=self.folder(program),
            env=environment(),
            capture_output=True,
            text=True,
            check=True,
        )
        return int(done.stderr.split()[-1])

    def program_size(self, program: Program) -> int:
        """Return the size of the executable, the class files or the source files."""
        out = self.work / "bin" / program.key
        if program.kind == "compiled":
            return disk_size(out / self.study.executable)
        if program.kind == "jit":
            return sum(path.stat().st_size for path in out.rglob("*.class"))
        files = (p for pattern in program.sources for p in self.folder(program).glob(pattern))
        return sum(path.stat().st_size for path in files)

    def build_all(self, repeats: int, generator: random.Random) -> dict[str, list[float]]:
        """Build everything, and time the builds of the main programs."""
        times: dict = {}
        timed = [program.key for program in self.study.main_programs() if program.build]
        for key in in_random_rounds(timed, dict.fromkeys(timed, repeats), generator):
            times.setdefault(key, []).append(self.build(self.study.programs[key]))
        for key, program in self.study.programs.items():
            if key not in times:
                self.build(program)
        return times

    def first_runs(self, show: bool) -> tuple[dict[Job, int], dict[str, dict]]:
        """Run every program once per size. Return the times and the checked results."""
        times, results = {}, {}
        for program in self.study.programs.values():
            for scale in self.study.scales(program):
                output = self.timed_runs(program, scale, warmup=0, repeats=1)
                nanoseconds = output[self.study.time_field][0]
                times[program.key, scale] = nanoseconds
                fields = self.study.result_fields
                results[f"{program.key}@{scale}"] = {name: output[name] for name in fields}
                if show:
                    print(f"  {program.name:<24} x{scale:<7} {nanoseconds / 1e6:>12.3f} ms")
        for scale in self.study.sizes:
            same_size = [r for key, r in results.items() if key.endswith(f"@{scale}")]
            print(f"  x{scale}: {len({json.dumps(r) for r in same_size})} distinct result(s)")
        return times, results

    def measure(self, first_runs: dict[Job, int]) -> dict:
        """Take all timed measurements and return the raw samples."""
        generator = random.Random(SEED)
        programs = self.study.programs
        timed: dict = {}
        jobs = list(first_runs)
        slow = {job for job in jobs if first_runs[job] > SLOW_RUN_NS}

        rounds = {job: SLOW_PROCESSES if job in slow else PROCESSES for job in jobs}
        for number, (key, scale) in enumerate(order := in_random_rounds(jobs, rounds, generator)):
            nanoseconds = max(1, first_runs[key, scale])
            warmup = min(100, max(1, round(WARMUP_NS / nanoseconds)))
            repeats = min(200, max(2, round(MEASURE_NS / nanoseconds)))
            result = self.timed_runs(programs[key], scale, warmup, repeats)
            timed.setdefault(f"{key}@{scale}", []).append(result[self.study.time_field])
            if number % 50 == 0:
                print(f"timed work: {number} of {len(order)}", flush=True)

        scales = self.study.whole_run_scales
        jobs = [
            (key, scale)
            for key, scale in jobs
            if scale in scales and programs[key].group in ("main", "extra")
        ]
        total: dict = {}
        rounds = {job: SLOW_TOTAL_RUNS if job in slow else TOTAL_RUNS for job in jobs}
        print("total run time", flush=True)
        for key, scale in in_random_rounds(jobs, rounds, generator):
            seconds = self.total_time(programs[key], scale)
            total.setdefault(f"{key}@{scale}", []).append(seconds)

        print("peak memory", flush=True)
        memory: dict = {}
        for key, scale in in_random_rounds(jobs, dict.fromkeys(jobs, MEMORY_RUNS), generator):
            kib = self.peak_memory(programs[key], scale)
            memory.setdefault(f"{key}@{scale}", []).append(kib)
        return {"timed_ns": timed, "total_seconds": total, "peak_memory_kib": memory}

    def measure_extras(self) -> dict:
        """Measure sizes, lines of code and the runs with a long warm-up."""
        long_warmup = {}
        for entry in self.study.long_warmups:
            program = self.study.programs[entry.program]
            long_warmup[f"{entry.program}@{entry.scale}"] = [
                self.timed_runs(program, entry.scale, entry.runs, 200)[self.study.time_field]
                for _ in range(PROCESSES)
            ]
        lines, sizes, runtimes = {}, {}, {}
        for program in self.study.main_programs():
            folder, language = self.folder(program), program.language
            code, inline_tests = count_lines(folder, program.sources, language)
            tests, _ = count_lines(folder, program.tests, language)
            lines[program.key] = {"program": code, "tests": tests + inline_tests}
            sizes[program.key] = self.program_size(program)
            runtimes[program.key] = runtime_size(language)
        return {
            "long_warmup_ns": long_warmup,
            "code_lines": lines,
            "program_bytes": sizes,
            "runtime_bytes": runtimes,
        }


def describe_machine(study: Study) -> dict:
    """Record the hardware and software, without host or user names."""
    cpu = re.search(r"model name\s*: (.+)", Path("/proc/cpuinfo").read_text())
    memory = re.search(r"MemTotal:\s+(\d+)", Path("/proc/meminfo").read_text())
    system = re.search(r'PRETTY_NAME="(.+)"', Path("/etc/os-release").read_text())
    programs = study.programs.values()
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
            program.name: " ".join(
                run(program.language.version, study.folder).split("\n")[0].split()
            )
            for program in study.main_programs()
        },
        "clang": run(["clang", "--version"], study.folder).splitlines()[0],
        "build_commands": {
            program.key: [" ".join(command).replace("{cpu}", CPU) for command in program.build]
            for program in programs
        },
        "run_commands": {program.key: " ".join(program.run) for program in programs},
    }


def write(study: Study, raw: dict) -> None:
    """Store the raw samples of a study."""
    path = study.folder / "results" / "raw.json"
    path.parent.mkdir(exist_ok=True)
    path.write_text(json.dumps(raw, indent=1) + "\n", encoding="utf-8")
    print(f"Wrote studies/{study.key}/results/raw.json")


def main() -> None:
    """Run the benchmark of one study."""
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("study", help="folder name in studies/")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--pilot", action="store_true", help="measure once and write nothing")
    mode.add_argument("--extras", action="store_true", help="repeat only the quick extras")
    options = parser.parse_args()
    study = load_study(options.study)
    benchmark = Benchmark(study)

    if options.extras:
        path = study.folder / "results" / "raw.json"
        write(study, json.loads(path.read_text(encoding="utf-8")) | benchmark.measure_extras())
        return

    benchmark.copy_sources()
    print("building", flush=True)
    builds = benchmark.build_all(1 if options.pilot else BUILDS, random.Random(SEED))
    print("checking agreement at every size", flush=True)
    first_runs, results = benchmark.first_runs(show=options.pilot)
    if options.pilot:
        for key, times in builds.items():
            print(f"  build {study.programs[key].name:<10} {times[0]:.2f} s")
        return

    raw = {
        "environment": describe_machine(study),
        "results": results,
        "build_seconds": builds,
        "first_run_ns": {f"{key}@{scale}": ns for (key, scale), ns in first_runs.items()},
    }
    write(study, raw | benchmark.measure(first_runs) | benchmark.measure_extras())


if __name__ == "__main__":
    main()
