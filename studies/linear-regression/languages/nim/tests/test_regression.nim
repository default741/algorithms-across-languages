## Tests; run from the languages/nim folder.

import std/[math, unittest]
import ../src/[dataset, regression]

func closeTo(actual, expected, tolerance: float): bool =
  abs(actual - expected) <= tolerance * max(1.0, abs(expected))

suite "dataset":
  test "loads the shared CSV":
    let data = loadDataset("../../shared/housing.csv")
    check data.rows == 98
    check data.features == 3
    check data.columns[0][0] == 7420
    check data.target[97] == 78653

  test "reports input errors":
    expect DatasetError: discard loadDataset("no_such_file.csv")
    for text in ["", "a\n1\n", "a,y\n", "a,y\n1\n", "a,y\n1,2,3\n", "a,y\n1,x\n", "a,y\n,2\n"]:
      checkpoint text
      expect DatasetError: discard parseDataset(text)

suite "regression":
  test "recovers exact coefficients":
    let
      a = @[100.0, 200, 300, 400, 500, 600]
      b = @[1.0, 3, 2, 5, 4, 6]
    var y: seq[float]
    for i in 0 ..< a.len: y.add 2 * a[i] - 3 * b[i] + 5
    let model = fit(Dataset(columns: @[a, b], target: y), 5000, 0.1)
    check model.weights[0].closeTo(2, 1e-6)
    check model.weights[1].closeTo(-3, 1e-4)
    check model.bias.closeTo(5, 1e-4)

  test "gives a constant feature no weight":
    let model = fit(Dataset(columns: @[@[5.0, 5, 5]], target: @[1.0, 2, 3]), 10, 0.1)
    check model.weights[0] == 0
    check model.bias == 2

  test "matches the expected results":
    let
      data = loadDataset("../../shared/housing.csv")
      model = fit(data, 500, 0.1)
    for j, expected in [9.924387664833544, -228.53901115066864, 179.89452579813727]:
      check model.weights[j].closeTo(expected, 1e-9)
    check model.bias.closeTo(13645.318609406651, 1e-9)
    check model.evaluate(data).r2.closeTo(0.995940, 1e-6)
