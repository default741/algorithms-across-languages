"""Draw the convergence figure from docs/results/convergence.csv."""

import csv
import math
from pathlib import Path

import plotly.graph_objects as go

ROOT = Path(__file__).resolve().parents[1]
LAST_EPOCH = 50
INK = "#191919"
MUTED = "#666666"
SERIES = [
    ("raw features, estimated start", "#257de0", "Raw features, estimated start"),
    ("raw features, zero start", "#f47230", "Raw features, zero start"),
    ("scaled features, zero start", "#00b894", "Scaled features, zero start"),
]


def main() -> None:
    """Plot the error of each setup on the three-feature data by epoch."""
    with (ROOT / "docs" / "results" / "convergence.csv").open(encoding="utf-8") as file:
        rows = [row for row in csv.DictReader(file) if row["dataset"] == "test_data_mv.xlsx"]

    figure = go.Figure()
    for setup, color, label in SERIES:
        points = [
            (int(row["epoch"]), float(row["rmse"]))
            for row in rows
            if row["setup"] == setup and int(row["epoch"]) <= LAST_EPOCH
        ]
        epochs, errors = zip(*points, strict=True)
        figure.add_scatter(
            x=epochs,
            y=errors,
            name=label,
            mode="lines+markers",
            line={"color": color, "width": 2},
            marker={"size": 8, "line": {"color": "white", "width": 1.5}},
        )
        # Labels sit at the line ends; the two raw lines end close together.
        shift = {"#257de0": -13, "#f47230": 13}.get(color, 15)
        figure.add_annotation(
            x=LAST_EPOCH,
            y=math.log10(errors[-1]),
            text=f"${errors[-1]:,.0f}",
            showarrow=False,
            xanchor="right",
            yshift=shift,
            font={"color": INK, "size": 13},
        )
    figure.update_xaxes(
        title="Epoch", range=[-1, LAST_EPOCH + 1], showgrid=False, linecolor="#cccccc"
    )
    figure.update_yaxes(
        title="Training RMSE (dollars, log scale)",
        type="log",
        range=[3, 5.05],
        tickvals=[1000, 3000, 10000, 30000, 100000],
        tickformat="$,.0f",
        gridcolor="#ebebeb",
    )
    figure.update_layout(
        width=820,
        height=430,
        font={"family": "Segoe UI, Helvetica, Arial, sans-serif", "size": 13, "color": MUTED},
        legend={"orientation": "h", "y": 1.12, "x": 0, "font": {"color": INK}},
        margin={"l": 80, "r": 20, "t": 50, "b": 55},
        plot_bgcolor="white",
    )
    path = ROOT / "docs" / "images" / "convergence.svg"
    figure.write_image(path)
    print(f"Saved {path.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
