# Command line program; see shared/SPEC.md.
require "json"
require "./dataset"
require "./regression"

record Options, path : String, epochs = 500, learning_rate = 0.1, warmup = 0, repeats = 1 do
  def self.parse(args : Array(String)) : self
    unless args.size.in?(1..5)
      raise ArgumentError.new("usage: regress DATA.csv [EPOCHS] [LEARNING_RATE] [WARMUP] [REPEATS]")
    end
    options = new(
      path: args[0],
      epochs: (args[1]? || "500").to_i,
      learning_rate: (args[2]? || "0.1").to_f,
      warmup: (args[3]? || "0").to_i,
      repeats: (args[4]? || "1").to_i
    )
    unless options.epochs >= 0 && options.learning_rate > 0 && options.warmup >= 0 && options.repeats >= 1
      raise ArgumentError.new("invalid option value")
    end
    options
  end
end

def run(options : Options) : Nil
  data = Dataset.load(options.path)
  options.warmup.times { Model.fit(data, options.epochs, options.learning_rate) }

  model = nil
  times = Array.new(options.repeats) do
    start = Time.instant
    model = Model.fit(data, options.epochs, options.learning_rate)
    start.elapsed.total_nanoseconds.to_i64
  end

  fitted = model.not_nil!
  metrics = fitted.evaluate(data)
  puts({
    rows:     data.rows,
    features: data.features,
    weights:  fitted.weights,
    bias:     fitted.bias,
    rmse:     metrics.rmse,
    r2:       metrics.r2,
    train_ns: times,
  }.to_json)
end

begin
  run(Options.parse(ARGV))
rescue error : Dataset::Error | ArgumentError
  abort error.message
end
