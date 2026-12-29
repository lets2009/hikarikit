// 契約の期間・保証・更新・通知の期限（関数 id `dates.terms.contract_end` ほか）。
import { invalid, parseError, rangeError } from '../bizcore/index.js';
import { addMonthsOrd } from '../dates_calc/calc.js';
import { chk, dateOf, dim, fromOrd, ordOf, toOrd, ymAdd } from '../dates_calc/core.js';
import { RENEW_LIMIT, TERM_DAYS_MAX, TERM_MONTHS_MAX, adjustDay, digitsAt, needEnum, parseCalendar, squash } from './util.js';
import * as ec from './error_codes.js';
import { lookAt, lookDate } from '../com_error_detail.js';

const KA = 'かヶケカヵ箇';

/**
 * `90日`・`90d`・`3か月`・`3m`・`1年`・`1年6か月`・`2週間`・`1週間3日` など → ['m' か 'd', 数]。
 * 月の仲間（年・月）と日の仲間（週・日）を混ぜると !PARSE。0 は !INVALID。
 */
export function parsePeriod(text: string): ['m' | 'd', number] {
  const s = squash(text);
  if (s === '') throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
  let i = 0;
  let months: number | null = null;
  let days: number | null = null;
  const lastRank: Record<string, number> = { m: -1, d: -1 };
  while (i < s.length) {
    if (!(s[i]! >= '0' && s[i]! <= '9')) throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
    const [v, j0] = digitsAt(s, i, 7);
    let j = j0;
    if (j >= s.length) throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
    let grp: 'm' | 'd';
    let rank: number;
    let mult: number;
    if (s[j] === '年' || s[j] === 'y') {
      grp = 'm'; rank = 0; mult = 12; j += 1;
    } else if (KA.includes(s[j]!) && s.startsWith('月', j + 1)) {
      grp = 'm'; rank = 1; mult = 1; j += 2;
    } else if (s[j] === '月' || s[j] === 'm') {
      grp = 'm'; rank = 1; mult = 1; j += 1;
    } else if (s.startsWith('週間', j)) {
      grp = 'd'; rank = 0; mult = 7; j += 2;
    } else if (s[j] === '週' || s[j] === 'w') {
      grp = 'd'; rank = 0; mult = 7; j += 1;
    } else if (s[j] === '日' || s[j] === 'd') {
      grp = 'd'; rank = 1; mult = 1; j += 1;
    } else {
      throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
    }
    if (rank <= lastRank[grp]!) throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
    lastRank[grp] = rank;
    if (j < s.length && s[j] === '間' && !(rank === 0 && grp === 'd')) j += 1;
    if (grp === 'm') months = (months ?? 0) + v * mult;
    else days = (days ?? 0) + v * mult;
    i = j;
  }
  if (months !== null && days !== null) throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
  if (months !== null) {
    if (months === 0) throw invalid(null, '期間が 0 です', ec.BAD_TERM_LENGTH);
    if (months > TERM_MONTHS_MAX) throw rangeError('期間が長すぎます', ec.TERM_TOO_LONG);
    return ['m', months];
  }
  if (days === 0) throw invalid(null, '期間が 0 です', ec.BAD_TERM_LENGTH);
  if ((days as number) > TERM_DAYS_MAX) throw rangeError('期間が長すぎます', ec.TERM_TOO_LONG);
  return ['d', days as number];
}

/**
 * base 日（通日）を起算日として n か月（kind='m'）・n 日（'d'）の期間が満了する日（通日）。
 * 民法 143 条: 月は応当日の前日、応当日がなければその月の末日。
 */
export function periodEnd(base: number, kind: 'm' | 'd', n: number): number {
  if (kind === 'd') return chk(base + n - 1);
  const [y, m, d] = fromOrd(base);
  const [y2, m2] = ymAdd(y, m, n);
  if (d <= dim(y2, m2)) return toOrd(y2, m2, d) - 1;
  return toOrd(y2, m2, dim(y2, m2));
}

function needFirstDay(firstDay: number): void {
  needEnum(firstDay, [0, 1]);
}

