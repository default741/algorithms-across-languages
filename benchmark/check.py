"""Build every implementation, run its tests and check that all results agree.

Usage: python3 benchmark/check.py [LANGUAGE ...]
"""

import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

from common import (
    BUILD,
    ENTRIES,
    EXPECTED,
    ROOT,
    difference,
    empty_folder,
    environment,
    expand,
    run,
)

DATA = ROOT / "shared" / "housing.csv"


def check(key: str) -> tuple[bool, str, dict]:
    """Test one implementation. Return whether it passed, a message and its result."""
    entry = ENTRIES[key]
    folder = ROOT / entry.folder
    try:
        tests = empty_folder(BUILD / "test" / key)
        for command in entry.test:
            run(expand(command, tests), folder)
        out = empty_folder(BUILD / "check" / key)
        for command in entry.build:
            run(expand(command, out), folder)
        program = expand(entry.run, out)
        result = json.loads(run([*program, str(DATA)], folder))
        failed = subprocess.run(
            [*program, "no_such_file.csv"], cwd=folder, env=environment(), capture_output=True
        )
        if failed.returncode != 1 or failed.stdout or not failed.stderr:
            raise RuntimeError(f"a missing file gave exit status {failed.returncode}")
        if (result["rows"], result["features"]) != (EXPECTED["rows"], EXPECTED["features"]):
            raise RuntimeError(f"wrong size: {result['rows']} rows, {result['features']} features")
    except (RuntimeError, subprocess.TimeoutExpired) as error:
        return False, f"FAILED\n{error}", {}
    largest = difference(result)
    passed = largest <= EXPECTED["relative_tolerance"]
    state = "agrees" if passed else "DOES NOT AGREE"
    return passed, f"tests passed, {state} (largest relative difference {largest:.1e})", result


def main() -> int:
    """Check the languages named on the command line, or the main ten."""
    keys = sys.argv[1:] or [key for key, entry in ENTRIES.items() if entry.group == "main"]
    with ThreadPoolExecutor(max_workers=4) as pool:
        outcomes = dict(zip(keys, pool.map(check, keys), strict=True))
    for key, (_, message, _) in outcomes.items():
        print(f"{ENTRIES[key].name:<8} {message}")

    fields = ("weights", "bias", "rmse", "r2")
    results = {
        json.dumps([result[f] for f in fields]) for _, _, result in outcomes.values() if result
    }
    if len(results) == 1:
        print("Weights, bias, RMSE and R² are identical in every bit.")
    elif results:
        print(f"There are {len(results)} different results within the tolerance:")
        print("\n".join(sorted(results)))
    return 0 if all(passed for passed, _, _ in outcomes.values()) else 1


if __name__ == "__main__":
    sys.exit(main())
