// Reproduces the figures quoted in the documents: `v run src/evaluate`.
// Writes CSV files to docs/results/.
module main

import linear_regression as lr
import math
import os
import read_xlsx_v
import tabular

const results_dir = os.join_path(@VMODROOT, 'docs', 'results')
const checkpoints = [0, 1, 2, 3, 5, 7, 10, 15, 20, 30, 50, 70, 100, 150, 200, 300, 500]
const epochs = 500
const folds = 5

struct Setup {
	name          string
	learning_rate f64
	zero_init     bool
	scale         bool
}

const setups = [
	Setup{'raw features, estimated start', 0.00000001, false, false},
	Setup{'raw features, zero start', 0.00000001, true, false},
	Setup{'scaled features, estimated start', 0.1, false, true},
	Setup{'scaled features, zero start', 0.1, true, true},
]

fn load(name string) !(tabular.DataFrame, tabular.Series) {
	rows := read_xlsx_v.parse(os.join_path(@VMODROOT, 'src', 'data', name))!
	last := rows[0].len - 1
	mut columns := [][]f64{cap: last + 1}
	for col in 0 .. last + 1 {
		columns << rows[1..].map(it[col].f64())
	}
	return tabular.DataFrame.data_frame(columns[..last], rows[0][..last]), tabular.Series.series(columns[last],
		rows[0][last])
}

fn fit(setup Setup, iterations int, mut x tabular.DataFrame, mut y tabular.Series) lr.LinearRegression {
	mut model := lr.LinearRegression.init_model(setup.learning_rate, iterations, setup.zero_init,
		x.shape[1])
	model.standardize = setup.scale
	return model.fit_model(mut x, mut y)
}

// metrics returns R² and the root mean squared error at full precision.
fn metrics(predicted []f64, actual []f64) (f64, f64) {
	mut series := tabular.Series.series(actual, 'actual')
	mut squared_error := 0.0
	for idx, value in actual {
		squared_error += math.pow(value - predicted[idx], 2)
	}
	mean_squared_error := squared_error / actual.len
	return 1 - mean_squared_error / series.fvariance(), math.sqrt(mean_squared_error)
}

// subset keeps the rows whose index falls inside or outside the given fold.
fn subset(values []f64, fold int, inside bool) []f64 {
	mut kept := []f64{}
	for idx, value in values {
		if (idx % folds == fold) == inside {
			kept << value
		}
	}
	return kept
}

fn cross_validate(setup Setup, x tabular.DataFrame, y tabular.Series) (f64, f64) {
	mut predicted := []f64{}
	mut actual := []f64{}
	for fold in 0 .. folds {
		mut train_x := tabular.DataFrame.data_frame(x.data.map(subset(it.data, fold, false)), x.column_names)
		mut train_y := tabular.Series.series(subset(y.data, fold, false), y.series_name)
		mut test_x := tabular.DataFrame.data_frame(x.data.map(subset(it.data, fold, true)), x.column_names)
		mut model := fit(setup, epochs, mut train_x, mut train_y)
		predicted << model.predict(mut test_x).data
		actual << subset(y.data, fold, true)
	}
	return metrics(predicted, actual)
}

fn main() {
	mut final := ['dataset,setup,learning_rate,epochs,weights,bias,r2,rmse,cv_r2,cv_rmse']
	mut progress := ['dataset,setup,epoch,r2,rmse']
	for dataset in ['test_data.xlsx', 'test_data_mv.xlsx'] {
		mut x, mut y := load(dataset)!
		for setup in setups {
			for checkpoint in checkpoints {
				mut model := fit(setup, checkpoint, mut x, mut y)
				r2, rmse := metrics(model.predict(mut x).data, y.data)
				progress << '${dataset},"${setup.name}",${checkpoint},${r2:.6f},${rmse:.3f}'
				if checkpoint == epochs {
					weights := model.weights.data.map('${it:.6f}').join(' ')
					cv_r2, cv_rmse := cross_validate(setup, x, y)
					final << '${dataset},"${setup.name}",${setup.learning_rate},${epochs},${weights},${model.bias:.6f},${r2:.6f},${rmse:.3f},${cv_r2:.6f},${cv_rmse:.3f}'
				}
			}
		}
	}
	os.mkdir_all(results_dir)!
	os.write_file(os.join_path(results_dir, 'final_fits.csv'), final.join('\n') + '\n')!
	os.write_file(os.join_path(results_dir, 'convergence.csv'), progress.join('\n') + '\n')!
	println(final.join('\n'))
}
