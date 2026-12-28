// Module py_plot draws the regression plot by calling the lr_plot.py script.
module py_plot

import json2
import os

const script_path = os.join_path(@VMODROOT, 'src', 'lr_plot.py')

// PlotGraph describes one plot: the data points and the regression line.
pub struct PlotGraph {
pub mut:
	slope          f64
	intercept      f64
	feature_data   []f64
	target_data    []f64
	predicted_data []f64 // empty: the script uses the points on the line
	feature_label  string = 'Feature_data'
	target_label   string = 'Target Data'
	title          string = 'Regression Plot'
	show           bool   = true // open the interactive plot in the browser
}

// get_params returns the slope, intercept, feature data and target data as text.
pub fn (mut plot_params PlotGraph) get_params() (string, string, string, string) {
	return plot_params.slope.str(), plot_params.intercept.str(), plot_params.feature_data.str(), plot_params.target_data.str()
}

// plot_graph draws the plot and prints the outcome. A failure is reported on
// stderr and does not stop the program; use `create_plot` to handle it instead.
pub fn plot_graph(mut plot_params PlotGraph) {
	output := create_plot(plot_params) or {
		eprintln(err.msg())
		return
	}
	println(output)
}

// create_plot runs the plotting script and returns what it printed. It saves
// `images/plot_image.jpeg` under the current directory.
pub fn create_plot(plot_params PlotGraph) !string {
	// The data goes through a file because operating systems limit the length of
	// a command line, which a few hundred points already exceed on Windows.
	data_path := os.join_path(os.temp_dir(), 'v_regress_${os.getpid()}.json')
	os.write_file(data_path, json2.encode(plot_params, escape_unicode: true, time_as_unix: true))!
	defer {
		os.rm(data_path) or {}
	}

	result := os.exec([python_command(), script_path, '--input', data_path])
	if result.exit_code != 0 {
		return error('Plotting failed (exit code ${result.exit_code}):\n${result.output}')
	}
	return result.output
}

// python_command picks the interpreter. V_REGRESS_PYTHON overrides it, which is
// needed where `python` is missing or is not the one with Plotly installed.
fn python_command() string {
	chosen := os.getenv('V_REGRESS_PYTHON')
	if chosen != '' {
		return chosen
	}
	return if os.exists_in_system_path('python') { 'python' } else { 'python3' }
}
