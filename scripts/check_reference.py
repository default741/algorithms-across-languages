"""Check the V results against an independent least-squares solution from NumPy.

Run ``v run src/evaluate`` first. Exits with status 1 if a fit is too far off.
"""

import csv
import sys
from pathlib import Path

import numpy as np
import openpyxl

ROOT = Path(__file__).resolve().parents[1]
TOLERANCE = 1e-6  # relative


def least_squares(dataset: str) -> tuple[np.ndarray, float, float]:
    """Return the coefficients (bias last), R² and RMSE of the exact solution."""
    sheet = openpyxl.load_workbook(ROOT / "src" / "data" / dataset).active
    table = np.array(list(sheet.values)[1:], dtype=float)
    design = np.column_stack([table[:, :-1], np.ones(len(table))])
    target = table[:, -1]
    coefficients, *_ = np.linalg.lstsq(design, target, rcond=None)
    mean_squared_error = np.mean((target - design @ coefficients) ** 2)
    return coefficients, 1 - mean_squared_error / target.var(), mean_squared_error**0.5


def describe_conditioning(dataset: str) -> None:
    """Print why unscaled training stalls: the curvature differs hugely by direction."""
    sheet = openpyxl.load_workbook(ROOT / "src" / "data" / dataset).active
    features = np.array(list(sheet.values)[1:], dtype=float)[:, :-1]
    scaled = (features - features.mean(axis=0)) / features.std(axis=0)
    for name, columns in (("raw", features), ("scaled", scaled)):
        design = np.column_stack([columns, np.ones(len(columns))])
        eigenvalues = np.linalg.eigvalsh(2 * design.T @ design / len(design))
        print(
            f"  {name:<6} condition number {eigenvalues[-1] / eigenvalues[0]:.2e}, "
            f"largest stable learning rate {2 / eigenvalues[-1]:.2e}"
        )
    if features.shape[1] > 1:
        correlations = np.corrcoef(features.T)[np.triu_indices(features.shape[1], 1)]
        print(f"  feature correlations {np.round(correlations, 3)}")


def main() -> int:
    """Print both solutions and compare the scaled fits."""
    agrees = True
    with (ROOT / "docs" / "results" / "final_fits.csv").open(encoding="utf-8") as file:
        fits = list(csv.DictReader(file))
    for dataset in sorted({fit["dataset"] for fit in fits}):
        exact, r2, rmse = least_squares(dataset)
        print(f"{dataset}: least squares {np.round(exact, 4)}  R²={r2:.6f}  RMSE={rmse:.3f}")
        describe_conditioning(dataset)
        for fit in (fit for fit in fits if fit["dataset"] == dataset):
            fitted = np.array([*map(float, fit["weights"].split()), float(fit["bias"])])
            error = float(np.max(np.abs(fitted / exact - 1)))
            print(f"  {fit['setup']:<34} largest relative error {error:.1e}")
            if fit["setup"].startswith("scaled") and error > TOLERANCE:
                agrees = False
    print("Scaled fits agree with NumPy." if agrees else "Scaled fits DO NOT agree with NumPy.")
    return 0 if agrees else 1


if __name__ == "__main__":
    sys.exit(main())
