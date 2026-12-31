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

必要なもの: Node.js 18 以上、Playwright（Chromium）、ffmpeg、curl、日本語フォント（Noto Sans CJK JP）。仮の声を使うときは Open JTalk（`open-jtalk`・`open-jtalk-mecab-naist-jdic`・`hts-voice-nitech-jp-atr503-m001`）。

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

## 声

環境変数 `VIDEO_TTS` で選びます。

| 値 | 声 | 必要なもの |
|---|---|---|
| `google`（既定） | Google Cloud Text-to-Speech。本番の声 | Text-to-Speech API を有効にしたプロジェクトの API キー（`GOOGLE_TTS_API_KEY`） |
| `openjtalk` | Open JTalk。仮の声。鍵なしで試せる | 下の 3 つのパッケージ |

- Google の声は `GOOGLE_TTS_VOICE`（既定 `ja-JP-Neural2-B`）、速さは `GOOGLE_TTS_SPEED`（既定 1.0）。
- Open JTalk の速さは `OPENJTALK_SPEED`（既定 1.1）。
- 別の音声合成を足すときは、`make.mjs` の `engines` に「文 → wav ファイル」の関数を足します。
