// Package regression loads numeric CSV data and fits a linear model to it.
package regression

import "core:os"
import "core:strconv"
import "core:strings"

// A table of features and one target, stored by column.
Dataset :: struct {
	columns: [][]f64, // one slice per feature
	target:  []f64,
}

Load_Error :: enum {
	None,
	Cannot_Read_File,
	Too_Few_Columns,
	No_Data_Rows,
	Malformed_Row,
}

// load_dataset reads a CSV file whose last column is the target.
// The caller releases the result with destroy_dataset.
load_dataset :: proc(path: string) -> (data: Dataset, err: Load_Error) {
	bytes, read_err := os.read_entire_file(path, context.allocator)
	if read_err != nil {
		return {}, .Cannot_Read_File
	}
	defer delete(bytes)
	return parse_dataset(string(bytes))
}

// parse_dataset is load_dataset for text that is already in memory.
parse_dataset :: proc(text: string) -> (data: Dataset, err: Load_Error) {
	rest := text
	header, _ := strings.split_lines_iterator(&rest)
	features := strings.count(header, ",")
	if features == 0 {
		return {}, .Too_Few_Columns
	}

	// The target is kept as the last column until parsing is done.
	lists := make([][dynamic]f64, features + 1)
	defer delete(lists)
	defer if err != .None {
		for list in lists {
			delete(list)
		}
	}

	for line in strings.split_lines_iterator(&rest) {
		if line == "" {
			continue
		}
		fields := line
		for &list in lists {
			field, found := strings.split_iterator(&fields, ",")
			value, is_number := strconv.parse_f64(field)
			if !found || !is_number {
				return {}, .Malformed_Row
			}
			append(&list, value)
		}
		if _, extra := strings.split_iterator(&fields, ","); extra {
			return {}, .Malformed_Row
		}
	}
	if len(lists[features]) == 0 {
		return {}, .No_Data_Rows
	}

	data.columns = make([][]f64, features)
	for &column, j in data.columns {
		column = lists[j][:]
	}
	data.target = lists[features][:]
	return data, .None
}

// destroy_dataset releases all memory held by a dataset.
destroy_dataset :: proc(data: Dataset) {
	for column in data.columns {
		delete(column)
	}
	delete(data.columns)
	delete(data.target)
}
