# 紹介動画を作る

台本（`scenario.mjs`）から、画面の録画・ナレーション・字幕・YouTube 用の文面をまとめて作ります。
画面や文面が変わったら、台本を直してコマンドを実行し直すだけです。

## 作り方

```sh
(cd wasm && ./build.sh --no-test)        # 実演の画面が WebAssembly 版を呼ぶ
NODE_PATH=$(npm root -g) node video/make.mjs
```

できるもの（`video/out/`。Git には入れません）:

| ファイル | 中身 |
|---|---|
| `intro.mp4` | 動画（1920×1080・ナレーション入り） |
| `intro.srt` | 字幕。YouTube に「タイミングあり」で入れる |
| `intro.youtube.md` | タイトル・説明・章（チャプター）・タグ |

必要なもの: Node.js 18 以上、Playwright（Chromium）、ffmpeg、Open JTalk（`open-jtalk`・`open-jtalk-mecab-naist-jdic`・`hts-voice-nitech-jp-atr503-m001`）、日本語フォント（Noto Sans CJK JP）。

## ファイル

| ファイル | 役割 |
|---|---|
| `scenario.mjs` | 台本。場面ごとのナレーションと画面の操作、読み替えの表、YouTube の文面 |
| `make.mjs` | 音声合成 → 録画 → 合成 → 字幕・文面の書き出し |
| `pages/slides.html` | 題名・課題・対応言語・利用条件のスライド |
| `pages/demo.html` | 実演の画面。答えは WebAssembly 版の関数をその場で呼んで出す |

エラー番号の場面は、公開している `docs/errors/index.html` をそのまま映します。

## 直すとき

- **文面を変える**: `scenario.mjs` の `narration`。書くのは `README.md` にある事実だけにします。
- **読み間違いを直す**: `scenario.mjs` の `readings` に「書き方 → 読み」を足します（字幕は変わりません）。
- **場面を足す**: `scenes` に 1 つ足します。場面の長さは音声の長さで決まります。`hold` で秒数を足せます。
- **話す速さ**: 環境変数 `OPENJTALK_SPEED`（既定 1.1）。
- **音声を替える**: いまの声（Open JTalk）は仮のものです。`make.mjs` の `synthesize`（文 → wav ファイル）だけを差し替えます。
