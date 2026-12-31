#!/usr/bin/env node
// 紹介動画を台本（scenario.mjs）から作る。
//   node video/make.mjs            音声 → 録画 → 合成 → 字幕・説明文
// 出力は video/out/（Git には入れない）。必要: Node 18 以上・Playwright（Chromium）・ffmpeg・音声合成（既定は Open JTalk）。
// 先に wasm/build.sh --no-test を実行しておく（実演の画面が WebAssembly 版を呼ぶ）。
import { execFileSync } from 'node:child_process';
import { createReadStream, existsSync, mkdirSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { dirname, extname, join, normalize, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { meta, readings, scenes } from './scenario.mjs';

// require で読む（全体に入れた Playwright を NODE_PATH で見つけられるように）
const { chromium } = createRequire(import.meta.url)('playwright');
const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '..');
const out = join(here, 'out');
const work = join(out, 'work');
const W = 1920, H = 1080;
const GAP = 0.5;          // 場面の終わりに置く間（秒）

rmSync(work, { recursive: true, force: true });
mkdirSync(work, { recursive: true });

const run = (cmd, args, opts = {}) => execFileSync(cmd, args, { stdio: ['pipe', 'pipe', 'pipe'], ...opts });
const seconds = file => Number(run('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', file]).toString().trim());

// ---- 1. 音声合成 --------------------------------------------------------------
// 声は環境変数 VIDEO_TTS で選ぶ: google（既定・本番の声）/ openjtalk（仮の声。鍵なしで試せる）。
// 別の音声合成に替えるときは、ここに「文 → wav ファイル」の関数を足す。
const engines = {
  // Google Cloud Text-to-Speech。API キーは環境変数 GOOGLE_TTS_API_KEY（クラウドの環境では通信の中継が付けるので不要）。
  google(text, wav) {
    const body = JSON.stringify({
      input: { text },
      voice: { languageCode: 'ja-JP', name: process.env.GOOGLE_TTS_VOICE || 'ja-JP-Neural2-B' },
      audioConfig: { audioEncoding: 'LINEAR16', sampleRateHertz: 48000, speakingRate: Number(process.env.GOOGLE_TTS_SPEED || 1.0) },
    });
    const res = run('curl', ['-sS', '-m', '60', '-X', 'POST', 'https://texttospeech.googleapis.com/v1/text:synthesize',
      '-H', 'content-type: application/json', '-H', `X-Goog-Api-Key: ${process.env.GOOGLE_TTS_API_KEY || 'set-by-proxy'}`,
      '--data-binary', '@-'], { input: body, maxBuffer: 64 * 1024 * 1024 }).toString();
    let json;
    try { json = JSON.parse(res); } catch { throw new Error(`Google の音声合成が答えを返しませんでした: ${res.slice(0, 200)}`); }
    if (!json.audioContent) throw new Error(`Google の音声合成に失敗: ${json.error ? json.error.message : res.slice(0, 200)}`);
    writeFileSync(wav, Buffer.from(json.audioContent, 'base64'));
  },
  openjtalk(text, wav) {
    const dic = process.env.OPENJTALK_DIC || '/var/lib/mecab/dic/open-jtalk/naist-jdic';
    const voice = process.env.OPENJTALK_VOICE || '/usr/share/hts-voice/nitech-jp-atr503-m001/nitech_jp_atr503_m001.htsvoice';
    run('open_jtalk', ['-x', dic, '-m', voice, '-r', process.env.OPENJTALK_SPEED || '1.1', '-ow', wav], { input: text });
  },
};
const synthesize = engines[process.env.VIDEO_TTS || 'google'];
if (!synthesize) throw new Error(`VIDEO_TTS は ${Object.keys(engines).join(' / ')} のどれかにしてください`);
// 空白は長い間（ま）として読まれるので取る
const forSpeech = text => readings.reduce((s, [from, to]) => s.split(from).join(to), text).replace(/\s+/g, '');

for (const s of scenes) {
  s.wav = join(work, `${s.id}.wav`);
  synthesize(forSpeech(s.narration), s.wav);
  s.audio = seconds(s.wav);
}
console.log(`音声: ${scenes.length} 場面・${scenes.reduce((a, s) => a + s.audio, 0).toFixed(1)} 秒`);

