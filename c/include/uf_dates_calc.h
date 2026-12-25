/*
 * JP Hikari Kit 日付の計算モジュール（C 版）  dates_calc
 *
 *   曜日 / 足し引き / 差 / 月と年 / 週 / 年度と四半期 / 期間 / 検査 / 元号・干支・学年
 *
 * - C99。標準ライブラリだけで動く。スレッド安全（内部に状態を持たない）。浮動小数点は使わない。
 * - 日付は uf_ymd（年・月・日）で受け渡し、内部では 0001-01-01 を 1 とする通日の整数で計算する。
 *   範囲は 0001-01-01〜9999-12-31（外は UF_ERR_RANGE）。存在しない日付を渡すと UF_ERR_INVALID。
 * - 戻り値は int。成功は UF_OK(0)、失敗は負のエラー番号（uf_common.h）。結果は出力用の引数に書く。
 *   エラーの種類（RANGE / INVALID）は日付モジュールと同じ。列挙の番号の誤りは UF_ERR_INVALID。
 * - 文字列の結果は呼び出し側のバッファ（buf, size）に書く（終端の '\0' を含めて入らなければ UF_ERR_BUFFER）。
 * - 一覧・表の結果は確保して返す。使い終わったら uf_calc_free（一覧）か uf_table_free（表）で解放する。
 *   失敗したときは何も確保されない（*out は NULL）。
 * - 仕様の元は Python 版（python/hikarikit/dates_calc/）と共通の正解表（tests/vectors/dates_ext_calc_*.tsv）。
 * - 祝日・和暦の元の表（uf_date.h の祝日）に依存する。
 */
#ifndef UF_DATES_CALC_H
#define UF_DATES_CALC_H

#include <stddef.h>

#include "uf_common.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ---- 型 -------------------------------------------------------------- */

typedef struct uf_ymd { int y, m, d; } uf_ymd;

/* 文字の表（行 × 列。cells[行 * ncols + 列] は確保した NUL 終端の UTF-8 文字列） */
typedef struct uf_table { size_t nrows, ncols; char **cells; } uf_table;

void uf_table_free(uf_table *t);   /* 中身を解放して空にする（NULL・空でも可） */
void uf_calc_free(void *p);        /* uf_calc_list_days などが返した一覧の解放 */

#define UF_LIST_LIMIT 3700         /* 一覧の要素・営業日を探す日数の上限（超えると UF_ERR_RANGE） */

/* ---- 列挙 -------------------------------------------------------------- */

enum { UF_WEEKDAY_ISO = 0, UF_WEEKDAY_SUN0 = 1 };                 /* weekday の style */
enum { UF_NAME_SHORT = 0, UF_NAME_LONG = 1, UF_NAME_EN3 = 2, UF_NAME_EN = 3 };   /* weekday_name の style */
enum { UF_END_CLAMP = 0, UF_END_OVERFLOW = 1, UF_END_KEEP = 2 };  /* add_months の月末の扱い */
enum { UF_LEAP_FEB28 = 0, UF_LEAP_MAR1 = 1 };                     /* add_years の 2/29 の扱い */
enum { UF_WEEK_MON = 0, UF_WEEK_SUN = 1 };                        /* 週の始まり */

/* ---- 曜日 -------------------------------------------------------------- */

/* 曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土 */
int uf_calc_weekday(uf_ymd d, int style, int *out);
/* 曜日の名前。style 0 「月」・1 「月曜日」・2 Mon・3 Monday */
int uf_calc_weekday_name(uf_ymd d, int style, char *buf, size_t size);
int uf_calc_is_weekend(uf_ymd d, int *out);
/* その日より後（include なら当日も）の最初の○曜日。weekday は ISO の 1〜7 */
int uf_calc_next_weekday(uf_ymd d, int weekday, int include, uf_ymd *out);
int uf_calc_prev_weekday(uf_ymd d, int weekday, int include, uf_ymd *out);
/* 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ UF_ERR_INVALID */
int uf_calc_nth_weekday(long long year, long long month, long long n, long long weekday, uf_ymd *out);

/* ---- 足し引き ---------------------------------------------------------- */

int uf_calc_add_days(uf_ymd d, long long n, uf_ymd *out);
int uf_calc_add_weeks(uf_ymd d, long long n, uf_ymd *out);
int uf_calc_add_months(uf_ymd d, long long n, int end_mode, uf_ymd *out);
int uf_calc_add_years(uf_ymd d, long long n, int leap_mode, uf_ymd *out);
int uf_calc_add_ymd(uf_ymd d, long long years, long long months, long long days, int end_mode, uf_ymd *out);

/* ---- 差 ---------------------------------------------------------------- */

