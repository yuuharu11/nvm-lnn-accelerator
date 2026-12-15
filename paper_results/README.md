# 評価結果（生データ）

研究中に実行した評価の生データ（CSV）である。

- `raw/`：評価 CSV。1 行が 1 チェックポイントの評価（100 rollouts、horizon 400）。
- `summary.csv`：各 CSV の top-10 mean と標準偏差。`python paper_results/summarize_archive.py` で再生成できる（標準ライブラリのみで動作する）。

## 共通の条件

- タスク：robosuite Lift（proficient-human、low_dim）
- モデル：NCP（LTC セル）、64 / 128 / 256 ユニット。各ユニット数 20 seeds。チェックポイントは各 seed の学習中に rollout 成功率が最も高かったもの
- 評価：1 チェックポイントあたり 100 rollouts、horizon 400
- キャリブレーション：量子化する評価では、非量子化の rollout で量子化レンジを決める（99.9 パーセンタイルでクリップ）
- 集計：各 CSV で成功率の高い 10 行の平均（top-10 mean）と標本標準偏差

## フォルダと評価条件

ビット幅は `W`（CiM weight）/ `LUT` / `CAM` / `ADC` / `DAC` / `SRAM` / `ReRAM` の順。「—」はそのブロックを量子化していない（FP）ことを示す。

### 非量子化 + ReRAM 誤差

| フォルダ | 量子化 | 誤差 |
|---|---|---|
| `error/gaussian/unit{64,128,256}/` | なし | Gaussian 0.00–0.10 |
| `error/shift/u{64,128,256}/` | なし | shift 0.00–0.09 |
| `error/shift/unit{64,128,256}/` | なし | shift 0.005–0.045 |

`error/gaussian/unit*/gaussian0.0.csv` は誤差なし・量子化なしの評価で、論文の FP（非量子化）の値に対応する。

### 単一ブロックの量子化感度分析

| フォルダ | 量子化するブロック | ほかのブロック |
|---|---|---|
| `quantize/CAM/unit*/{1..8}bit.csv` | CAM | FP |
| `quantize/LUT/unit*/{1..8}bit.csv` | LUT | FP |
| `quantize/Weight/unit*/{2..8}bit.csv` | CiM weight | FP |
| `quantize/SRAM/unit*/{2..8}bit.csv` | SRAM | FP |
| `quantize/RRAM/unit*/{2..8}bit.csv` | デジタル ReRAM | FP |

キャリブレーションは 3 回である。

### 全ブロックの同時量子化

| フォルダ | W / LUT / CAM / ADC / DAC / SRAM / ReRAM |
|---|---|
| `quantize/all-8bit/` | 8 / 8 / 8 / 8 / 8 / 8 / 8 |
| `quantize/proposal/5-4-5/` | 5 / 4 / 5 / 5 / 8 / 8 / 8 |
| `quantize/proposal/6-5-6/` | 6 / 5 / 6 / 5 / 8 / 8 / 8 |
| `quantize/proposal/unit*.csv` | 予備実験 |

### 同時量子化 + ReRAM 誤差

| フォルダ | W / LUT / CAM / ADC / DAC / SRAM / ReRAM | ReRAM セルのビット数 |
|---|---|---|
| `error/proposal/gaussian/unit*/`、`error/proposal/shift/u*/` | 6 / 5 / 6 / 5 / 8 / 8 / 8 | 指定なし |
| `error/proposal/2bit/` | 6 / 5 / 6 / 8 / 5 / 8 / 8 | 2 |
| `error/proposal/3bit/` | 6 / 5 / 6 / 8 / 5 / 8 / 8 | 3 |
| `error/proposal/6bit/` | 6 / 5 / 6 / 8 / 5 / 8 / 8 | 6 |
| `error/proposal/2bit-old/`、`error/proposal/shift/gaussian/` | 予備実験 | — |

キャリブレーションは 3 回である。誤差 0.00 の CSV は、同じ量子化構成の誤差なしの評価である。
