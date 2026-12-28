// Command line program; see shared/SPEC.md.
module main

import json2
import os
import regression { Dataset, Model }
import strconv
import time

struct Options {
	path          string
	epochs        int = 500
	learning_rate f64 = 0.1
	warmup        int
	repeats       int = 1
}

// Result has the field names that the output format requires.
struct Result {
	rows     int
	features int
	weights  []f64
	bias     f64
	rmse     f64
	r2       f64
	train_ns []i64
}

fn parse_options(args []string) !Options {
	if args.len < 1 || args.len > 5 {
		return error('usage: regress DATA.csv [EPOCHS] [LEARNING_RATE] [WARMUP] [REPEATS]')
	}
	options := Options{
		path:          args[0]
		epochs:        if args.len > 1 { strconv.atoi(args[1])! } else { 500 }
		learning_rate: if args.len > 2 { strconv.atof64(args[2])! } else { 0.1 }
		warmup:        if args.len > 3 { strconv.atoi(args[3])! } else { 0 }
		repeats:       if args.len > 4 { strconv.atoi(args[4])! } else { 1 }
	}
	if options.epochs < 0 || !(options.learning_rate > 0) || options.warmup < 0
		|| options.repeats < 1 {
		return error('invalid option value')
	}
	return options
}

fn run(options Options) ! {
	data := Dataset.load(options.path)!
	mut model := Model{}
	mut times := []i64{cap: options.repeats}
	for i in -options.warmup .. options.repeats {
		watch := time.new_stopwatch()
		model = Model.fit(data, options.epochs, options.learning_rate)
		elapsed := watch.elapsed().nanoseconds()
		if i >= 0 {
			times << elapsed
		}
	}

	metrics := model.evaluate(data)
	println(json2.encode(Result{
		rows:     data.target.len
		features: data.columns.len
		weights:  model.weights
		bias:     model.bias
		rmse:     metrics.rmse
		r2:       metrics.r2
		train_ns: times
	}))
}

fn main() {
	options := parse_options(os.args[1..]) or {
		eprintln(err)
		exit(1)
	}
	run(options) or {
		eprintln(err)
		exit(1)
	}
}
