# SPRESENSE + ELTRES CO2 Mapping

Sony Spresense と ELTRES 通信を使って、CO2 濃度と位置情報を交互に送信し、CLIP Viewer Lite と MATLAB でリアルタイム可視化するためのサンプル構成です。

この zip には以下を含みます。

- `hard.md`
  - ハードウェア構成、接続、電源、注意点
- `software/arduino/co2_eltres_mapper/`
  - Spresense 側の Arduino スケッチ一式
- `software/matlab/`
  - CLIP Viewer Lite API からデータを取得し、地図上へ表示する MATLAB コード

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
         └─ normalizePayloadTimestamp.m
```

## 使い方の流れ

1. `hard.md` を見て配線する
2. Arduino IDE で `software/arduino/co2_eltres_mapper/co2_eltres_mapper.ino` を開く
3. `app_config.h` の設定値を必要に応じて調整する
4. MATLAB 側で `config_template.m` をコピーして `config.m` を作り、API キーなどを設定する
5. `main_realtime_map.m` を実行する

## 注意

- API キーやパスワードはこの配布物には入れていません。必ず自分の値を設定してください。
- `software/matlab/config.m` は `.gitignore` に入れて、認証情報をコミットしないようにしてください。
- ELTRES ライブラリや MH-Z19B 用ライブラリのバージョン差で微修正が必要な場合があります。
- Arduino 側では MH-Z19B のウォームアップ時間を見込み、CO2 の異常ジャンプは非ブロッキングで保留するようにしています。
- MATLAB 側では GPS/CO2 を別々に受信しても、時刻差と重複を見ながら安全に 1 点へ統合します。

Sensing Solution ハッカソン 2024  2次審査の結果について、ご連絡いたします。
厳正なる審査の結果、大変残念ではございますが貴チームの提案の「 Spresenseを活用したCO2濃度解析」は 【不通過】となりました。
何卒ご了承くださいますようお願いいたします。

【審査委員からのコメント】
------------------
導入事例で示した結果は，実現性を良くアピールしていると思います．遠隔地からリアルタイムで現在の濃度分布を見ることができれば，より実用性をアピールできると思います．
CO2量の可視化の実現までたどり着いているという観点では目標が達成されているが、繋いだだけとも言えるのでもう一工夫あると良かった。
CO2濃度を可視化することまでは良いが、それによる削減効果について納得できる説明が欲しかった。
SpresenseとELTRESをうまく活用しコンパクトな系で社会実装の実現性の高いCO2濃度マッピングシステムを作製した。都会/郊外,
昼/夜の実際の計測を行いその有用性も実証している優れた提案である。
流れは良いから、ファイル構成から見直して再生成してもいいかもしれない。
