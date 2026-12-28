#include "regression.h"

#include <math.h>
#include <stdlib.h>

static double mean(const double *values, size_t n) {
    double total = 0.0;
    for (size_t i = 0; i < n; i++) {
        total += values[i];
    }
    return total / (double)n;
}

/** Population covariance. With `x` equal to `y` it is the variance. */
static double covariance(const double *x, double mean_x, const double *y, double mean_y, size_t n) {
    double total = 0.0;
    for (size_t i = 0; i < n; i++) {
        total += (x[i] - mean_x) * (y[i] - mean_y);
    }
    return total / (double)n;
}

/** The scaled features and every buffer that training needs, in one allocation. */
typedef struct {
    double *means;
    double *deviations;
    double *scaled; /**< feature j starts at scaled + j * rows */
    double *predictions;
    double *residuals;
} Workspace;

/** @return the allocation to free later, or NULL if memory runs out. */
static double *workspace_init(Workspace *space, size_t n, size_t k) {
    double *memory = malloc((2 * k + (k + 2) * n) * sizeof(double));
    if (memory != NULL) {
        space->means = memory;
        space->deviations = memory + k;
        space->scaled = memory + 2 * k;
        space->predictions = space->scaled + k * n;
        space->residuals = space->predictions + n;
    }
    return memory;
}

static void standardize(const Dataset *data, Workspace *space) {
    size_t n = data->rows;
    for (size_t j = 0; j < data->features; j++) {
        const double *x = data->columns[j];
        double *restrict z = space->scaled + j * n;
        double m = mean(x, n);
        double deviation = sqrt(covariance(x, m, x, m, n));
        // A constant feature would otherwise divide by zero.
        if (deviation == 0.0) {
            deviation = 1.0;
        }
        for (size_t i = 0; i < n; i++) {
            z[i] = (x[i] - m) / deviation;
        }
        space->means[j] = m;
        space->deviations[j] = deviation;
    }
}

/** Start from each feature's own least-squares slope. */
static void initialize(const Dataset *data, const Workspace *space, Model *model) {
    size_t n = data->rows;
    double mean_y = mean(data->target, n);
    model->bias = mean_y;
    for (size_t j = 0; j < data->features; j++) {
        const double *z = space->scaled + j * n;
        double m = mean(z, n);
        double variance = covariance(z, m, z, m, n);
        model->weights[j] =
            variance > 0.0 ? covariance(z, m, data->target, mean_y, n) / variance : 0.0;
        model->bias -= model->weights[j] * m;
    }
}

static void train_epoch(const Dataset *data, const Workspace *space, double rate, Model *model) {
    size_t n = data->rows;
    // `restrict` promises that the buffers do not overlap, so loops can use SIMD.
    double *restrict predictions = space->predictions;
    double *restrict residuals = space->residuals;

    for (size_t i = 0; i < n; i++) {
        predictions[i] = model->bias;
    }
    for (size_t j = 0; j < data->features; j++) {
        const double *restrict z = space->scaled + j * n;
        double weight = model->weights[j];
        for (size_t i = 0; i < n; i++) {
            predictions[i] += z[i] * weight;
        }
    }
    for (size_t i = 0; i < n; i++) {
        residuals[i] = data->target[i] - predictions[i];
    }
    for (size_t j = 0; j < data->features; j++) {
        const double *restrict z = space->scaled + j * n;
        double total = 0.0;
        for (size_t i = 0; i < n; i++) {
            total += z[i] * residuals[i];
        }
        model->weights[j] -= rate * (-2.0 * total / (double)n);
    }
    double total = 0.0;
    for (size_t i = 0; i < n; i++) {
        total += residuals[i];
    }
    model->bias -= rate * (-2.0 * total / (double)n);
}

int model_fit(const Dataset *data, int epochs, double learning_rate, Model *model) {
    Workspace space;
    double *memory = workspace_init(&space, data->rows, data->features);
    *model = (Model){data->features, malloc(data->features * sizeof(double)), 0.0};
    if (memory == NULL || model->weights == NULL) {
        free(memory);
        model_free(model);
        return -1;
    }

    standardize(data, &space);
    initialize(data, &space, model);
    for (int epoch = 0; epoch < epochs; epoch++) {
        train_epoch(data, &space, learning_rate, model);
    }

    // Convert the coefficients back to the units of the original features.
    for (size_t j = 0; j < data->features; j++) {
        model->weights[j] /= space.deviations[j];
        model->bias -= model->weights[j] * space.means[j];
    }
    free(memory);
    return 0;
}

Metrics model_evaluate(const Model *model, const Dataset *data) {
    double mean_y = mean(data->target, data->rows);
    double residual_sum = 0.0;
    double total_sum = 0.0;
    for (size_t i = 0; i < data->rows; i++) {
        double prediction = model->bias;
        for (size_t j = 0; j < data->features; j++) {
            prediction += data->columns[j][i] * model->weights[j];
        }
        double residual = data->target[i] - prediction;
        double distance = data->target[i] - mean_y;
        residual_sum += residual * residual;
        total_sum += distance * distance;
    }
    return (Metrics){
        .rmse = sqrt(residual_sum / (double)data->rows),
        .r2 = total_sum == 0.0 ? 0.0 : 1.0 - residual_sum / total_sum,
    };
}

void model_free(Model *model) {
    free(model->weights);
    *model = (Model){0};
}
