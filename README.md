# NV-Memory Centric Liquid Neural Network Accelerator for Reflexive Robotic Control

**Yuya Yamamoto, Naoko Misawa, Chihiro Matsui, Ken Takeuchi**
東京大学 大学院工学系研究科 電気系工学専攻 竹内研究室

*2026 IEEE 8th International Conference on Artificial Intelligence Circuits and Systems (AICAS 2026)*, pp. 255–259, Ha Long, Vietnam

[📄 論文（IEEE Xplore）](https://ieeexplore.ieee.org/document/11762084) ・ [DOI: 10.1109/AICAS69579.2026.11762084](https://doi.org/10.1109/AICAS69579.2026.11762084) ・ [ポートフォリオ](https://yuuharu11.github.io/portfolio/)

---

AICAS 2026 で発表した上記論文の実験コードです。

## 概要

ロボットのリアルタイム制御、特に反射的な低レベル制御に向けて、不揮発性メモリ（NV-Memory）を中心とした Liquid Neural Network（LNN）の推論アクセラレータを提案しました。

このリポジトリでは、アクセラレータ上での推論をソフトウェアで模擬して、ハードウェアの制約が制御性能に与える影響を評価します。

1. **模倣学習**：robosuite / robomimic のロボット操作タスクで、NCP（LTC セル）ポリシーを Behavioral Cloning により学習する。
2. **演算ブロックごとの量子化**：CAM、LUT、CiM weight、SRAM、ReRAM、ADC、DAC のビット幅を個別に設定し、量子化しながら推論する。
3. **デバイス誤差の注入**：ReRAM CiM を想定して、Gaussian 誤差と shift 誤差を重みに加える。
4. **モデル規模との関係**：64 / 128 / 256 ユニットで、成功率とメモリ容量のトレードオフを比較する。

## 主な結果

robosuite Lift タスクで評価しました（1 モデルあたり 100 rollouts、horizon 400）。成功率は、各条件で成功率の高い 10 モデルの平均（top-10 mean）です。

| Units | FP（非量子化） | 提案量子化構成 | 差 |
|---:|---:|---:|---:|
| 64 | 98.5% | 95.6% | −2.9 pp |
| 128 | 99.0% | 99.3% | +0.3 pp |
| 256 | 99.5% | 98.1% | −1.4 pp |

提案量子化構成のビット幅は次のとおりです。

| Weight | LUT | CAM | DAC | ADC | SRAM | ReRAM |
|---:|---:|---:|---:|---:|---:|---:|
| 6 | 6 | 6 | 6 | 8 | 8 | 8 |

評価条件、ビット幅を選んだ理由、旧構成との比較、感度分析での「256-unit で 98.8%」という値の位置づけは、[`docs/EXPERIMENTS.md`](docs/EXPERIMENTS.md) にまとめています。

## 論文とコードの対応

| 論文の内容 | コード |
|---|---|
| LTC / NCP ポリシー | [`robomimic/robomimic/models/lnn/`](robomimic/robomimic/models/lnn/) |
| 演算ブロックごとの量子化と ReRAM 誤差（CAM → LUT → DAC → CiM → ADC） | [`robomimic/robomimic/models/lnn/cells/ltc_cell.py`](robomimic/robomimic/models/lnn/cells/ltc_cell.py) |
| BC-LNN の学習 | [`robomimic/robomimic/algo/bc.py`](robomimic/robomimic/algo/bc.py)（`BC_LNN`） |
| キャリブレーション、量子化と誤差の設定、ロールアウト評価 | [`robomimic/robomimic/scripts/run_trained_agent.py`](robomimic/robomimic/scripts/run_trained_agent.py) |
| 実験の再現手順 | [`reproduce/`](reproduce/) |
| 研究時の評価結果（生データ） | [`paper_results/`](paper_results/) |
| 結果の集計と図の作成（研究時の notebook） | [`robomimic/myscript/ipynb/`](robomimic/myscript/ipynb/) |

## リポジトリ構成

```text
.
├── README.md
├── INSTALL.md                 # 環境構築
├── docs/
│   └── EXPERIMENTS.md         # 実験条件、結果、再現上の注意
├── reproduce/                 # 論文の実験を再現するスクリプト
│   ├── config.sh              # パス、評価条件、ビット幅の設定
│   ├── train.sh               # 学習とチェックポイントの選択
│   ├── eval.sh                # FP / 提案構成 / 誤差注入 / 感度分析の評価
│   ├── summarize.py           # 結果の表を作成
│   └── configs/               # NCP の学習設定（論文のチェックポイントから書き出したもの）
├── paper_results/             # 研究時の評価 CSV（アーカイブ）と集計
├── robomimic/                 # メイン実装（robomimic を拡張）
│   ├── robomimic/
│   │   ├── algo/              # BC-LNN
│   │   ├── models/lnn/        # LTC / CfC / NCP と量子化の実装
│   │   └── scripts/           # 学習・評価のエントリポイント
│   └── myscript/              # 研究時に使った実行スクリプトと notebook
├── robosuite/                 # サブモジュール（ARISE-Initiative/robosuite v1.5.1）
└── liquid_time-constant_networks/   # 初期検証用の独立実装
```

## セットアップ

実験は NVIDIA GPU を搭載した Linux 環境（Python 3.10、MuJoCo の headless rendering）で行いました。詳しくは [`INSTALL.md`](INSTALL.md) を参照してください。

```bash
git clone --recursive https://github.com/yuuharu11/nvm-lnn-accelerator.git
cd nvm-lnn-accelerator

conda create -n lnn-control python=3.10
conda activate lnn-control
pip install -r requirements.txt
pip install -e ./robosuite
pip install -e ./robomimic

python robomimic/robomimic/scripts/download_datasets.py \
  --download_dir datasets --tasks lift --dataset_types ph --hdf5_types low_dim
```

## 実験の再現

学習済みモデルはリポジトリに含まれていません。各ユニット数（`64` / `128` / `256`）について、次の順に実行します。結果は `results/` に保存されます。

```bash
# 1. 学習（20 seeds）と、seed ごとの最良チェックポイントの選択
bash reproduce/train.sh 128

# 2. 評価
bash reproduce/eval.sh 128 fp          # 非量子化
bash reproduce/eval.sh 128 proposed    # 提案量子化構成
bash reproduce/eval.sh 128 gaussian    # 提案構成 + ReRAM の Gaussian 誤差
bash reproduce/eval.sh 128 shift       # 提案構成 + ReRAM の shift 誤差
bash reproduce/eval.sh 128 sweep cam   # 単一ブロックの感度分析（weight / lut / cam / sram / rram）

# 3. 集計（top-10 mean ± std の表を出力）
python reproduce/summarize.py
```

学習には NCP の設定ファイル（[`reproduce/configs/lift_ncp_u*.json`](reproduce/configs/)）を使います。論文のチェックポイントに保存されていた設定を書き出したものです。

量子化する評価では、本番の rollout の前に非量子化で 1 rollout 走らせて量子化レンジを決め（キャリブレーション）、結果をチェックポイントごとの JSON に保存します。2 回目以降の評価では、この JSON を再利用します。ビット幅や評価条件は [`reproduce/config.sh`](reproduce/config.sh) で変更できます。

量子化は、評価スクリプトの引数で演算ブロックごとに指定します。

| 引数 | 対象 |
|---|---|
| `--CAM_quantization` | CAM 入力（ニューロン状態） |
| `--LUT_quantization` | LUT 出力 |
| `--DAC_quantization` | DA 変換（LUT 出力 → クロスバー） |
| `--weight_quantization` | CiM weight |
| `--ADC_quantization` | AD 変換（積和出力） |
| `--digital_SRAM_quantization` | SRAM buffer |
| `--digital_RRAM_quantization` | ReRAM 格納値 |
| `--gaussian` / `--shift` / `--cell_bits` | ReRAM 誤差の大きさと、セルあたりのビット数 |

研究時に実際に使ったスクリプトは [`robomimic/myscript/`](robomimic/myscript/) に残しています。これらには研究環境の絶対パス（`/work/...`）が含まれます。

## 結果を読むときの注意

- 成功率は、100 rollouts の評価をモデルごとに行い、成功率の高い 10 件を平均した値です。
- 256-unit の 98.8% は単一ブロックの量子化感度分析での値で、全ブロックを同時に量子化した提案構成の値ではありません。
- チェックポイント、rollout seed、キャリブレーション、標準化方式が異なる実験の値は、直接比較できません。

## 関連発表

- 山本 湧也, 三澤 奈央子, 松井 千尋, 竹内 健, 「不揮発性メモリを中心としたハードウェアによるLiquid Neural Networkベースのリアルタイムロボット制御の高速化」, デザインガイア2026, 2026年12月.

## 引用

このコードを利用した場合は、次の論文を引用してください。

```bibtex
@inproceedings{yamamoto2026nvmemory,
  title     = {{NV}-Memory Centric Liquid Neural Network Accelerator for Reflexive Robotic Control},
  author    = {Yamamoto, Yuya and Misawa, Naoko and Matsui, Chihiro and Takeuchi, Ken},
  booktitle = {2026 IEEE 8th International Conference on Artificial Intelligence Circuits and Systems (AICAS)},
  pages     = {255--259},
  year      = {2026},
  doi       = {10.1109/AICAS69579.2026.11762084}
}
```

## 謝辞・ライセンス

このコードは次のプロジェクトをもとにしています。

- [robomimic](https://github.com/ARISE-Initiative/robomimic)（Mandlekar et al., CoRL 2021）
- [robosuite](https://github.com/ARISE-Initiative/robosuite)（Zhu et al., 2020）
- [ncps](https://github.com/mlech26l/ncps) / Liquid Time-constant Networks（Hasani et al., AAAI 2021）

各サブプロジェクト由来のコードには、それぞれのライセンスが適用されます。robomimic 由来の部分は [`robomimic/LICENSE`](robomimic/LICENSE) を参照してください。