/** 期間の起算日（初日を入れるなら開始日、入れないなら翌日） */
function firstBase(start: number, firstDay: number): number {
  return firstDay === 0 ? start : chk(start + 1);
}

/**
 * 契約の期間・更新・通知（関数 id `dates.terms.*` のうち契約）。期間 term は `1年`・`6か月`・`90日`・`2週間`・`1年6か月` など。
 * firstDay（初日の扱い）: 0 開始日を初日に入れる・1 入れない（翌日から数える）。
 */
export class Contract {
  /** 開始日 start から期間 term の契約が満了する日 */
  static contractEnd(start: string, term: string, firstDay: number): string {
    try {
      needFirstDay(firstDay);
      const [kind, n] = parsePeriod(term);
      return dateOf(periodEnd(firstBase(ordOf(start), firstDay), kind, n));
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_CONTRACT_END, [lookDate(start), term, firstDay]);
    }
  }

  /** 引渡日 delivery の翌日から数えた保証期間の満了日 */
  static warrantyEnd(delivery: string, term: string): string {
    try {
      const [kind, n] = parsePeriod(term);
      return dateOf(periodEnd(chk(ordOf(delivery) + 1), kind, n));
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_WARRANTY_END, [lookDate(delivery), term]);
    }
  }

  /** 更新ごとの期間 term で n 回更新した後の満了日（n=0 は最初の期間の満了日。10,000 回まで） */
  static renewalEnd(start: string, term: string, n: number, firstDay: number): string {
    try {
      needFirstDay(firstDay);
      const [kind, k] = parsePeriod(term);
      if (n < 0) throw invalid(null, '更新の回数が負です', ec.BAD_COUNT);
      if (n > RENEW_LIMIT) throw rangeError('更新の回数は 10000 までです', ec.TOO_MANY_RENEWALS);
      let e = periodEnd(firstBase(ordOf(start), firstDay), kind, k);
      for (let i = 0; i < n; i++) e = periodEnd(chk(e + 1), kind, k);
      return dateOf(e);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_RENEWAL_END, [lookDate(start), term, n, firstDay]);
    }
  }

  /** 日 on を含む期間 [初日, 満了日]（開始日 start から更新を繰り返したもの）。on が start より前なら !INVALID */
  static currentTerm(start: string, term: string, on: string, firstDay: number): string[] {
    try {
      needFirstDay(firstDay);
      const [kind, k] = parsePeriod(term);
      const s = ordOf(start);
      const o = ordOf(on);
      const base = firstBase(s, firstDay);
      if (o < s) throw invalid(null, '調べる日が開始日より前です', ec.ON_BEFORE_START);
      let frm = s;
      let e = periodEnd(base, kind, k);
      let cnt = 0;
      while (e < o) {
        frm = chk(e + 1);
        e = periodEnd(frm, kind, k);
        cnt += 1;
        if (cnt > RENEW_LIMIT) throw rangeError('更新の回数が 10000 を超えます', ec.TOO_MANY_RENEWALS);
      }
      return [dateOf(frm), dateOf(e)];
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_CURRENT_TERM, [lookDate(start), term, lookDate(on), firstDay]);
    }
  }

  /**
   * 基準の日 base（満了日など）から notice（`60日`・`3か月`）さかのぼった通知の期限。
   * endMode は月の戻し方（0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ）、休みの日は adjust で寄せる。
   */
  static noticeDeadline(base: string, notice: string, endMode: number, calendar: string, adjust: number): string {
    try {
      needEnum(endMode, [0, 1, 2]);
      needEnum(adjust, [0, 1, 2, 3, 4]);
      const [kind, n] = parsePeriod(notice);
      const cal = parseCalendar(calendar);
      const b = ordOf(base);
      const d = kind === 'd' ? chk(b - n) : addMonthsOrd(b, -n, endMode);
      return dateOf(adjustDay(cal, d, adjust));
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_NOTICE_DEADLINE, [lookDate(base), notice, endMode, calendar, adjust]);
    }
  }
}
