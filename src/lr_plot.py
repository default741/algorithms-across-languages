"""Draw actual values, predicted values and the regression line with Plotly."""

import json
from argparse import ArgumentParser, Namespace
from collections.abc import Sequence
from dataclasses import dataclass, field
from pathlib import Path

import plotly.graph_objects as go

IMAGE_PATH = Path("images/plot_image.jpeg")


@dataclass
class PlotData:
    """Everything needed to draw one plot.

    Without ``predicted_data``, the predictions are the points on the line.
    """

    slope: float
    intercept: float
    feature_data: list[float]
    target_data: list[float]
    predicted_data: list[float] = field(default_factory=list)
    feature_label: str = "Feature_data"
    target_label: str = "Target Data"
    title: str = "Regression Plot"
    show: bool = True

    def __post_init__(self) -> None:
        if not self.feature_data or len(self.feature_data) != len(self.target_data):
            raise ValueError("feature and target data must be non-empty and equally long")
        if not self.predicted_data:
            self.predicted_data = [self.line(x) for x in self.feature_data]

    def line(self, x: float) -> float:
        """Return the height of the regression line at ``x``."""
        return self.slope * x + self.intercept


def get_arguments(argv: Sequence[str] | None = None) -> Namespace:
    """Parse the command line: either a JSON file or the values themselves."""
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, help="JSON file with the fields of PlotData")
    parser.add_argument(
        "--data", type=float, nargs="*", help="all feature values, then all target values"
    )
    parser.add_argument("--slope", type=float, help="slope of the regression line")
    parser.add_argument("--intercept", type=float, help="intercept of the regression line")
    args = parser.parse_args(argv)
    if args.input is None and None in (args.data, args.slope, args.intercept):
        parser.error("give either --input, or all of --data, --slope and --intercept")
    return args


def process_data(args: Namespace) -> PlotData:
    """Build the plot data from the parsed arguments."""
    if args.input is not None:
        return PlotData(**json.loads(args.input.read_text(encoding="utf-8")))
    middle = len(args.data) // 2
    return PlotData(
        slope=args.slope,
        intercept=args.intercept,
        feature_data=args.data[:middle],
        target_data=args.data[middle:],
    )


def build_figure(data: PlotData) -> go.Figure:
    """Create the figure with its three traces."""
    ends = [min(data.feature_data), max(data.feature_data)]
    figure = go.Figure()
    figure.add_scatter(x=data.feature_data, y=data.target_data, mode="markers", name="Actual Data")
    figure.add_scatter(
        x=data.feature_data, y=data.predicted_data, mode="markers", name="Predicted Data"
    )
    figure.add_scatter(x=ends, y=[data.line(x) for x in ends], mode="lines", name="Regression Line")
    figure.update_layout(
        title=data.title, xaxis_title=data.feature_label, yaxis_title=data.target_label
    )
    return figure


def plot_graph(data: PlotData, image_path: Path = IMAGE_PATH) -> None:
    """Save the plot as a JPEG and, if requested, open it in the browser."""
    figure = build_figure(data)
    # Saved first, so the image exists even if no browser can be opened.
    image_path.parent.mkdir(parents=True, exist_ok=True)
    figure.write_image(image_path, format="jpeg")
    if data.show:
        figure.show()
    print("Plotting Successful!")


if __name__ == "__main__":
    plot_graph(process_data(get_arguments()))
