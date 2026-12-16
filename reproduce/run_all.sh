#!/bin/bash
# Run the whole pipeline: train -> evaluate -> summarize.
#
#   bash reproduce/run_all.sh [units ...]        # default: 64 128 256
#
# Environment variables (in addition to those in config.sh):
#   TRAIN_JOBS   training runs in parallel (default 4; one GPU is enough)
#   MODES        evaluation modes (default "fp proposed"); add "gaussian shift"
#                or "sweep:cam sweep:lut ..." for the error / sensitivity studies
#   SKIP_TRAIN=1 evaluate checkpoints already in ${CKPT_DIR}/u<units>/
#
# Every step can be resumed: finished training seeds and evaluated checkpoints
# are skipped when the script is run again with the same OUT_ROOT.
set -euo pipefail
source "$(dirname "$0")/config.sh"
HERE="$(cd "$(dirname "$0")" && pwd)"

UNITS_LIST="${*:-64 128 256}"
TRAIN_JOBS="${TRAIN_JOBS:-4}"
MODES="${MODES:-fp proposed}"
for u in ${UNITS_LIST}; do check_units "$u"; done

log() { echo "[$(date '+%F %T')] $*"; }
mkdir -p "${OUT_ROOT}/logs"

# ---- 1. Training: one process per (units, seed), TRAIN_JOBS at a time -------------
if [[ "${SKIP_TRAIN:-0}" != 1 ]]; then
  log "training units=(${UNITS_LIST}) seeds=(${TRAIN_SEEDS}) jobs=${TRAIN_JOBS}"
  for u in ${UNITS_LIST}; do
    for s in ${TRAIN_SEEDS}; do echo "$u $s"; done
  done | xargs -P "${TRAIN_JOBS}" -L 1 bash -c '
    TRAIN_SEEDS="$1" bash "'"${HERE}"'/train.sh" "$0" \
      > "'"${OUT_ROOT}"'/logs/train_u$0_seed$1.log" 2>&1 \
      && echo "  done u$0 seed$1" || { echo "  FAILED u$0 seed$1 (see logs/train_u$0_seed$1.log)"; exit 255; }'
  for u in ${UNITS_LIST}; do
    "$PY" "${HERE}/collect_checkpoints.py" --train_dir "${TRAIN_DIR}/u${u}" --out_dir "${CKPT_DIR}/u${u}"
  done
fi

# ---- 2. Evaluation ----------------------------------------------------------------
# Per unit size, fp runs alongside the quantized modes. The quantized modes share
# one calibration JSON per checkpoint, so they run one after another.
log "evaluation units=(${UNITS_LIST}) modes=(${MODES})"
pids=()
for u in ${UNITS_LIST}; do
  quant_modes=()
  for m in ${MODES}; do
    if [[ "$m" == fp ]]; then
      bash "${HERE}/eval.sh" "$u" fp > "${OUT_ROOT}/logs/eval_u${u}_fp.log" 2>&1 &
      pids+=($!)
    else
      quant_modes+=("$m")
    fi
  done
  if (( ${#quant_modes[@]} )); then
    (
      for m in "${quant_modes[@]}"; do
        # "sweep:cam" -> eval.sh <u> sweep cam
        bash "${HERE}/eval.sh" "$u" ${m/:/ } > "${OUT_ROOT}/logs/eval_u${u}_${m/:/_}.log" 2>&1
      done
    ) &
    pids+=($!)
  fi
done
status=0
for p in "${pids[@]}"; do wait "$p" || status=1; done
(( status == 0 )) || { log "some evaluations failed; see ${OUT_ROOT}/logs/eval_*.log"; exit 1; }

# ---- 3. Summary ---------------------------------------------------------------------
log "summary"
"$PY" "${HERE}/summarize.py" --csv_dir "${CSV_DIR}" | tee "${OUT_ROOT}/summary.md"
log "all done; results in ${OUT_ROOT}"