int uf_calc_diff_days(uf_ymd from, uf_ymd to, long long *out);
int uf_calc_diff_weeks(uf_ymd from, uf_ymd to, long long *out);    /* 0 の方へ切り捨て */
int uf_calc_diff_months(uf_ymd from, uf_ymd to, long long *out);   /* 満の月数。to が前なら符号を逆に */
int uf_calc_diff_years(uf_ymd from, uf_ymd to, long long *out);    /* 0 の方へ切り捨て */
/* 年・月・日の 3 要素。to が from より前なら UF_ERR_INVALID */
int uf_calc_diff_ymd(uf_ymd from, uf_ymd to, long long out[3]);

/* ---- 月・年 ------------------------------------------------------------ */

int uf_calc_first_of_month(uf_ymd d, uf_ymd *out);
int uf_calc_end_of_month(uf_ymd d, uf_ymd *out);
int uf_calc_days_in_month(long long year, long long month, long long *out);
int uf_calc_is_leap_year(long long year, int *out);
int uf_calc_day_of_year(uf_ymd d, long long *out);
/* 年月は "YYYY-MM"。buf は 8 バイト以上 */
int uf_calc_add_year_month(const char *ym, long long n, char *buf, size_t size);
int uf_calc_diff_year_month(const char *from_ym, const char *to_ym, long long *out);
/* 両端を含む年月の一覧。*out は n * 8 バイトの 1 つの塊（各 "YYYY-MM\0"）。from が後なら空（*out は NULL・n=0）。
 * 3,700 個を超えると UF_ERR_RANGE */
int uf_calc_list_year_months(const char *from_ym, const char *to_ym, char **out, size_t *n);

/* ---- 週 ---------------------------------------------------------------- */

int uf_calc_week_start(uf_ymd d, int start, uf_ymd *out);
int uf_calc_week_end(uf_ymd d, int start, uf_ymd *out);
int uf_calc_iso_week(uf_ymd d, long long *out);
int uf_calc_iso_week_year(uf_ymd d, long long *out);
int uf_calc_week_of_month(uf_ymd d, int start, long long *out);

/* ---- 年度・四半期 ------------------------------------------------------ */

/* start_month は年度の始まりの月（1〜12）。年度の名前は始まる年 */
int uf_calc_fiscal_year(uf_ymd d, long long start_month, long long *out);
int uf_calc_fiscal_year_start(long long fiscal_year, long long start_month, uf_ymd *out);
int uf_calc_fiscal_year_end(long long fiscal_year, long long start_month, uf_ymd *out);
int uf_calc_fiscal_quarter(uf_ymd d, long long start_month, long long *out);
int uf_calc_quarter_start(uf_ymd d, long long start_month, uf_ymd *out);
int uf_calc_quarter_end(uf_ymd d, long long start_month, uf_ymd *out);
int uf_calc_fiscal_half(uf_ymd d, long long start_month, long long *out);   /* 1 上期・2 下期 */

/* ---- 期間 -------------------------------------------------------------- */

/* 両端を含む期間どうし。始めが終わりより後なら UF_ERR_INVALID */
int uf_calc_overlaps(uf_ymd a_from, uf_ymd a_to, uf_ymd b_from, uf_ymd b_to, int *out);
int uf_calc_overlap_days(uf_ymd a_from, uf_ymd a_to, uf_ymd b_from, uf_ymd b_to, long long *out);
/* 期間の日付の一覧。weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ（1〜127）。
 * from が後なら空。3,700 個を超えると UF_ERR_RANGE。*out は uf_calc_free で解放する */
int uf_calc_list_days(uf_ymd from, uf_ymd to, long long weekdays, uf_ymd **out, size_t *n);
/* "YYYY-MM-DD"（ゼロ埋め必須）で、実在する日なら 1。そうでなければ 0 */
int uf_calc_is_valid_date(const char *text);

/* ---- 暦の周辺 ---------------------------------------------------------- */

/* 元号（令和 など）。1873-01-01〜2099-12-31 の外は UF_ERR_RANGE */
int uf_calc_era_of(uf_ymd d, char *buf, size_t size);
int uf_calc_era_year(uf_ymd d, long long *out);
/* 元号の表（列: 元号・略記・初日・末日。末日の無い令和は空文字） */
int uf_calc_eras(uf_table *out);
/* 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は UF_ERR_INVALID、1873〜2099 年の外は UF_ERR_RANGE */
int uf_calc_to_seireki(const char *era, long long year, long long *out);
/* ---- 元号の番号つきの和暦と、元号の切り替わりのルール ----
 * 元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。rule は 0 法律どおり（改元の日に切り替え）・
 * 1 年度で切り替え（4 月 1 日始まりの年度の初日の元号を使い、年はふつうの年で数える。令和は 2 年 4 月 1 日から）。
 * 判定の順: year_from_code・from_code は けたと文字（半角数字以外は UF_ERR_PARSE）→ 番号と年 → rule → その元号に無い年
 * → 1873〜2099 年（UF_ERR_RANGE）→ 存在しない日 → その元号にならない日（これらの誤りは UF_ERR_INVALID）。
 * to_code・format_with_rule は 1873〜2099 年の外の UF_ERR_RANGE が先で、そのあと style・rule（範囲外は UF_ERR_INVALID）。
 * text は NULL にしない（ほかの文字列の引数と同じ約束）。 */
