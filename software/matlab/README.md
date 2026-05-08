# MATLAB 側の使い方

## 1. 準備

1. `config_template.m` をコピーして `config.m` を作る
2. API キー、ユーザー名、パスワード、deviceId を設定する
3. 必要なら `pollIntervalSec`、`maxPairAgeSec`、`maxCacheAgeSec`、`suburbanTargetPpm` などを調整する
4. `main_realtime_map.m` を実行する

## 2. 実装の考え方

Arduino 側では GPS と CO2 を交互送信します。
そのため MATLAB 側では、取得した最新ペイロードから

- GPS があれば位置キャッシュを更新
- CO2 があれば濃度キャッシュを更新
- 両方がそろった時に 1 点として地図に追加

という形で扱います。

さらに今回の再構築では、追加された点として

- ライブ状態を `live_state.mat` に保存
- 履歴を `sample_history.csv` に書き出し
- Web ダッシュボード用の `live_dashboard.json` を生成
- 郊外目標との差分や削減余地をサマリとして算出

を行います。

## 3. 補足

- CLIP Viewer Lite API のレスポンス形式が変更された場合は `extractPayloadFields.m` を調整してください。
- `normalizePayloadTimestamp.m` でタイムスタンプ形式の差を吸収しています。
- 直近と同じ payload は自動でスキップし、GPS と CO2 の時刻差が大きい組み合わせは地図へ追加しません。
- `updateLiveStateFromPayload.m` がペアリングと重複排除を担当します。
- `buildDashboardSnapshot.m` が遠隔閲覧向けのメトリクスと説明文を生成します。
- 現在環境では `latest` だけでなく履歴 API を使う方が安定する場合があります。
