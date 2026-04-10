# MATLAB 側の使い方

## 1. 準備

1. `config_template.m` をコピーして `config.m` を作る
2. API キー、ユーザー名、パスワード、deviceId を設定する
3. 必要なら `pollIntervalSec`、`maxPairAgeSec`、`maxCacheAgeSec` も調整する
4. `main_realtime_map.m` を実行する

## 2. 実装の考え方

Arduino 側では GPS と CO2 を交互送信します。
そのため MATLAB 側では、取得した最新ペイロードから

- GPS があれば位置キャッシュを更新
- CO2 があれば濃度キャッシュを更新
- 両方がそろった時に 1 点として地図に追加

という形で扱います。

## 3. 補足

- CLIP Viewer Lite API のレスポンス形式が変更された場合は `extractPayloadFields.m` を調整してください。
- `normalizePayloadTimestamp.m` でタイムスタンプ形式の差を吸収しています。
- 直近と同じ payload は自動でスキップし、GPS と CO2 の時刻差が大きい組み合わせは地図へ追加しません。
- 実環境では `latest` だけでなく履歴 API を使う方が安定する場合があります。
