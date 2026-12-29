// report.break・report.page・report.format。手本は Python 版 hikarikit/report/report.py。
import { absB, invalid, parseSpec, rangeError, specInt } from '../bizcore/index.js';
import { fmtAns, fmtDec, needList, needRows, parseDec, rescale } from '../bizcore/scaled.js';
import * as ec from './error_codes.js';
import * as com from '../com_error_codes.js';
import { lookAt } from '../com_error_detail.js';

type Rows = readonly (readonly string[])[];

const KEY_MAX = 8;
const PER_PAGE_MAX = 1000;

function digitsOnly(s: string): boolean {
  if (s.length === 0) return false;
  for (const c of s) if (!('0' <= c && c <= '9')) return false;
  return true;
}

/** `1,2,3`（1 始まりの列番号）→ リスト。重複・0・形の誤りは !INVALID@what。 */
function cols(s: string, what: string): number[] {
  if (s === '') return [];
  const out: number[] = [];
  for (const p of s.split(',')) {
    if (!digitsOnly(p) || p.length > 4 || Number(p) < 1) throw invalid(what, '列番号が不正です', ec.BAD_COLUMN_LIST);
    const v = Number(p);
    if (out.includes(v)) throw invalid(what, '列番号が重複しています', ec.BAD_COLUMN_LIST);
    out.push(v);
  }
  return out;
}

/** 全部の行の列数が同じであること（列数を返す）。 */
function rect(rows: Rows, minw = 1): number {
  if (rows.length === 0) return 0;
  const w = rows[0]!.length;
  for (const r of rows) {
    if (r.length !== w) throw invalid(null, '行の列数がそろっていません', ec.RAGGED_ROWS);
  }
  if (w < minw) throw invalid(null, '列がありません', ec.NO_COLUMNS);
  return w;
}

/** 各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0。 */
function levels(rows: Rows, keys: readonly number[]): number[] {
  const out: number[] = [];
  rows.forEach((r, i) => {
    let lv = 0;
    if (i > 0) {
      for (let j = 0; j < keys.length; j++) {
        const k = keys[j]!;
        if (r[k - 1] !== rows[i - 1]![k - 1]) {
          lv = j + 1;
          break;
        }
      }
    }
    out.push(lv);
  });
  return out;
}

const BREAK_KNOWN = ['keys', 'sum', 'grand', 'labelcol', 'single', 'detail', 'g'];
for (let i = 1; i <= KEY_MAX; i++) BREAK_KNOWN.push(`s${i}`);
const RUN_KNOWN = ['keys', 'sum'];
const PAGE_KNOWN = ['head', 'keep', 'newpage'];
const BLANK_KNOWN = ['cols', 'mode', 'starts'];

