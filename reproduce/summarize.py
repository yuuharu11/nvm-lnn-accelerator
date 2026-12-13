"""Summarize evaluation CSVs into the success-rate tables reported in the paper.

Each CSV row is one checkpoint evaluated over N rollouts. Following the paper,
the representative value is the mean of the TOP_K highest success rates
(top-10 mean) and the spread is their sample standard deviation.

    python reproduce/summarize.py [--csv_dir results/csv] [--top_k 10]
"""

import argparse
import re
from pathlib import Path

import pandas as pd

UNITS = (64, 128, 256)


def top_k_stats(csv_path: Path, top_k: int):
    df = pd.read_csv(csv_path)
    rates = pd.to_numeric(df["success_rate"], errors="coerce").dropna()
    top = rates.nlargest(top_k)
    return top.mean() * 100, top.std() * 100, len(rates)


def fmt(stats):
    if stats is None:
        return "—"
    mean, std, n = stats
    note = "" if n >= 10 else f" (n={n})"
    return f"{mean:.1f} ± {std:.1f}{note}"


def table(title, row_label, rows, columns):
    print(f"\n## {title}\n")
    print(f"| {row_label} | " + " | ".join(columns) + " |")
    print("|---|" + "---:|" * len(columns))
    for label, cells in rows:
        print(f"| {label} | " + " | ".join(fmt(c) for c in cells) + " |")


def maybe(path: Path, top_k: int):
    return top_k_stats(path, top_k) if path.exists() else None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    default_dir = Path(__file__).resolve().parent.parent / "results" / "csv"
    parser.add_argument("--csv_dir", type=Path, default=default_dir)
    parser.add_argument("--top_k", type=int, default=10)
    args = parser.parse_args()
    d, k = args.csv_dir, args.top_k
    cols = [f"u{u}" for u in UNITS]

    print(f"Success rate [%], top-{k} mean ± std, from {d}")

    table("FP vs. proposed quantization", "Setting", [
        ("FP (no quantization)", [maybe(d / "fp" / f"u{u}.csv", k) for u in UNITS]),
        ("Proposed", [maybe(d / "proposed" / f"u{u}.csv", k) for u in UNITS]),
    ], cols)

    for kind in ("gaussian", "shift"):
        levels = sorted({
            m.group(1)
            for p in (d / kind).glob(f"u*/{kind}*.csv")
            if (m := re.search(rf"{kind}([0-9.]+)\.csv$", p.name))
        }, key=float)
        if levels:
            table(f"ReRAM {kind} error (proposed quantization)", "Error", [
                (lv, [maybe(d / kind / f"u{u}" / f"{kind}{lv}.csv", k) for u in UNITS])
                for lv in levels
            ], cols)

    for block_dir in sorted((d / "sweep").glob("*")):
        bits = sorted({p.stem for p in block_dir.glob("u*/*bit.csv")},
                      key=lambda s: int(s.removesuffix("bit")))
        table(f"Single-block sweep: {block_dir.name}", "Bits", [
            (b, [maybe(block_dir / f"u{u}" / f"{b}.csv", k) for u in UNITS]) for b in bits
        ], cols)


if __name__ == "__main__":
    main()
