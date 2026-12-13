"""Write the training config stored inside a robomimic checkpoint to JSON.

robomimic saves the full experiment config in every checkpoint. Use this on a
checkpoint from the original experiments to create reproduce/configs/*.json:

    python reproduce/export_config.py /path/to/model.pth \
        reproduce/configs/lift_ncp_u128.json

Machine-specific values (dataset path, output dir, experiment name, W&B
settings) are cleared, because the reproduction scripts set them.
"""

import argparse
import json

import torch


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("checkpoint")
    parser.add_argument("output")
    args = parser.parse_args()

    ckpt = torch.load(args.checkpoint, map_location="cpu", weights_only=False)
    config = json.loads(ckpt["config"])

    config["train"]["data"] = None
    config["train"]["output_dir"] = "../results/train"
    config["experiment"]["name"] = "lift_ncp"
    logging = config["experiment"].get("logging", {})
    logging["log_wandb"] = False
    logging.pop("wandb_run_name", None)

    lnn = config.get("algo", {}).get("lnn")
    if not lnn or not lnn.get("enabled", False):
        raise SystemExit("This checkpoint is not an LNN (algo.lnn.enabled is false).")

    with open(args.output, "w") as f:
        json.dump(config, f, indent=4)
        f.write("\n")
    print(f"Wrote {args.output}")
    print(f"  algo.lnn.units = {lnn.get('units')}")
    print(f"  train.num_epochs = {config['train'].get('num_epochs')}")
    print(f"  train.seq_length = {config['train'].get('seq_length')}")


if __name__ == "__main__":
    main()