/** キーが変わる所（report.break.*） */
export class Break {
  static insertTotals(table: Rows, spec: string): string[][] {
    try {
      const rows = needRows(table);
      const sp = parseSpec(spec, BREAK_KNOWN);
      const keys = cols(sp.get('keys') ?? '', 'keys');
      const sums = cols(sp.get('sum') ?? '', 'sum');
      const grand = Number(specInt(sp, 'grand', { lo: 0, hi: 1, default: 1 }));
      const single = Number(specInt(sp, 'single', { lo: 0, hi: 1, default: 1 }));
      const detail = Number(specInt(sp, 'detail', { lo: 0, hi: 1, default: 1 }));
      const lc = sp.get('labelcol');
      let labelcol: number | null = null;
      if (lc !== undefined) {
        const lcs = cols(lc, 'labelcol');
        if (lcs.length !== 1) throw invalid('labelcol', 'labelcol は列 1 つです', ec.BAD_LABEL_COLUMN);
        labelcol = lcs[0]!;
      }
      if (keys.length > KEY_MAX) throw invalid('keys', 'キーは 8 つまでです', ec.TOO_MANY_KEYS);
      if (keys.some((k) => sums.includes(k))) throw invalid('sum', 'キーの列は合計できません', ec.SUM_KEY_OVERLAP);
      if (labelcol !== null && (keys.includes(labelcol) || sums.includes(labelcol))) {
        throw invalid('labelcol', '見出しの列がキー・合計の列と重なっています', ec.BAD_LABEL_COLUMN);
      }
      const nKeys = keys.length;
      const labels = new Map<number, string>();
      for (let j = 1; j <= nKeys; j++) labels.set(j, sp.get(`s${j}`) ?? '小計');
      const glabel = sp.get('g') ?? '合計';
      for (const name of sp.keys()) {
        if (name.startsWith('s') && digitsOnly(name.slice(1)) && Number(name.slice(1)) > nKeys) {
          throw invalid(name, 'キーの数より大きい段の見出しです', ec.BAD_LEVEL_LABEL);
        }
      }
      const w = rect(rows);
      for (const c of [...keys, ...sums, ...(labelcol !== null ? [labelcol] : [])]) {
        if (c > w) throw invalid(null, '列番号が列数を超えています', ec.COLUMN_OUT_OF_TABLE);
      }
      if (rows.length === 0) return [];
      // 合計する列ごとの桁数
      const sc = new Map<number, number>();
      const xs = new Map<number, bigint[]>();
      for (const c of sums) {
        const ps = rows.map((r) => parseDec(r[c - 1]!));
        let S = 0;
        for (const [, s] of ps) if (s > S) S = s;
        sc.set(c, S);
        xs.set(c, ps.map(([m, s]) => rescale(m, s, S)));
      }
      const lv = levels(rows, keys);
      const n = rows.length;
      const out: string[][] = [];
      // 段ごとの小計の積み上げ（0 番目は全体の合計）。積み上げは 64 ビットを超えてよい
      const newAcc = (): Map<number, bigint> => new Map(sums.map((c) => [c, 0n]));
      const acc: Map<number, bigint>[] = [];
      for (let i = 0; i <= nKeys; i++) acc.push(newAcc());
      const cnt: number[] = new Array<number>(nKeys + 1).fill(0);

      const totalRow = (level: number, iLast: number): string[] => {
        const row: string[] = new Array<string>(w).fill('');
        for (let j = 0; j < level; j++) row[keys[j]! - 1] = rows[iLast]![keys[j]! - 1]!;
        for (const c of sums) row[c - 1] = fmtAns(acc[level]!.get(c)!, sc.get(c)!);
        if (labelcol !== null) row[labelcol - 1] = level >= 1 ? labels.get(level)! : glabel;
        return [level >= 1 ? `S${level}` : 'G', ...row];
      };

      const close = (levelFrom: number, iLast: number): void => {
        for (let lev = nKeys; lev >= levelFrom; lev--) {
          if (cnt[lev]! >= 2 || single === 1) out.push(totalRow(lev, iLast));
          acc[lev] = newAcc();
          cnt[lev] = 0;
        }
      };

      for (let i = 0; i < n; i++) {
        if (i > 0 && lv[i]! > 0) close(lv[i]!, i - 1);
        if (detail === 1) out.push(['D', ...rows[i]!]);
        for (let lev = 0; lev <= nKeys; lev++) {
          for (const c of sums) acc[lev]!.set(c, acc[lev]!.get(c)! + xs.get(c)![i]!);
          cnt[lev]! += 1;
        }
      }
      close(1, n - 1);
      if (grand === 1) out.push(totalRow(0, n - 1));
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_BREAK_INSERT_TOTALS, [table, spec]);
    }
  }

  static breakLevels(table: Rows, keys: string): number[] {
    try {
      const rows = needRows(table);
      const ks = cols(keys, 'keys');
      if (ks.length > KEY_MAX) throw invalid('keys', 'キーは 8 つまでです', ec.TOO_MANY_KEYS);
      const w = rect(rows);
      if (ks.some((k) => k > w)) throw invalid(null, '列番号が列数を超えています', ec.COLUMN_OUT_OF_TABLE);
      return levels(rows, ks);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BREAK_BREAK_LEVELS, [table, keys]);
    }
  }

  static runningTotal(table: Rows, spec: string): string[] {
    try {
      const rows = needRows(table);
      const sp = parseSpec(spec, RUN_KNOWN);
      const keys = cols(sp.get('keys') ?? '', 'keys');
      const sc = cols(sp.get('sum') ?? '', 'sum');
      if (sc.length !== 1) throw invalid('sum', 'sum は列 1 つです', ec.BAD_SUM_COUNT);
      if (keys.length > KEY_MAX) throw invalid('keys', 'キーは 8 つまでです', ec.TOO_MANY_KEYS);
      const w = rect(rows);
      if ([...keys, ...sc].some((k) => k > w)) throw invalid(null, '列番号が列数を超えています', ec.COLUMN_OUT_OF_TABLE);
      const ps = rows.map((r) => parseDec(r[sc[0]! - 1]!));
      let S = 0; // rows が空なら上の列番号の検査（合計の列 1 つは 1 以上）で弾かれる
      for (const [, s] of ps) if (s > S) S = s;
      const xs = ps.map(([m, s]) => rescale(m, s, S));
      const lv = levels(rows, keys);
      const out: string[] = [];
      let t = 0n;
      xs.forEach((x, i) => {
        if (lv[i]! > 0) t = 0n;
        t += x;
        out.push(fmtAns(t, S));
      });
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_BREAK_RUNNING_TOTAL, [table, spec]);
    }
  }
}

