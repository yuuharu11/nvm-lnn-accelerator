# 実験結果と再現条件

この文書は、リポジトリ内に残るスクリプトとJupyter notebookの保存出力から確認できる実験条件を整理したものです。評価CSV、学習済みモデル、データセットはGit管理されていないため、数値の完全な再計算には別途アーティファクトが必要です。

## 評価指標

- タスク：主にrobosuite Lift
- 1モデルあたりの評価：100 rollouts
- horizon：400
- 成功率：成功rollout数 / 全rollout数
- notebookの代表値：CSV中の`success_rate`上位10行の平均
- ばらつき：同じ上位10行の標本標準偏差

上位10行による集計は、全seedの単純平均とは限りません。論文や報告書では「top-10 mean」であることを明記してください。

## 非量子化NCPの基準値

`robomimic/myscript/ipynb/base.ipynb`の保存出力：

| Units | Task success rate | Standard deviation |
|---:|---:|---:|
| 64 | 98.5% | 1.08 pp |
| 128 | 99.0% | 0.82 pp |
| 256 | 99.5% | 0.53 pp |

## 現行の提案量子化構成

`robomimic/myscript/eval/quantize/lift_all_quantize_u{64,128,256}.sh`に記録された設定：

| Block | Bits |
|---|---:|
| Weight / CiM | 6 |
| LUT | 6 |
| CAM | 6 |
| ADC | 6 |
| SRAM | 8 |
| ReRAM | 8 |
| DAC | 8 |

その他の主な条件：

- calibration runs：3
- clipping percentile：99.9
- rollouts：100
- horizon：400
- `LNN_standardization`用モデルおよびキャリブレーションログを使用

## 提案構成の保存済み成功率

`robomimic/myscript/ipynb/error_injection_proposal.ipynb`のGaussian error `0.00`に保存された値：

| Units | Quantized success | Non-quantized reference | Difference |
|---:|---:|---:|---:|
| 64 | 95.6% | 98.5% | -2.9 pp |
| 128 | 99.3% | 99.0% | +0.3 pp |
| 256 | 98.1% | 99.5% | -1.4 pp |
| Mean | 97.7% | 99.0% | -1.3 pp |

この比較には異なる評価スクリプト由来の値が含まれるため、差分は参考値です。特にrollout seed、データセット版、チェックポイント集合が完全に同一とは確認できません。

同じnotebook内でもshift error `0.00`の保存値は128-unitで98.5%、256-unitで97.9%となっています。これは実行時点または入力CSVが異なることを示します。最終報告には元CSVと実行条件を固定した再評価値を使用してください。

## 「256-unitで98.8%」の意味

98.8%という値は過去コミット`bc7e6a5`（2026-01-18）の`quantization.ipynb`に存在します。ただし、これは全ブロックを同時に量子化した提案構成の結果ではなく、ブロックを一つずつsweepした感度分析の結果です。

同コミットでは、256-unitで次の条件が98.8%になっています。

| Sweep target | Bits | Other blocks |
|---|---:|---|
| CAM | 8 | 原則8-bit |
| LUT | 4 | 原則8-bit |
| Weight | 6 | 原則8-bit |
| SRAM | 8 | 原則8-bit |

後続コミット`ee1d849`ではCAM 5-bitでも98.8%が保存されています。実験入力が更新されているため、コミットをまたいだ値は直接比較できません。

推奨表現：

> The 256-unit model achieved a 98.8% task success rate in a single-block quantization sensitivity study. Under the jointly quantized proposed configuration, the saved zero-error evaluation yielded 98.1%.

## 旧提案構成

過去コミット`bc7e6a5`の全量子化スクリプトは次の`5-4-5`構成でした。

| Block | Bits |
|---|---:|
| Weight | 5 |
| LUT | 4 |
| CAM | 5 |
| ADC | 5 |
| SRAM / ReRAM / DAC | 8 |

同コミットの保存済みtop-10 mean：

| Units | Success rate |
|---:|---:|
| 64 | 94.1% |
| 128 | 97.3% |
| 256 | 94.2% |

旧構成から現行`6-6-6`構成へ変更した理由は、README、notebook、コミットメッセージには明記されていません。

## 実験系列間の主な相違

| Item | 旧系列 | 現行系列 |
|---|---|---|
| Dataset example | `low_dim_v15_5.hdf5` | `low_dim_v15_8/9.hdf5` |
| Model directory | `trained_models/lift/u*` | `trained_models/LNN/u*` |
| Calibration | 通常版 | `LNN_standardization` |
| Joint quantization | `5-4-5` | `6-6-6` |
| Example rollout seed | 0 | 0または1（unit別スクリプト依存） |

成功率の差を量子化だけの効果として扱うには、同じdataset、checkpoint、rollout seed、calibration logで非量子化と量子化を再評価する必要があります。

## 量子化結果の可視化

`robomimic/myscript/ipynb/quantization.ipynb`は以下を行います。

1. CAM、LUT、Weight、SRAM、ReRAMを2–8 bitで個別sweep
2. 各CSVから成功率上位10行の平均と標準偏差を計算
3. FP32、標準INT8、提案方式の推定メモリ容量を計算
4. 成功率とINT8比メモリ容量を同一図に描画

`Red. vs INT8 (%)`は名前に反して「削減した割合」ではなく、コード上は`proposed size / INT8 size * 100`です。たとえば76%は「INT8の76%のサイズ」、すなわちメモリ削減率としては24%です。報告時にはこの違いに注意してください。

## 再現性を改善するために保存すべきもの

今後の実験では、各runについて次をGit外のartifact storageに保存することを推奨します。

- commit hash
- dataset名とchecksum
- checkpoint名とchecksum
- 全CLI引数
- rollout seed
- calibration JSON
- 生のrollout結果CSV
- 集計方法と集計済みCSV
- 実行環境（Python、PyTorch、CUDA、MuJoCo、robosuite）

CSVには最低限、`model_id`、`training_seed`、`rollout_seed`、`success_rate`、各量子化bit、error条件を列として持たせると、後から条件を判別できます。
