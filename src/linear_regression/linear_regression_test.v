module linear_regression

import math
import tabular

// y = 2a - 3b + 5 with correlated features on different scales.
fn exact_data() (tabular.DataFrame, tabular.Series) {
	a := [100.0, 200.0, 300.0, 400.0, 500.0, 600.0]
	b := [1.0, 3.0, 2.0, 5.0, 4.0, 6.0]
	mut y := []f64{}
	for idx in 0 .. a.len {
		y << 2 * a[idx] - 3 * b[idx] + 5
	}
	return tabular.DataFrame.data_frame([a, b], ['a', 'b']), tabular.Series.series(y, 'y')
}

fn test_one_feature_starts_at_the_least_squares_line() {
	mut x := tabular.DataFrame.data_frame([[1.0, 2.0, 3.0, 4.0]], ['x'])
	mut y := tabular.Series.series([3.0, 5.0, 7.0, 9.0], 'y')
	mut model := LinearRegression.init_model(0.01, 0, false, 1)
	model.fit_model(mut x, mut y)
	assert model.weights.data == [2.0]
	assert model.bias == 1
	assert model.r_square == 1
}

fn test_gradient_descent_learns_from_zero() {
	mut x := tabular.DataFrame.data_frame([[1.0, 2.0, 3.0, 4.0]], ['x'])
	mut y := tabular.Series.series([3.0, 5.0, 7.0, 9.0], 'y')
	mut model := LinearRegression.init_model(0.05, 5000, true, 1)
	model.fit_model(mut x, mut y)
	assert math.close(model.weights.data[0], 2)
	assert math.close(model.bias, 1)
}

// Regression test: the original summed over all previous features as well.
// Each analytic gradient is compared with a numerical one.
fn test_gradients_match_finite_differences() {
	x, y := exact_data()
	mut model := LinearRegression.init_model(0, 0, true, 2)
	model.weights = tabular.Series.series([1.5, 4.0], 'w')
	model.bias = 2
	dw, db := calculate_gradients(x, y, model.raw_predictions(x))

	step := 1e-4
	for idx in 0 .. 2 {
		original := model.weights.data[idx]
		model.weights.data[idx] = original + step
		above := mean_squared_error(model, x, y)
		model.weights.data[idx] = original - step
		below := mean_squared_error(model, x, y)
		model.weights.data[idx] = original
		assert math.tolerance((above - below) / (2 * step), dw[idx], 1e-5)
	}
	model.bias = 2 + step
	above := mean_squared_error(model, x, y)
	model.bias = 2 - step
	below := mean_squared_error(model, x, y)
	assert math.tolerance((above - below) / (2 * step), db, 1e-5)
}

fn mean_squared_error(model LinearRegression, x tabular.DataFrame, y tabular.Series) f64 {
	mut total := 0.0
	for idx, prediction in model.raw_predictions(x) {
		total += math.pow(y.data[idx] - prediction, 2)
	}
	return total / y.data.len
}

fn test_standardized_training_recovers_exact_coefficients() {
	for zero_start in [true, false] {
		mut x, mut y := exact_data()
		before := x.data[0].data.clone()
		mut model := LinearRegression.init_model(0.1, 5000, zero_start, 2)
		model.standardize = true
		model.fit_model(mut x, mut y)
		assert math.tolerance(model.weights.data[0], 2, 1e-6)
		assert math.tolerance(model.weights.data[1], -3, 1e-4)
		assert math.tolerance(model.bias, 5, 1e-4)
		assert model.r_square == 1
		assert x.data[0].data == before
	}
}

// Regression test: the original rounded weights during training, so updates
// smaller than 0.0005 were lost.
fn test_small_updates_are_kept() {
	mut x := tabular.DataFrame.data_frame([[1.0, 2.0]], ['x'])
	mut y := tabular.Series.series([1.0, 2.0], 'y')
	mut model := LinearRegression.init_model(0.00001, 1, true, 1)
	model.fit_model(mut x, mut y)
	assert math.close(model.weights.data[0], 0.00005)
}

// Regression test: the original scored the predictions made before the last
// update, and failed outright with zero iterations.
fn test_score_describes_the_returned_weights() {
	mut x := tabular.DataFrame.data_frame([[1.0, 2.0, 3.0]], ['x'])
	mut y := tabular.Series.series([2.0, 4.0, 7.0], 'y')
	mut model := LinearRegression.init_model(0.1, 1, true, 1)
	model.fit_model(mut x, mut y)
	fitted := model.r_square
	model.score(model.predict(mut x).data, y.data)
	assert model.r_square == fitted
}

fn test_constant_feature_and_constant_target() {
	mut x := tabular.DataFrame.data_frame([[5.0, 5.0, 5.0]], ['c'])
	mut y := tabular.Series.series([1.0, 2.0, 3.0], 'y')
	for standardize in [false, true] {
		mut model := LinearRegression.init_model(0.01, 10, false, 1)
		model.standardize = standardize
		model.fit_model(mut x, mut y)
		assert model.weights.data == [0.0]
		assert model.bias == 2
	}
	mut model := LinearRegression.init_model(0.01, 0, false, 1)
	model.score([1.0, 2.0], [3.0, 3.0])
	assert model.r_square == 0
}

fn test_predict_rounds_to_three_decimals() {
	mut x := tabular.DataFrame.data_frame([[1.0]], ['x'])
	mut model := LinearRegression.init_model(0, 0, true, 1)
	model.weights = tabular.Series.series([1.23456], 'w')
	assert model.predict(mut x).data == [1.235]
}
