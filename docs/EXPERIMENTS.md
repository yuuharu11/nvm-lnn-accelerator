# 実験結果と再現条件

本書では、実験スクリプトとJupyter notebookの出力をもとに、評価条件と代表的な結果を整理する。研究時の評価CSVは[`paper_results/`](../paper_results/)に収録しており、各値がどの生データと一致するかを[`paper_results/README.md`](../paper_results/README.md#論文の数値との対応)にまとめている。

## 評価指標

- タスク：主にrobosuite Lift
- 1モデルあたりの評価：100 rollouts
- horizon：400
- 成功率：成功rollout数 / 全rollout数
- notebookの代表値：CSV中の`success_rate`上位10行の平均
- ばらつき：同じ上位10行の標本標準偏差

上位10行による集計は、全seedの単純平均とは異なる。論文や報告書では「top-10 mean」と明記する。

## 非量子化NCPの基準値

`robomimic/myscript/ipynb/base.ipynb`の保存出力。研究時の生データ（[`paper_results/raw/error/gaussian/unit*/gaussian0.0.csv`](../paper_results/raw/error/gaussian/)）から計算した値とも一致する。

| Units | Task success rate | Standard deviation |
|---:|---:|---:|
| 64 | 98.5% | 1.08 pp |
| 128 | 99.0% | 0.82 pp |
| 256 | 99.5% | 0.53 pp |

## 現行の提案量子化構成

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

> 以前の `lift_all_quantize_u{64,128,256}.sh` は ADC=6 / DAC=8 になっていたが、下表の値を出した誤差注入スクリプト（ADC=8 / DAC=6）と食い違っていたため、ADC=8 / DAC=6 に修正した。ADC=6 / DAC=8 で実行した結果は、どの notebook でも集計されていない。

下表の値を出した誤差注入スクリプト（`noise-injection/gaussian/`）の条件：

- calibration rollouts：1（`calibration_times 1`）
- clipping percentile：99.9
- ReRAM セルあたりのビット数：3（`cell_bits 3`）
- rollouts：100、horizon：400、rollout seed：0

`reproduce/config.sh` の既定値はこの条件に合わせている。

## 提案構成の保存済み成功率

`robomimic/myscript/ipynb/error_injection_proposal.ipynb`のGaussian error `0.00`に保存された値：

| Units | Quantized success | Non-quantized reference | Difference |
|---:|---:|---:|---:|
| 64 | 95.6% | 98.5% | -2.9 pp |
| 128 | 99.3% | 99.0% | +0.3 pp |
| 256 | 98.1% | 99.5% | -1.4 pp |
| Mean | 97.7% | 99.0% | -1.3 pp |

この表は保存済みの代表値を並べた概要である。量子化による差分を厳密に測定する場合は、rollout seed、データセット、チェックポイント、キャリブレーションログを固定して評価する。

shift error系列の`0.00`では、128-unitが98.5%、256-unitが97.9%である。Gaussian系列とは別の評価系列として扱い、系列間を比較するときは実験条件を統一する。

## 提案構成の再評価

上表の提案構成の値は評価CSVが残っていないため、このリポジトリの`reproduce/`で再評価した。実行したコマンドは次のとおり（2026年12月、H100 1枚）。

```bash
SKIP_TRAIN=1 bash reproduce/run_all.sh 64 128 256
```

チェックポイントは研究環境の`robomimic/trained_models/lift/u{64,128,256}/`に残っていた各seedの最良エポック（20 seeds）である。論文の提案構成の評価に使った`trained_models/LNN/`とは保存先が異なり、同一のファイルかどうかは確認できない。

| Setting | u64 | u128 | u256 |
|---|---:|---:|---:|
| FP（再評価） | 98.5 ± 0.7 | 99.2 ± 0.4 | 99.3 ± 0.7 |
| FP（論文） | 98.5 | 99.0 | 99.5 |
| 提案構成（再評価） | 98.0 ± 1.4 | 99.3 ± 0.9 | 98.0 ± 0.9 |
| 提案構成（論文） | 95.6 | 99.3 | 98.1 |

値はtop-10 mean ± 標本標準偏差（%）。各チェックポイント100 rollouts、horizon 400、rollout seed 0。

- FPは論文の値と0.5 pp以内で一致する。
- 提案構成は、u128とu256が論文の値と0.1 pp以内で一致する。u64は論文より2.4 pp高い。チェックポイントの違い（上記）またはキャリブレーションの違いによると考えられるが、元の評価データがないため特定できない。
- u256では、20 checkpointのうち4つ（seed 4、8、16、20）が提案構成で大きく崩れた（成功率0–33%）。FPではいずれも95%以上である。キャリブレーションで得たレンジ（状態、分子、分母）にほかのseedとの目立った違いはなく、原因は調べていない。top-10 meanはこれらを含まないが、全20 checkpointの平均は下がる。
- キャリブレーションは、非量子化の1 rolloutのうち約1%のステップを乱数で選んで記録する（[`ltc_cell.py`](../robomimic/robomimic/models/lnn/cells/ltc_cell.py)）。乱数は`run_trained_agent.py`の`--seed`で固定されるため、同じseedなら同じレンジになるが、seedを変えると量子化レンジも変わる。

実行時間は、FPと提案構成の評価（3ユニット × 20 checkpoint × 2条件）で約11.5時間であった。ゼロからの学習を同じGPUで並行して実行していたため、単独で実行すればこれより短くなる。

### ゼロからの再現（64ユニット）

（実行中。完了後に追記する。）

## 「256-unitで98.8%」の意味

98.8%という値は過去コミット`bc7e6a5`（2026-01-18）の`quantization.ipynb`に存在する。ただし、これは全ブロックを同時に量子化した提案構成の結果ではなく、ブロックを一つずつsweepした感度分析の結果である。

256-unitで次の条件が98.8%となっている。生データは[`paper_results/raw/quantize/`](../paper_results/raw/quantize/)にあり、値も一致する。

| Sweep target | Bits | Other blocks |
|---|---:|---|
| CAM | 8 | FP（量子化なし） |
| LUT | 4 | FP（量子化なし） |
| Weight | 6 | FP（量子化なし） |
| SRAM | 8 | FP（量子化なし） |

感度分析のスクリプトは、対象のブロックの量子化引数だけを渡している。ほかのブロックは8-bitではなく、量子化されていない。`reproduce/eval.sh <units> sweep <block>`も同じ条件で評価する。

なお、同じ時期の全ブロック同時量子化（W6 / LUT5 / CAM6 / ADC5 / DAC8 / SRAM8 / ReRAM8、[`paper_results/raw/quantize/proposal/6-5-6/`](../paper_results/raw/quantize/proposal/6-5-6/)）でも、256-unitは98.8%（128-unit 99.2%、64-unit 96.3%）である。これは論文の提案構成（6-6-6、ADC8 / DAC6）とは別の構成である。

後続コミット`ee1d849`ではCAM 5-bitでも98.8%が保存されている。実験入力が更新されているため、コミットをまたいだ値は直接比較しない。

推奨表現：

> The 256-unit model achieved a 98.8% task success rate in a single-block quantization sensitivity study. Under the jointly quantized proposed configuration, the saved zero-error evaluation yielded 98.1%.

## 旧提案構成

過去コミット`bc7e6a5`の全量子化スクリプトは次の`5-4-5`構成であった。

| Block | Bits |
|---|---:|
| Weight | 5 |
| LUT | 4 |
| CAM | 5 |
| ADC | 5 |
| SRAM / ReRAM / DAC | 8 |

同コミットの保存済みtop-10 mean。生データ（[`paper_results/raw/quantize/proposal/5-4-5/`](../paper_results/raw/quantize/proposal/5-4-5/)）とも一致する。

| Units | Success rate |
|---:|---:|
| 64 | 94.1% |
| 128 | 97.3% |
| 256 | 94.2% |

現行実験では、旧`5-4-5`構成より高いビット幅を使用する`6-6-6`構成を採用している。

## 実験系列間の主な相違

| Item | 旧系列 | 現行系列 |
|---|---|---|
| Model directory | `trained_models/lift/u*` | `trained_models/LNN/u*` |
| Calibration | 通常版 | `LNN_standardization` |
| Joint quantization | `5-4-5` | `6-6-6` |
| Example rollout seed | 0 | 0または1（unit別スクリプト依存） |

成功率の差を量子化だけの効果として扱うには、同じcheckpoint、rollout seed、calibration logで非量子化と量子化を再評価する必要がある。

### `low_dim_v15_N.hdf5` について

研究時の評価スクリプトでは、`--dataset_path` にスクリプトごとに異なる `low_dim_v15_N.hdf5` を指定している。ただし、`run_trained_agent.py` の `--dataset_path` は**ロールアウトの軌跡を書き出す出力先**であり、評価の入力ではない（ファイルは `"w"` モードで開かれる）。番号が違うのは並列実行で上書きしないためであり、評価条件の違いではない。

この指定は、学習データと同じディレクトリに書き込むため、誤って `low_dim_v15.hdf5` を指定すると学習データを上書きしてしまう。`reproduce/eval.sh` では `--dataset_path` を指定しない。

## 量子化結果の可視化

`robomimic/myscript/ipynb/quantization.ipynb`は以下を行う。

1. CAM、LUT、Weight、SRAM、ReRAMを2–8 bitで個別sweep
2. 各CSVから成功率上位10行の平均と標準偏差を計算
3. FP32、標準INT8、提案方式の推定メモリ容量を計算
4. 成功率とINT8比メモリ容量を同一図に描画

`Red. vs INT8 (%)`は名前に反して「削減した割合」ではなく、コード上は`proposed size / INT8 size * 100`である。たとえば76%は「INT8の76%のサイズ」、すなわちメモリ削減率としては24%である。報告時にはこの違いに注意する。

## 再現性を改善するために保存すべきもの

今後の実験では、各runについて次をGit外のartifact storageに保存することを推奨する。

- commit hash
- dataset名とchecksum
- checkpoint名とchecksum
- 全CLI引数
- rollout seed
- calibration JSON
- 生のrollout結果CSV
- 集計方法と集計済みCSV
- 実行環境（Python、PyTorch、CUDA、MuJoCo、robosuite）

CSVには最低限、`model_id`、`training_seed`、`rollout_seed`、`success_rate`、各量子化bit、error条件を列として持たせる。これにより、実験後も各結果の条件を判別できる。
