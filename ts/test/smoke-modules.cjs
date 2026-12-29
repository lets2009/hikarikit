// ビルドした dist/cjs（CommonJS）を require で読み込み、package.json の exports にあるモジュールが
// それぞれ読めて、何かを公開しているかを確かめる（組み立てツールで一部のモジュールだけ取り出した場合にも通る）。
const assert = require('node:assert/strict');
const pkg = require('../package.json');

// bizcore（内部の共通部品）だけを取り出したときは、まとめの入口（index）は何も公開しない
const onlyCommon = Object.keys(pkg.exports).every((k) => ['.', './package.json', './bizcore'].includes(k));
assert.ok(onlyCommon || Object.keys(require('hikarikit')).length > 0, 'JP Hikari Kit が何も公開していない');
let n = 0;
for (const key of Object.keys(pkg.exports)) {
  if (key === '.' || key === './package.json') continue;
  const mod = require('hikarikit/' + key.slice(2));
  assert.ok(Object.keys(mod).length > 0, `${key} が何も公開していない`);
  n++;
}
console.log(`smoke-modules (CJS): ${n} モジュールを読み込めた`);
