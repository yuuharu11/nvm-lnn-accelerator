"""Summarize the archived evaluation CSVs in paper_results/raw/.

Each CSV row is one checkpoint evaluated over 100 rollouts. As in the research
notebooks, the representative value of a CSV is the mean of its 10 highest
success rates (top-10 mean) and the spread is their sample standard deviation.

    python paper_results/summarize_archive.py            # writes summary.csv
    python paper_results/summarize_archive.py --print    # also prints it

Only the Python standard library is used, so no environment is needed.
"""

import argparse
import csv
import statistics
from pathlib import Path

HERE = Path(__file__).resolve().parent
RAW = HERE / "raw"
TOP_K = 10


def success_rates(path: Path):
    """Read success_rate robustly: some run names contain commas."""
    with path.open(newline="") as f:
        rows = [r for r in csv.reader(line for line in f if line.strip())]
    if not rows:
        return []
    header = [c.strip().lower() for c in rows[0]]
    if "success_rate" not in header:
        return []
    n = len(header)
    idx = header.index("success_rate")
    rates = []
    for r in rows[1:]:
        if len(r) > n:  # merge the extra fields back into the name column
            r = [",".join(r[: len(r) - n + 1])] + r[len(r) - n + 1 :]
        try:
            rates.append(float(r[idx]))
        except (IndexError, ValueError):
            continue
    return rates


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--print", action="store_true", help="print the table")
    args = parser.parse_args()

    out = []
    for path in sorted(RAW.rglob("*.csv")):
        rates = success_rates(path)
        top = sorted(rates, reverse=True)[:TOP_K]
        mean = 100 * statistics.mean(top) if top else float("nan")
        std = 100 * statistics.stdev(top) if len(top) > 1 else float("nan")
        out.append({
            "csv": path.relative_to(RAW).as_posix(),
            "n_checkpoints": len(rates),
            "top10_mean_pct": f"{mean:.1f}",
            "top10_std_pct": f"{std:.2f}",
        })

    dest = HERE / "summary.csv"
    with dest.open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(out[0]))
        w.writeheader()
        w.writerows(out)
    print(f"Wrote {dest} ({len(out)} CSVs)")
    if args.print:
        for r in out:
            print(f"{r['csv']:60} n={r['n_checkpoints']:>3}  "
                  f"{r['top10_mean_pct']:>5} ± {r['top10_std_pct']}")


if __name__ == "__main__":
    main()
