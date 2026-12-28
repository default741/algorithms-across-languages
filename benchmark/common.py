"""Shared by check.py and run.py: configuration, building and comparing results."""

import json
import os
import shutil
import subprocess
import tomllib
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EXPECTED = json.loads((ROOT / "shared" / "expected.json").read_text(encoding="utf-8"))
TOOLCHAINS = Path(os.environ.get("TOOLCHAINS", Path.home() / "v-regress-toolchains"))
BUILD = Path(os.environ.get("BUILD_DIR", Path.home() / ".cache" / "v-regress"))

Command = list[str]


@dataclass(frozen=True)
class Entry:
    """One program to build and measure: a language, or a variant of one."""

    key: str
    name: str
    language: str
    kind: str
    run: Command
    build: list[Command] = field(default_factory=list)
    test: list[Command] = field(default_factory=list)
    version: Command = field(default_factory=list)
    sources: list[str] = field(default_factory=list)
    tests: list[str] = field(default_factory=list)
    group: str = "main"
    folder: str = ""


def load_entries() -> tuple[str, dict[str, Entry]]:
    """Return the processor target and all entries of languages.toml, main ones first."""
    config = tomllib.loads((ROOT / "benchmark" / "languages.toml").read_text(encoding="utf-8"))
    cpu, variants = config.pop("cpu"), config.pop("variant")
    entries = {
        key: Entry(key=key, language=key, folder=f"languages/{key}", **settings)
        for key, settings in config.items()
    }
    for variant in variants:
        base = vars(entries[variant["language"]])
        entries[variant["key"]] = Entry(**(base | variant))
    return cpu, entries


CPU, ENTRIES = load_entries()


def environment() -> dict[str, str]:
    """Return the environment with the pinned toolchains first on the path."""
    folders = ["zig", "nim/bin", "crystal/bin", "odin", "v", "ruby/bin"]
    path = [str(TOOLCHAINS / folder) for folder in folders] + [os.environ["PATH"]]
    return os.environ | {"PATH": os.pathsep.join(path), "LC_ALL": "C.UTF-8"}


def expand(command: Command, out: Path, root: Path = ROOT) -> Command:
    """Fill in the placeholders of a command."""
    values = {"{out}": str(out), "{cpu}": CPU, "{root}": str(root)}
    for name, value in values.items():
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


def difference(result: dict) -> float:
    """Return the largest relative difference from the expected coefficients."""
    pairs = zip(
        [*result["weights"], result["bias"]], [*EXPECTED["weights"], EXPECTED["bias"]], strict=True
    )
    return max(abs(got - want) / abs(want) for got, want in pairs)
