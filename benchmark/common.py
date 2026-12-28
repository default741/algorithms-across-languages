"""Shared by all benchmark tools: studies, languages, building and running."""

import importlib.util
import os
import shutil
import statistics
import subprocess
import tomllib
from dataclasses import dataclass, field
from pathlib import Path
from types import ModuleType

ROOT = Path(__file__).resolve().parents[1]
STUDIES = ROOT / "studies"
TOOLCHAINS = Path(os.environ.get("TOOLCHAINS", Path.home() / "algorithms-toolchains"))
BUILD = Path(os.environ.get("BUILD_DIR", Path.home() / ".cache" / "algorithms-across-languages"))

Command = list[str]
Spread = tuple[float, float, float]


@dataclass(frozen=True)
class Language:
    """A language of languages.toml."""

    key: str
    name: str
    kind: str  # "compiled", "jit" or "interpreted"
    version: Command
    comment: str  # what a comment line starts with
    path: str = ""


@dataclass(frozen=True)
class Program:
    """One program to build and measure: an implementation, or a variant of one."""

    key: str
    name: str
    language: Language
    folder: str  # inside the study
    run: Command
    build: list[Command] = field(default_factory=list)
    test: list[Command] = field(default_factory=list)
    sources: list[str] = field(default_factory=list)
    tests: list[str] = field(default_factory=list)
    group: str = "main"
    kind: str = ""


@dataclass(frozen=True)
class LongWarmup:
    """A program and size to measure again after many warm-up runs."""

    program: str
    scale: int
    runs: int


def load_languages() -> tuple[str, dict[str, Language]]:
    """Return the processor target and all languages."""
    config = tomllib.loads((ROOT / "benchmark" / "languages.toml").read_text(encoding="utf-8"))
    cpu = config.pop("cpu")
    return cpu, {key: Language(key=key, **settings) for key, settings in config.items()}


CPU, LANGUAGES = load_languages()


class Study:
    """One algorithm in several languages, described by its study.toml and workload.py."""

    def __init__(self, folder: Path) -> None:
        """Load a study. Raise ValueError if its description has a mistake."""
        self.folder = folder
        self.key = folder.name
        config = tomllib.loads((folder / "study.toml").read_text(encoding="utf-8"))
        self.title: str = config["title"]
        self.timed: str = config["timed"]
        self.note: str = config.get("note", "")
        self.arguments: Command = config.get("arguments", [])
        self.executable: str = config["executable"]
        self.time_field: str = config["time_field"]
        self.result_fields: list[str] = config["result_fields"]
        self.tolerance: float = config["tolerance"]
        self.baseline: str = config["baseline"]
        self.sizes: dict[int, str] = {size["scale"]: size["label"] for size in config["size"]}
        self.side_scale: int = config.get("side_scale", max(self.sizes))
        self.whole_run_scales: list[int] = config.get("whole_run_scales", list(self.sizes))
        self.long_warmups = [LongWarmup(**entry) for entry in config.get("long_warmup", [])]
        self.programs = self._load_programs(config)
        self._validate()

    def _load_programs(self, config: dict) -> dict[str, Program]:
        programs = {}
        for key, settings in config["programs"].items():
            if key not in LANGUAGES:
                raise ValueError(f"{self.key}: {key} is not in benchmark/languages.toml")
            language = LANGUAGES[key]
            defaults = {"name": language.name, "kind": language.kind, "folder": f"languages/{key}"}
            programs[key] = Program(key=key, language=language, **(defaults | settings))
        for variant in config.get("variant", []):
            base = vars(programs[variant["language"]])
            programs[variant["key"]] = Program(**(base | variant | {"language": base["language"]}))
        return programs

    def _validate(self) -> None:
        if self.baseline not in self.programs:
            raise ValueError(f"{self.key}: there is no program for the baseline {self.baseline}")
        unknown = {self.side_scale, *self.whole_run_scales} - self.sizes.keys()
        if unknown:
            raise ValueError(f"{self.key}: no [[size]] with scale {sorted(unknown)}")
        for program in self.main_programs():
            for pattern in program.sources + program.tests:
                if not any((self.folder / program.folder).glob(pattern)):
                    raise ValueError(f"{self.key}: {program.key} has no file {pattern}")

    def main_programs(self) -> list[Program]:
        """Return one program per language, without the variants."""
        return [program for program in self.programs.values() if program.group == "main"]

    def scales(self, program: Program) -> list[int]:
        """Return the sizes at which a program is measured."""
        return list(self.sizes) if program.group in ("main", "extra") else [self.side_scale]

    def workload(self) -> ModuleType:
        """Import the study's workload.py."""
        spec = importlib.util.spec_from_file_location("workload", self.folder / "workload.py")
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        return module


def study_names() -> list[str]:
    """Return the folder names of all studies."""
    return sorted(path.parent.name for path in STUDIES.glob("*/study.toml"))


def load_study(name: str) -> Study:
    """Load a study by its folder name, or stop with a list of the studies."""
    if name not in study_names():
        raise SystemExit(f"There is no study {name!r}. Studies: {', '.join(study_names())}")
    return Study(STUDIES / name)


def environment() -> dict[str, str]:
    """Return the environment with the pinned toolchains first on the path."""
    folders = [str(TOOLCHAINS / entry.path) for entry in LANGUAGES.values() if entry.path]
    path = os.pathsep.join([*folders, os.environ["PATH"]])
    return os.environ | {"PATH": path, "LC_ALL": "C.UTF-8"}


def expand(command: Command, out: Path, study: Path) -> Command:
    """Fill in the placeholders of a command."""
    for name, value in {"{out}": str(out), "{cpu}": CPU, "{study}": str(study)}.items():
        command = [part.replace(name, value) for part in command]
    return command


def run(command: Command, folder: Path) -> str:
    """Run a command and return its output. Raise RuntimeError if it fails."""
    try:
        done = subprocess.run(
            command, cwd=folder, env=environment(), capture_output=True, text=True, timeout=600
        )
    except FileNotFoundError:
        raise RuntimeError(f"{command[0]} is not installed") from None
    if done.returncode != 0:
        output = (done.stdout + done.stderr).strip()
        raise RuntimeError(f"{' '.join(command)}\nexit status {done.returncode}\n{output[-3000:]}")
    return done.stdout


def empty_folder(path: Path) -> Path:
    """Create a folder, removing what was in it."""
    shutil.rmtree(path, ignore_errors=True)
    path.mkdir(parents=True)
    return path


def spread(values: list[float]) -> Spread:
    """Return the median and the first and third quartiles."""
    low, middle, high = statistics.quantiles(values, n=4, method="inclusive")
    return middle, low, high


def process_medians(processes: list[list[int]]) -> list[float]:
    """Return one time in milliseconds per process.

    Runs in one process are not independent, so each process counts once, by its median.
    """
    return [statistics.median(times) / 1e6 for times in processes]
