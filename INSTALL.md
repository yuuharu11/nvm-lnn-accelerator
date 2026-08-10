# セットアップガイド

本書では、メイン実装の`robomimic/`をソースインストールする手順を示す。検証環境はUbuntu系Linux、Python 3.10、MuJoCoのheadless renderingである。

## 1. Conda環境

```bash
conda create -n lnn-control python=3.10
conda activate lnn-control
```

## 2. システム依存ライブラリ

```bash
sudo apt update
sudo apt install -y \
  libgl1 libglib2.0-0 libsm6 libxext6 libxrender-dev libgomp1 \
  libegl1-mesa libegl1-mesa-dev libgles2-mesa-dev libosmesa6-dev
```

OSやコンテナによってパッケージ名が異なる場合がある。

## 3. Python依存関係

リポジトリルートから実行する。

```bash
pip install -r requirements.txt
pip install -e ./robomimic
```

`robosuite` を別途ソースから利用する場合：

```bash
git clone https://github.com/ARISE-Initiative/robosuite.git ../robosuite
pip install -e ../robosuite
```

データセットや既存チェックポイントとの互換性を優先する場合は、それらを作成したときと同じrobosuiteバージョンを使用する。

## 4. Headless rendering

GPU / EGLを使う場合：

```bash
export MUJOCO_GL=egl
export PYOPENGL_PLATFORM=egl
```

CPU / OSMesaを使う場合：

```bash
export MUJOCO_GL=osmesa
export PYOPENGL_PLATFORM=osmesa
```

Conda環境内の`libstdc++`が古い場合は次を実行する。

```bash
conda install -c conda-forge libstdcxx-ng
```

## 5. インストール確認

```bash
python -c "import torch; print(torch.__version__, torch.cuda.is_available())"
python -c "import robomimic; print(robomimic.__version__)"
python -c "import robosuite; print(robosuite.__version__)"
```

LNN実装のimport確認：

```bash
python -c "from robomimic.models.lnn.ltc import LTC; print('LTC import OK')"
```

## 6. Jupyter kernel

分析notebookを使用する場合は、notebook用の依存関係をインストールし、現在のConda環境をJupyter kernelとして登録する。

```bash
conda activate lnn-control
pip install -r requirements-notebook.txt
python -m ipykernel install --user \
  --name lnn-control \
  --display-name "LNN Control (Python 3.10)"
```

JupyterLabまたはVS Codeでnotebookを開き、`LNN Control (Python 3.10)`を選択する。登録状態は次のコマンドで確認できる。

```bash
jupyter kernelspec list
```

## 7. データと出力パス

データセット、学習済みモデル、キャリブレーションログ、評価CSVはGit管理の対象外である。既存のシェルスクリプトには研究環境由来の`/work/robomimic/...`絶対パスが含まれるため、最低限、次の変数を環境に合わせて変更する。

- `DATASET_PATH`
- `MODEL_DIR`
- `CSV_BASE`または`OUT_ROOT`
- `LOG_PATH`または`LOG_ROOT`

例：

```bash
rg -n '/work/' robomimic/myscript
```

## 8. 学習と評価

学習：

```bash
python robomimic/robomimic/scripts/train.py --config /path/to/config.json
```

評価：

```bash
python robomimic/robomimic/scripts/run_trained_agent.py \
  --agent /path/to/model.pth \
  --dataset_path /path/to/dataset.hdf5 \
  --n_rollouts 100 \
  --horizon 400
```

利用可能な引数は次のコマンドで確認できる。

```bash
python robomimic/robomimic/scripts/run_trained_agent.py --help
```

## トラブルシューティング

### `ModuleNotFoundError: robomimic`

リポジトリルートで`pip install -e ./robomimic`を再実行し、現在のConda環境にインストールされたことを確認する。

### `ModuleNotFoundError: robosuite`

robosuiteをインストールするか、互換性のあるソースツリーをeditable installする。恒久的な`PYTHONPATH`追加よりeditable installを推奨する。

### EGL / OSMesaエラー

`MUJOCO_GL`と`PYOPENGL_PLATFORM`を同じbackendに揃える。GPUコンテナでは`/dev/dri`または必要なNVIDIAデバイスが公開されていることも確認する。

### CUDAバージョン不一致

`nvidia-smi`と`python -c "import torch; print(torch.version.cuda)"`を比較し、PyTorch公式の対応ビルドをインストールする。
