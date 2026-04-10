# SPRESENSE + ELTRES CO2 Mapping

Sony Spresense と ELTRES 通信を使って、CO2 濃度と位置情報を交互に送信し、CLIP Viewer Lite と MATLAB でリアルタイム可視化するためのサンプル構成です。

この zip には以下を含みます。

- `hard.md`
  - ハードウェア構成、接続、電源、注意点
- `software/arduino/co2_eltres_mapper/`
  - Spresense 側の Arduino スケッチ一式
- `software/matlab/`
  - CLIP Viewer Lite API からデータを取得し、分析・状態保存・ダッシュボード出力を行う MATLAB コード
- `software/web/`
  - MATLAB が書き出したライブデータを遠隔閲覧するための静的 Web ダッシュボード

## ディレクトリ構成

```text
spresense_eltres_co2_mapping/
├─ README.md
├─ hard.md
└─ software/
   ├─ arduino/
   │  └─ co2_eltres_mapper/
   │     ├─ co2_eltres_mapper.ino
   │     ├─ app_config.h
   │     ├─ payload_codec.h
   │     ├─ payload_codec.cpp
   │     ├─ sensor_mhz19_pwm.h
   │     └─ sensor_mhz19_pwm.cpp
   └─ matlab/
      ├─ README.md
      ├─ config_template.m
      ├─ main_realtime_map.m
      └─ functions/
         ├─ getToken.m
         ├─ getLatestPayload.m
         ├─ parseGpsString.m
         ├─ extractPayloadFields.m
         ├─ normalizePayloadTimestamp.m
         ├─ updateLiveStateFromPayload.m
         ├─ buildDashboardSnapshot.m
         └─ writeDashboardArtifacts.m
   ├─ output/
   │  └─ .gitkeep
   └─ web/
      ├─ README.md
      ├─ index.html
      ├─ styles.css
      ├─ app.js
      └─ data/
         └─ live_dashboard.example.json
```

## 使い方の流れ

1. `hard.md` を見て配線する
2. Arduino IDE で `software/arduino/co2_eltres_mapper/co2_eltres_mapper.ino` を開く
3. `app_config.h` の設定値を必要に応じて調整する
4. MATLAB 側で `config_template.m` をコピーして `config.m` を作り、API キーなどを設定する
5. `main_realtime_map.m` を実行して、`software/output/` と `software/web/data/` にライブ成果物を書き出す
6. 必要なら `software/web/` を静的ホスティングして、遠隔地からダッシュボードを見る

## 注意

- API キーやパスワードはこの配布物には入れていません。必ず自分の値を設定してください。
- `software/matlab/config.m` は `.gitignore` に入れて、認証情報をコミットしないようにしてください。
- ELTRES ライブラリや MH-Z19B 用ライブラリのバージョン差で微修正が必要な場合があります。
- Arduino 側では MH-Z19B のウォームアップ時間を見込み、CO2 の異常ジャンプは非ブロッキングで保留するようにしています。
- MATLAB 側では GPS/CO2 を別々に受信しても、時刻差と重複を見ながら安全に 1 点へ統合し、履歴 CSV と Web 用 JSON を同時に更新します。

## 審査コメントを踏まえた改善方針（Sensing Solution ハッカソン 2024　【2次審査】）

審査委員からは、本システムについて「Spresense と ELTRES を活用したコンパクトで実現性の高い CO2 濃度マッピング」として評価を頂きました。特に、都会/郊外、昼/夜の実測を通じて有用性を示せている点は、本提案の強みです。

一方で、今後さらに実用性を高めるための改善ポイントも示されました。本リポジトリでは、そのコメントを次の改善テーマとして受け止めています。

- 遠隔地からリアルタイムで現在の濃度分布を確認できる見せ方を強化する
- 可視化するだけでなく、CO2 削減効果や都市環境改善への示唆をより納得感のある形で説明する
- センサーと通信を単につないだ構成にとどまらず、データ処理や表示方法でも一工夫加える
- README、ハードウェア説明、Arduino、MATLAB を役割ごとに整理し、全体の流れが追いやすい構成にする

今回の再構築では、上記コメントに対して次の形で対応しています。

- MATLAB 側にライブ状態保存、履歴 CSV 出力、JSON ダッシュボード出力を追加
- Web 側に Leaflet ベースの遠隔閲覧ダッシュボードを追加
- CO2 の最新値だけでなく、郊外目標との差分や平均削減余地も算出
- `software/arduino`、`software/matlab`、`software/web`、`software/output` に役割分担を整理
