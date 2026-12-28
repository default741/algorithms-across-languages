# Specs; run from the languages/crystal folder.
require "spec"
require "../src/dataset"
require "../src/regression"

describe Dataset do
  it "loads the shared CSV" do
    data = Dataset.load("../../shared/housing.csv")
    data.rows.should eq 98
    data.features.should eq 3
    data.columns[0][0].should eq 7420
    data.target[97].should eq 78653
  end

  it "reports a missing file" do
    expect_raises(Dataset::Error) { Dataset.load("no_such_file.csv") }
  end

  ["", "a\n1\n", "a,y\n", "a,y\n1\n", "a,y\n1,2,3\n", "a,y\n1,x\n", "a,y\n,2\n"].each do |text|
    it "rejects #{text.inspect}" do
      expect_raises(Dataset::Error) { Dataset.parse(text) }
    end
  end
end

describe Model do
  it "recovers exact coefficients" do
    a = [100.0, 200.0, 300.0, 400.0, 500.0, 600.0]
    b = [1.0, 3.0, 2.0, 5.0, 4.0, 6.0]
    y = a.zip(b).map { |u, v| 2 * u - 3 * v + 5 }
    model = Model.fit(Dataset.new([a, b], y), 5000, 0.1)
    model.weights[0].should be_close(2, 2e-6)
    model.weights[1].should be_close(-3, 3e-4)
    model.bias.should be_close(5, 5e-4)
  end

  it "gives a constant feature no weight" do
    model = Model.fit(Dataset.new([[5.0, 5.0, 5.0]], [1.0, 2.0, 3.0]), 10, 0.1)
    model.weights[0].should eq 0
    model.bias.should eq 2
  end

  it "matches the expected results" do
    data = Dataset.load("../../shared/housing.csv")
    model = Model.fit(data, 500, 0.1)
    expected = [9.924387664833544, -228.53901115066864, 179.89452579813727]
    model.weights.zip(expected) { |got, want| got.should be_close(want, want.abs * 1e-9) }
    model.bias.should be_close(13645.318609406651, 13645.0 * 1e-9)
    model.evaluate(data).r2.should be_close(0.995940, 1e-6)
  end
end
