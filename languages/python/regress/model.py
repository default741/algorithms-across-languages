"""Linear regression trained by batch gradient descent.

The built-in ``sum`` is not used on purpose. For floats it corrects rounding errors,
which is extra work that the other languages do not do.
"""

from dataclasses import dataclass
from math import sqrt

from .dataset import Dataset


@dataclass(frozen=True)
class Metrics:
    """How well a model fits a dataset."""

    rmse: float
    r2: float


@dataclass(frozen=True)
class Scaled:
    """Features with mean 0 and deviation 1, and what is needed to undo the scaling."""

    columns: list[list[float]]
    means: list[float]
    deviations: list[float]


@dataclass
class Model:
    """A fitted model in the units of the original data."""

    weights: list[float]
    bias: float

    @classmethod
    def fit(cls, data: Dataset, epochs: int, learning_rate: float) -> "Model":
        """Fit a model as described in shared/SPEC.md."""
        scaled = _standardize(data)
        model = cls._initial(scaled, data.target)
        predictions = [0.0] * data.rows
        residuals = [0.0] * data.rows
        for _ in range(epochs):
            model._train_epoch(scaled, data.target, learning_rate, predictions, residuals)

        # Convert the coefficients back to the units of the original features.
        for j, (mean, deviation) in enumerate(zip(scaled.means, scaled.deviations, strict=True)):
            model.weights[j] /= deviation
            model.bias -= model.weights[j] * mean
        return model

    @classmethod
    def _initial(cls, scaled: Scaled, target: list[float]) -> "Model":
        """Start from each feature's own least-squares slope."""
        mean_y = _mean(target)
        model = cls([], mean_y)
        for z in scaled.columns:
            mean = _mean(z)
            variance = _covariance(z, mean, z, mean)
            weight = _covariance(z, mean, target, mean_y) / variance if variance > 0 else 0.0
            model.weights.append(weight)
            model.bias -= weight * mean
        return model

    def _train_epoch(
        self,
        scaled: Scaled,
        target: list[float],
        rate: float,
        predictions: list[float],
        residuals: list[float],
    ) -> None:
        n = len(target)
        bias = self.bias
        for i in range(n):
            predictions[i] = bias
        for weight, column in zip(self.weights, scaled.columns, strict=True):
            for i, z in enumerate(column):
                predictions[i] += z * weight
        for i, y in enumerate(target):
            residuals[i] = y - predictions[i]
        for j, column in enumerate(scaled.columns):
            total = 0.0
            for z, residual in zip(column, residuals, strict=True):
                total += z * residual
            self.weights[j] -= rate * (-2 * total / n)
        total = 0.0
        for residual in residuals:
            total += residual
        self.bias -= rate * (-2 * total / n)

    def evaluate(self, data: Dataset) -> Metrics:
        """Compute RMSE and R² on a dataset."""
        mean_y = _mean(data.target)
        residual_sum = total_sum = 0.0
        for y, *row in zip(data.target, *data.columns, strict=True):
            prediction = self.bias
            for value, weight in zip(row, self.weights, strict=True):
                prediction += value * weight
            residual_sum += (y - prediction) * (y - prediction)
            total_sum += (y - mean_y) * (y - mean_y)
        return Metrics(
            rmse=sqrt(residual_sum / data.rows),
            r2=0.0 if total_sum == 0 else 1 - residual_sum / total_sum,
        )


def _mean(values: list[float]) -> float:
    total = 0.0
    for value in values:
        total += value
    return total / len(values)


def _covariance(x: list[float], mean_x: float, y: list[float], mean_y: float) -> float:
    """Return the population covariance. With ``x`` equal to ``y`` it is the variance."""
    total = 0.0
    for a, b in zip(x, y, strict=True):
        total += (a - mean_x) * (b - mean_y)
    return total / len(x)


def _standardize(data: Dataset) -> Scaled:
    columns, means, deviations = [], [], []
    for x in data.columns:
        mean = _mean(x)
        # A constant feature would otherwise divide by zero.
        deviation = sqrt(_covariance(x, mean, x, mean)) or 1.0
        columns.append([(value - mean) / deviation for value in x])
        means.append(mean)
        deviations.append(deviation)
    return Scaled(columns, means, deviations)
