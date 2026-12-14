# セットアップガイド

実験は、NVIDIA GPU を搭載した Linux 環境（Python 3.10、PyTorch 2.9、MuJoCo 3.3、robosuite 1.5.1）で行いました。MuJoCo は画面なし（headless）で描画します。

## 1. リポジトリの取得

robosuite は Git のサブモジュールとして、論文の実験と同じ v1.5.1 に固定しています。クローンするときは `--recursive` を付けてください。

```bash
git clone --recursive https://github.com/yuuharu11/nvm-lnn-accelerator.git
cd nvm-lnn-accelerator
```

`--recursive` を付けずにクローンした場合は、次のコマンドで取得できます。

```bash
git submodule update --init
```

## 2. Conda 環境

```bash
conda create -n lnn-control python=3.10
conda activate lnn-control
```

## 3. システム依存ライブラリ

```bash
sudo apt update
sudo apt install -y \
  build-essential cmake \
  libgl1 libglib2.0-0 libsm6 libxext6 libxrender-dev libgomp1 \
  libegl1-mesa libegl1-mesa-dev libgles2-mesa-dev libosmesa6-dev
```

`build-essential` と `cmake` は、`requirements.txt` の `egl_probe` をビルドするのに必要です。ないと `pip install` が `CMake must be installed` で失敗します。

OS やコンテナによって、パッケージ名が異なる場合があります（上の一覧は Ubuntu 22.04 で確認）。

## 4. Python 依存関係

リポジトリのルートで実行します。

```bash
pip install -r requirements.txt
pip install -e ./robosuite
pip install -e ./robomimic
```

`requirements.txt` は実験環境のパッケージ一覧です。PyTorch は CUDA 12 系のビルド（`torch==2.9.0`）を前提にしています。CUDA のバージョンが異なる場合は、先に [PyTorch 公式の手順](https://pytorch.org/get-started/locally/) で対応するビルドを入れてください。

## 5. Headless rendering

GPU（EGL）を使う場合：

```bash
export MUJOCO_GL=egl
export PYOPENGL_PLATFORM=egl
```

CPU（OSMesa）を使う場合：

```bash
export MUJOCO_GL=osmesa
export PYOPENGL_PLATFORM=osmesa
```

Conda 環境の `libstdc++` が古くてエラーになる場合は、次を実行します。

```bash
conda install -c conda-forge libstdcxx-ng
```

## 6. インストール確認

```bash
python -c "import torch; print(torch.__version__, torch.cuda.is_available())"
python -c "import importlib.metadata as m; print(m.version('robosuite'))"   # 1.5.1
python -c "from robomimic.models.lnn.ltc import LTC; print('LTC import OK')"
```

## 7. データセット

robomimic の Lift タスク（proficient-human、low_dim、v1.5）を使います。

```bash
python robomimic/robomimic/scripts/download_datasets.py \
  --download_dir datasets --tasks lift --dataset_types ph --hdf5_types low_dim
```

`datasets/lift/ph/low_dim_v15.hdf5` に保存されます。別の場所に置く場合は、環境変数 `DATASET` でパスを指定してください。

## 8. 学習設定

NCP の学習設定は [`reproduce/configs/lift_ncp_u{64,128,256}.json`](reproduce/configs/) に収録しています。論文の実験で使ったチェックポイントから書き出したものです（[`reproduce/configs/README.md`](reproduce/configs/README.md)）。

## 9. 実験の実行

手順は [README の「実験の再現」](README.md#実験の再現) を参照してください。出力先などの設定は、すべて [`reproduce/config.sh`](reproduce/config.sh) にまとめてあり、環境変数で上書きできます。

| 変数 | 既定値 | 内容 |
|---|---|---|
| `DATASET` | `datasets/lift/ph/low_dim_v15.hdf5` | 学習データ |
| `OUT_ROOT` | `results/` | チェックポイント、キャリブレーション、評価 CSV の出力先 |
| `TRAIN_SEEDS` | `1 2 … 20` | 学習する seed（論文は 20 seeds の上位 10 を集計） |
| `PYTHON` | `python` | 使う Python |

## 10. Jupyter kernel

分析 notebook（`robomimic/myscript/ipynb/`）を使う場合は、notebook 用の依存関係を入れて、Conda 環境を Jupyter kernel として登録します。

```bash
pip install -r requirements-notebook.txt
python -m ipykernel install --user \
  --name lnn-control \
  --display-name "LNN Control (Python 3.10)"
```

これらの notebook は、研究時の出力先（`/work/robomimic/csv/...`）を読み込みます。`reproduce/` の結果を集計するときは、`reproduce/summarize.py` を使ってください。

## トラブルシューティング

### `ModuleNotFoundError: robomimic` / `robosuite`

リポジトリのルートで `pip install -e ./robomimic` と `pip install -e ./robosuite` を実行し直してください。`robosuite/` が空の場合は、サブモジュールを取得していません（§1）。

### EGL / OSMesa のエラー

`MUJOCO_GL` と `PYOPENGL_PLATFORM` を同じバックエンドにそろえてください。GPU コンテナでは、`/dev/dri` や NVIDIA のデバイスがコンテナに渡されているかも確認してください。

### CUDA のバージョン不一致

`nvidia-smi` の CUDA バージョンと、`python -c "import torch; print(torch.version.cuda)"` の結果を比べてください。合わない場合は、PyTorch 公式の対応ビルドを入れ直します。

### 学習が「overwrite? (y/n)」で止まる

robomimic は、出力先がすでにあると上書きするか確認します。`reproduce/train.sh` は既存の seed をスキップしますが、手動で実行するときは出力先を消すか、別の名前にしてください。
