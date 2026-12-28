"""Tests; run ``python3 -m unittest`` from the languages/python folder."""

import unittest
from pathlib import Path

from regress.dataset import Dataset, DatasetError, load_dataset, parse_dataset
from regress.model import Model

SHARED_CSV = Path(__file__).resolve().parents[3] / "shared" / "housing.csv"


class DatasetTest(unittest.TestCase):
    def test_loads_the_shared_csv(self) -> None:
        data = load_dataset(SHARED_CSV)
        self.assertEqual((data.rows, data.features), (98, 3))
        self.assertEqual((data.columns[0][0], data.target[97]), (7420, 78653))

    def test_reports_input_errors(self) -> None:
        with self.assertRaises(DatasetError):
            load_dataset(Path("no_such_file.csv"))
        texts = ["", "a\n1\n", "a,y\n", "a,y\n1\n", "a,y\n1,2,3\n", "a,y\n1,x\n", "a,y\n,2\n"]
        for text in texts:
            with self.subTest(text=text), self.assertRaises(DatasetError):
                parse_dataset(text)


class ModelTest(unittest.TestCase):
    def assert_close(self, actual: float, expected: float, tolerance: float) -> None:
        self.assertAlmostEqual(actual, expected, delta=tolerance * max(1, abs(expected)))

    def test_recovers_exact_coefficients(self) -> None:
        a, b = [100.0, 200.0, 300.0, 400.0, 500.0, 600.0], [1.0, 3.0, 2.0, 5.0, 4.0, 6.0]
        y = [2 * u - 3 * v + 5 for u, v in zip(a, b, strict=True)]
        model = Model.fit(Dataset([a, b], y), 5000, 0.1)
        self.assert_close(model.weights[0], 2, 1e-6)
        self.assert_close(model.weights[1], -3, 1e-4)
        self.assert_close(model.bias, 5, 1e-4)

    def test_gives_a_constant_feature_no_weight(self) -> None:
        model = Model.fit(Dataset([[5.0, 5.0, 5.0]], [1.0, 2.0, 3.0]), 10, 0.1)
        self.assertEqual((model.weights, model.bias), ([0.0], 2.0))

    def test_matches_the_expected_results(self) -> None:
        data = load_dataset(SHARED_CSV)
        model = Model.fit(data, 500, 0.1)
        expected = [9.924387664833544, -228.53901115066864, 179.89452579813727]
        for got, want in zip(model.weights, expected, strict=True):
            self.assert_close(got, want, 1e-9)
        self.assert_close(model.bias, 13645.318609406651, 1e-9)
        self.assert_close(model.evaluate(data).r2, 0.995940, 1e-6)


if __name__ == "__main__":
    unittest.main()
