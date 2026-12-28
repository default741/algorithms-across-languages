// Module linear_regression fits a linear model with one or more features by
// batch gradient descent on the mean squared error.
module linear_regression

import math
import tabular
import utils

// LinearRegression holds the settings of a model and, once fitted, its result.
//
// `weights` and `bias` are always in the units of the data passed to
// `fit_model`, whether or not `standardize` is set.
pub struct LinearRegression {
pub mut:
	weights          tabular.Series // one weight per feature
	bias             f64            // intercept
	learning_rate    f64
	iterations       int
	zero_weight_bias bool // start from zero instead of the covariance estimate
	num_features     int
	r_square         f64  // R² on the training data, to three decimal places
	standardize      bool // train on features scaled to mean 0 and deviation 1
}

// LinearRegression.init_model returns an untrained model.
//
// Feature scaling is off by default. Set `standardize` to true on the result to
// enable it, which also allows a far larger learning rate (0.1 is a good start).
pub fn LinearRegression.init_model(learning_rate f64, iterations int, zero_weight_bias bool, num_features int) LinearRegression {
	return LinearRegression{
		learning_rate:    learning_rate
		iterations:       iterations
		zero_weight_bias: zero_weight_bias
		num_features:     num_features
	}
}

// fit_model trains the model, stores its R² on the training data and returns it.
// It panics if `x` does not have `num_features` columns.
pub fn (mut lr_model LinearRegression) fit_model(mut x tabular.DataFrame, mut y tabular.Series) LinearRegression {
	if x.shape[1] != lr_model.num_features {
		panic('fit_model: expected ${lr_model.num_features} feature(s), got ${x.shape[1]}')
	}

	if lr_model.standardize {
		scaling := Scaling.from(mut x)
		mut scaled := scaling.apply(x)
		lr_model.train(mut scaled, mut y)
		lr_model.weights, lr_model.bias = scaling.restore(lr_model.weights, lr_model.bias)
	} else {
		lr_model.train(mut x, mut y)
	}

	// Scored after the last update, so R² describes the weights that are returned.
	lr_model.score(lr_model.raw_predictions(x), y.data)
	return lr_model
}

// train runs gradient descent from the initial coefficients.
fn (mut lr_model LinearRegression) train(mut x tabular.DataFrame, mut y tabular.Series) {
	lr_model.weights, lr_model.bias = lr_model.init_coef(mut x, mut y)

	for _ in 0 .. lr_model.iterations {
		dw, db := calculate_gradients(x, y, lr_model.raw_predictions(x))
		for idx in 0 .. lr_model.num_features {
			lr_model.weights.data[idx] -= lr_model.learning_rate * dw[idx]
		}
		lr_model.bias -= lr_model.learning_rate * db
	}
}

// init_coef returns the starting weights and bias.
//
// The estimate cov(x, y) / var(x) is the exact least-squares slope when there is
// one feature. With several it treats each feature as if it were the only one,
// so correlated features start too large and training has to correct them.
fn (mut lr_model LinearRegression) init_coef(mut x tabular.DataFrame, mut y tabular.Series) (tabular.Series, f64) {
	mut weights := []f64{len: lr_model.num_features}
	mut bias := 0.0

	if !lr_model.zero_weight_bias {
		bias = y.fmean()
		for idx in 0 .. lr_model.num_features {
			mut feature := x.data[idx]
			variance := feature.fvariance()
			// A constant feature carries no information, and dividing by its
			// zero variance would turn every weight into NaN.
			if variance > 0 {
				weights[idx] = feature.fcovariance(mut y) / variance
			}
			bias -= weights[idx] * feature.fmean()
		}
	}
	return tabular.Series.series(weights, 'initial_weights'), bias
}

// calculate_gradients returns the partial derivatives of the mean squared error
// with respect to each weight and to the bias.
fn calculate_gradients(x tabular.DataFrame, y tabular.Series, predictions []f64) ([]f64, f64) {
	num_records := x.shape[0]
	mut residuals := []f64{cap: num_records}
	for idx in 0 .. num_records {
		residuals << y.data[idx] - predictions[idx]
	}

	mut dw := []f64{cap: x.data.len}
	for feature in x.data {
		// The sum must restart for every feature: each partial derivative
		// depends on that feature's column only.
		mut total := 0.0
		for idx in 0 .. num_records {
			total += feature.data[idx] * residuals[idx]
		}
		dw << -2 * total / num_records
	}
	return dw, -2 * utils.list_sum(residuals) / num_records
}

// predict returns one prediction per row, rounded to three decimal places.
pub fn (mut lr_model LinearRegression) predict(mut x tabular.DataFrame) tabular.Series {
	return tabular.Series.series(lr_model.raw_predictions(x).map(utils.round(it)), 'predictions')
}

// raw_predictions evaluates the model at full precision.
fn (lr_model &LinearRegression) raw_predictions(x tabular.DataFrame) []f64 {
	mut predictions := []f64{len: x.shape[0], init: lr_model.bias}
	for idx_j, feature in x.data {
		weight := lr_model.weights.data[idx_j]
		for idx_i in 0 .. x.shape[0] {
			predictions[idx_i] += feature.data[idx_i] * weight
		}
	}
	return predictions
}

// score stores the coefficient of determination (R²) in `r_square`.
// If every actual value is the same, R² is undefined and 0 is stored.
pub fn (mut lr_model LinearRegression) score(predicted_data []f64, actual_data []f64) {
	assert actual_data.len == predicted_data.len

	mean_y := utils.list_mean(actual_data)
	mut residual_sum := 0.0
	mut total_sum := 0.0
	for idx, actual in actual_data {
		residual_sum += math.pow(actual - predicted_data[idx], 2)
		total_sum += math.pow(actual - mean_y, 2)
	}
	lr_model.r_square = if total_sum == 0 { 0.0 } else { utils.round(1 - residual_sum / total_sum) }
}
