/// @file regression.hpp Linear regression trained by batch gradient descent.
#pragma once

#include <vector>

#include "dataset.hpp"

/// How well a model fits a dataset.
struct Metrics {
    double rmse;
    double r2;
};

/// A fitted model in the units of the original data.
struct Model {
    std::vector<double> weights;
    double bias{};

    /// Fit a model as described in shared/SPEC.md.
    [[nodiscard]] static Model fit(const Dataset &data, int epochs, double learning_rate);

    /// Compute RMSE and R² on a dataset.
    [[nodiscard]] Metrics evaluate(const Dataset &data) const;
};
