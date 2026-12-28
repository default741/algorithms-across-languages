module utils

import math

fn test_list_sum_and_mean() {
	assert list_sum([]) == 0
	assert list_sum([1.5, 2.5, -1.0]) == 3
	assert list_mean([2.0, 4.0, 9.0]) == 5
	assert math.is_nan(list_mean([]))
}

fn test_round_keeps_three_decimals() {
	assert round(1.23456) == 1.235
	assert round(-1.23456) == -1.235
	assert round(0.0004) == 0
}

fn test_sqrt() {
	assert sqrt(4) == 2
	assert sqrt(2) == 1.414
	assert sqrt(1e6) == 1000
	assert sqrt(1e-6) == 0.001
}

// Regression test: the original loop never ended for zero.
fn test_sqrt_of_zero_and_invalid_input_terminates() {
	assert sqrt(0) == 0
	assert math.is_nan(sqrt(-4))
	assert math.is_nan(sqrt(math.nan()))
	assert math.is_inf(sqrt(math.inf(1)), 1)
}