function kindsOk(ks: readonly string[]): readonly string[] {
  for (const k of ks) {
    const cp = Array.from(k);
    if (!(k === 'D' || k === 'G' || (cp.length === 2 && cp[0] === 'S' && '1' <= cp[1]! && cp[1]! <= '8'))) {
      throw invalid(null, '行の種類が不正です', ec.BAD_ROW_KIND);
    }
  }
  return ks;
}

function pageStarts(kinds: readonly string[], perPage: number, sp: Map<string, string>): number[] {
  const head = Number(specInt(sp, 'head', { lo: 0, hi: PER_PAGE_MAX, default: 0 }));
  const keep = Number(specInt(sp, 'keep', { lo: 0, hi: 1, default: 1 }));
  const newpage = Number(specInt(sp, 'newpage', { lo: 0, hi: KEY_MAX, default: 0 }));
  const cap = perPage - head;
  if (cap < 1) throw invalid('head', '見出しの行数が 1 ページの行数以上です', ec.HEAD_TOO_LARGE);
  const n = kinds.length;
  const starts: number[] = [];
  if (n === 0) return starts;
  let pageStart = 0;
  starts.push(0);
  let forced = false;
  for (let i = 0; i < n; i++) {
    if (i > pageStart) {
      const cnt = i - pageStart;
      let newp = false;
      let j = i;
      if (forced) {
        newp = true;
        j = i;
      } else if (cnt >= cap) {
        newp = true;
        j = i;
        if (keep === 1 && kinds[i] !== 'D') {
          let t = i;
          while (t > pageStart + 1 && kinds[t] !== 'D') t -= 1;
          if (kinds[t] === 'D') j = t;
        }
      }
      if (newp) {
        starts.push(j);
        pageStart = j;
      }
    }
    const k = kinds[i]!;
    forced = newpage > 0 && k[0] === 'S' && Number(k[1]) <= newpage;
  }
  return starts;
}

function perPageOk(v: number): number {
  if (v < 1) throw invalid(null, '1 ページの行数は 1 以上です', ec.PER_PAGE_TOO_SMALL);
  if (v > PER_PAGE_MAX) throw rangeError('1 ページの行数は 1000 までです', ec.PER_PAGE_TOO_LARGE);
  return v;
}

