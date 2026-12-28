module read_xlsx_v

import compress.szip
import os

const data_dir = os.join_path(@VMODROOT, 'src', 'data')

// The 'A1' case comes from the upstream project's test.
fn test_r2ci() {
	assert r2ci('A1')! == 0
	assert r2ci('Z9')! == 25
	assert r2ci('AA10')! == 26
	assert r2ci('ba3')! == 52
}

fn test_parse_reads_the_sample_files() {
	one := parse(os.join_path(data_dir, 'test_data.xlsx'))!
	assert one.len == 29
	assert one[0] == ['house_size_sqft', 'house_price_dollars']
	assert one[1] == ['300', '7985']
	assert one[28] == ['3000', '35550']

	many := parse(os.join_path(data_dir, 'test_data_mv.xlsx'))!
	assert many.len == 99
	assert many[98] == ['6400', '3', '1', '78653']
}

fn test_parse_reports_a_missing_file() {
	parse('no_such_file.xlsx') or { return }
	assert false
}

fn test_excel_dates_count_from_1899_12_30() {
	assert excel_to_date('25569')!.custom_format('YYYY-MM-DD') == '1970-01-01'
	assert excel_to_date('45292.5')!.custom_format('YYYY-MM-DD HH:mm:ss') == '2024-01-01 12:00:00'
}

fn test_xml_parser_links_parents_and_attributes() {
	tags := XMLParser.new('<?xml version="1.0"?><row r="1"><c t="s"><v>7</v></c><c r="B1"/></row>')
	row := tags.filter(it.name == 'row')[0]
	assert row.children.len == 2
	assert row.children[0].attributes['t'] == 's'
	assert row.children[0].text() == '7'
	assert row.children[1].is_self_close
	assert row.children[1].parent.name == 'row'
}

// Documents a known limitation of the parser rather than a goal.
fn test_xml_entities_are_not_decoded() {
	assert XMLParser.new('<t>a &amp; b</t>')[0].text() == 'a &amp; b'
}

// write_workbook creates a workbook with only the given parts.
fn write_workbook(path string, parts map[string]string) ! {
	mut archive := szip.open(path, .best_compression, .write)!
	for name, content in parts {
		archive.open_entry(name)!
		archive.write_entry(content.bytes())!
		archive.close_entry()
	}
	archive.close()
}

// Regression test: V 0.4.3 returned nothing for a missing part, while current
// versions report an error, which made such workbooks unreadable.
fn test_shared_strings_and_styles_are_optional() {
	path := os.join_path(os.temp_dir(), 'v_regress_test_${os.getpid()}.xlsx')
	defer {
		os.rm(path) or {}
	}
	write_workbook(path, {
		'xl/worksheets/sheet1.xml': '<sheetData><row r="1"><c r="A1" t="inlineStr"><is><t>a</t></is></c><c r="C1" t="inlineStr"><is><t>y</t></is></c></row><row r="2"><c r="A2"><v>1</v></c><c r="C2"><v>2</v></c></row></sheetData>'
	})!
	assert parse(path)! == [['a', '', 'y'], ['1', '', '2']]
}

fn test_a_workbook_without_the_first_sheet_is_an_error() {
	path := os.join_path(os.temp_dir(), 'v_regress_test_empty_${os.getpid()}.xlsx')
	defer {
		os.rm(path) or {}
	}
	write_workbook(path, {
		'xl/styles.xml': '<styleSheet/>'
	})!
	parse(path) or {
		assert err.msg().contains('sheet1.xml')
		return
	}
	assert false
}
