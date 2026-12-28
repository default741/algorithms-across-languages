"""Tests for the plotting script."""

import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

import lr_plot

POINTS = {
    "slope": 2.0,
    "intercept": 1.0,
    "feature_data": [1.0, 3.0, 2.0],
    "target_data": [3.0, 8.0, 5.0],
}


def test_command_line_values_are_split_in_half() -> None:
    args = lr_plot.get_arguments(
        ["--slope", "2", "--intercept", "1", "--data", "1", "3", "2", "3", "8", "5"]
    )
    data = lr_plot.process_data(args)
    assert data.feature_data == [1, 3, 2]
    assert data.target_data == [3, 8, 5]


def test_input_file_replaces_the_other_arguments(tmp_path: Path) -> None:
    path = tmp_path / "plot.json"
    path.write_text(json.dumps(POINTS | {"title": "T", "show": False}), encoding="utf-8")
    data = lr_plot.process_data(lr_plot.get_arguments(["--input", str(path)]))
    assert data.title == "T"
    assert not data.show
    assert data.predicted_data == [3, 7, 5]


def test_missing_arguments_are_rejected() -> None:
    with pytest.raises(SystemExit):
        lr_plot.get_arguments(["--slope", "2"])


@pytest.mark.parametrize("targets", [[], [1.0]])
def test_mismatched_data_is_rejected(targets: list[float]) -> None:
    with pytest.raises(ValueError, match="equally long"):
        lr_plot.PlotData(**(POINTS | {"target_data": targets}))


def test_figure_shows_points_predictions_and_line() -> None:
    data = lr_plot.PlotData(**POINTS, predicted_data=[2.9, 7.1, 5.2], feature_label="size")
    actual, predicted, line = lr_plot.build_figure(data).data
    assert list(actual.y) == POINTS["target_data"]
    assert list(predicted.y) == [2.9, 7.1, 5.2]
    assert list(line.x) == [1, 3]
    assert list(line.y) == [3, 7]


def test_image_is_saved_and_its_folder_created(tmp_path: Path) -> None:
    path = tmp_path / "images" / "plot.jpeg"
    lr_plot.plot_graph(lr_plot.PlotData(**POINTS, show=False), path)
    assert path.read_bytes().startswith(b"\xff\xd8")  # JPEG signature
