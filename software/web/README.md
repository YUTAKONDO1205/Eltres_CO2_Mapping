# Web ダッシュボード

`index.html` は MATLAB が書き出す `data/live_dashboard.json` を読み込み、遠隔地から現在の CO2 濃度分布を確認するための静的ダッシュボードです。

## 使い方

1. MATLAB 側で `main_realtime_map.m` を実行する
2. `software/web/` を HTTP サーバーで公開する
3. ブラウザで `index.html` を開く

## ローカル確認例

PowerShell で次を実行できます。

```powershell
cd software/web
python -m http.server 8000
```

その後、`http://localhost:8000` をブラウザで開いてください。

## 補足

- `data/live_dashboard.json` は MATLAB が上書きします。
- 初回起動前でも画面が崩れないように `data/live_dashboard.example.json` を同梱しています。
