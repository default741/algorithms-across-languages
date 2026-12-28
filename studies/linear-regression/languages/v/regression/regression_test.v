module regression

import math
import os

const shared_csv = os.join_path(@VMODROOT, '..', '..', 'shared', 'housing.csv')

fn close_to(actual f64, expected f64, tolerance f64) bool {
	return math.abs(actual - expected) <= tolerance * math.max(1.0, math.abs(expected))
}

fn test_loads_the_shared_csv() {
	data := Dataset.load(shared_csv)!
	assert data.target.len == 98
	assert data.columns.len == 3
	assert data.columns[0][0] == 7420
	assert data.target[97] == 78653
}

fn test_reports_input_errors() {
	if _ := Dataset.load('no_such_file.csv') {
		assert false
	}
	for text in ['', 'a\n1\n', 'a,y\n', 'a,y\n1\n', 'a,y\n1,2,3\n', 'a,y\n1,x\n', 'a,y\n,2\n'] {
		if _ := Dataset.parse(text) {
			assert false, 'accepted ${text}'
		}
	}
}

fn test_recovers_exact_coefficients() {
	a := [100.0, 200.0, 300.0, 400.0, 500.0, 600.0]
	b := [1.0, 3.0, 2.0, 5.0, 4.0, 6.0]
	mut y := []f64{}
	for i in 0 .. a.len {
		y << 2 * a[i] - 3 * b[i] + 5
	}
	model := Model.fit(Dataset{ columns: [a, b], target: y }, 5000, 0.1)
	assert close_to(model.weights[0], 2, 1e-6)
	assert close_to(model.weights[1], -3, 1e-4)
	assert close_to(model.bias, 5, 1e-4)
}

fn test_a_constant_feature_gets_no_weight() {
	model := Model.fit(Dataset{ columns: [[5.0, 5.0, 5.0]], target: [1.0, 2.0, 3.0] }, 10, 0.1)
	assert model.weights == [0.0]
	assert model.bias == 2
}

fn test_matches_the_expected_results() {
	data := Dataset.load(shared_csv)!
	model := Model.fit(data, 500, 0.1)
	for j, expected in [9.924387664833544, -228.53901115066864, 179.89452579813727] {
		assert close_to(model.weights[j], expected, 1e-9)
	}
	assert close_to(model.bias, 13645.318609406651, 1e-9)
	assert close_to(model.evaluate(data).r2, 0.995940, 1e-6)
}
