// Runs the existing V library (src/linear_regression) with the command line of
// shared/SPEC.md, so it can be compared with the new V implementation.
//
// The library allocates new arrays in every epoch, and its fit also computes R².
module main

import json2
import linear_regression as lr
import math
import os
import strconv
import tabular
import time

struct Result {
	rows     int
	features int
	weights  []f64
	bias     f64
	rmse     f64
	r2       f64
	train_ns []i64
}

fn load(path string) !(tabular.DataFrame, tabular.Series) {
	lines := os.read_lines(path)!
	names := lines[0].split(',')
	mut columns := [][]f64{len: names.len, init: []f64{cap: lines.len}}
	for line in lines[1..] {
		for j, field in line.split(',') {
			columns[j] << strconv.atof64(field)!
		}
	}
	last := names.len - 1
	return tabular.DataFrame.data_frame(columns[..last].clone(), names[..last].clone()), tabular.Series.series(columns[last],
		names[last])
}

fn main() {
	args := os.args[1..]
	mut x, mut y := load(args[0]) or {
		eprintln(err)
		exit(1)
	}
	epochs := if args.len > 1 { strconv.atoi(args[1])! } else { 500 }
	learning_rate := if args.len > 2 { strconv.atof64(args[2])! } else { 0.1 }
	warmup := if args.len > 3 { strconv.atoi(args[3])! } else { 0 }
	repeats := if args.len > 4 { strconv.atoi(args[4])! } else { 1 }

	mut model := lr.LinearRegression{}
	mut times := []i64{cap: repeats}
	for i in -warmup .. repeats {
		watch := time.new_stopwatch()
		model = lr.LinearRegression.init_model(learning_rate, epochs, false, x.shape[1])
		model.standardize = true
		model.fit_model(mut x, mut y)
		elapsed := watch.elapsed().nanoseconds()
		if i >= 0 {
			times << elapsed
		}
	}

	mean_y := y.fmean()
	mut residual_sum := 0.0
	mut total_sum := 0.0
	for i, actual in y.data {
		mut prediction := model.bias
		for j, column in x.data {
			prediction += column.data[i] * model.weights.data[j]
		}
		residual_sum += (actual - prediction) * (actual - prediction)
		total_sum += (actual - mean_y) * (actual - mean_y)
	}
	println(json2.encode(Result{
		rows:     y.data.len
		features: x.data.len
		weights:  model.weights.data
		bias:     model.bias
		rmse:     math.sqrt(residual_sum / y.data.len)
		r2:       1 - residual_sum / total_sum
		train_ns: times
	}))
}
