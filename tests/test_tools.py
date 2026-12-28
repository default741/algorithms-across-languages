"""Tests of the shared benchmark tools and of the description of every study."""

import random
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "benchmark"))

import common
import run


@pytest.mark.parametrize("name", common.study_names())
def test_study_is_complete_and_tracked_by_git(name: str) -> None:
    study = common.load_study(name)
    for file in ("README.md", "study.toml", "workload.py", "shared/SPEC.md"):
        assert (study.folder / file).exists(), file
    listed = subprocess.run(
        ["git", "ls-files", "-z", str(study.folder)], cwd=ROOT, capture_output=True, check=True
    )
    tracked = {ROOT / path for path in listed.stdout.decode().split("\0") if path}
    for program in study.programs.values():
        for pattern in program.sources + program.tests:
            for path in (study.folder / program.folder).glob(pattern):
                # An ignore rule once left a program out of the repository.
                assert path in tracked, f"{path.relative_to(ROOT)} is not tracked by Git"


@pytest.mark.parametrize("name", common.study_names())
def test_workload_writes_an_input(name: str, tmp_path: Path) -> None:
    study = common.load_study(name)
    workload = study.workload()
    path = tmp_path / "input"
    workload.write_input(path, min(study.sizes))
    assert path.stat().st_size > 0


def test_unknown_languages_and_missing_files_are_rejected(tmp_path: Path) -> None:
    settings = """
title = "T"
timed = "Time"
executable = "t"
time_field = "ns"
result_fields = ["x"]
tolerance = 0
baseline = "c"
[[size]]
scale = 1
label = "one"
[programs.{key}]
run = ["t"]
sources = ["missing.c"]
"""
    study = tmp_path / "study.toml"
    study.write_text(settings.format(key="cobol"), encoding="utf-8")
    with pytest.raises(ValueError, match="cobol is not in"):
        common.Study(tmp_path)
    study.write_text(settings.format(key="c"), encoding="utf-8")
    with pytest.raises(ValueError, match=r"c has no file missing\.c"):
        common.Study(tmp_path)


def test_spread_and_process_medians() -> None:
    assert common.spread([1, 2, 3, 4, 5]) == (3, 2, 4)
    assert common.process_medians([[1_000_000, 9_000_000, 2_000_000], [4_000_000]]) == [2, 4]


def test_every_job_runs_once_per_round() -> None:
    jobs = [("a", 1), ("b", 1), ("c", 1)]
    order = run.in_random_rounds(jobs, {jobs[0]: 3, jobs[1]: 3, jobs[2]: 1}, random.Random(1))
    assert sorted(order[:3]) == jobs
    assert [order.count(job) for job in jobs] == [3, 3, 1]


@pytest.mark.parametrize(
    ("language", "text", "expected"),
    [
        (
            "c",
            "/** Doc.\n * More.\n */\n#include <a>\n\n// Note\nint x; // kept\n/* one */\n",
            (2, 0),
        ),
        (
            "python",
            '"""Doc."""\n\nx = 1  # kept\n# Note\ndef f():\n    """Long\n    doc.\n    """\n',
            (2, 0),
        ),
        ("ruby", "# Note\nx = 1\n\ny = 2\n", (2, 0)),
        ("zig", 'const a = 1;\ntest "t" {\n    x();\n}\nconst b = 2;\n', (2, 3)),
    ],
)
def test_count_lines(tmp_path: Path, language: str, text: str, expected: tuple[int, int]) -> None:
    suffix = {"zig": ".zig"}.get(language, ".txt")
    (tmp_path / f"file{suffix}").write_text(text, encoding="utf-8")
    assert run.count_lines(tmp_path, ["file*"], common.LANGUAGES[language]) == expected
