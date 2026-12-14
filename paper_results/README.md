# 研究時の評価結果（アーカイブ）

研究中に実行した評価の生データ（CSV）です。研究用の GPU 環境に残っていたものを、そのまま収録しています。

- `raw/`：評価 CSV。1 行が 1 チェックポイントの評価（100 rollouts、horizon 400）です。
- `summary.csv`：各 CSV の top-10 mean と標準偏差です。`python paper_results/summarize_archive.py` で再生成できます（標準ライブラリだけで動きます）。

ここにあるのは **2026 年 1 月 10 日〜2 月 4 日** の評価です。論文の提案構成（6-6-6、2026 年 3〜4 月）の評価 CSV は、研究環境に残っていなかったため収録していません。詳しくは「[論文の数値との対応](#論文の数値との対応)」を参照してください。

## 共通の条件

- タスク：robosuite Lift（proficient-human、low_dim）
- モデル：NCP（LTC セル）、64 / 128 / 256 ユニット。各ユニット数 20 seeds。チェックポイントは各 seed の学習中に rollout 成功率が最も高かったもの
- 評価：1 チェックポイントあたり 100 rollouts、horizon 400
- キャリブレーション：量子化する評価では、非量子化の rollout で量子化レンジを決める（99.9 パーセンタイルでクリップ）
- 集計：各 CSV で成功率の高い 10 行の平均（top-10 mean）と標本標準偏差

いくつかの CSV は 20 行より多い、または少ない行を持ちます。途中で再実行した、または途中で止まった評価です。top-10 mean はそのまま計算しています。

## フォルダと評価条件

ビット幅は `W`（CiM weight）/ `LUT` / `CAM` / `ADC` / `DAC` / `SRAM` / `ReRAM` の順です。「—」はそのブロックを量子化していない（FP）ことを示します。条件は、各 CSV の作成日時と同じ時期にコミットされた評価スクリプトから確認しました。

### 非量子化 + ReRAM 誤差

| フォルダ | 量子化 | 誤差 | 期間 |
|---|---|---|---|
| `error/gaussian/unit{64,128,256}/` | なし | Gaussian 0.00–0.10 | 1/14–1/16 |
| `error/shift/u{64,128,256}/` | なし | shift 0.00–0.09 | 1/14–1/16 |
| `error/shift/unit{64,128,256}/` | なし | shift 0.005–0.045 | 1/14–1/15 |

`error/gaussian/unit*/gaussian0.0.csv` は誤差なし・量子化なしの評価で、README の FP（非量子化）の値はこれと一致します。

### 単一ブロックの量子化感度分析

| フォルダ | 量子化するブロック | ほかのブロック | 期間 |
|---|---|---|---|
| `quantize/CAM/unit*/{1..8}bit.csv` | CAM | FP | 1/15–1/17 |
| `quantize/LUT/unit*/{1..8}bit.csv` | LUT | FP | 1/15–1/16 |
| `quantize/Weight/unit*/{2..8}bit.csv` | CiM weight | FP | 1/15–1/17 |
| `quantize/SRAM/unit*/{2..8}bit.csv` | SRAM | FP | 1/15–1/16 |
| `quantize/RRAM/unit*/{2..8}bit.csv` | デジタル ReRAM | FP | 1/15–1/16 |

キャリブレーションは 3 回です。

### 全ブロックの同時量子化

| フォルダ | W / LUT / CAM / ADC / DAC / SRAM / ReRAM | 期間 |
|---|---|---|
| `quantize/all-8bit/` | 8 / 8 / 8 / 8 / 8 / 8 / 8 | 1/10 |
| `quantize/proposal/unit*.csv` | 初期の試行（スクリプトが残っておらず、ビット幅は不明） | 1/12 |
| `quantize/proposal/5-4-5/` | 5 / 4 / 5 / 5 / 8 / 8 / 8（旧提案構成） | 1/17 |
| `quantize/proposal/6-5-6/` | 6 / 5 / 6 / 5 / 8 / 8 / 8 | 1/18 |

研究環境でのフォルダ名は `6-5-6 (proposal)` でした。パスに空白を含めないように、`6-5-6` に変えています。

### 同時量子化 + ReRAM 誤差

| フォルダ | W / LUT / CAM / ADC / DAC / SRAM / ReRAM | ReRAM セルのビット数 | 期間 |
|---|---|---|---|
| `error/proposal/gaussian/unit*/`、`error/proposal/shift/u*/` | 6 / 5 / 6 / 5 / 8 / 8 / 8 | 指定なし | 1/19–1/22 |
| `error/proposal/2bit/` | 6 / 5 / 6 / 8 / 5 / 8 / 8 | 2 | 1/28–2/1 |
| `error/proposal/3bit/` | 6 / 5 / 6 / 8 / 5 / 8 / 8 | 3 | 1/31–2/4 |
| `error/proposal/6bit/` | 6 / 5 / 6 / 8 / 5 / 8 / 8 | 6 | 2/2–2/4 |
| `error/proposal/2bit-old/`、`error/proposal/shift/gaussian/` | 試行（条件の記録なし） | — | 1/27–1/28 |

キャリブレーションは 3 回です。誤差 0.00 の CSV は、同じ量子化構成の誤差なしの評価になっています。

## 論文の数値との対応

| 値 | 生データ | 状態 |
|---|---|---|
| FP（非量子化）：98.5 / 99.0 / 99.5% | `error/gaussian/unit*/gaussian0.0.csv` | **一致**（標準偏差 1.08 / 0.82 / 0.53 pp も一致） |
| 単一ブロック感度分析の 256-unit 98.8%（CAM 8 / LUT 4 / Weight 6 / SRAM 8 bit） | `quantize/{CAM,LUT,Weight,SRAM}/unit256/` | **一致** |
| 旧提案構成（5-4-5）：94.1 / 97.3 / 94.2% | `quantize/proposal/5-4-5/` | **一致** |
| 提案構成（6-6-6、ADC 8 / DAC 6）：95.6 / 99.3 / 98.1% | — | **生データなし**。notebook（`robomimic/myscript/ipynb/error_injection_proposal.ipynb`）の保存出力のみ |

提案構成（6-6-6）の値は、研究環境の `trained_models/LNN/` のチェックポイントと `LNN_standardization` のキャリブレーションで評価されました。これらと評価 CSV は残っていませんでした。このリポジトリで再評価した結果は [`docs/EXPERIMENTS.md`](../docs/EXPERIMENTS.md#提案構成の再評価) を参照してください。