/** 改ページ（report.page.*） */
export class Page {
  static breaks(kinds: readonly string[], perPage: number, spec: string): number[] {
    try {
      const ks = kindsOk(needList(kinds));
      const pp = perPageOk(perPage);
      const sp = parseSpec(spec, PAGE_KNOWN);
      return pageStarts(ks, pp, sp).map((s) => s + 1);
    } catch (err) {
      throw lookAt(err, ec.LOOK_PAGE_BREAKS, [kinds, perPage, spec]);
    }
  }

  static numbers(kinds: readonly string[], perPage: number, spec: string): number[] {
    try {
      const ks = kindsOk(needList(kinds));
      const pp = perPageOk(perPage);
      const sp = parseSpec(spec, PAGE_KNOWN);
      const starts = pageStarts(ks, pp, sp);
      const out: number[] = [];
      let pg = 0;
      let nxt = 0;
      for (let i = 0; i < ks.length; i++) {
        while (nxt < starts.length && starts[nxt]! <= i) {
          pg += 1;
          nxt += 1;
        }
        out.push(pg);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_PAGE_NUMBERS, [kinds, perPage, spec]);
    }
  }

  static carry(amounts: readonly string[], pages: readonly (number | bigint)[]): string[][] {
    try {
      const items = needList(amounts);
      const ps = needList(pages).map((p) => Number(p));
      if (items.length !== ps.length) throw invalid(null, '件数が違います', ec.COUNT_MISMATCH);
      if (ps.length === 0) return [];
      let bad = ps[0] !== 1;
      for (let i = 1; i < ps.length && !bad; i++) {
        const dlt = ps[i]! - ps[i - 1]!;
        if (dlt !== 0 && dlt !== 1) bad = true;
      }
      if (bad) throw invalid(null, 'ページ番号は 1 から 0 か 1 ずつ増えます', ec.BAD_PAGE_NUMBERS);
      const parsed = items.map((a) => (a !== '' ? parseDec(a) : null));
      let S = 0;
      for (const pr of parsed) if (pr && pr[1] > S) S = pr[1];
      const xs = parsed.map((pr) => (pr ? rescale(pr[0], pr[1], S) : 0n));
      const npage = ps[ps.length - 1]!;
      const tot: bigint[] = new Array<bigint>(npage + 1).fill(0n);
      ps.forEach((p, i) => {
        tot[p]! += xs[i]!;
      });
      const out: string[][] = [];
      let cin = 0n;
      for (let p = 1; p <= npage; p++) {
        const cout = cin + tot[p]!;
        out.push([String(p), fmtAns(cin, S), fmtAns(tot[p]!, S), fmtAns(cout, S)]);
        cin = cout;
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_PAGE_CARRY, [amounts, pages]);
    }
  }
}

function cpWidth(ch: string): number {
  const o = ch.codePointAt(0)!;
  if (o < 0x20 || o === 0x7f) throw invalid(null, '制御文字は幅を決められません', ec.CONTROL_CHAR);
  if ((o >= 0x20 && o <= 0x7e) || (o >= 0xff61 && o <= 0xff9f)) return 1;
  return 2;
}

function width(s: string): number {
  let t = 0;
  for (const c of s) t += cpWidth(c);
  return t;
}

const FW_DIGIT = Array.from('０１２３４５６７８９');

function needRange(v: number, lo: number, hi: number, code: string = com.BAD_ENUM): number {
  if (v < lo || v > hi) throw invalid(null, '範囲の外です', code);
  return v;
}

