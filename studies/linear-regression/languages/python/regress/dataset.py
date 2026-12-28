"""Numeric CSV data, stored by column."""

from dataclasses import dataclass
from pathlib import Path


class DatasetError(ValueError):
    """Raised if a file is missing or malformed."""


@dataclass(frozen=True)
class Dataset:
    """A table of features and one target."""

    columns: list[list[float]]  # one list per feature
    target: list[float]

    @property
    def rows(self) -> int:
        """Return the number of data rows."""
        return len(self.target)

    @property
    def features(self) -> int:
        """Return the number of features."""
        return len(self.columns)


def load_dataset(path: Path) -> Dataset:
    """Load a CSV file whose last column is the target."""
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as error:
        raise DatasetError(f"cannot read {path}") from error
    return parse_dataset(text)


def parse_dataset(text: str) -> Dataset:
    """Parse CSV text whose last column is the target."""
    header, *lines = text.splitlines() or [""]
    width = header.count(",") + 1
    if width < 2:
        raise DatasetError("expected at least two columns")

    rows = []
    for number, line in enumerate(filter(None, lines), start=1):
        try:
            row = [float(field) for field in line.split(",")]
        except ValueError as error:
            raise DatasetError(f"data row {number} is malformed") from error
        if len(row) != width:
            raise DatasetError(f"data row {number} is malformed")
        rows.append(row)
    if not rows:
        raise DatasetError("no data rows")

    *columns, target = (list(column) for column in zip(*rows, strict=True))
    return Dataset(columns, target)
