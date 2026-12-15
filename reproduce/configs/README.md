# 学習設定（NCP）

`reproduce/train.sh` は、ここにある次の 3 ファイルを読み込む。

- `lift_ncp_u64.json`
- `lift_ncp_u128.json`
- `lift_ncp_u256.json`

NCP の設定項目（`algo.lnn`）は robomimic 標準の config にはない。これらの JSON のみで定義される。

## 出どころ

論文の実験で使ったチェックポイント（各ユニット数の seed 10）に保存されていた学習設定を、`export_config.py` で書き出したものである。データセットのパス、出力先、W&B の設定など、実行環境に依存する値は削除している。

主な設定：

| 項目 | 値 |
|---|---|
| アルゴリズム | BC（`algo.lnn.enabled = true`、AutoNCP、LTC セル） |
| ユニット数 | 64 / 128 / 256 |
| エポック数 | 1000（1 エポック 100 ステップ） |
| バッチサイズ | 100 |
| 系列長 | 10 |
| 学習率 | 1e-4（cosine スケジュール、warmup 500 ステップ） |
| 学習中の rollout | 50 エポックごとに 100 回、horizon 400。成功率が上がったときにチェックポイントを保存 |

論文の各ユニット数のモデルは 20 seeds である。このうち seed 6–20 はこの設定で学習した。seed 1–5 は試運転の設定（500 エポック、学習中の rollout 25 回）で学習しており、ほかの項目は同じである。成功率の上位 10 モデル（top-10 mean）には、両方の seed が含まれることがある。

## 書き出し方

別のチェックポイントから書き出す場合は、次のコマンドを使用する。

```bash
python reproduce/export_config.py /path/to/model.pth reproduce/configs/lift_ncp_u128.json
```
