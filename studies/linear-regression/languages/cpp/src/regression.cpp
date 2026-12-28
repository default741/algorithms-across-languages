#include "regression.hpp"

#include <algorithm>
#include <cmath>
#include <numeric>
#include <span>

namespace {

using Column = std::vector<double>;

double mean(std::span<const double> values) {
    return std::accumulate(values.begin(), values.end(), 0.0) / static_cast<double>(values.size());
}

/// Population covariance. With `x` equal to `y` it is the variance.
double covariance(std::span<const double> x, double mean_x, std::span<const double> y,
                  double mean_y) {
    // inner_product, unlike reduce, is required to add in order.
    return std::inner_product(x.begin(), x.end(), y.begin(), 0.0, std::plus<>{},
                              [=](double a, double b) { return (a - mean_x) * (b - mean_y); }) /
           static_cast<double>(x.size());
}

/// Features with mean 0 and deviation 1, and what is needed to undo the scaling.
struct Scaled {
    std::vector<Column> columns;
    Column means;
    Column deviations;

    explicit Scaled(const Dataset &data) {
        for (const auto &x : data.columns) {
            const double m = mean(x);
            double deviation = std::sqrt(covariance(x, m, x, m));
            // A constant feature would otherwise divide by zero.
            if (deviation == 0.0) {
                deviation = 1.0;
            }
            Column z(x.size());
            std::ranges::transform(x, z.begin(), [=](double v) { return (v - m) / deviation; });
            columns.push_back(std::move(z));
            means.push_back(m);
            deviations.push_back(deviation);
        }
    }
};

/// Start from each feature's own least-squares slope.
Model initialize(const Scaled &scaled, const Column &target) {
    const double mean_y = mean(target);
    Model model{.weights = {}, .bias = mean_y};
    for (const auto &z : scaled.columns) {
        const double m = mean(z);
        const double variance = covariance(z, m, z, m);
        const double weight = variance > 0.0 ? covariance(z, m, target, mean_y) / variance : 0.0;
        model.weights.push_back(weight);
        model.bias -= weight * m;
    }
    return model;
}

/// Runs the training epochs, reusing its buffers.
class Trainer {
  public:
    Trainer(const Scaled &scaled, const Column &target, double rate)
        : scaled_{scaled}, target_{target}, rate_{rate}, predictions_(target.size()),
          residuals_(target.size()) {}

    void run_epoch(Model &model) {
        const auto n = static_cast<double>(target_.size());
        std::ranges::fill(predictions_, model.bias);
        for (std::size_t j = 0; j < model.weights.size(); ++j) {
            const double weight = model.weights[j];
            std::ranges::transform(predictions_, scaled_.columns[j], predictions_.begin(),
                                   [=](double p, double z) { return p + z * weight; });
        }
        std::ranges::transform(target_, predictions_, residuals_.begin(), std::minus<>{});
        for (std::size_t j = 0; j < model.weights.size(); ++j) {
            const auto &z = scaled_.columns[j];
            const double total = std::inner_product(z.begin(), z.end(), residuals_.begin(), 0.0);
            model.weights[j] -= rate_ * (-2.0 * total / n);
        }
        const double total = std::accumulate(residuals_.begin(), residuals_.end(), 0.0);
        model.bias -= rate_ * (-2.0 * total / n);
    }

  private:
    const Scaled &scaled_;
    const Column &target_;
    double rate_;
    Column predictions_;
    Column residuals_;
};

} // namespace

Model Model::fit(const Dataset &data, int epochs, double learning_rate) {
    const Scaled scaled{data};
    Model model = initialize(scaled, data.target);
    Trainer trainer{scaled, data.target, learning_rate};
    for (int epoch = 0; epoch < epochs; ++epoch) {
        trainer.run_epoch(model);
    }

    // Convert the coefficients back to the units of the original features.
    for (std::size_t j = 0; j < model.weights.size(); ++j) {
        model.weights[j] /= scaled.deviations[j];
        model.bias -= model.weights[j] * scaled.means[j];
    }
    return model;
}

Metrics Model::evaluate(const Dataset &data) const {
    const double mean_y = mean(data.target);
    double residual_sum = 0.0;
    double total_sum = 0.0;
    for (std::size_t i = 0; i < data.rows(); ++i) {
        double prediction = bias;
        for (std::size_t j = 0; j < weights.size(); ++j) {
            prediction += data.columns[j][i] * weights[j];
        }
        const double residual = data.target[i] - prediction;
        const double distance = data.target[i] - mean_y;
        residual_sum += residual * residual;
        total_sum += distance * distance;
    }
    return {.rmse = std::sqrt(residual_sum / static_cast<double>(data.rows())),
            .r2 = total_sum == 0.0 ? 0.0 : 1.0 - residual_sum / total_sum};
}
