// Command line program; see shared/SPEC.md.
package main

import "core:encoding/json"
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:time"

import "regression"

Options :: struct {
	path:          string,
	epochs:        int,
	learning_rate: f64,
	warmup:        int,
	repeats:       int,
}

// Result has the field names that the output format requires.
Result :: struct {
	rows:     int,
	features: int,
	weights:  []f64,
	bias:     f64,
	rmse:     f64,
	r2:       f64,
	train_ns: []i64,
}

parse_options :: proc(args: []string) -> (options: Options, ok: bool) {
	if len(args) < 2 || len(args) > 6 {
		return {}, false
	}
	options = {args[1], 500, 0.1, 0, 1}
	if len(args) > 2 {
		options.epochs = strconv.parse_int(args[2]) or_return
	}
	if len(args) > 3 {
		options.learning_rate = strconv.parse_f64(args[3]) or_return
	}
	if len(args) > 4 {
		options.warmup = strconv.parse_int(args[4]) or_return
	}
	if len(args) > 5 {
		options.repeats = strconv.parse_int(args[5]) or_return
	}
	ok = options.epochs >= 0 && options.learning_rate > 0 && options.warmup >= 0 && options.repeats >= 1
	return
}

main :: proc() {
	options, ok := parse_options(os.args)
	if !ok {
		fmt.eprintfln("usage: %s DATA.csv [EPOCHS] [LEARNING_RATE] [WARMUP] [REPEATS]", os.args[0])
		os.exit(1)
	}
	data, err := regression.load_dataset(options.path)
	if err != .None {
		fmt.eprintfln("%s: %v", options.path, err)
		os.exit(1)
	}
	defer regression.destroy_dataset(data)

	times := make([]i64, options.repeats)
	defer delete(times)
	model: regression.Model
	defer regression.destroy_model(model)
	for i in -options.warmup ..< options.repeats {
		regression.destroy_model(model)
		start := time.tick_now()
		model = regression.fit(data, options.epochs, options.learning_rate)
		elapsed := time.tick_since(start)
		if i >= 0 {
			times[i] = time.duration_nanoseconds(elapsed)
		}
	}

	metrics := regression.evaluate(model, data)
	result := Result {
		rows     = len(data.target),
		features = len(data.columns),
		weights  = model.weights,
		bias     = model.bias,
		rmse     = metrics.rmse,
		r2       = metrics.r2,
		train_ns = times,
	}
	output, marshal_err := json.marshal(result)
	if marshal_err != nil {
		fmt.eprintln("cannot write the result:", marshal_err)
		os.exit(1)
	}
	defer delete(output)
	fmt.println(string(output))
}
