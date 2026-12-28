module tabular

fn sample() DataFrame {
	return DataFrame.data_frame([[1.0, 2.0, 3.0], [2.0, 4.0, 6.0], [5.0, 5.0, 5.0]], [
		'a',
		'b',
		'c',
	])
}

fn test_data_frame_is_stored_by_column() {
	df := sample()
	assert df.shape == [3, 3]
	assert df.data[1].series_name == 'b'
	assert df.data[1].data == [2.0, 4.0, 6.0]
	assert df.data[1].shape == [3, 1]
}

fn test_column_statistics() {
	mut df := sample()
	assert df.fsum('b') == 12
	assert df.fmean('b') == 4
	assert df.fvariance('a') == 2.0 / 3.0
	assert df.fcovariance('a', 'b') == 4.0 / 3.0
}

// Regression test: a constant column made the original fstd loop forever.
fn test_constant_column_has_zero_deviation() {
	mut constant := sample().data[2]
	assert constant.fvariance() == 0
	assert constant.fstd() == 0
}

fn test_get_returns_an_empty_series_for_an_unknown_column() {
	mut df := sample()
	assert df.get('b').data == [2.0, 4.0, 6.0]
	assert df.get('nope').series_name == 'empty_series'
	assert df.get('nope').data.len == 0
}

fn test_filter_features() {
	mut df := sample()
	filtered := df.filter_features(['c', 'a'])
	assert filtered.shape == [3, 2]
	// Names must describe the columns next to them, whatever order was asked for.
	assert filtered.column_names == ['a', 'c']
	assert filtered.data.map(it.series_name) == ['a', 'c']
}

// Regression test: the original panicked when no name matched.
fn test_filter_features_skips_unknown_names() {
	mut df := sample()
	assert df.filter_features(['nope']).shape == [0, 0]
	assert df.filter_features(['nope', 'b']).column_names == ['b']
}

fn test_update_series_refreshes_the_shape() {
	mut series := Series.series([1.0], 's')
	series.data << 2.0
	assert series.shape == [1, 1]
	assert series.update_series().shape == [2, 1]
}
