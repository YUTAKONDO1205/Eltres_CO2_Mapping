# SPRESENSE + ELTRES CO2 Mapping

開発者: 近藤悠太 (Kondo Yuta)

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

## 結果画像の読み方

結果画像は `img/` に入っています。画像ごとの詳しい解説は `img/README.md` にまとめています。

### 昼の結果

![結果_昼](img/Noon_Mapping.png)

- 左図の散布図では、都心側の測定点に暖色が多く、郊外側の測定点に寒色が多い傾向が見えます。
- 昼画像のカラーバー上限はおよそ 800 ppm 付近まで伸びており、日中は都心側で高濃度化しやすいことが読み取れます。
- 右図の密度表示では、都心東側に比較的強い集積が現れており、単発値ではなく空間的なまとまりとして高濃度域が現れていることが分かります。

### 夜の結果

![結果_夜](img/Night_Mapping.png)

- 夜画像でも都心側が相対的に高く、郊外側が低いという大まかな傾向は維持されています。
- ただし、昼画像に比べると色の上限は低く、全体としては昼より落ち着いた分布に見えます。
- 右図の密度表示では、都心側にピークは残るものの、昼に比べて分布の強さがやや平準化しているように見えます。

### 広域ヒートマップ

![広域ヒートマップ](img/Mapping.png)

- 東京湾周辺から都心部にかけて比較的強い反応が見られ、西側の郊外エリアでは相対的に弱い分布になっています。
- 画像全体として、都心と郊外の差を広域スケールで直感的に把握しやすい可視化になっています。
- この画像は測定点から作成した分布図なので、未測定領域を直接観測したものではない点に注意が必要です。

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
