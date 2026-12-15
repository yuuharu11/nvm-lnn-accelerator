# 実験条件と結果

論文の実験の評価条件と結果をまとめる。評価の生データ（CSV）は [`paper_results/`](../paper_results/) にある。

## 評価条件

- タスク：robosuite Lift（proficient-human、low_dim）
- モデル：NCP（LTC セル）、64 / 128 / 256 ユニット、各 20 seeds
- 評価：1 モデルあたり 100 rollouts、horizon 400、rollout seed 0
- 成功率：各条件で成功率の高い 10 モデルの平均（top-10 mean）と標本標準偏差

## 提案量子化構成

| Block | Bits | 量子化する値 |
|---|---:|---|
| Weight / CiM | 6 | ReRAM クロスバーの重み |
| LUT | 6 | sigmoid LUT の出力 |
| CAM | 6 | ニューロン状態（CAM の検索キー） |
| DAC | 6 | LUT 出力をクロスバーへ入力する値 |
| ADC | 8 | クロスバーの積和出力 |
| SRAM | 8 | 状態バッファ |
| ReRAM | 8 | デジタル ReRAM に格納するパラメータ |

DAC は 6-bit の LUT 出力をそのままクロスバーに入力するため、LUT / CAM と同じ 6-bit にそろえている。ADC は積和の結果を 8-bit の SRAM / ReRAM 側へ戻すため、8-bit とする（実装：[`ltc_cell.py`](../robomimic/robomimic/models/lnn/cells/ltc_cell.py)）。

量子化レンジは、評価の前に非量子化で 1 rollout 走らせて決める（キャリブレーション）。

- calibration rollouts：1
- clipping percentile：99.9
- ReRAM セルあたりのビット数：3

[`reproduce/config.sh`](../reproduce/config.sh) の既定値はこの条件に合わせている。

## 結果

| Units | FP（非量子化） | 提案量子化構成 | 差 |
|---:|---:|---:|---:|
| 64 | 98.5 ± 1.08% | 95.6% | −2.9 pp |
| 128 | 99.0 ± 0.82% | 99.3% | +0.3 pp |
| 256 | 99.5 ± 0.53% | 98.1% | −1.4 pp |

## 単一ブロックの量子化感度分析

演算ブロックを 1 つずつ 2–8 bit で量子化し（ほかのブロックは非量子化）、成功率への影響を調べた。`reproduce/eval.sh <units> sweep <block>` で同じ条件で評価できる。

256 ユニットでは、次の各条件で 98.8% であった。

| Sweep target | Bits |
|---|---:|
| CAM | 8 |
| LUT | 4 |
| Weight | 6 |
| SRAM | 8 |

この値は単一ブロックの感度分析の結果であり、全ブロックを同時に量子化した提案構成の値（98.1%）とは異なる。

## 量子化結果の可視化

[`robomimic/myscript/ipynb/quantization.ipynb`](../robomimic/myscript/ipynb/quantization.ipynb) は、感度分析の成功率と、FP32・INT8・提案方式の推定メモリ容量を同じ図に描く。図中の `Red. vs INT8 (%)` は `提案方式のサイズ / INT8 のサイズ × 100` である（76% なら INT8 の 76% のサイズ）。
