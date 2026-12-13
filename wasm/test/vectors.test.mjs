// 正解表（tests/vectors/）の全件照合。同じ呼び出しを 2 通りで確かめる。
//  1. 実行役の取り決めの文字列のまま .wasm を呼ぶ（wasm 本体の確認）
//  2. 引数を JavaScript の値にして型つきの API を呼び、結果を書き出して比べる（JavaScript の API の確認）
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { init, call, _protocol, HikariKitError } from '../dist/index.mjs';
import { FUNCTIONS, expand, summarizeSchedule } from './vectorlib.mjs';

await init();
const { callLine, encodeValue, decodeValue, escStr, unescStr } = _protocol;

const wireArg = (p, v, wire) => (v === '!NULL' || wire ? v : p.type === 'bool' ? ({ 1: 'true', 0: 'false' }[v] ?? v) : p.type === 'string' ? escStr(v) : v);

function judge(entry, ret, expect, kind, value) {
  if (kind === 'ok') {
    if (value === '!NULL' && entry.null_as) value = entry.null_as;
    else if (entry.summary === 'schedule') value = summarizeSchedule(value);
  }
  return value === expect;
}

// 一部のモジュールだけ書き出したとき（組み立てツール）は、持たない関数を飛ばす
const supported = new Set(callLine('!list').split('\t')[1].split('|'));

for (const f of FUNCTIONS) {
  test(`${f.id}（${f.label}）`, { skip: supported.has(f.id) ? false : 'このモジュールは入っていません' }, () => {
    const cases = [];
    for (const v of f.vectors) cases.push(...expand(v));
    const ex = f.example;
    if (ex) cases.push({ args: ex.args, expect: 'result' in ex ? (f.returns === 'string' ? unescStr(ex.result) : ex.result) : ex.error,
      label: 'example', entry: {}, example: true });
    assert.ok(cases.length > 0, '照合する件がありません');
    let n = 0;
    for (const c of cases) {
      const wire = f.params.map((p, i) => (c.example ? c.args[i] : wireArg(p, c.args[i], c.entry.wire))).slice(0, c.args.length);
      // 1. 文字列のまま
      const reply = callLine([f.id, ...wire].join('\t'));
      const parts = reply.split('\t');
      let kind, value;
      if (parts[0] === 'OK') { kind = 'ok'; value = parts[1] ?? ''; if (f.returns === 'string' && !c.entry.wire) value = unescStr(value); }
      else if (parts[0] === 'ERR') { kind = 'err'; value = parts[1]; }
      else assert.fail(`応答の形が不正: ${reply}`);
      assert.ok(judge(c.entry, f.returns, c.expect, kind, value), `${c.label} ${JSON.stringify(wire)}: 期待 ${JSON.stringify(c.expect)} / 結果 ${JSON.stringify(value)}`);

      // 2. JavaScript の値で型つき API
      // 正解表が実行役の書き方のまま（wire）のときは、型つきの API で言い表せない呼び出し（書き方の誤り・正規でない書き方）を飛ばす
      let jsArgs;
      try {
        jsArgs = f.params.slice(0, wire.length).map((p, i) => decodeValue(p.type, p.item, wire[i], true));
        if (c.entry.wire) {
          if (c.expect === '!PROTOCOL') jsArgs = null;
          else f.params.slice(0, wire.length).forEach((p, i) => {
            if (wire[i] !== '!NULL' && encodeValue(p.type, p.item ?? null, jsArgs[i], f.id) !== wire[i]) jsArgs = null;
          });
        }
      } catch { jsArgs = null; }
      if (jsArgs === null) { n++; continue; }
      let got;
      try {
        const r = call(f.id, ...jsArgs);
        got = { kind: 'ok', value: r === null ? '!NULL' : f.returns === 'list' ? r.map((x) => encodeValue(f.item, null, x, f.id)).join('|') : encodeValue(f.returns, f.item ?? null, r, f.id) };
        if (f.returns === 'string' && r !== null && !c.entry.wire) got.value = r; // 文字列は書き換え前のまま比べる
      } catch (e) {
        assert.ok(e instanceof HikariKitError, String(e && e.stack));
        got = { kind: 'err', value: e.code };
      }
      assert.ok(judge(c.entry, f.returns, c.expect, got.kind, got.value), `API ${c.label} ${JSON.stringify(wire)}: 期待 ${JSON.stringify(c.expect)} / 結果 ${JSON.stringify(got.value)}`);
      n++;
    }
    assert.equal(n, cases.length);
  });
}
