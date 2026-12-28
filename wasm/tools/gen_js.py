#!/usr/bin/env python3
"""catalog/functions.json と js/core.js から、dist/ に JavaScript の API を書き出す。

  dist/index.mjs      ESM
  dist/index.cjs      CommonJS
  dist/index.d.ts     型定義（ESM 用）。dist/index.d.cts は同じ内容（CommonJS 用）
  dist/hikarikit.wasm  （build.sh が置く）

使い方: python3 wasm/tools/gen_js.py   Python 3.9 以上・標準ライブラリだけ。
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
WASM = os.path.dirname(HERE)
ROOT = os.path.dirname(WASM)
DIST = os.path.join(WASM, "dist")

# まだ Rust 版・wasm に移していないモジュール。一覧に入れない（日付の拡充 4 モジュールは移した）。
NOT_YET_MODULES = set()   # まだ Rust 版・wasm に移していないモジュール（無し）

# 値が無い（null）を返しうる関数
NULLABLE = {"dates.holidays.name_of", "number.public_codes.prefecture_name", "dates.calendar.closed_reason"}


def camel(s):
    head, *rest = s.split("_")
    return head + "".join(w[:1].upper() + w[1:] for w in rest)


def spec_of(f):
    params = []
    for p in f["params"]:
        d = {"name": camel(p["name"]), "type": p["type"]}
        if p.get("item"):
            d["item"] = p["item"]
        if p.get("optional"):
            d["optional"] = True
        params.append(d)
    ret = {"type": f["returns"]}
    if f.get("item"):
        ret["item"] = f["item"]
    return {"id": f["id"], "module": f["module"], "cls": camel(f["id"].split(".")[1]),
            "name": camel(f["id"].split(".")[2]), "label": f["label"], "params": params, "returns": ret}


def ts_in(t, item=None):
    if t in ("int", "enum"):
        return "number"
    if t == "long":
        return "Int64"
    if t == "string":
        return "string"
    if t == "bool":
        return "boolean"
    if t == "date":
        return "DateInput"
    if t == "bytes":
        return "Uint8Array | ArrayBuffer"
    if t == "table":
        return "ReadonlyArray<ReadonlyArray<string | number | bigint>>"
    if t == "list":
        return "ReadonlyArray<%s>" % ts_in(item)
    raise ValueError(t)


def ts_out(t, item, nullable):
    if t == "list":      # 一覧は要素の型の配列（要素は int → number・date と string → string）
        return ts_out(item, None, False) + "[]" + (" | null" if nullable else "")
    base = {"int": "number", "enum": "number", "long": "bigint", "string": "string", "bool": "boolean",
            "date": "string", "bytes": "Uint8Array", "table": "string[][]"}[t]
    return base + (" | null" if nullable else "")


def doc(f, src):
    lines = ["/**", " * " + f["label"]]
    if f.get("note"):
        lines.append(" * " + f["note"])
    for p, s in zip(f["params"], src):
        extra = ""
        for key in ("enum", "flags"):
            if p.get(key):
                items = "、".join("%s=%s" % (k, v) for k, v in p[key].items())
                extra = "（%s）" % (items if key == "enum" else "足し合わせ: " + items)
        lines.append(" * @param %s %s%s%s" % (s["name"], p["label"], extra, "。省略可" if p.get("optional") else ""))
    lines.append(" */")
    return lines


def build_dts(funcs, specs):
    out = ["// JP Hikari Kit WebAssembly 版の型定義（tools/gen_js.py が書き出す。直接は直さない）", "",
           "/** 日付。`'YYYY-MM-DD'` か `{ year, month, day }`（月は 1〜12）。JavaScript の Date は受け取らない（`fromJsDate` で直す） */",
           "export type DateInput = string | { readonly year: number; readonly month: number; readonly day: number };",
           "/** 金額・長い整数。bigint を勧める（number は安全な整数だけ、文字列は 10 進の数字） */",
           "export type Int64 = bigint | number | string;", "",
           "/** `.wasm` の渡し方。省略すると、同じ場所の `hikarikit.wasm` を（Node は fs、ブラウザは fetch で）読む */",
           "export type WasmSource = string | URL | Request | Response | Promise<Response> | ArrayBuffer | ArrayBufferView | WebAssembly.Module;",
           "/** .wasm を読み込む（一度だけ） */",
           "export function init(source?: WasmSource): Promise<void>;",
           "/** 同期版（バイト列か Module を渡す。Node では省略すると fs で読む） */",
           "export function initSync(source?: ArrayBuffer | ArrayBufferView | WebAssembly.Module): void;",
           "/** 読み込み済みか */",
           "export function isReady(): boolean;",
           "/** この版の情報 */",
           "export function info(): { language: string; version: string; functions: number };",
           "/** `JavaScript の Date` → `{ year, month, day }`（ローカルの年月日） */",
           "export function fromJsDate(d: Date): { year: number; month: number; day: number };", "",
           "/** 関数のエラー。`code` は正解表と同じ書き方（`!RANGE`・`!INVALID@3` など） */",
           "export class HikariKitError extends Error {",
           "  readonly code: string;",
           "  /** エラー番号（`HK-CSV-0001` など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く */",
           "  readonly errorCode: string | null;",
           "  readonly kind: 'RANGE' | 'INVALID' | 'PARSE' | 'PROTOCOL' | 'INTERNAL' | string;",
           "  /** 文字モジュールの `!INVALID@位置`（0 始まり） */",
           "  readonly position: number | null;",
           "  /** 全銀ファイルの `!INVALID@レコード:項目` */",
           "  readonly record: number | null;",
           "  readonly field: string | null;",
           "  constructor(code: string, message?: string);",
           "}", "",
           "export interface FunctionInfo {",
           "  readonly id: string; readonly module: string; readonly cls: string; readonly name: string; readonly label: string;",
           "  readonly params: ReadonlyArray<{ readonly name: string; readonly type: string; readonly item?: string; readonly optional?: boolean }>;",
           "  readonly returns: { readonly type: string; readonly item?: string };",
           "}",
           "/** 呼べる %d の関数の一覧 */" % len(funcs),
           "export const functions: ReadonlyArray<FunctionInfo>;",
           "/** id（`dates.wareki.format`）で呼ぶ（型は付かない） */",
           "export function call(id: string, ...args: unknown[]): unknown;", ""]
    mods = {}
    for f, s in zip(funcs, specs):
        mods.setdefault(s["module"], {}).setdefault(s["cls"], []).append((f, s))
    for mod, classes in mods.items():
        out.append("export const %s: {" % mod)
        for cls, items in classes.items():
            out.append("  %s: {" % cls)
            for f, s in items:
                for l in doc(f, s["params"]):
                    out.append("    " + l)
                ps = []
                for i, p in enumerate(s["params"]):
                    tail_optional = all(q.get("optional") for q in s["params"][i:])
                    ps.append("%s%s: %s" % (p["name"], "?" if p.get("optional") and tail_optional else "",
                                           ts_in(p["type"], p.get("item")) + (" | null" if p.get("optional") else "")))
                ret = ts_out(f["returns"], f.get("item"), f["id"] in NULLABLE)
                out.append("    %s(%s): %s;" % (s["name"], ", ".join(ps), ret))
            out.append("  };")
        out.append("};")
        out.append("")
    return "\n".join(out)


ESM_HEAD = """// JP Hikari Kit WebAssembly 版（ESM）。tools/gen_js.py が書き出す。直接は直さない。
const DEFAULT_URL = new URL('./hikarikit.wasm', import.meta.url);
async function readLocal(src) {
  const fsp = await import(/* webpackIgnore: true */ 'node:fs/promises');
  return fsp.readFile(typeof src === 'string' && /^file:/.test(src) ? new URL(src) : src);
}
function readLocalSync(src) {
  const get = typeof process !== 'undefined' && process.getBuiltinModule;
  if (!get) throw new Error('hikarikit: この Node では initSync() にバイト列を渡してください（await init() を使うのが簡単です）');
  return get('node:fs').readFileSync(src);
}
"""

CJS_HEAD = """'use strict';
// JP Hikari Kit WebAssembly 版（CommonJS）。tools/gen_js.py が書き出す。直接は直さない。
const DEFAULT_URL = require('node:path').join(__dirname, 'hikarikit.wasm');
async function readLocal(src) {
  return require('node:fs').promises.readFile(typeof src === 'string' && /^file:/.test(src) ? new URL(src) : src);
}
function readLocalSync(src) {
  return require('node:fs').readFileSync(src);
}
"""


def main():
    funcs = [f for f in json.load(open(os.path.join(ROOT, "catalog", "functions.json"), encoding="utf-8"))["functions"]
             if f["module"] not in NOT_YET_MODULES]
    specs = [spec_of(f) for f in funcs]
    core = open(os.path.join(WASM, "js", "core.js"), encoding="utf-8").read()
    core = core.replace("/*@SPEC@*/", json.dumps(specs, ensure_ascii=False, separators=(",", ":")))
    modules = []
    for s in specs:
        if s["module"] not in modules:
            modules.append(s["module"])
    names = ["init", "initSync", "isReady", "info", "call", "functions", "fromJsDate", "HikariKitError", "_protocol"]
    esm_exports = "\nexport { %s };\n" % ", ".join(names)
    esm_exports += "".join("export const %s = api.%s;\n" % (m, m) for m in modules)
    esm_exports += "export default { %s };\n" % ", ".join(names + ["...api"])
    cjs_exports = "\nmodule.exports = { %s };\n" % ", ".join(names + ["...api"])
    os.makedirs(DIST, exist_ok=True)
    open(os.path.join(DIST, "index.mjs"), "w", encoding="utf-8").write(ESM_HEAD + core + esm_exports)
    open(os.path.join(DIST, "index.cjs"), "w", encoding="utf-8").write(CJS_HEAD + core + cjs_exports)
    dts = build_dts(funcs, specs)
    open(os.path.join(DIST, "index.d.ts"), "w", encoding="utf-8").write(dts)
    open(os.path.join(DIST, "index.d.cts"), "w", encoding="utf-8").write(dts)
    print("書き出し: %d 関数・%d モジュール" % (len(specs), len(modules)))


if __name__ == "__main__":
    main()
