// Tests; run from the languages/odin folder.
package tests

import "core:math"
import "core:testing"

import "../regression"

@(private)
close_to :: proc(actual, expected, tolerance: f64) -> bool {
	return math.abs(actual - expected) <= tolerance * max(1, math.abs(expected))
}

@(test)
loads_shared_csv :: proc(t: ^testing.T) {
	data, err := regression.load_dataset("../../shared/housing.csv")
	defer regression.destroy_dataset(data)
	testing.expect_value(t, err, regression.Load_Error.None)
	testing.expect_value(t, len(data.target), 98)
	testing.expect_value(t, len(data.columns), 3)
	testing.expect_value(t, data.columns[0][0], 7420)
	testing.expect_value(t, data.target[97], 78653)
}

@(test)
reports_input_errors :: proc(t: ^testing.T) {
	_, missing := regression.load_dataset("no_such_file.csv")
	testing.expect_value(t, missing, regression.Load_Error.Cannot_Read_File)

	Case :: struct {
		text:     string,
		expected: regression.Load_Error,
	}
	cases := []Case {
		{"", .Too_Few_Columns},
		{"a\n1\n", .Too_Few_Columns},
		{"a,y\n", .No_Data_Rows},
		{"a,y\n1\n", .Malformed_Row},
		{"a,y\n1,2,3\n", .Malformed_Row},
		{"a,y\n1,x\n", .Malformed_Row},
		{"a,y\n,2\n", .Malformed_Row},
	}
	for c in cases {
		_, err := regression.parse_dataset(c.text)
		testing.expectf(t, err == c.expected, "%q gave %v", c.text, err)
	}
}

@(test)
recovers_exact_coefficients :: proc(t: ^testing.T) {
	a := []f64{100, 200, 300, 400, 500, 600}
	b := []f64{1, 3, 2, 5, 4, 6}
	y: [6]f64
	for &target, i in y {
		target = 2 * a[i] - 3 * b[i] + 5
	}
	model := regression.fit({columns = {a, b}, target = y[:]}, 5000, 0.1)
	defer regression.destroy_model(model)
	testing.expect(t, close_to(model.weights[0], 2, 1e-6))
	testing.expect(t, close_to(model.weights[1], -3, 1e-4))
	testing.expect(t, close_to(model.bias, 5, 1e-4))
}

@(test)
constant_feature_gets_no_weight :: proc(t: ^testing.T) {
	model := regression.fit({columns = {{5, 5, 5}}, target = {1, 2, 3}}, 10, 0.1)
	defer regression.destroy_model(model)
	testing.expect_value(t, model.weights[0], 0)
	testing.expect_value(t, model.bias, 2)
}

@(test)
matches_expected_results :: proc(t: ^testing.T) {
	data, _ := regression.load_dataset("../../shared/housing.csv")
	defer regression.destroy_dataset(data)
	model := regression.fit(data, 500, 0.1)
	defer regression.destroy_model(model)
	for expected, j in ([]f64{9.924387664833544, -228.53901115066864, 179.89452579813727}) {
		testing.expect(t, close_to(model.weights[j], expected, 1e-9))
	}
	testing.expect(t, close_to(model.bias, 13645.318609406651, 1e-9))
	testing.expect(t, close_to(regression.evaluate(model, data).r2, 0.995940, 1e-6))
}
