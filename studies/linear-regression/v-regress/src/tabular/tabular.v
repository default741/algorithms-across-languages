// Module tabular provides a minimal Series and DataFrame, stored by column.
module tabular

import utils

// Series is a named, one-dimensional column of numbers.
pub struct Series {
pub mut:
	data        []f64
	shape       []int // [number of values, 1]
	series_name string
}

// DataFrame is a list of equally long Series with column names.
pub struct DataFrame {
pub mut:
	data         []Series // one Series per column
	shape        []int    // [number of rows, number of columns]
	column_names []string
}

// DataFrame.data_frame builds a DataFrame from column data.
//
// `data[i]` holds every value of column `i`, not of row `i`.
pub fn DataFrame.data_frame(data [][]f64, column_names []string) DataFrame {
	mut columns := []Series{cap: data.len}
	for idx, column in data {
		columns << Series.series(column, column_names[idx])
	}
	return DataFrame{
		data:         columns
		shape:        [data[0].len, data.len]
		column_names: column_names
	}
}

// get returns the column with the given name, or an empty Series named
// `empty_series` if there is none.
pub fn (mut df DataFrame) get(column_name string) Series {
	mut result := Series.series([], 'empty_series')
	for column in df.data {
		if column.series_name == column_name {
			result = column
		}
	}
	return result
}

// fsum returns the sum of the named column.
pub fn (mut df DataFrame) fsum(column_name string) f64 {
	mut column := df.get(column_name)
	return column.fsum()
}

// fmean returns the mean of the named column.
pub fn (mut df DataFrame) fmean(column_name string) f64 {
	mut column := df.get(column_name)
	return column.fmean()
}

// fvariance returns the population variance of the named column.
pub fn (mut df DataFrame) fvariance(column_name string) f64 {
	mut column := df.get(column_name)
	return column.fvariance()
}

// fcovariance returns the population covariance of two named columns.
pub fn (mut df DataFrame) fcovariance(column_name_a string, column_name_b string) f64 {
	mut column_a := df.get(column_name_a)
	mut column_b := df.get(column_name_b)
	return column_a.fcovariance(mut column_b)
}

// filter_features returns a new DataFrame with only the named columns.
//
// Columns keep the order they have in the original DataFrame. Unknown names are
// skipped, in line with `get`; if none match, the result has shape [0, 0].
pub fn (mut df DataFrame) filter_features(feature_names []string) DataFrame {
	columns := df.data.filter(it.series_name in feature_names)
	rows := if columns.len > 0 { columns[0].data.len } else { 0 }
	return DataFrame{
		data:         columns
		shape:        [rows, columns.len]
		column_names: columns.map(it.series_name)
	}
}

// Series.series builds a Series and derives its shape from the data.
pub fn Series.series(data []f64, series_name string) Series {
	return Series{
		data:        data
		shape:       [data.len, 1]
		series_name: series_name
	}
}

// update_series refreshes the shape after `data` has been changed directly.
pub fn (mut series Series) update_series() Series {
	series.shape = [series.data.len, 1]
	return series
}

// fsum returns the sum of the values.
pub fn (mut series Series) fsum() f64 {
	return utils.list_sum(series.data[..series.shape[0]])
}

// fmean returns the mean of the values.
pub fn (mut series Series) fmean() f64 {
	return series.fsum() / series.shape[0]
}

// fvariance returns the population variance (divided by n, not n - 1).
pub fn (mut series Series) fvariance() f64 {
	return series.fcovariance(mut series)
}

// fstd returns the population standard deviation, to three decimal places.
pub fn (mut series Series) fstd() f64 {
	return utils.sqrt(series.fvariance())
}

// fcovariance returns the population covariance (divided by n, not n - 1).
// Both Series must have the same length.
pub fn (mut series Series) fcovariance(mut input_series Series) f64 {
	assert series.shape == input_series.shape

	mean_x := series.fmean()
	mean_y := input_series.fmean()
	mut total := 0.0
	for idx in 0 .. series.shape[0] {
		total += (series.data[idx] - mean_x) * (input_series.data[idx] - mean_y)
	}
	return total / series.shape[0]
}
