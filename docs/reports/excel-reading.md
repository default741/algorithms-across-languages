# Reading Excel files

The `read_xlsx_v` module is an adapted copy of
[fanlia/read_xlsx_v](https://github.com/fanlia/read_xlsx_v). It is not the team's own
work. The changes are listed in the [notices](../../THIRD_PARTY_NOTICES.md).

## Inside an .xlsx file

An `.xlsx` file is a ZIP archive of XML files. The reader uses three of them:

| File in the archive | Content |
|---|---|
| `xl/sharedStrings.xml` | Every distinct text, stored once |
| `xl/styles.xml` | Number formats, including date formats |
| `xl/worksheets/sheet1.xml` | The rows and cells |

The first two are optional. Some tools write text directly into the cells instead.

## Steps

1. **Parse the XML.** `xml.v` walks through the text once and makes a flat list of tags. A
   stack of open tags records each one's parent. A second pass links children to parents.
2. **Find the column.** Excel leaves empty cells out, so position alone is not enough. A
   reference such as `C7` gives the column. Its letters are read as a base-26 number.
3. **Resolve the value.** If a cell has type `s`, its number is an index into the shared
   texts. If it has an error type, it becomes empty.
4. **Recognise dates.** Excel stores a date as a number of days since 30 December 1899.
   Only the cell's format shows that it is a date, so the reader checks the format and
   converts the number.

Rows without any content are dropped. Everything is returned as text, and
`read_ml_data` converts it to numbers.

## Example

The first data row of `test_data.xlsx` becomes `['300', '7985']`, and then 300.0 in the
feature column and 7985.0 in the target.

Known gaps are in [limitations](limitations-and-future-work.md).
