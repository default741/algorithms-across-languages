"""Command line program; see shared/SPEC.md."""

import json
import sys
from pathlib import Path
from time import perf_counter_ns

from .dataset import DatasetError, load_dataset
from .model import Model

USAGE = "usage: python -m regress DATA.csv [EPOCHS] [LEARNING_RATE] [WARMUP] [REPEATS]"


def main(args: list[str]) -> str | None:
    """Run the program. Return an error message, or None on success."""
    if not 1 <= len(args) <= 5:
        return USAGE
    defaults = ["500", "0.1", "0", "1"]
    values = args[1:] + defaults[len(args) - 1 :]
    try:
        epochs, warmup, repeats = int(values[0]), int(values[2]), int(values[3])
        learning_rate = float(values[1])
    except ValueError as error:
        return str(error)
    if epochs < 0 or not learning_rate > 0 or warmup < 0 or repeats < 1:
        return "invalid option value"

    try:
        data = load_dataset(Path(args[0]))
    except DatasetError as error:
        return str(error)

    for _ in range(warmup):
        Model.fit(data, epochs, learning_rate)
    times = []
    for _ in range(repeats):
        start = perf_counter_ns()
        model = Model.fit(data, epochs, learning_rate)
        times.append(perf_counter_ns() - start)

    metrics = model.evaluate(data)
    result = {
        "rows": data.rows,
        "features": data.features,
        "weights": model.weights,
        "bias": model.bias,
        "rmse": metrics.rmse,
        "r2": metrics.r2,
        "train_ns": times,
    }
    print(json.dumps(result))
    return None


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
