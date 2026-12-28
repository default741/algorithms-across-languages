// Module utils holds the small numeric helpers shared by the other modules.
module utils

import math

// Newton-Raphson stops once two successive estimates are closer than this.
const sqrt_tolerance = 0.001

// list_sum returns the sum of all elements, or 0 for an empty array.
pub fn list_sum(input_array []f64) f64 {
	mut total := 0.0
	for value in input_array {
		total += value
	}
	return total
}

// list_mean returns the arithmetic mean. The mean of an empty array is NaN.
pub fn list_mean(input_array []f64) f64 {
	return list_sum(input_array) / input_array.len
}

// round rounds a number to three decimal places.
//
// Use it for values that are reported, never for values that are fed back into
// a calculation: rounding inside a training loop discards every update smaller
// than 0.0005.
pub fn round(input_data f64) f64 {
	return '${input_data:.3f}'.f64()
}

// sqrt returns the square root of a number, rounded to three decimal places,
// using the Newton-Raphson method. The root of a negative number is NaN.
pub fn sqrt(number f64) f64 {
	// Zero would make the first step 0/0. The result is NaN, which never
	// satisfies the convergence test, so the loop would not end.
	if number == 0 {
		return 0
	}
	if number < 0 || math.is_nan(number) {
		return math.nan()
	}
	if math.is_inf(number, 1) {
		return number
	}

	mut previous := number
	mut estimate := (previous + number / previous) / 2
	for math.abs(previous - estimate) >= sqrt_tolerance {
		previous = estimate
		estimate = (previous + number / previous) / 2
	}
	return round(estimate)
}
