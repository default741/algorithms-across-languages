"""Convert the sample Excel file to shared/housing.csv, or check that they still match.

Usage: python studies/linear-regression/scripts/make_shared_data.py [--check]
"""

import csv
import sys
from pathlib import Path

import openpyxl

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "v-regress" / "src" / "data" / "test_data_mv.xlsx"
TARGET = ROOT / "shared" / "housing.csv"


def main() -> int:
    """Write the CSV, or compare it with the Excel file."""
    rows = [[str(value) for value in row] for row in openpyxl.load_workbook(SOURCE).active.values]
    if "--check" not in sys.argv[1:]:
        with TARGET.open("w", encoding="utf-8", newline="") as file:
            csv.writer(file, lineterminator="\n").writerows(rows)
        print(f"Wrote {TARGET.relative_to(ROOT)}: {len(rows) - 1} rows")
        return 0
    with TARGET.open(encoding="utf-8", newline="") as file:
        same = list(csv.reader(file)) == rows
    print("The CSV matches the Excel file." if same else "The CSV DOES NOT match the Excel file.")
    return 0 if same else 1


if __name__ == "__main__":
    sys.exit(main())
