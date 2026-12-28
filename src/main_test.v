module main

import linear_regression as lr
import math
import os
import tabular

fn test_options_keep_the_original_settings_by_default() {
	options := parse_options(['v-regress'])!
	assert os.file_name(options.data_path) == 'test_data_mv.xlsx'
	assert options.learning_rate == 0.00000001
	assert options.epochs == 500
	assert !options.zero_init && !options.scale
	assert options.plot && options.show
}

fn test_scaling_changes_only_the_default_learning_rate() {
	assert parse_options(['v-regress', '--scale'])!.learning_rate == 0.1
	assert parse_options(['v-regress', '--scale', '--learning-rate', '0.5'])!.learning_rate == 0.5
}

fn test_invalid_options_are_rejected() {
	for args in [['--epochs', '-1'], ['--unknown']] {
		parse_options(['v-regress', ...args]) or { continue }
		assert false, 'accepted ${args}'
	}
}

fn test_read_ml_data_splits_features_and_target() {
	x, y := read_ml_data(os.join_path(@VMODROOT, 'src', 'data', 'test_data_mv.xlsx'))!
	assert x.shape == [98, 3]
	assert x.column_names == ['house_size_sqft', 'no_of_bedrooms', 'no_of_bathrooms']
	assert x.data[0].data[0] == 7420
	assert y.series_name == 'house_price_dollars'
	assert y.data[97] == 78653
}

// Regression test: the original line used only the first weight and the bias, so
// with several features it did not pass through the predictions.
fn test_plot_line_holds_other_features_at_their_means() {
	mut x := tabular.DataFrame.data_frame([[1.0, 2.0, 3.0], [10.0, 30.0, 20.0]], ['a', 'b'])
	y := tabular.Series.series([0.0, 0.0, 0.0], 'y')
	mut model := lr.LinearRegression.init_model(0, 0, true, 2)
	model.weights = tabular.Series.series([2.0, 0.5], 'w')
	model.bias = 1
	plot := build_plot(mut model, mut x, y, false)
	assert plot.intercept == 11 // 1 + 0.5 * 20
	assert plot.predicted_data == [8.0, 20.0, 17.0]
	mut predicted := tabular.Series.series(plot.predicted_data, 'p')
	assert math.close(plot.slope * x.data[0].fmean() + plot.intercept, predicted.fmean())
}
