## Linear regression trained by batch gradient descent; see shared/SPEC.md.

import std/math
import ./dataset

type
  Model* = object
    ## A fitted model in the units of the original data.
    weights*: seq[float]
    bias*: float

  Metrics* = tuple[rmse, r2: float]

  Scaled = object
    ## Features with mean 0 and deviation 1, and what is needed to undo the scaling.
    columns: seq[seq[float]]
    means, deviations: seq[float]

# std/math.sum and std/stats are avoided: every language must add in the same way.

func mean(values: openArray[float]): float =
  for value in values: result += value
  result / values.len.float

func covariance(x: openArray[float], meanX: float, y: openArray[float], meanY: float): float =
  ## Population covariance. With `x` equal to `y` it is the variance.
  for i in 0 ..< x.len: result += (x[i] - meanX) * (y[i] - meanY)
  result / x.len.float

func standardize(data: Dataset): Scaled =
  for x in data.columns:
    let m = mean(x)
    var deviation = sqrt(covariance(x, m, x, m))
    # A constant feature would otherwise divide by zero.
    if deviation == 0: deviation = 1
    var column = newSeq[float](x.len)
    for i in 0 ..< x.len: column[i] = (x[i] - m) / deviation
    result.columns.add column
    result.means.add m
    result.deviations.add deviation

func initialModel(scaled: Scaled, target: seq[float]): Model =
  ## Start from each feature's own least-squares slope.
  let meanY = mean(target)
  result.bias = meanY
  for z in scaled.columns:
    let
      m = mean(z)
      variance = covariance(z, m, z, m)
      weight = if variance > 0: covariance(z, m, target, meanY) / variance else: 0.0
    result.weights.add weight
    result.bias -= weight * m

func trainEpoch(
    model: var Model, scaled: Scaled, target: seq[float], rate: float,
    predictions, residuals: var seq[float]) =
  let n = target.len
  for i in 0 ..< n: predictions[i] = model.bias
  for j in 0 ..< model.weights.len:
    let weight = model.weights[j]
    for i in 0 ..< n: predictions[i] += scaled.columns[j][i] * weight
  for i in 0 ..< n: residuals[i] = target[i] - predictions[i]
  for j in 0 ..< model.weights.len:
    var total = 0.0
    for i in 0 ..< n: total += scaled.columns[j][i] * residuals[i]
    model.weights[j] -= rate * (-2 * total / n.float)
  var total = 0.0
  for residual in residuals: total += residual
  model.bias -= rate * (-2 * total / n.float)

func fit*(data: Dataset, epochs: int, learningRate: float): Model =
  ## Fit a model as described in shared/SPEC.md.
  let scaled = standardize(data)
  result = initialModel(scaled, data.target)
  var
    predictions = newSeq[float](data.rows)
    residuals = newSeq[float](data.rows)
  for _ in 1 .. epochs:
    result.trainEpoch(scaled, data.target, learningRate, predictions, residuals)

  # Convert the coefficients back to the units of the original features.
  for j in 0 ..< result.weights.len:
    result.weights[j] /= scaled.deviations[j]
    result.bias -= result.weights[j] * scaled.means[j]

func evaluate*(model: Model, data: Dataset): Metrics =
  ## Compute RMSE and R² on a dataset.
  let meanY = mean(data.target)
  var residualSum, totalSum = 0.0
  for i, y in data.target:
    var prediction = model.bias
    for j, weight in model.weights: prediction += data.columns[j][i] * weight
    residualSum += (y - prediction) * (y - prediction)
    totalSum += (y - meanY) * (y - meanY)
  (rmse: sqrt(residualSum / data.rows.float),
   r2: if totalSum == 0: 0.0 else: 1 - residualSum / totalSum)
