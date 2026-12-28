// Module visualize_table prints rows of text as a bordered terminal table.
module visualize_table

import strings

// display prints the header and the rows from `rows_start` to `rows_end`,
// both inclusive. Row 0 is the header, so it is never repeated in the body.
// A range that runs past the data stops at the last row.
pub fn display(data [][]string, rows_start int, rows_end int) {
	print(render(data, rows_start, rows_end))
}

// render builds the text that `display` prints, which keeps it testable.
fn render(data [][]string, rows_start int, rows_end int) string {
	if data.len == 0 {
		return ''
	}
	widths := find_max_length(data)
	border := format_border(widths)
	first := if rows_start > 1 { rows_start } else { 1 }
	last := if rows_end < data.len { rows_end } else { data.len - 1 }

	mut table := strings.new_builder(256)
	table.writeln(border)
	table.writeln(format_row(data[0], widths))
	table.writeln(border)
	for idx in first .. last + 1 {
		table.writeln(format_row(data[idx], widths))
	}
	table.writeln(border)
	table.writeln('')
	return table.str()
}

// find_max_length returns the width of the widest cell in each header column.
fn find_max_length(data [][]string) []int {
	mut widths := []int{len: data[0].len}
	for row in data {
		for idx in 0 .. widths.len {
			length := cell(row, idx).len
			if length > widths[idx] {
				widths[idx] = length
			}
		}
	}
	return widths
}

// cell returns a value, or an empty string where a row is shorter than the
// header. Excel omits trailing empty cells, so such rows are normal.
fn cell(row []string, idx int) string {
	return if idx < row.len { row[idx] } else { '' }
}

fn format_border(widths []int) string {
	return '+' + widths.map('-'.repeat(it + 2) + '+').join('')
}

fn format_row(row []string, widths []int) string {
	mut cells := []string{cap: widths.len}
	for idx, width in widths {
		value := cell(row, idx)
		cells << ' '.repeat(width - value.len) + value
	}
	return '| ' + cells.join(' | ') + ' |'
}
