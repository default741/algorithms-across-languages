# Third-party notices

## read_xlsx_v

`src/read_xlsx_v/read_xlsx_v.v` and `src/read_xlsx_v/xml.v` are based on
[fanlia/read_xlsx_v](https://github.com/fanlia/read_xlsx_v), commit `10be4a0`.
The first test case in `src/read_xlsx_v/read_xlsx_v_test.v` also comes from there.

This project changed the comments and formatting, merged the branches for built-in
date formats (so these dates now always include a time), adapted the ZIP handling to
current versions of V, and closes the file after reading.

```text
MIT License

Copyright (c) 2023 fanlia

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Data

`src/data/housing_data.csv` appears to be the
[Housing Prices Dataset](https://www.kaggle.com/datasets/yasserh/housing-prices-dataset)
from Kaggle, which is listed there as CC0 (public domain). The team did not record
where the file came from, so this is a match by content, not a confirmed source.

The three features in `src/data/test_data_mv.xlsx` are the first 98 rows of that
file. Its prices differ from the source, and how they were made was not recorded.
The origin of `src/data/test_data.xlsx` was not recorded either.
