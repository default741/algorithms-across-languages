# frozen_string_literal: true

module Regress
  Metrics = Data.define(:rmse, :r2)

  # Arithmetic shared by scaling and training.
  #
  # Array#sum is not used on purpose. For floats it corrects rounding errors,
  # which is extra work that the other languages do not do.
  module Statistics
    module_function

    def mean(values)
      total = 0.0
      values.each { |value| total += value }
      total / values.size
    end

    # Population covariance. With +x+ equal to +y+ it is the variance.
    def covariance(x, mean_x, y, mean_y)
      total = 0.0
      x.each_with_index { |value, i| total += (value - mean_x) * (y[i] - mean_y) }
      total / x.size
    end
  end

  # Features with mean 0 and deviation 1, and what is needed to undo the scaling.
  class Scaled
    attr_reader :columns, :means, :deviations

    def initialize(data)
      @means = data.columns.map { |x| Statistics.mean(x) }
      @deviations = data.columns.zip(@means).map do |x, mean|
        deviation = Math.sqrt(Statistics.covariance(x, mean, x, mean))
        # A constant feature would otherwise divide by zero.
        deviation.zero? ? 1.0 : deviation
      end
      @columns = data.columns.each_with_index.map do |x, j|
        mean = @means[j]
        deviation = @deviations[j]
        x.map { |value| (value - mean) / deviation }
      end
    end
  end

  # A linear model trained by batch gradient descent, in the units of the
  # original data. See shared/SPEC.md.
  class Model
    attr_reader :weights, :bias

    # Fits a model to a dataset.
    def self.fit(data, epochs, learning_rate) = new(data, epochs, learning_rate)
    private_class_method :new

    def initialize(data, epochs, learning_rate)
      scaled = Scaled.new(data)
      start(scaled, data.target)
      predictions = Array.new(data.rows, 0.0)
      residuals = Array.new(data.rows, 0.0)
      epochs.times { train_epoch(scaled, data.target, learning_rate, predictions, residuals) }
      restore_units(scaled)
    end

    # Computes RMSE and R² on a dataset.
    def evaluate(data)
      mean_y = Statistics.mean(data.target)
      residual_sum = total_sum = 0.0
      data.target.each_with_index do |y, i|
        prediction = @bias
        @weights.each_with_index { |weight, j| prediction += data.columns[j][i] * weight }
        residual_sum += (y - prediction) * (y - prediction)
        total_sum += (y - mean_y) * (y - mean_y)
      end
      Metrics.new(rmse: Math.sqrt(residual_sum / data.rows),
                  r2: total_sum.zero? ? 0.0 : 1 - (residual_sum / total_sum))
    end

    private

    # Starts from each feature's own least-squares slope.
    def start(scaled, target)
      mean_y = Statistics.mean(target)
      @bias = mean_y
      @weights = scaled.columns.map do |z|
        mean = Statistics.mean(z)
        variance = Statistics.covariance(z, mean, z, mean)
        weight = variance.positive? ? Statistics.covariance(z, mean, target, mean_y) / variance : 0.0
        @bias -= weight * mean
        weight
      end
    end

    def train_epoch(scaled, target, rate, predictions, residuals)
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

    def restore_units(scaled)
      @weights.each_index do |j|
        @weights[j] /= scaled.deviations[j]
        @bias -= @weights[j] * scaled.means[j]
      end
    end
  end
end
