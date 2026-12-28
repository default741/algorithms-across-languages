## Numeric CSV data, stored by column.

import std/[strformat, strutils]

type
  Dataset* = object
    ## A table of features and one target.
    columns*: seq[seq[float]] ## one sequence per feature
    target*: seq[float]

  DatasetError* = object of CatchableError
    ## Raised if a file is missing or malformed.

func rows*(data: Dataset): int = data.target.len
func features*(data: Dataset): int = data.columns.len

func parseDataset*(text: string): Dataset =
  ## Parse CSV text whose last column is the target.
  var isHeader = true
  for line in text.splitLines:
    if isHeader:
      result.columns.setLen(line.count(','))
      if result.features == 0:
        raise newException(DatasetError, "expected at least two columns")
      isHeader = false
    elif line.len > 0:
      let row = result.rows + 1
      var column = 0
      for field in line.split(','):
        let value =
          try: parseFloat(field)
          except ValueError: raise newException(DatasetError, &"data row {row} is malformed")
        if column < result.features: result.columns[column].add value
        elif column == result.features: result.target.add value
        inc column
      if column != result.features + 1:
        raise newException(DatasetError, &"data row {row} is malformed")
  if result.rows == 0:
    raise newException(DatasetError, "no data rows")

proc loadDataset*(path: string): Dataset =
  ## Load a CSV file whose last column is the target.
  try:
    parseDataset(readFile(path))
  except IOError:
    raise newException(DatasetError, &"cannot read {path}")
