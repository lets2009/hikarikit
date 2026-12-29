// ビルドした dist/esm（ESM）を import で読み込み、package.json の exports にあるモジュールが
// それぞれ読めて、何かを公開しているかを確かめる（組み立てツールで一部のモジュールだけ取り出した場合にも通る）。
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';

const pkg = JSON.parse(readFileSync(new URL('../package.json', import.meta.url), 'utf8'));
const root = await import('hikarikit');
// bizcore（内部の共通部品）だけを取り出したときは、まとめの入口（index）は何も公開しない
const onlyCommon = Object.keys(pkg.exports).every((k) => ['.', './package.json', './bizcore'].includes(k));
assert.ok(onlyCommon || Object.keys(root).length > 0, 'JP Hikari Kit が何も公開していない');
let n = 0;
for (const key of Object.keys(pkg.exports)) {
  if (key === '.' || key === './package.json') continue;
  const mod = await import('hikarikit/' + key.slice(2));
  assert.ok(Object.keys(mod).length > 0, `${key} が何も公開していない`);
  n++;
}
console.log(`smoke-modules (ESM): ${n} モジュールを読み込めた`);
