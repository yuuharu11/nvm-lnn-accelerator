"""Pick one checkpoint per training seed and link it into a flat directory.

robomimic saves a checkpoint each time the rollout success rate improves, named
``model_epoch_<E>_<env>_success_<R>.pth``. For each ``seed*/`` run under
``--train_dir`` this keeps the checkpoint with the highest success rate (latest
epoch on ties) and links it as ``<out_dir>/seed<S>.pth``.
"""

import argparse
import re
from pathlib import Path

PATTERN = re.compile(r"model_epoch_(\d+)_.*_success_([0-9.]+)\.pth$")


def best_checkpoint(models_dir: Path):
    best = None
    for ckpt in models_dir.glob("*.pth"):
        m = PATTERN.search(ckpt.name)
        if not m:
            continue
        key = (float(m.group(2)), int(m.group(1)))
        if best is None or key > best[0]:
            best = (key, ckpt)
    return best


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--train_dir", required=True, type=Path)
    parser.add_argument("--out_dir", required=True, type=Path)
    args = parser.parse_args()

    args.out_dir.mkdir(parents=True, exist_ok=True)
    found = 0
    for run in sorted(args.train_dir.glob("seed*")):
        best = best_checkpoint(run / "models")
        if best is None:
            print(f"[warn] no rollout-success checkpoint in {run}")
            continue
        (success, epoch), ckpt = best
        link = args.out_dir / f"{run.name}.pth"
        if link.is_symlink() or link.exists():
            link.unlink()
        link.symlink_to(ckpt.resolve())
        print(f"{run.name}: epoch {epoch}, success {success:.2f} -> {link}")
        found += 1
    print(f"{found} checkpoints in {args.out_dir}")


if __name__ == "__main__":
    main()