/* 元号の番号つきの年 GYY（"504" = 令和 4 年）→ 西暦の年 */
int uf_calc_year_from_code(const char *text, int rule, long long *out);
/* 元号の番号つきの日付 GYYMMDD（"5040401" = 令和 4 年 4 月 1 日）→ 日付 */
int uf_calc_from_code(const char *text, int rule, uf_ymd *out);
/* 日付 → 元号の番号つきの 7 けた GYYMMDD（2022-04-01 → "5040401"。buf は 8 バイト以上） */
int uf_calc_to_code(uf_ymd d, int rule, char *buf, size_t size);
/* 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。
 * 決まりは uf_calc_from_code と同じ。buf は 9 バイト以上 */
int uf_calc_code_to_ymd(const char *text, int rule, char *buf, size_t size);
/* 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
 * 半角数字 8 けた以外は UF_ERR_PARSE、存在しない日は UF_ERR_INVALID、1873〜2099 年の外は UF_ERR_RANGE（rule より先）。buf は 8 バイト以上 */
int uf_calc_ymd_to_code(const char *text, int rule, char *buf, size_t size);
/* ルールを選んだ和暦の文字列。style は 0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01。
 * rule 0 は和暦の書式化と同じ答え。rule 1 では 2020-01-15 が 平成32年1月15日 */
int uf_calc_format_with_rule(uf_ymd d, int style, int rule, char *buf, size_t size);
int uf_calc_eto_of_year(long long year, char *buf, size_t size);
int uf_calc_eto_of_day(uf_ymd d, char *buf, size_t size);
/* 基準日の学年。0 未就学・1〜6 小・7〜9 中・10〜12 高・13 それより後 */
int uf_calc_school_grade(uf_ymd birth, uf_ymd on, long long *out);

/* ---- 内部の部品（dates_text・dates_calendar・koyomi が使う。ふつうは直接使わない） ------- */

#define UF_CALC_MIN_ORD 1L
#define UF_CALC_MAX_ORD 3652059L   /* 9999-12-31 */

typedef struct uf_calc_era_row {
    const char *name, *letter, *one;   /* 令和・R・令 */
    long first, last;                  /* 初日・末日の通日（末日の無い令和は 0） */
} uf_calc_era_row;

int  uf_calc_is_leap(long long y);
int  uf_calc_dim(long long y, int m);
long uf_calc_to_ord(long long y, int m, int d);     /* 年月日 → 通日。正しい日付を渡すこと（年は何年でもよい）。正しくない日付の答えは決めていない（落ちない・表の外は読まない） */
void uf_calc_from_ord(long n, long long *y, int *m, int *d);
int  uf_calc_iso_wd(long n);                        /* 1=月 … 7=日 */
int  uf_calc_ord_of(uf_ymd d, long *ord);           /* 存在する日でなければ UF_ERR_INVALID */
int  uf_calc_date_of(long long ord, uf_ymd *out);   /* 範囲外は UF_ERR_RANGE */
int  uf_calc_parse_iso(const char *s, long *ord);   /* "YYYY-MM-DD"。誤りは UF_ERR_INVALID */
int  uf_calc_parse_ym(const char *s, long long *y, int *m);   /* "YYYY-MM"。形・月は INVALID、0000 年は RANGE */
void uf_calc_fmt_date(long n, char *buf);           /* 11 バイト以上 */
void uf_calc_fmt_ym(long long y, int m, char *buf); /* 8 バイト以上 */
int  uf_calc_ym_add(long long y, int m, long long k, long long *y2, int *m2);   /* 範囲外は UF_ERR_RANGE */
int  uf_calc_era_row_of(long ord, const uf_calc_era_row **row, long long *era_year);   /* 1873〜2099 の外は RANGE */
const uf_calc_era_row *uf_calc_era_rows(size_t *n);
extern const char *const uf_calc_wd_kanji[7];       /* 月 火 水 木 金 土 日 */
extern const char *const uf_calc_wd_en3[7];
extern const char *const uf_calc_wd_en[7];
long uf_calc_wareki_min_ord(void);   /* 1873-01-01 の通日 */
long uf_calc_wareki_max_ord(void);   /* 2099-12-31 の通日 */
/* 祝日の名前。祝日でなければ *name は NULL。1955〜2099 年の外は UF_ERR_RANGE */
int  uf_calc_holiday_name(long ord, const char **name);
/* バッファへ文字列を書く（入らなければ UF_ERR_BUFFER。size が 1 以上なら必ず '\0' で終わる） */
int  uf_calc_put(char *buf, size_t size, const char *s);
char *uf_calc_dup(const char *s);                   /* 確保して複製（失敗は NULL） */

#ifdef __cplusplus
}
#endif

#endif /* UF_DATES_CALC_H */
