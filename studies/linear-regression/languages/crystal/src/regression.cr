require "./dataset"

# Arithmetic shared by scaling and training. `Enumerable#sum` is avoided because
# every language must add in the same way.
private module Statistics
  extend self

  def mean(values : Array(Float64)) : Float64
    total = 0.0
    values.each { |value| total += value }
    total / values.size
  end

  # Population covariance. With `x` equal to `y` it is the variance.
  def covariance(x : Array(Float64), mean_x : Float64, y : Array(Float64), mean_y : Float64) : Float64
    total = 0.0
    x.each_with_index { |value, i| total += (value - mean_x) * (y[i] - mean_y) }
    total / x.size
  end
end

# Features with mean 0 and deviation 1, and what is needed to undo the scaling.
private struct Scaled
  getter columns = [] of Array(Float64)
  getter means = [] of Float64
  getter deviations = [] of Float64

  def initialize(data : Dataset)
    data.columns.each do |x|
      mean = Statistics.mean(x)
      deviation = Math.sqrt(Statistics.covariance(x, mean, x, mean))
      # A constant feature would otherwise divide by zero.
      deviation = 1.0 if deviation == 0
      @columns << x.map { |value| (value - mean) / deviation }
      @means << mean
      @deviations << deviation
    end
  end
end

# A linear model trained by batch gradient descent, in the units of the original
# data. See shared/SPEC.md.
class Model
  record Metrics, rmse : Float64, r2 : Float64

  getter weights = [] of Float64
  getter bias = 0.0

  # Fits a model to a dataset.
  def self.fit(data : Dataset, epochs : Int32, learning_rate : Float64) : self
    new(data, epochs, learning_rate)
  end

  private def initialize(data : Dataset, epochs : Int32, learning_rate : Float64)
    scaled = Scaled.new(data)
    start(scaled, data.target)
    predictions = Array.new(data.rows, 0.0)
    residuals = Array.new(data.rows, 0.0)
    epochs.times do
      train_epoch(scaled, data.target, learning_rate, predictions, residuals)
    end
    restore_units(scaled)
  end

  # Computes RMSE and R² on a dataset.
  def evaluate(data : Dataset) : Metrics
    mean_y = Statistics.mean(data.target)
    residual_sum = total_sum = 0.0
    data.target.each_with_index do |y, i|
      prediction = @bias
      @weights.each_with_index { |weight, j| prediction += data.columns[j][i] * weight }
      residual_sum += (y - prediction) * (y - prediction)
      total_sum += (y - mean_y) * (y - mean_y)
    end
    Metrics.new(
      rmse: Math.sqrt(residual_sum / data.rows),
      r2: total_sum == 0 ? 0.0 : 1 - residual_sum / total_sum
    )
  end

  # Starts from each feature's own least-squares slope.
  private def start(scaled, target)
    mean_y = Statistics.mean(target)
    @bias = mean_y
    scaled.columns.each do |z|
      mean = Statistics.mean(z)
      variance = Statistics.covariance(z, mean, z, mean)
      weight = variance > 0 ? Statistics.covariance(z, mean, target, mean_y) / variance : 0.0
      @weights << weight
      @bias -= weight * mean
    end
  end

  private def train_epoch(scaled, target, rate, predictions, residuals)
    n = target.size
    predictions.fill(@bias)
    scaled.columns.each_with_index do |column, j|
      weight = @weights[j]
      column.each_with_index { |z, i| predictions[i] += z * weight }
    end
    target.each_with_index { |y, i| residuals[i] = y - predictions[i] }
    scaled.columns.each_with_index do |column, j|
      total = 0.0
      column.each_with_index { |z, i| total += z * residuals[i] }
      @weights[j] -= rate * (-2 * total / n)
    end
    total = 0.0
    residuals.each { |residual| total += residual }
    @bias -= rate * (-2 * total / n)
  end

  private def restore_units(scaled)
    @weights.each_index do |j|
      @weights[j] /= scaled.deviations[j]
      @bias -= @weights[j] * scaled.means[j]
    end
  end
end