// ---- 2. 画面の録画 ------------------------------------------------------------
const types = { '.html': 'text/html; charset=utf-8', '.mjs': 'text/javascript', '.js': 'text/javascript', '.wasm': 'application/wasm', '.css': 'text/css' };
const server = createServer((req, res) => {
  let p = normalize(decodeURIComponent(new URL(req.url, 'http://x').pathname));
  let file = join(root, p);
  if (!file.startsWith(root + sep) && file !== root) { res.writeHead(403).end(); return; }
  if (existsSync(file) && statSync(file).isDirectory()) file = join(file, 'index.html');
  if (!existsSync(file)) { res.writeHead(404).end(); return; }
  res.writeHead(200, { 'content-type': types[extname(file)] || 'application/octet-stream' });
  createReadStream(file).pipe(res);
});
await new Promise(r => server.listen(0, '127.0.0.1', r));
const baseURL = `http://127.0.0.1:${server.address().port}`;

const browser = await chromium.launch();
const context = await browser.newContext({
  baseURL, viewport: { width: W, height: H }, locale: 'ja-JP',
  recordVideo: { dir: work, size: { width: W, height: H } },
});
const t0 = Date.now();
const page = await context.newPage();
page.on('pageerror', e => { throw e; });

for (const s of scenes) {
  const begin = Date.now();
  s.start = (begin - t0) / 1000;
  await s.action(page);
  const length = s.audio + GAP + (s.hold || 0);
  const rest = length * 1000 - (Date.now() - begin);
  if (rest > 0) await page.waitForTimeout(rest);
  s.end = (Date.now() - t0) / 1000;
  console.log(`録画: ${s.id.padEnd(12)} ${s.start.toFixed(1)}–${s.end.toFixed(1)} 秒`);
}
await context.close();
await browser.close();
server.close();
const webm = join(work, readdirSync(work).find(f => f.endsWith('.webm')));

// ---- 3. 合成（先頭の読み込み待ちを切り、音声を場面の頭に置く） -----------------
const lead = scenes[0].start;
const total = scenes[scenes.length - 1].end - lead;
const mp4 = join(out, `${meta.name}.mp4`);
const inputs = scenes.flatMap(s => ['-i', s.wav]);
const delays = scenes.map((s, i) => `[${i + 1}:a]adelay=${Math.round((s.start - lead + 0.3) * 1000)}:all=1[a${i}]`);
const mix = `${scenes.map((_, i) => `[a${i}]`).join('')}amix=inputs=${scenes.length}:normalize=0,apad[a]`;
run('ffmpeg', ['-y', '-ss', lead.toFixed(3), '-i', webm, ...inputs,
  '-filter_complex', [...delays, mix].join(';'), '-map', '0:v', '-map', '[a]', '-t', total.toFixed(3),
  '-r', '30', '-c:v', 'libx264', '-crf', '18', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '160k', '-ar', '48000',
  '-movflags', '+faststart', mp4]);

// ---- 4. 字幕（SRT）と YouTube 用の文面 -----------------------------------------
const stamp = t => {
  const ms = Math.max(0, Math.round(t * 1000));
  const p = (n, w = 2) => String(n).padStart(w, '0');
  return `${p(Math.floor(ms / 3600000))}:${p(Math.floor(ms / 60000) % 60)}:${p(Math.floor(ms / 1000) % 60)},${p(ms % 1000, 3)}`;
};
const cues = [];
for (const s of scenes) {
  // 1 文 = 1 字幕。場面の音声の長さを、文の字数で割り振る。
  const parts = s.narration.match(/[^。]+。?/g).map(x => x.trim()).filter(Boolean);
  const chars = parts.reduce((a, x) => a + x.length, 0);
  let t = s.start - lead + 0.3;
  for (const part of parts) {
    const d = s.audio * part.length / chars;
    cues.push(`${cues.length + 1}\n${stamp(t)} --> ${stamp(t + d)}\n${part.replace(/。$/, '')}\n`);
    t += d;
  }
}
writeFileSync(join(out, `${meta.name}.srt`), cues.join('\n'));

const clock = t => `${Math.floor(t / 60)}:${String(Math.floor(t % 60)).padStart(2, '0')}`;
const chapters = scenes.filter(s => s.chapter).map(s => `${clock(s.start - lead)} ${s.chapter}`);
writeFileSync(join(out, `${meta.name}.youtube.md`), [
  '# YouTube に入れる文面', '',
  '## タイトル', '', meta.title, '',
  '## 説明', '', '```', meta.description, '', ...chapters, '```', '',
  '## タグ', '', meta.tags.join(', '), '',
  '## 字幕', '', `${meta.name}.srt を「字幕」→「ファイルをアップロード」→「タイミングあり」で入れる。`, '',
].join('\n'));

rmSync(work, { recursive: true, force: true });
console.log(`できあがり: ${mp4}（${seconds(mp4).toFixed(1)} 秒）`);
