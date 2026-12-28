package regression

import "core:math"
import "core:slice"

// A fitted model in the units of the original data.
Model :: struct {
	weights: []f64,
	bias:    f64,
}

Metrics :: struct {
	rmse: f64,
	r2:   f64,
}

// The scaled features and every buffer that training needs.
@(private)
Workspace :: struct {
	columns:     [][]f64,
	means:       []f64,
	deviations:  []f64,
	predictions: []f64,
	residuals:   []f64,
}

// fit trains a model by batch gradient descent; see shared/SPEC.md.
// The caller releases the result with destroy_model.
fit :: proc(data: Dataset, epochs: int, learning_rate: f64) -> Model {
	space := make_workspace(data)
	defer destroy_workspace(space)

	model := initial_model(space.columns, data.target)
	for _ in 0 ..< epochs {
		train_epoch(&model, space, data.target, learning_rate)
	}

	// Convert the coefficients back to the units of the original features.
	for &weight, j in model.weights {
		weight /= space.deviations[j]
		model.bias -= weight * space.means[j]
	}
	return model
}

destroy_model :: proc(model: Model) {
	delete(model.weights)
}

// evaluate computes RMSE and R² on a dataset.
evaluate :: proc(model: Model, data: Dataset) -> Metrics {
	mean_y := mean(data.target)
	residual_sum, total_sum: f64
	for y, i in data.target {
		prediction := model.bias
		for weight, j in model.weights {
			prediction += data.columns[j][i] * weight
		}
		residual_sum += (y - prediction) * (y - prediction)
		total_sum += (y - mean_y) * (y - mean_y)
	}
	return {
		rmse = math.sqrt(residual_sum / f64(len(data.target))),
		r2 = 0 if total_sum == 0 else 1 - residual_sum / total_sum,
	}
}

@(private)
make_workspace :: proc(data: Dataset) -> (space: Workspace) {
	n, k := len(data.target), len(data.columns)
	space.columns = make([][]f64, k)
	space.means = make([]f64, k)
	space.deviations = make([]f64, k)
	space.predictions = make([]f64, n)
	space.residuals = make([]f64, n)

	for x, j in data.columns {
		m := mean(x)
		deviation := math.sqrt(covariance(x, m, x, m))
		// A constant feature would otherwise divide by zero.
		if deviation == 0 {
			deviation = 1
		}
		column := make([]f64, n)
		for &z, i in column {
			z = (x[i] - m) / deviation
		}
		space.columns[j], space.means[j], space.deviations[j] = column, m, deviation
	}
	return
}

@(private)
destroy_workspace :: proc(space: Workspace) {
	for column in space.columns {
		delete(column)
	}
	delete(space.columns)
	delete(space.means)
	delete(space.deviations)
	delete(space.predictions)
	delete(space.residuals)
}

// initial_model starts from each feature's own least-squares slope.
@(private)
initial_model :: proc(columns: [][]f64, target: []f64) -> Model {
	mean_y := mean(target)
	model := Model {
		weights = make([]f64, len(columns)),
		bias    = mean_y,
	}
	for z, j in columns {
		m := mean(z)
		variance := covariance(z, m, z, m)
		if variance > 0 {
			model.weights[j] = covariance(z, m, target, mean_y) / variance
		}
		model.bias -= model.weights[j] * m
	}
	return model
}

@(private)
train_epoch :: proc(model: ^Model, space: Workspace, target: []f64, rate: f64) {
	n := f64(len(target))
	predictions, residuals := space.predictions, space.residuals

	slice.fill(predictions, model.bias)
	for column, j in space.columns {
		weight := model.weights[j]
		for z, i in column {
			predictions[i] += z * weight
		}
	}
	for y, i in target {
		residuals[i] = y - predictions[i]
	}
	for column, j in space.columns {
		total: f64
		for z, i in column {
			total += z * residuals[i]
		}
		model.weights[j] -= rate * (-2 * total / n)
	}
	total: f64
	for residual in residuals {
		total += residual
	}
	model.bias -= rate * (-2 * total / n)
}

@(private)
mean :: proc(values: []f64) -> f64 {
	total: f64
	for value in values {
		total += value
	}
	return total / f64(len(values))
}

// covariance is the population covariance. With x equal to y it is the variance.
@(private)
covariance :: proc(x: []f64, mean_x: f64, y: []f64, mean_y: f64) -> f64 {
	total: f64
	for value, i in x {
		total += (value - mean_x) * (y[i] - mean_y)
	}
	return total / f64(len(x))
}
