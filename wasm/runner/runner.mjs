// JP Hikari Kit WebAssembly 版の実行役（docs/runner-protocol.md）。
// 標準入力から 1 行ずつ受け取り、.wasm（dist/hikarikit.wasm）に渡して 1 行ずつ返す。
// 使い方: node wasm/runner/runner.mjs（先に wasm/build.sh で .wasm を作っておく）
import { StringDecoder } from 'node:string_decoder';
import { init, _protocol } from '../dist/index.mjs';

await init();
// 行の区切りは \n だけ（node:readline は U+2028・U+2029・\r でも切るので使わない。文字列の引数にそれらが入りうる）
async function* lines(stream) {
  const dec = new StringDecoder('utf8');
  // まだ行の終わりが来ていない部分は、つなげずに断片のまま持つ（1 行が数十 MB でも、断片を足すたびに全体を探し直さない）
  let parts = [];
  for await (const chunk of stream) {
    const s = dec.write(chunk);
    let from = 0;
    let i;
    while ((i = s.indexOf('\n', from)) >= 0) {
      parts.push(s.slice(from, i));
      yield parts.length === 1 ? parts[0] : parts.join('');
      parts = [];
      from = i + 1;
    }
    if (from < s.length) parts.push(from === 0 ? s : s.slice(from));
  }
  parts.push(dec.end());
  const rest = parts.join('');
  if (rest) yield rest;
}
for await (const line of lines(process.stdin)) {
  if (line === '!quit') break;
  let reply;
  try {
    reply = _protocol.callLine(line);
  } catch (e) {
    reply = 'ERR\t!INTERNAL\t' + String(e && e.message).replace(/[\t\r\n]/g, ' ');
  }
  if (!process.stdout.write(reply + '\n')) {
    await new Promise((resolve) => process.stdout.once('drain', resolve));
  }
}
