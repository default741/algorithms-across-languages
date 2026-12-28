"""Compare two runs of the benchmark, to show how repeatable the results are.

Usage: python3 benchmark/compare.py [FIRST.json SECOND.json]
"""

import json
import statistics
import sys
from pathlib import Path

RESULTS = Path(__file__).resolve().parent / "results"


def medians(raw: dict) -> dict[str, dict[str, float]]:
    """Return the median of every timed or sized measurement."""
    median = statistics.median
    return {
        "training time": {key: median(map(median, runs)) for key, runs in raw["train_ns"].items()},
        "total run time": {key: median(runs) for key, runs in raw["total_seconds"].items()},
        "peak memory": {key: median(runs) for key, runs in raw["peak_memory_kib"].items()},
        "clean build": {key: median(runs) for key, runs in raw["build_seconds"].items()},
    }


def main() -> None:
    """Print the typical and the largest changes from the first run to the second."""
    paths = sys.argv[1:] or [RESULTS / "raw.json", RESULTS / "raw_repeat.json"]
    first, second = (json.loads(Path(path).read_text(encoding="utf-8")) for path in paths)
    print("models identical:", first["models"] == second["models"])
    before, after = medians(first), medians(second)
    for measure, values in before.items():
        changes = {key: 100 * (after[measure][key] / value - 1) for key, value in values.items()}
        largest = sorted(changes, key=lambda key: -abs(changes[key]))[:4]
        typical = statistics.median(map(abs, changes.values()))
        details = ", ".join(f"{key} {changes[key]:+.1f}%" for key in largest)
        print(f"{measure}: typical change {typical:.1f}%; largest: {details}")


if __name__ == "__main__":
    main()
