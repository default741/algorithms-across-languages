## Command line program; see shared/SPEC.md.

import std/[json, monotimes, os, strutils, times]
import ./[dataset, regression]

type Options = object
  path: string
  epochs, warmup, repeats: int
  learningRate: float

proc parseOptions(args: seq[string]): Options =
  if args.len notin 1 .. 5:
    raise newException(ValueError,
      "usage: regress DATA.csv [EPOCHS] [LEARNING_RATE] [WARMUP] [REPEATS]")
  result = Options(path: args[0], epochs: 500, learningRate: 0.1, warmup: 0, repeats: 1)
  if args.len > 1: result.epochs = parseInt(args[1])
  if args.len > 2: result.learningRate = parseFloat(args[2])
  if args.len > 3: result.warmup = parseInt(args[3])
  if args.len > 4: result.repeats = parseInt(args[4])
  if result.epochs < 0 or not (result.learningRate > 0) or result.warmup < 0 or
      result.repeats < 1:
    raise newException(ValueError, "invalid option value")

proc run(options: Options) =
  let data = loadDataset(options.path)
  var
    model: Model
    trainNs: seq[int64]
  for i in -options.warmup ..< options.repeats:
    let start = getMonoTime()
    model = fit(data, options.epochs, options.learningRate)
    let elapsed = getMonoTime() - start
    if i >= 0: trainNs.add elapsed.inNanoseconds

  let metrics = model.evaluate(data)
  echo %*{
    "rows": data.rows,
    "features": data.features,
    "weights": model.weights,
    "bias": model.bias,
    "rmse": metrics.rmse,
    "r2": metrics.r2,
    "train_ns": trainNs,
  }

when isMainModule:
  try:
    run(parseOptions(commandLineParams()))
  except DatasetError, ValueError:
    quit(getCurrentExceptionMsg(), 1)
