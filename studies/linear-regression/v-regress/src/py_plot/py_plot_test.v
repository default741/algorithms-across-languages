module py_plot

import json2
import os

fn test_get_params_returns_text() {
	mut plot := PlotGraph{
		slope:        2.5
		intercept:    1.0
		feature_data: [1.0, 2.0]
		target_data:  [3.0, 4.0]
	}
	slope, intercept, features, targets := plot.get_params()
	assert slope == '2.5'
	assert intercept == '1.0'
	assert features == '[1.0, 2.0]'
	assert targets == '[3.0, 4.0]'
}

fn test_plot_survives_the_json_round_trip() {
	plot := PlotGraph{
		slope:        9.913508483853311
		feature_data: [1.5]
		target_data:  [2.5]
		show:         false
	}
	assert json2.decode[PlotGraph](json2.encode(plot, escape_unicode: true, time_as_unix: true))! == plot
}

// Regression test: a failed plot used to go unnoticed.
fn test_create_plot_reports_failure() {
	previous := os.getenv('V_REGRESS_PYTHON')
	os.setenv('V_REGRESS_PYTHON', 'no-such-python', true)
	defer {
		os.setenv('V_REGRESS_PYTHON', previous, true)
	}
	create_plot(PlotGraph{}) or {
		assert err.msg().starts_with('Plotting failed')
		return
	}
	assert false
}
