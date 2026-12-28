// Module regression loads numeric CSV data and fits a linear model to it.
module regression

import os
import strconv

// Dataset is a table of features and one target, stored by column.
pub struct Dataset {
pub:
	columns [][]f64 // one array per feature
	target  []f64
}

// Dataset.load reads a CSV file whose last column is the target.
pub fn Dataset.load(path string) !Dataset {
	text := os.read_file(path) or { return error('cannot read ${path}') }
	return Dataset.parse(text)
}

// Dataset.parse reads CSV text whose last column is the target.
pub fn Dataset.parse(text string) !Dataset {
	lines := text.split_into_lines()
	features := if lines.len > 0 { lines[0].count(',') } else { 0 }
	if features == 0 {
		return error('expected at least two columns')
	}

	// The target is kept as the last column until parsing is done.
	mut columns := [][]f64{len: features + 1, init: []f64{cap: lines.len}}
	for line in lines[1..] {
		if line == '' {
			continue
		}
		row := columns[0].len + 1
		fields := line.split(',')
		if fields.len != columns.len {
			return error('data row ${row} is malformed')
		}
		for j, field in fields {
			columns[j] << strconv.atof64(field) or { return error('data row ${row} is malformed') }
		}
	}
	if columns[0].len == 0 {
		return error('no data rows')
	}
	return Dataset{
		columns: columns[..features].clone()
		target:  columns[features]
	}
}
