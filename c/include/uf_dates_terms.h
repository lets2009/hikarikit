/*
 * JP Hikari Kit 締め・支払い・契約の期間モジュール（C 版）  dates_terms（関数の id は dates.terms.*）
 *
 * 手本は Python 版 python/hikarikit/dates_terms/、説明書は docs/dates-terms.md、共通の正解表は tests/vectors/dates_terms_*.tsv。
 * 依存: bizcore・dates_calc・dates_calendar。浮動小数点なし。エラーの作りは uf_bizcore.h の冒頭（int を返し、場所は err に書く）。
 *
 * - 日付は uf_ymd（uf_dates_calc.h。0001-01-01〜9999-12-31。存在しない日は UF_ERR_INVALID）。年月は "YYYY-MM"。
 * - 締め日 closing_day は 0〜31（0 と 31 は月末。外は INVALID）。カレンダー calendar は dates_calendar の定義の文字列（空は全部営業日）。
 *   カレンダーの定義の誤りは INVALID で、場所は err->where（!INVALID@場所）。
 * - 休みの日の寄せ方 adjust: 0 寄せない・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌）。端数処理 mode: 0〜3。
 *   列挙の番号の誤りは INVALID（書き方・カレンダーの読み取りより先）。
 * - 日付の一覧（closing_dates など）は確保して *out に返す（uf_free で解放。空なら NULL・件数 0）。2 つ組（closing_period など）は out[2]。
 *   失敗したときは何も確保されない。文字列の答えも確保して返す（uf_free で解放）。
 */
#ifndef UF_DATES_TERMS_H
#define UF_DATES_TERMS_H

#include "uf_bizcore.h"
#include "uf_dates_calc.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ---- 締めと支払いの書き方・締め・月度・支払日・手形 ---- */
/* 日本語か spec（close=20;after=1;pay=10 / close=0;days=60）を決まった spec にする。読めない形は PARSE */
int uf_dates_terms_parse(uf_err *err, const char *text, char **out);
/* 日本語の書き方（20日締め翌月10日払い）にする */
int uf_dates_terms_format(uf_err *err, const char *text, char **out);
int uf_dates_terms_closing_date(uf_err *err, uf_ymd date, long long closing_day, uf_ymd *out);
int uf_dates_terms_closing_period(uf_err *err, uf_ymd date, long long closing_day, uf_ymd out[2]);
/* 年月 from_ym〜to_ym の月ごとの締め日（1,200 か月まで。外は RANGE。from が後なら空） */
int uf_dates_terms_closing_dates(uf_err *err, const char *from_ym, const char *to_ym, int closing_day, uf_ymd **out, size_t *n);
/* naming 0 期間の終わりの月・1 期間の始まりの月（締め日 0〜28 だけ） */
int uf_dates_terms_fiscal_month(uf_err *err, uf_ymd date, int closing_day, int naming, char **out);
int uf_dates_terms_fiscal_month_range(uf_err *err, const char *ym, int closing_day, int naming, uf_ymd out[2]);
int uf_dates_terms_payment_date(uf_err *err, uf_ymd date, const char *terms, const char *calendar, int adjust, uf_ymd *out);
int uf_dates_terms_payment_dates(uf_err *err, const char *from_ym, const char *to_ym, const char *terms, const char *calendar,
                                 int adjust, uf_ymd **out, size_t *n);
/* 手形のサイト（90日・3か月・90d・3m） */
int uf_dates_terms_bill_due_date(uf_err *err, uf_ymd date, const char *site, const char *calendar, int adjust, uf_ymd *out);

/* ---- 契約・保証・更新・通知 ---- */
/* 期間は 1年・6か月・90日・2週間・1年6か月 など。first_day 0 は開始日を初日に入れる・1 は入れない */
int uf_dates_terms_contract_end(uf_err *err, uf_ymd start, const char *term, int first_day, uf_ymd *out);
int uf_dates_terms_warranty_end(uf_err *err, uf_ymd delivery, const char *term, uf_ymd *out);
int uf_dates_terms_renewal_end(uf_err *err, uf_ymd start, const char *term, int n, int first_day, uf_ymd *out);
int uf_dates_terms_current_term(uf_err *err, uf_ymd start, const char *term, uf_ymd on, int first_day, uf_ymd out[2]);
/* end_mode は月の戻し方（0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ） */
int uf_dates_terms_notice_deadline(uf_err *err, uf_ymd base, const char *notice, int end_mode, const char *calendar, int adjust, uf_ymd *out);

/* ---- 日割り（金額は 0〜10^12 円。同じ月の中の 2 日） ---- */
int uf_dates_terms_prorate(uf_err *err, long long amount, uf_ymd from, uf_ymd to, int basis, int mode, long long *out);
int uf_dates_terms_prorate_business(uf_err *err, long long amount, uf_ymd from, uf_ymd to, const char *calendar, int mode, long long *out);

/* ---- 繰り返しの予定（n は 1〜3700。営業日を調べる回数は 1 回の呼び出しで 300,000 回まで。超えたら RANGE） ---- */
int uf_dates_terms_recur_next(uf_err *err, const char *rule, uf_ymd anchor, uf_ymd from_date, int n, const char *calendar,
                              uf_ymd **out, size_t *nout);

/* ---- 内部の部品（kintai が使う。ふつうは直接使わない） ---- */
/* base（通日）を起算日として n か月（kind='m'）・n 日（'d'）の期間が満了する日（通日）。民法 143 条。範囲の外は RANGE を投げる */
long uf_terms_period_end(uf_ctx *c, long base, int kind, long long n);

#ifdef __cplusplus
}
#endif

#endif /* UF_DATES_TERMS_H */
