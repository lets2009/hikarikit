// functions.json の vectors（正解表との対応）を、呼び出しと期待値の組に展開する（tools/vectorlib.py の JavaScript 版）。
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
export const ROOT = join(HERE, '..', '..');
export const VECTORS = process.env.HIKARIKIT_VECTORS || join(ROOT, 'tests', 'vectors');
// まだ Rust 版・wasm に移していないモジュールは対象にしない（日付の拡充 4 モジュールは移した）
const NOT_YET_MODULES = new Set([]);   // まだ Rust 版・wasm に移していないモジュール（無し）
export const FUNCTIONS = JSON.parse(readFileSync(join(ROOT, 'catalog', 'functions.json'), 'utf8')).functions
  .filter((f) => !NOT_YET_MODULES.has(f.module));

const PLACEHOLDER = /\{([A-Za-z0-9_]+)(?::([^}]*))?\}/g;
const ERRORS = ['RANGE', 'INVALID', 'PARSE'];

export function readTable(path) {
  const sep = path.endsWith('.csv') ? ',' : '\t';
  let header = null;
  const rows = [];
  for (let line of readFileSync(path, 'utf8').split('\n')) {
    line = line.replace(/\r$/, '');
    if (line.startsWith('#')) continue;
    if (sep === ',' && line === '') continue;
    if (header === null) {
      header = line.split(sep);
      continue;
    }
    rows.push(line.split(sep));
  }
  if (rows.length && rows[rows.length - 1].length === 1 && rows[rows.length - 1][0] === '') rows.pop();
  return [header, rows];
}

function filter(name, arg, value, group) {
  switch (name) {
    case 'bool': return { 1: 'true', 0: 'false' }[value] ?? value;
    case 'list': return value.replaceAll(';', '|');
    case 'table': return value.replaceAll(':', '|');
    case 'lower': return value.startsWith('!') ? value : value.toLowerCase();
    case 'isneg1': return value === '-1' ? 'true' : 'false';
    case 'ok': return value.startsWith('!') ? 'false' : 'true';
    case 'null': return value === '' ? '!NULL' : value;
    case 'join': return group.join(';');
    case 'map': {
      const t = Object.fromEntries(arg.split(',').map((p) => { const i = p.indexOf('>'); return [p.slice(0, i), p.slice(i + 1)]; }));
      return t[value] ?? t['*'] ?? value;
    }
    case 'split': {
      const i = arg.lastIndexOf('|');
      const parts = value.split(arg.slice(0, i));
      return parts[Number(arg.slice(i + 1))] ?? '';
    }
    default: throw new Error('知らないフィルタ: ' + name);
  }
}

function fill(template, row, group, datdir) {
  return template.replace(PLACEHOLDER, (_, col, spec) => {
    if (!(col in row)) throw new Error('列がありません: ' + col);
    const value = row[col];
    if (spec) {
      const k = spec.indexOf('=');
      const name = k < 0 ? spec : spec.slice(0, k);
      const arg = k < 0 ? '' : spec.slice(k + 1);
      if (name === 'datfile') {
        if (value.startsWith('!')) return value;
        return readFileSync(join(arg ? join(dirname(datdir), arg) : datdir, value)).toString('hex');
      }
      return filter(name, arg, value, group ? group.map((r) => r[col]) : [value]);
    }
    return value;
  });
}

export function summarizeSchedule(table) {
  const rows = table ? table.split(';').map((r) => r.split('|')) : [];
  if (!rows.length) return '0\t\t\t0\t0';
  const tp = rows.reduce((a, r) => a + BigInt(r[1]), 0n);
  const ti = rows.reduce((a, r) => a + BigInt(r[3]), 0n);
  return [String(rows.length), rows[0].join('|'), rows[rows.length - 1].join('|'), String(tp), String(ti)].join('\t');
}

export function expand(entry) {
  const [header, rows] = readTable(join(VECTORS, entry.file));
  const datdir = join(VECTORS, 'zengin');
  const dicts = rows.map((r) => Object.fromEntries(header.map((h, i) => [h, r[i] ?? ''])));
  for (const [nw, spec] of Object.entries(entry.lookup || {})) {
    const [lh, lrows] = readTable(join(VECTORS, spec.file));
    const groups = new Map();
    for (const r of lrows) {
      const ld = Object.fromEntries(lh.map((h, i) => [h, r[i] ?? '']));
      if (!groups.has(ld[spec.key])) groups.set(ld[spec.key], []);
      groups.get(ld[spec.key]).push(ld[spec.value]);
    }
    for (const d of dicts) d[nw] = (groups.get(d[spec.key]) || []).join(spec.sep ?? ';');
  }
  const when = entry.when || {};
  const unless = entry.unless || {};
  let sel = dicts.filter((d) => Object.entries(when).every(([k, v]) => d[k] === v) &&
    !Object.entries(unless).some(([k, v]) => d[k] === v));
  let groups = null;
  if (entry.group_by) {
    groups = new Map();
    for (const d of sel) {
      if (!groups.has(d[entry.group_by])) groups.set(d[entry.group_by], []);
      groups.get(d[entry.group_by]).push(d);
    }
    sel = [...groups.values()].map((g) => g[0]);
  }
  const cases = [];
  sel.forEach((d, n) => {
    const g = groups ? groups.get(d[entry.group_by]) : null;
    const args = entry.args.map((a) => fill(a, d, g, datdir));
    let expect = fill(entry.expect, d, g, datdir);
    if (entry.summary === 'schedule') {
      const first = expect.split('\t')[0];
      if (first.startsWith('!')) expect = first;
    }
    if (entry.calc) {
      if (expect.includes('!')) return;
      const m = /^(-?\d+)([+-])(-?\d+)$/.exec(expect);
      expect = String(m[2] === '+' ? BigInt(m[1]) + BigInt(m[3]) : BigInt(m[1]) - BigInt(m[3]));
    }
    if (ERRORS.includes(expect)) expect = '!' + expect;
    cases.push({ args, expect, label: `${entry.file}:${n + 1}`, entry });
  });
  return cases;
}
