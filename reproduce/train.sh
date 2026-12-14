#!/bin/bash
# Step 1: train NCP (LTC cell) policies on Lift with behavioral cloning,
# then keep the best checkpoint of each seed.
#
#   bash reproduce/train.sh <units>          # units: 64 | 128 | 256
set -euo pipefail
source "$(dirname "$0")/config.sh"

UNITS="${1:?usage: train.sh <units>}"
check_units "$UNITS"

CONFIG="${CONFIG_DIR}/lift_ncp_u${UNITS}.json"
if [[ ! -f "$CONFIG" ]]; then
  echo "Missing training config: $CONFIG" >&2
  echo "See reproduce/configs/README.md for how to create it." >&2
  exit 1
fi
[[ -f "$DATASET" ]] || { echo "Dataset not found: $DATASET (see INSTALL.md)" >&2; exit 1; }

for SEED in ${TRAIN_SEEDS}; do
  RUN_DIR="${TRAIN_DIR}/u${UNITS}/seed${SEED}"
  if [[ -f "${RUN_DIR}/.done" ]]; then
    echo "[skip] ${RUN_DIR} already trained"
    continue
  fi
  # A run without .done was interrupted: start that seed again from scratch.
  [[ -d "$RUN_DIR" ]] && { echo "[restart] ${RUN_DIR} is incomplete"; rm -rf "$RUN_DIR"; }
  echo "[train] units=${UNITS} seed=${SEED}"
  # An absolute --name makes robomimic write directly to RUN_DIR.
  "$PY" "$TRAIN_PY" \
    --config "$CONFIG" \
    --dataset "$DATASET" \
    --name "$RUN_DIR" \
    --seed "$SEED" \
    --units "$UNITS"
  touch "${RUN_DIR}/.done"
done

"$PY" "$(dirname "$0")/collect_checkpoints.py" \
  --train_dir "${TRAIN_DIR}/u${UNITS}" \
  --out_dir "${CKPT_DIR}/u${UNITS}"
