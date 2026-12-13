#!/bin/bash
# Shared settings for the reproduction scripts in this directory.
# Every value can be overridden from the environment, e.g.
#   OUT_ROOT=/data/nvm-lnn GPU_SEEDS="1 2 3" bash reproduce/train.sh 128

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PY="${PYTHON:-python}"
TRAIN_PY="${REPO_ROOT}/robomimic/robomimic/scripts/train.py"
EVAL_PY="${REPO_ROOT}/robomimic/robomimic/scripts/run_trained_agent.py"

# ---- Paths -----------------------------------------------------------------
# robomimic Lift (proficient-human, low_dim, v1.5) dataset
DATASET="${DATASET:-${REPO_ROOT}/datasets/lift/ph/low_dim_v15.hdf5}"
# Everything produced by the pipeline (checkpoints, calibration, CSVs)
OUT_ROOT="${OUT_ROOT:-${REPO_ROOT}/results}"
# Training configs exported from the original checkpoints (see configs/README.md)
CONFIG_DIR="${CONFIG_DIR:-${REPO_ROOT}/reproduce/configs}"

TRAIN_DIR="${OUT_ROOT}/train"        # raw robomimic training outputs
CKPT_DIR="${OUT_ROOT}/checkpoints"   # one selected checkpoint per training seed
CALIB_DIR="${OUT_ROOT}/calibration"  # clipping ranges, one JSON per checkpoint
CSV_DIR="${OUT_ROOT}/csv"            # evaluation results

# ---- Training ----------------------------------------------------------------
# The paper aggregates the 10 best models per network size, so train >= 10 seeds.
TRAIN_SEEDS="${TRAIN_SEEDS:-1 2 3 4 5 6 7 8 9 10}"

# ---- Evaluation (paper settings) -----------------------------------------------
N_ROLLOUTS="${N_ROLLOUTS:-100}"
HORIZON="${HORIZON:-400}"
ROLLOUT_SEED="${ROLLOUT_SEED:-0}"
CALIB_TIMES="${CALIB_TIMES:-1}"          # calibration rollouts per checkpoint
CALIB_PERCENTILE="${CALIB_PERCENTILE:-99.9}"
CELL_BITS="${CELL_BITS:-3}"              # bits stored per ReRAM cell (error injection)

# Proposed bit widths per hardware block
BITS_WEIGHT="${BITS_WEIGHT:-6}"   # CiM weight (ReRAM crossbar)
BITS_LUT="${BITS_LUT:-6}"         # sigmoid LUT output
BITS_CAM="${BITS_CAM:-6}"         # CAM search key (neuron state)
BITS_DAC="${BITS_DAC:-6}"         # LUT output -> crossbar input
BITS_ADC="${BITS_ADC:-8}"         # crossbar MAC output
BITS_SRAM="${BITS_SRAM:-8}"       # digital state buffer
BITS_RRAM="${BITS_RRAM:-8}"       # digital ReRAM-stored parameters

# Device-error levels swept in the paper figures
ERROR_LEVELS="${ERROR_LEVELS:-0.00 0.01 0.02 0.03 0.04 0.05 0.06 0.07 0.08}"
# Bit widths swept in the single-block sensitivity study
SWEEP_BITS="${SWEEP_BITS:-2 3 4 5 6 7 8}"

UNIT_CHOICES="64 128 256"

check_units() {
  local u="$1"
  for c in ${UNIT_CHOICES}; do [[ "$u" == "$c" ]] && return 0; done
  echo "units must be one of: ${UNIT_CHOICES} (got '${u}')" >&2
  exit 2
}
