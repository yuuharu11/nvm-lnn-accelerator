#!/bin/bash
# Step 2: evaluate the selected checkpoints in simulation.
#
#   bash reproduce/eval.sh <units> <mode> [block]
#
# modes
#   fp        no quantization (baseline)
#   proposed  all blocks at the proposed bit widths (config.sh)
#   gaussian  proposed bit widths + Gaussian ReRAM weight error (ERROR_LEVELS)
#   shift     proposed bit widths + shift ReRAM weight error (ERROR_LEVELS)
#   sweep     one block at SWEEP_BITS, all other blocks unquantized (FP),
#             as in the paper's single-block sensitivity study
#             block: weight | lut | cam | sram | rram
#
# Each mode appends one row per checkpoint to CSV files under ${CSV_DIR};
# summarize.py turns them into the tables in the README.
set -euo pipefail
source "$(dirname "$0")/config.sh"

UNITS="${1:?usage: eval.sh <units> <mode> [block]}"
MODE="${2:?usage: eval.sh <units> <mode> [block]}"
BLOCK="${3:-}"
check_units "$UNITS"

shopt -s nullglob
CKPTS=("${CKPT_DIR}/u${UNITS}"/seed*.pth)
if (( ${#CKPTS[@]} == 0 )); then
  echo "No checkpoints in ${CKPT_DIR}/u${UNITS}. Run reproduce/train.sh ${UNITS} first," >&2
  echo "or place existing checkpoints there as seed<N>.pth." >&2
  exit 1
fi

# run_one <ckpt> <csv> <run name> [extra args...]
run_one() {
  local ckpt="$1" csv="$2" name="$3"
  shift 3
  # Resume support: skip runs whose row is already in the CSV.
  if [[ -f "$csv" ]] && grep -q "^${name}," "$csv"; then
    echo "[skip] ${name} already in ${csv}"
    return 0
  fi
  "$PY" "$EVAL_PY" \
    --agent "$ckpt" \
    --n_rollouts "$N_ROLLOUTS" \
    --horizon "$HORIZON" \
    --seed "$ROLLOUT_SEED" \
    --name "$name" \
    --csv_path "$csv" \
    "$@"
}

# Quantization flags; arguments override single blocks, e.g. quant_args weight=4
quant_args() {
  local w="$BITS_WEIGHT" lut="$BITS_LUT" cam="$BITS_CAM" dac="$BITS_DAC" \
        adc="$BITS_ADC" sram="$BITS_SRAM" rram="$BITS_RRAM"
  for kv in "$@"; do
    case "${kv%%=*}" in
      weight) w="${kv#*=}" ;;
      lut) lut="${kv#*=}" ;;
      cam) cam="${kv#*=}" ;;
      dac) dac="${kv#*=}" ;;
      adc) adc="${kv#*=}" ;;
      sram) sram="${kv#*=}" ;;
      rram) rram="${kv#*=}" ;;
      *) echo "quant_args: unknown key '${kv%%=*}'" >&2; return 1 ;;
    esac
  done
  echo --weight_quantization "$w" --LUT_quantization "$lut" --CAM_quantization "$cam" \
       --DAC_quantization "$dac" --ADC_quantization "$adc" \
       --digital_SRAM_quantization "$sram" --digital_RRAM_quantization "$rram"
}

calib_args() {
  local ckpt="$1"
  echo --calibration_times "$CALIB_TIMES" \
       --calibration_percentile "$CALIB_PERCENTILE" \
       --calibration_path "${CALIB_DIR}/u${UNITS}/$(basename "${ckpt%.pth}").json"
}

case "$MODE" in
  fp)
    for ckpt in "${CKPTS[@]}"; do
      run_one "$ckpt" "${CSV_DIR}/fp/u${UNITS}.csv" "u${UNITS}_$(basename "${ckpt%.pth}")"
    done
    ;;
  proposed)
    for ckpt in "${CKPTS[@]}"; do
      # shellcheck disable=SC2046
      run_one "$ckpt" "${CSV_DIR}/proposed/u${UNITS}.csv" "u${UNITS}_$(basename "${ckpt%.pth}")" \
        $(calib_args "$ckpt") $(quant_args)
    done
    ;;
  gaussian|shift)
    for level in ${ERROR_LEVELS}; do
      for ckpt in "${CKPTS[@]}"; do
        # shellcheck disable=SC2046
        run_one "$ckpt" "${CSV_DIR}/${MODE}/u${UNITS}/${MODE}${level}.csv" \
          "u${UNITS}_$(basename "${ckpt%.pth}")_${MODE}${level}" \
          $(calib_args "$ckpt") $(quant_args) \
          "--${MODE}" "$level" --cell_bits "$CELL_BITS"
      done
    done
    ;;
  sweep)
    case "$BLOCK" in
      weight|lut|cam|sram|rram) ;;
      *) echo "sweep needs a block: weight | lut | cam | sram | rram" >&2; exit 2 ;;
    esac
    declare -A SWEEP_FLAG=(
      [weight]=weight_quantization [lut]=LUT_quantization [cam]=CAM_quantization
      [sram]=digital_SRAM_quantization [rram]=digital_RRAM_quantization
    )
    for bits in ${SWEEP_BITS}; do
      for ckpt in "${CKPTS[@]}"; do
        # shellcheck disable=SC2046
        run_one "$ckpt" "${CSV_DIR}/sweep/${BLOCK}/u${UNITS}/${bits}bit.csv" \
          "u${UNITS}_$(basename "${ckpt%.pth}")_${BLOCK}${bits}" \
          $(calib_args "$ckpt") \
          "--${SWEEP_FLAG[$BLOCK]}" "$bits"
      done
    done
    ;;
  *)
    echo "unknown mode '${MODE}' (fp | proposed | gaussian | shift | sweep)" >&2
    exit 2
    ;;
esac
echo "Done: units=${UNITS} mode=${MODE} ${BLOCK}"
