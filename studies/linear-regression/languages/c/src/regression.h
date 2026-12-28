/** @file regression.h Linear regression trained by batch gradient descent. */
#ifndef REGRESSION_H
#define REGRESSION_H

#include "dataset.h"

/** A fitted model in the units of the original data. Release with model_free(). */
typedef struct {
    size_t features;
    double *weights;
    double bias;
} Model;

/** How well a model fits a dataset. */
typedef struct {
    double rmse;
    double r2;
} Metrics;

/**
 * Fit a model as described in shared/SPEC.md.
 *
 * @return 0 on success, -1 if memory runs out.
 */
int model_fit(const Dataset *data, int epochs, double learning_rate, Model *model);

/** Compute RMSE and R² of a model on a dataset. */
Metrics model_evaluate(const Model *model, const Dataset *data);

/** Release the memory held by a model. */
void model_free(Model *model);

#endif
