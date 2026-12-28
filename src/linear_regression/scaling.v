module linear_regression

import math
import tabular

// Scaling remembers how to standardize features and how to convert coefficients
// learned on standardized features back to the original units.
struct Scaling {
	means      []f64
	deviations []f64
}

fn Scaling.from(mut x tabular.DataFrame) Scaling {
	mut means := []f64{cap: x.data.len}
	mut deviations := []f64{cap: x.data.len}
	for column in x.data {
		mut feature := column
		// math.sqrt is used because Series.fstd rounds to three decimals, which
		// would distort features with a small spread.
		deviation := math.sqrt(feature.fvariance())
		means << feature.fmean()
		deviations << if deviation > 0 { deviation } else { 1.0 }
	}
	return Scaling{
		means:      means
		deviations: deviations
	}
}

// apply returns a scaled copy and leaves the caller's data unchanged.
fn (scaling Scaling) apply(x tabular.DataFrame) tabular.DataFrame {
	mut columns := [][]f64{cap: x.data.len}
	for idx, feature in x.data {
		mean := scaling.means[idx]
		deviation := scaling.deviations[idx]
		columns << feature.data.map((it - mean) / deviation)
	}
	return tabular.DataFrame.data_frame(columns, x.column_names)
}

// restore converts weights and bias from standardized to original units.
fn (scaling Scaling) restore(weights tabular.Series, bias f64) (tabular.Series, f64) {
	mut original := []f64{cap: weights.data.len}
	mut original_bias := bias
	for idx, weight in weights.data {
		original << weight / scaling.deviations[idx]
		original_bias -= original[idx] * scaling.means[idx]
	}
	return tabular.Series.series(original, weights.series_name), original_bias
}
