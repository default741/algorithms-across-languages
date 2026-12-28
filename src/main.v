module main

import flag
import linear_regression as lr
import math
import os
import py_plot
import read_xlsx_v
import tabular
import visualize_table

// The original coursework settings. A rate this small is what raw square-foot
// values need for training to stay stable.
const raw_learning_rate = 0.00000001
// Suits features scaled to mean 0 and deviation 1.
const scaled_learning_rate = 0.1

struct Options {
	data_path     string
	learning_rate f64
	epochs        int
	zero_init     bool
	scale         bool
	plot          bool
	show          bool
}

// read_ml_data reads the first sheet of an Excel file and prints a preview.
// The last column becomes the target and every other column a feature.
pub fn read_ml_data(file_path string) !(tabular.DataFrame, tabular.Series) {
	excel_data := read_xlsx_v.parse(file_path)!
	if excel_data.len < 2 || excel_data[0].len < 2 {
		return error('${file_path}: expected a header row, at least one data row and at least two columns')
	}

	println(excel_data)
	println('')
	visualize_table.display(excel_data, 0, 10)

	column_names := excel_data[0]
	records := excel_data[1..]
	target_idx := column_names.len - 1

	// Excel stores rows, while DataFrame stores columns.
	mut feature_data := [][]f64{len: target_idx, init: []f64{len: records.len}}
	mut target_data := []f64{len: records.len}
	for row, record in records {
		if record.len < column_names.len {
			return error('${file_path}: data row ${row + 1} has ${record.len} of ${column_names.len} values')
		}
		for col in 0 .. target_idx {
			feature_data[col][row] = record[col].f64()
		}
		target_data[row] = record[target_idx].f64()
	}

	return tabular.DataFrame.data_frame(feature_data, column_names[..target_idx]), tabular.Series.series(target_data,
		column_names[target_idx])
}

fn parse_options(args []string) !Options {
	mut parser := flag.new_flag_parser(args)
	parser.application('v-regress')
	parser.description('Fit a linear regression to the first sheet of an Excel file.')
	parser.skip_executable()

	default_data := os.join_path(@VMODROOT, 'src', 'data', 'test_data_mv.xlsx')
	data_path := parser.string('data', `d`, default_data, 'Excel file; the last column is the target')
	epochs := parser.int('epochs', `e`, 500, 'number of gradient descent steps')
	rate := parser.float('learning-rate', `l`, 0, 'step size (default: ${raw_learning_rate}, or ${scaled_learning_rate} with --scale)')
	scale := parser.bool('scale', `s`, false, 'standardize the features before training')
	zero_init := parser.bool('zero-init', `z`, false, 'start from zero weights and bias')
	no_plot := parser.bool('no-plot', 0, false, 'skip the plot')
	no_show := parser.bool('no-show', 0, false, 'save the plot without opening the browser')
	if parser.bool('help', `h`, false, 'show this help') {
		println(parser.usage())
		exit(0)
	}
	parser.finalize()!
	if epochs < 0 || rate < 0 {
		return error('--epochs and --learning-rate must not be negative')
	}

	return Options{
		data_path:     data_path
		learning_rate: if rate > 0 {
			rate
		} else if scale {
			scaled_learning_rate
		} else {
			raw_learning_rate
		}
		epochs:        epochs
		zero_init:     zero_init
		scale:         scale
		plot:          !no_plot
		show:          !no_show
	}
}

// build_plot describes a plot of the target against the first feature.
//
// With several features no single line shows the whole model. The line is drawn
// with the other features held at their means, and the predicted points come from
// the full model, so they scatter around the line.
fn build_plot(mut model lr.LinearRegression, mut x tabular.DataFrame, y tabular.Series, show bool) py_plot.PlotGraph {
	mut intercept := model.bias
	for idx in 1 .. x.data.len {
		intercept += model.weights.data[idx] * x.data[idx].fmean()
	}
	return py_plot.PlotGraph{
		slope:          model.weights.data[0]
		intercept:      intercept
		feature_data:   x.data[0].data
		target_data:    y.data
		predicted_data: model.predict(mut x).data
		feature_label:  x.column_names[0]
		target_label:   y.series_name
		title:          if x.data.len > 1 {
			'Regression Plot (line: other features at their means)'
		} else {
			'Regression Plot'
		}
		show:           show
	}
}

fn run(options Options) ! {
	mut x, mut y := read_ml_data(options.data_path)!

	mut model := lr.LinearRegression.init_model(options.learning_rate, options.epochs, options.zero_init,
		x.shape[1])
	model.standardize = options.scale
	model = model.fit_model(mut x, mut y)
	if !math.is_finite(model.bias) || model.weights.data.any(!math.is_finite(it)) {
		return error('Training diverged. Use a smaller --learning-rate or add --scale.')
	}
	println(model)
	println('')

	if options.plot {
		println(py_plot.create_plot(build_plot(mut model, mut x, y, options.show))!)
	}
}

fn main() {
	options := parse_options(os.args) or {
		eprintln('${err}\nRun with --help to see the options.')
		exit(2)
	}
	run(options) or {
		eprintln(err)
		exit(1)
	}
}
