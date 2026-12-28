module visualize_table

const data = [['long_heading', 'b'], ['1', '2'], ['3', '4']]

// Regression test: the original widened every column to the widest one so far
// and left a space after the last border of each row.
fn test_each_column_has_its_own_width() {
	assert render(data, 0, 2) == '+--------------+---+
| long_heading | b |
+--------------+---+
|            1 | 2 |
|            3 | 4 |
+--------------+---+

'
}

// Regression test: the original panicked if the range ran past the data.
fn test_range_is_limited_to_the_data() {
	assert render(data, 0, 10) == render(data, 0, 2)
}

fn test_range_selects_rows() {
	table := render(data, 2, 2)
	assert table.contains(' 3 | 4 |')
	assert !table.contains(' 1 | 2 |')
}

fn test_short_rows_and_empty_tables() {
	assert render([['a', 'b'], ['1']], 0, 1).contains('| 1 |   |')
	assert render([][]string{}, 0, 10) == ''
}
