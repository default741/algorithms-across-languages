"""Compare two runs of a study's benchmark, to show how repeatable the results are.

Usage: python3 benchmark/compare.py STUDY [FIRST.json SECOND.json]

By default it compares results/raw.json with results/raw_repeat.json.
"""

import json
import statistics
import sys
from pathlib import Path

from common import load_study, process_medians


def medians(raw: dict, timed: str) -> dict[str, dict[str, float]]:
    """Return the median of every timed or sized measurement."""
    median = statistics.median
    return {
        timed: {key: median(process_medians(runs)) for key, runs in raw["timed_ns"].items()},
        "total run time": {key: median(runs) for key, runs in raw["total_seconds"].items()},
        "peak memory": {key: median(runs) for key, runs in raw["peak_memory_kib"].items()},
        "clean build": {key: median(runs) for key, runs in raw["build_seconds"].items()},
    }


def main() -> None:
    """Print the typical and the largest changes from the first run to the second."""
    if len(sys.argv) not in (2, 4):
        raise SystemExit("usage: compare.py STUDY [FIRST.json SECOND.json]")
    study = load_study(sys.argv[1])
    results = study.folder / "results"
    paths = sys.argv[2:] or [results / "raw.json", results / "raw_repeat.json"]
    first, second = (json.loads(Path(path).read_text(encoding="utf-8")) for path in paths)
    print("results identical:", first["results"] == second["results"])
    timed = study.timed.lower()
    before, after = medians(first, timed), medians(second, timed)
    for measure, values in before.items():
        changes = {
            key: 100 * (after[measure][key] / value - 1)
            for key, value in values.items()
            if key in after[measure]
        }
        largest = sorted(changes, key=lambda key: -abs(changes[key]))[:4]
        typical = statistics.median(map(abs, changes.values()))
        details = ", ".join(f"{key} {changes[key]:+.1f}%" for key in largest)
        print(f"{measure}: typical change {typical:.1f}%; largest: {details}")


if __name__ == "__main__":
    main()
