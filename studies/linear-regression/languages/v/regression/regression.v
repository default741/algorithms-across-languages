module regression

import math

// Model is a fitted model in the units of the original data.
pub struct Model {
pub mut:
	weights []f64
	bias    f64
}

// Metrics describes how well a model fits a dataset.
pub struct Metrics {
pub:
	rmse f64
	r2   f64
}

// Scaled holds features with mean 0 and deviation 1, and what is needed to undo
// the scaling.
struct Scaled {
mut:
	columns    [][]f64
	means      []f64
	deviations []f64
}

// Model.fit trains a model by batch gradient descent; see shared/SPEC.md.
pub fn Model.fit(data Dataset, epochs int, learning_rate f64) Model {
	scaled := Scaled.from(data)
	mut model := Model.initial(scaled, data.target)
	mut predictions := []f64{len: data.target.len}
	mut residuals := []f64{len: data.target.len}
	for _ in 0 .. epochs {
		model.train_epoch(scaled, data.target, learning_rate, mut predictions, mut residuals)
	}

	// Convert the coefficients back to the units of the original features.
	for j in 0 .. model.weights.len {
		model.weights[j] /= scaled.deviations[j]
		model.bias -= model.weights[j] * scaled.means[j]
	}
	return model
}

// evaluate computes RMSE and R² on a dataset.
pub fn (model Model) evaluate(data Dataset) Metrics {
	mean_y := mean(data.target)
	mut residual_sum := 0.0
	mut total_sum := 0.0
	for i, y in data.target {
		mut prediction := model.bias
		for j, weight in model.weights {
			prediction += data.columns[j][i] * weight
		}
		residual_sum += (y - prediction) * (y - prediction)
		total_sum += (y - mean_y) * (y - mean_y)
	}
	return Metrics{
		rmse: math.sqrt(residual_sum / data.target.len)
		r2:   if total_sum == 0 { 0.0 } else { 1 - residual_sum / total_sum }
	}
}

fn Scaled.from(data Dataset) Scaled {
	mut scaled := Scaled{}
	for x in data.columns {
		m := mean(x)
		mut deviation := math.sqrt(covariance(x, m, x, m))
		// A constant feature would otherwise divide by zero.
		if deviation == 0 {
			deviation = 1
		}
		mut column := []f64{len: x.len}
		for i in 0 .. x.len {
			column[i] = (x[i] - m) / deviation
		}
		scaled.columns << column
		scaled.means << m
		scaled.deviations << deviation
	}
	return scaled
}

// Model.initial starts from each feature's own least-squares slope.
fn Model.initial(scaled Scaled, target []f64) Model {
	mean_y := mean(target)
	mut model := Model{
		bias: mean_y
	}
	for z in scaled.columns {
		m := mean(z)
		variance := covariance(z, m, z, m)
		weight := if variance > 0 { covariance(z, m, target, mean_y) / variance } else { 0.0 }
		model.weights << weight
		model.bias -= weight * m
	}
	return model
}

// train_epoch runs one step of gradient descent. The loops use an index, as the
// original library does: in V 0.5.3, `for i, value in array` calls a function for
// every element and is slower (see docs/reports/results.md).
fn (mut model Model) train_epoch(scaled Scaled, target []f64, rate f64, mut predictions []f64, mut residuals []f64) {
	n := target.len
	for i in 0 .. n {
		predictions[i] = model.bias
	}
	for j, column in scaled.columns {
		weight := model.weights[j]
		for i in 0 .. n {
			predictions[i] += column[i] * weight
		}
	}
	for i in 0 .. n {
		residuals[i] = target[i] - predictions[i]
	}
	for j, column in scaled.columns {
		mut total := 0.0
		for i in 0 .. n {
			total += column[i] * residuals[i]
		}
		model.weights[j] -= rate * (-2 * total / n)
	}
	mut total := 0.0
	for i in 0 .. n {
		total += residuals[i]
	}
	model.bias -= rate * (-2 * total / n)
}

fn mean(values []f64) f64 {
	mut total := 0.0
	for i in 0 .. values.len {
		total += values[i]
	}
	return total / values.len
}

// covariance is the population covariance. With x equal to y it is the variance.
fn covariance(x []f64, mean_x f64, y []f64, mean_y f64) f64 {
	mut total := 0.0
	for i in 0 .. x.len {
		total += (x[i] - mean_x) * (y[i] - mean_y)
	}
	return total / x.len
}
