# frozen_string_literal: true

# Tests; run from the languages/ruby folder.
require 'minitest/autorun'
require_relative '../lib/regress'

SHARED_CSV = File.expand_path('../../../shared/housing.csv', __dir__)

class DatasetTest < Minitest::Test
  def test_loads_the_shared_csv
    data = Regress::Dataset.load(SHARED_CSV)
    assert_equal [98, 3], [data.rows, data.features]
    assert_equal [7420.0, 78_653.0], [data.columns[0][0], data.target[97]]
  end

  def test_reports_input_errors
    assert_raises(Regress::DatasetError) { Regress::Dataset.load('no_such_file.csv') }
    ['', "a\n1\n", "a,y\n", "a,y\n1\n", "a,y\n1,2,3\n", "a,y\n1,x\n", "a,y\n,2\n"].each do |text|
      assert_raises(Regress::DatasetError, text.inspect) { Regress::Dataset.parse(text) }
    end
  end
end

class ModelTest < Minitest::Test
  def test_recovers_exact_coefficients
    a = [100.0, 200.0, 300.0, 400.0, 500.0, 600.0]
    b = [1.0, 3.0, 2.0, 5.0, 4.0, 6.0]
    y = a.zip(b).map { |u, v| (2 * u) - (3 * v) + 5 }
    model = Regress::Model.fit(Regress::Dataset.new(columns: [a, b], target: y), 5000, 0.1)
    assert_in_epsilon 2, model.weights[0], 1e-6
    assert_in_epsilon(-3, model.weights[1], 1e-4)
    assert_in_epsilon 5, model.bias, 1e-4
  end

  def test_gives_a_constant_feature_no_weight
    data = Regress::Dataset.new(columns: [[5.0, 5.0, 5.0]], target: [1.0, 2.0, 3.0])
    model = Regress::Model.fit(data, 10, 0.1)
    assert_equal [0.0], model.weights
    assert_equal 2.0, model.bias
  end

  def test_matches_the_expected_results
    data = Regress::Dataset.load(SHARED_CSV)
    model = Regress::Model.fit(data, 500, 0.1)
    [9.924387664833544, -228.53901115066864, 179.89452579813727].zip(model.weights) do |want, got|
      assert_in_epsilon want, got, 1e-9
    end
    assert_in_epsilon 13_645.318609406651, model.bias, 1e-9
    assert_in_epsilon 0.995940, model.evaluate(data).r2, 1e-6
  end
end
