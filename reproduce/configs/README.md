# 学習設定（NCP）

`reproduce/train.sh` は、ここに置いた次の 3 ファイルを読み込みます。

- `lift_ncp_u64.json`
- `lift_ncp_u128.json`
- `lift_ncp_u256.json`

NCP の設定項目（`algo.lnn`）は robomimic 標準の config にはありません。これらの JSON だけで定義されます。

## 作り方

robomimic のチェックポイントには、学習時の config がすべて保存されています。論文の実験で使ったチェックポイントから、次のコマンドで書き出してください。

```bash
python reproduce/export_config.py /path/to/u128/model.pth reproduce/configs/lift_ncp_u128.json
```

データセットのパス、出力先、W&B の設定など、実行環境に依存する値は自動で消去されます。
