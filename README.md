# Hardware-Aware Liquid Neural Policies

Liquid Neural Network（LNN）を用いたロボット模倣学習と、量子化・デバイス誤差に対する評価のための研究コードである。MuJoCo / robosuiteの操作タスクをrobomimic上で学習し、LTC / CfC / NCPポリシーの精度、モデル規模、ハードウェア制約下の頑健性を比較する。

## このリポジトリで扱うこと

- LNN（LTC / CfC / NCP）を用いた Behavioral Cloning
- Lift、Can、Square、Tool Hang、Transport の学習・ロールアウト評価
- CAM、LUT、CiM weight、SRAM、ReRAM、ADC、DAC の量子化
- ReRAM CiM を想定した Gaussian / shift error injection
- ニューロン数、成功率、メモリ容量の比較と可視化

研究の中心となる実装は[`robomimic/`](robomimic/)にある。`liquid_time-constant_networks/`は初期検証用の独立した実装である。

## リポジトリ構成

```text
.
├── README.md
├── INSTALL.md
├── docs/
│   └── EXPERIMENTS.md       # 実験条件、結果、解釈上の注意
├── requirements.txt
├── requirements_base.txt
├── robomimic/               # メインの学習・評価コード
│   ├── robomimic/
│   │   ├── algo/            # BC-LNN を含む学習アルゴリズム
│   │   ├── models/lnn/      # LTC / CfC / NCP と量子化実装
│   │   └── scripts/         # 学習、評価、データ処理
│   └── myscript/
│       ├── train/           # タスク別学習スクリプト
│       ├── eval/            # baseline、量子化、誤差注入
│       └── ipynb/           # 集計・可視化ノートブック
└── liquid_time-constant_networks/
    └── ...                  # 初期の LTC / NCP 実験コード
```

外部のrobosuiteソース、データセット、学習済みモデル、評価CSVはリポジトリに含まれない。実行時に別途用意し、各スクリプト内の`/work/...`パスを環境に合わせて変更する。

## クイックスタート

詳細は[`INSTALL.md`](INSTALL.md)を参照すること。

```bash
conda create -n lnn-control python=3.10
conda activate lnn-control
pip install -r requirements.txt
pip install -e ./robomimic
```

学習：

```bash
python robomimic/robomimic/scripts/train.py \
  --config robomimic/robomimic/exps/templates/bc.json
```

評価：

```bash
python robomimic/robomimic/scripts/run_trained_agent.py \
  --agent /path/to/model.pth \
  --dataset_path /path/to/dataset.hdf5 \
  --n_rollouts 100 \
  --horizon 400
```

上記はrobomimic自体の起動確認用である。LNN実験では、[`robomimic/myscript/train/`](robomimic/myscript/train/)のタスク別スクリプトが参照するNCP用JSONを実行環境に用意する。これらのスクリプトには研究環境由来の絶対パスが含まれるため、実行前にデータセットと設定ファイルのパスを変更する。

## 量子化実験

量子化はNCP / LTCセルの演算ブロックごとに指定できる。

| 引数 | 対象 |
|---|---|
| `--CAM_quantization` | CAM 入力 |
| `--LUT_quantization` | LUT 格納値 |
| `--weight_quantization` | CiM weight |
| `--digital_SRAM_quantization` | SRAM buffer |
| `--digital_RRAM_quantization` | ReRAM 格納値 |
| `--ADC_quantization` | AD 変換 |
| `--DAC_quantization` | DA 変換 |

現行の提案構成は、Weight / LUT / CAM / ADCが6-bit、SRAM / ReRAM / DACが8-bitである。評価スクリプトは[`robomimic/myscript/eval/quantize/`](robomimic/myscript/eval/quantize/)にある。

結果の定義、98.8%という値の位置づけ、旧実験との差は[`docs/EXPERIMENTS.md`](docs/EXPERIMENTS.md)にまとめている。

## 結果を読む際の注意

- 成功率は原則100 rolloutsで評価している。
- ノートブックの集計値は、CSV中の成功率上位10行の平均である。
- 256-unitの98.8%は単一ブロックの量子化感度分析で得られた値であり、全ブロックを同時に量子化した提案構成の値ではない。
- データセット、チェックポイント、rollout seed、標準化方式が異なる実験値は直接比較しない。
- 掲載値は各分析ノートブックの保存出力に基づく。再評価時は対応するCSV、モデル、データセットを同じ実験IDで管理する。

## 主要ドキュメント

- [`INSTALL.md`](INSTALL.md)：環境構築とパス設定
- [`docs/EXPERIMENTS.md`](docs/EXPERIMENTS.md)：実験条件、結果、再現上の注意
- [`robomimic/README.md`](robomimic/README.md)：robomimic拡張の詳細
- [`liquid_time-constant_networks/README.md`](liquid_time-constant_networks/README.md)：初期実装

分析notebookを実行する場合は、`requirements-notebook.txt`をインストールしてJupyter kernelを登録する。詳細は[`INSTALL.md`](INSTALL.md#6-jupyter-kernel)を参照すること。

## ベースとなるプロジェクト

- [robomimic](https://github.com/ARISE-Initiative/robomimic)
- [robosuite](https://github.com/ARISE-Initiative/robosuite)
- [ncps](https://github.com/mlech26l/ncps)

各サブプロジェクト由来のコードには、それぞれのライセンスが適用される。robomimic由来部分については[`robomimic/LICENSE`](robomimic/LICENSE)を参照すること。

## 引用

```bibtex
@article{hasani2020liquid,
  title={Liquid Time-constant Networks},
  author={Hasani, Ramin and Lechner, Mathias and Amini, Alexander and Rus, Daniela and Grosu, Radu},
  journal={arXiv preprint arXiv:2006.04439},
  year={2020}
}

@inproceedings{mandlekar2021matters,
  title={What Matters in Learning from Offline Human Demonstrations for Robot Manipulation},
  author={Mandlekar, Ajay and Xu, Danfei and Wong, Josiah and others},
  booktitle={Conference on Robot Learning},
  year={2021}
}

@article{zhu2020robosuite,
  title={robosuite: A Modular Simulation Framework and Benchmark for Robot Learning},
  author={Zhu, Yuke and Wong, Josiah and Mandlekar, Ajay and others},
  journal={arXiv preprint arXiv:2009.12293},
  year={2020}
}
```
