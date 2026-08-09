# セットアップガイド

この文書では、リポジトリの中心である `robomimic/` をソースインストールする手順を示します。検証環境は Ubuntu 系 Linux、Python 3.10、MuJoCo の headless rendering です。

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

OSやコンテナによってパッケージ名が異なる場合があります。

## 3. Python依存関係

リポジトリルートから実行します。

```bash
pip install -r requirements.txt
pip install -e ./robomimic
```

`robosuite` を別途ソースから利用する場合：

```bash
git clone https://github.com/ARISE-Initiative/robosuite.git ../robosuite
pip install -e ../robosuite
```

使用するデータセットや既存チェックポイントとの互換性を優先する場合は、それらを作成したときと同じrobosuiteバージョンを使用してください。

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

Conda環境内の`libstdc++`が古い場合は次を試します。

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

## 6. データと出力パス

データセット、学習済みモデル、キャリブレーションログ、評価CSVはGit管理されていません。既存のシェルスクリプトには研究環境由来の`/work/robomimic/...`絶対パスが含まれるため、最低限、次の変数を環境に合わせて変更してください。

- `DATASET_PATH`
- `MODEL_DIR`
- `CSV_BASE`または`OUT_ROOT`
- `LOG_PATH`または`LOG_ROOT`

例：

```bash
rg -n '/work/' robomimic/myscript
```

## 7. 学習と評価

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

利用可能な引数は次で確認できます。

```bash
python robomimic/robomimic/scripts/run_trained_agent.py --help
```

## トラブルシューティング

### `ModuleNotFoundError: robomimic`

リポジトリルートで`pip install -e ./robomimic`を再実行し、現在のConda環境にインストールされたことを確認します。

### `ModuleNotFoundError: robosuite`

robosuiteをインストールするか、互換性のあるソースツリーをeditable installしてください。恒久的な`PYTHONPATH`追加よりeditable installを推奨します。

### EGL / OSMesaエラー

`MUJOCO_GL`と`PYOPENGL_PLATFORM`を同じbackendに揃えます。GPUコンテナでは`/dev/dri`または必要なNVIDIAデバイスが公開されていることも確認してください。

### CUDAバージョン不一致

`nvidia-smi`と`python -c "import torch; print(torch.version.cuda)"`を比較し、PyTorch公式の対応ビルドをインストールしてください。