/** 表示の整え（report.format.*） */
export class Format {
  static blankRepeats(table: Rows, spec: string): string[][] {
    try {
      const rows = needRows(table);
      const sp = parseSpec(spec, BLANK_KNOWN);
      const cs = cols(sp.get('cols') ?? '', 'cols');
      const mode = Number(specInt(sp, 'mode', { lo: 0, hi: 1, default: 0 }));
      const st = cols(sp.get('starts') ?? '', 'starts');
      const w = rect(rows);
      if (cs.some((c) => c > w)) throw invalid(null, '列番号が列数を超えています', ec.COLUMN_OUT_OF_TABLE);
      const starts = new Set(st);
      const out: string[][] = [];
      rows.forEach((r, i) => {
        const row = [...r];
        if (i > 0 && !starts.has(i + 1)) {
          const prev = rows[i - 1]!;
          let same = true;
          for (const c of cs) {
            const eq = r[c - 1] === prev[c - 1];
            if (mode === 0) {
              same = same && eq;
              if (same) row[c - 1] = '';
            } else if (eq) row[c - 1] = '';
          }
        }
        out.push(row);
      });
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_FORMAT_BLANK_REPEATS, [table, spec]);
    }
  }

  static displayWidth(text: string): number {
    try {
      return width(text);
    } catch (err) {
      throw lookAt(err, ec.LOOK_FORMAT_DISPLAY_WIDTH, [text]);
    }
  }

  static fit(text: string, w0: number, align: number, overflow: number): string {
    const text$0 = text;
    try {
      const w = needRange(w0, 0, 1000, ec.BAD_WIDTH);
      const al = needRange(align, 0, 2);
      const ov = needRange(overflow, 0, 1);
      let tw = width(text);
      if (tw > w) {
        if (ov === 0) throw rangeError('幅に入りません', ec.TEXT_TOO_WIDE);
        const cut: string[] = [];
        let acc = 0;
        for (const ch of text) {
          const cw = cpWidth(ch);
          if (acc + cw > w) break;
          cut.push(ch);
          acc += cw;
        }
        text = cut.join('');
        tw = acc;
      }
      const extra = w - tw;
      if (al === 0) return text + ' '.repeat(extra);
      if (al === 1) return ' '.repeat(extra) + text;
      const left = Math.floor(extra / 2);
      return ' '.repeat(left) + text + ' '.repeat(extra - left);
    } catch (err) {
      throw lookAt(err, ec.LOOK_FORMAT_FIT, [text$0, w0, align, overflow]);
    }
  }

  static amount(value: string, w0: number, negStyle: number, comma: boolean, fullwidth: boolean): string {
    try {
      const [m, sc] = parseDec(value);
      const w = needRange(w0, 0, 1000, ec.BAD_WIDTH);
      const ns = needRange(negStyle, 0, 4);
      const neg = m < 0n;
      const body = fmtDec(absB(m), sc);
      const dot = body.indexOf('.');
      let ip = dot < 0 ? body : body.slice(0, dot);
      const fp = dot < 0 ? '' : body.slice(dot + 1);
      if (comma) {
        const g: string[] = [];
        while (ip.length > 3) {
          g.push(ip.slice(-3));
          ip = ip.slice(0, -3);
        }
        g.push(ip);
        ip = g.reverse().join(',');
      }
      let s = ip + (fp ? '.' + fp : '');
      if (fullwidth) {
        const res: string[] = [];
        for (const ch of s) {
          if (ch === ',') res.push('，');
          else if (ch === '.') res.push('．');
          else res.push(FW_DIGIT[Number(ch)]!);
        }
        s = res.join('');
      }
      if (neg) {
        if (ns === 0) s = (fullwidth ? '－' : '-') + s;
        else if (ns === 1) s = '▲' + s;
        else if (ns === 2) s = '△' + s;
        else if (ns === 3) s = fullwidth ? '（' + s + '）' : '(' + s + ')';
        else s = s + (fullwidth ? '－' : '-');
      }
      const tw = width(s);
      if (tw > w && w > 0) throw rangeError('幅に入りません', ec.TEXT_TOO_WIDE);
      const pad = fullwidth ? '　' : ' ';
      if (w > 0) {
        const div = fullwidth ? 2 : 1;
        const k = Math.floor((w - tw) / div);
        s = pad.repeat(k) + s;
        if ((w - tw) % div) s = ' ' + s;
      }
      return s;
    } catch (err) {
      throw lookAt(err, ec.LOOK_FORMAT_AMOUNT, [value, w0, negStyle, comma, fullwidth]);
    }
  }
}
