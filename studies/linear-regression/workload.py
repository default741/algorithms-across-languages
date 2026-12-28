"""The parts of the benchmark that only make sense for linear regression."""

import json
from pathlib import Path

SHARED = Path(__file__).resolve().parent / "shared"
EXPECTED = json.loads((SHARED / "expected.json").read_text(encoding="utf-8"))


def write_input(path: Path, scale: int) -> None:
    """Write the CSV with its rows repeated ``scale`` times.

    Repeating every row leaves the best fit unchanged, so the expected result is the same
    at every size.
    """
    header, rows = (SHARED / "housing.csv").read_text(encoding="utf-8").split("\n", 1)
    path.write_text(header + "\n" + rows * scale, encoding="utf-8", newline="\n")


def difference(result: dict, scale: int) -> float:
    """Return the largest relative difference from the expected coefficients."""
    if result["rows"] != EXPECTED["rows"] * scale or result["features"] != EXPECTED["features"]:
        return float("inf")
    pairs = zip(
        [*result["weights"], result["bias"]], [*EXPECTED["weights"], EXPECTED["bias"]], strict=True
    )
    return max(abs(got - want) / abs(want) for got, want in pairs)
