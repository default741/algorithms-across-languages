// Module read_xlsx_v reads the first worksheet of an Excel (.xlsx) file.
//
// Based on https://github.com/fanlia/read_xlsx_v, commit 10be4a0.
// Copyright (c) 2023 fanlia, MIT License. See THIRD_PARTY_NOTICES.md.
module read_xlsx_v

import time
import compress.szip
import strconv

struct XLSX {
mut:
	zp szip.Zip
}

struct Format {
	formats        []string
	custom_formats map[string]string
}

// XLSX.new opens the workbook, which is a ZIP archive of XML files.
fn XLSX.new(zipfile string) !XLSX {
	return XLSX{
		zp: szip.open(zipfile, szip.CompressionLevel.no_compression, szip.OpenMode.read_only)!
	}
}

// free closes the archive.
@[unsafe]
fn (mut xlsx XLSX) free() {
	xlsx.zp.close()
}

// open_xml opens an XML entry in an XLSX file and returns its content as a string.
fn (mut xlsx XLSX) open_xml(name string) !string {
	xlsx.zp.open_entry(name) or { return error('cannot open ${name} in the workbook: ${err}') }
	defer {
		xlsx.zp.close_entry()
	}

	size := xlsx.zp.size()
	if size == 0 {
		return ''
	}

	buf := xlsx.zp.read_entry()!
	xml := unsafe {
		tos(buf, int(size))
	}

	return xml
}

// parse_shared_strings reads and parses the shared strings from the 'xl/sharedStrings.xml' file in an XLSX document.
fn (mut xlsx XLSX) parse_shared_strings() ![]string {
	// This part is optional: some tools write text directly into the cells.
	xml := xlsx.open_xml('xl/sharedStrings.xml') or { '' }
	tags := XMLParser.new(xml)

	return tags.filter(it.name == 'si').map(it.text())
}

// parse_formats reads and parses the number formats from the 'xl/styles.xml' file in an XLSX document.
fn (mut xlsx XLSX) parse_formats() !Format {
	// This part is optional too. Without it, no cell is treated as a date.
	xml := xlsx.open_xml('xl/styles.xml') or { '' }
	tags := XMLParser.new(xml)

	formats := tags.filter(it.name == 'xf' && it.parent.name == 'cellXfs').map(it.attributes['numFmtId'])

	mut custom_formats := map[string]string{}

	for num_fmt in tags.filter(it.name == 'numFmt') {
		custom_formats[num_fmt.attributes['numFmtId']] = num_fmt.attributes['formatCode']
	}

	return Format{
		formats:        formats
		custom_formats: custom_formats
	}
}

// r2ci converts a cell reference such as 'A1' or 'AA7' to a zero-based column index.
// Column letters are digits in base 26, with A = 1 rather than 0.
fn r2ci(r string) !int {
	letters := r.trim('0123456789').to_lower()
	mut sum := 0

	for letter in letters.split('') {
		// In base 36 the letters start at a = 10, so subtracting 9 gives a = 1.
		num := strconv.parse_int(letter, 36, 0)!
		sum = sum * 26 + int(num) - 9
	}

	return sum - 1
}

// parse_sheet reads and parses the data from the 'xl/worksheets/sheet1.xml' file in an XLSX document.
fn (mut xlsx XLSX) parse_sheet(shared_strings []string, formats Format) ![][]string {
	xml := xlsx.open_xml('xl/worksheets/sheet1.xml')!
	tags := XMLParser.new(xml)

	rows := tags.filter(it.name == 'row')
	mut data := [][]string{cap: rows.len}

	for row in rows {
		cols := row.children

		// Excel leaves empty cells out, so a cell's position comes from its reference
		// and the row may have to grow to fit it.
		mut values := []string{len: cols.len}

		for col_i, col in cols {
			ci := if col_r := col.attributes['r'] { r2ci(col_r)! } else { col_i }

			v := col.text()
			mut value := v

			// Text is stored once in a shared table; the cell holds its index there.
			if t := col.attributes['t'] {
				match t {
					's' {
						value = shared_strings[strconv.parse_int(v, 10, 0)!] or { v }
					}
					'e' {
						value = ''
					}
					else {}
				}
			} else if s := col.attributes['s'] {
				format_id := strconv.parse_int(s, 10, 0)!

				if format := formats.formats[format_id] {
					if v.len > 0 {
						match format {
							// Built-in date formats. Excel stores dates as plain numbers, so only
							// the cell's format shows that a number is a date.
							'14', '15', '16', '17', '22', '57', '58' {
								t := excel_to_date(value)!
								value = t.custom_format('YYYY-MM-DD HH:mm:ss')
							}
							else {
								if format in formats.custom_formats {
									format_code := formats.custom_formats[format]

									if format_code.contains('yy') {
										t := excel_to_date(value)!

										if format_code.contains('h') {
											value = t.custom_format('YYYY-MM-DD HH:mm:ss')
										} else {
											value = t.custom_format('YYYY-MM-DD')
										}
									}
								}
							}
						}
					}
				}
			}

			if ci >= values.len {
				unsafe {
					values.grow_len(ci - values.len + 1)
				}
			}

			values[ci] = value
		}

		if values.any(it.trim_space() != '') {
			data << values
		}
	}

	return data
}

// excel_to_date converts an Excel date, counted in days since 1899-12-30.
// 25569 is the number of days from then to the Unix epoch, 1970-01-01.
fn excel_to_date(s string) !time.Time {
	v := strconv.atof64(s)!
	t := time.unix(i64((v - 25569) * 24 * 3600))

	return t
}

// parse returns the non-empty rows of the first worksheet as text.
pub fn parse(xlsxfile string) ![][]string {
	mut xlsx := XLSX.new(xlsxfile)!
	defer {
		unsafe { xlsx.free() }
	}
	shared_strings := xlsx.parse_shared_strings()!

	formats := xlsx.parse_formats()!

	data := xlsx.parse_sheet(shared_strings, formats)!

	return data
}
