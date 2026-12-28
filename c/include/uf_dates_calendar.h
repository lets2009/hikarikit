/*
 * JP Hikari Kit 会社のカレンダー・祝日の一覧モジュール（C 版）  dates_calendar
 *
 *   文字で書いたカレンダー定義（base=std;weekly=wed;dates=…）から営業日を数える・探す・動かす /
 *   営業時間で期限を求める / 祝日の一覧
 *
 * - C99。標準ライブラリだけで動く。スレッド安全（内部に状態を持たない）。浮動小数点は使わない。
 * - 日付は dates_calc（uf_dates_calc.h）の uf_ymd。エラー番号・一覧の解放も dates_calc と同じ。
 * - カレンダーの定義の誤りは UF_ERR_INVALID で、場所は最後の引数 err（NULL でもよい）の where に入る
 *   （例 "yearly:2"・"base"）。場所が無い INVALID（列挙の誤り・営業時間の誤りなど）は has_where が 0。
 *   場所が空文字（名前が空の誤り）のときは has_where が 1 で where が ""。実行役はこれを !INVALID@場所 と書く。
 * - 定義の読み取りは、関数の先頭で 1 回だけ（営業日を数える繰り返しの中では読まない）。
 * - 祝日を使う定義（holiday=jp・base が std・bank・gov）は 1955〜2099 年だけ（外は UF_ERR_RANGE）。
 *   祝日は既存の日付モジュール（uf_date.h）の表（内閣府の表と全日照合済み）を引く。
 * - 営業日を探す・足す関数は、3,700 日探して見つからなければ UF_ERR_RANGE。一覧の要素も 3,700 個まで。
 * - 日時は "YYYY-MM-DD HH:MM"（秒なし・24 時間表記）の文字列で受け渡す。営業時間は "09:00-12:00,13:00-18:00"。
 *   返す日時の日付が 9999-12-31 を超えるなら UF_ERR_RANGE。
 * - 仕様の元は Python 版（python/hikarikit/dates_calendar/）と共通の正解表（tests/vectors/dates_ext_calendar_*.tsv・
 *   dates_ext_holidays.tsv・dates_ext_hours.tsv）。
 */
#ifndef UF_DATES_CALENDAR_H
#define UF_DATES_CALENDAR_H

#include <stddef.h>

#include "uf_dates_calc.h"

#ifdef __cplusplus
extern "C" {
#endif

/* 定義の誤りの場所 */
typedef struct uf_cal_err {
    int has_where;
    char where[128];
} uf_cal_err;

/* adjust の寄せ方（uf_date.h の uf_adjust と同じ番号） */
enum {
    UF_CAL_ADJUST_NONE = 0,
    UF_CAL_ADJUST_NEXT = 1,
    UF_CAL_ADJUST_PREV = 2,
    UF_CAL_ADJUST_NEXT_OR_PREV = 3,   /* 翌営業日（月をまたぐなら前営業日） */
    UF_CAL_ADJUST_PREV_OR_NEXT = 4    /* 前営業日（月をまたぐなら翌営業日） */
};

/* 定義を検査して決まった形に並べ直す */
/* "YYYY-MM-DD HH:MM" → 通日・0 時からの分（分野をまたいで使う内部の部品。誤りの番号は uf_last_error_code()） */
int uf_cal_parse_datetime(const char *s, long *n, int *minutes);
int uf_cal_normalize(const char *calendar, char *buf, size_t size, uf_cal_err *err);
int uf_cal_is_business_day(uf_ymd d, const char *calendar, int *out, uf_cal_err *err);
/* 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら *closed が 0 で buf は "" */
int uf_cal_closed_reason(uf_ymd d, const char *calendar, char *buf, size_t size, int *closed, uf_cal_err *err);
int uf_cal_next_business_day(uf_ymd d, const char *calendar, uf_ymd *out, uf_cal_err *err);
int uf_cal_prev_business_day(uf_ymd d, const char *calendar, uf_ymd *out, uf_cal_err *err);
/* n 営業日後（起点は数えない。n=0 は起点のまま、負なら前） */
int uf_cal_add_business_days(uf_ymd d, long long n, const char *calendar, uf_ymd *out, uf_cal_err *err);
int uf_cal_adjust(uf_ymd d, int mode, const char *calendar, uf_ymd *out, uf_cal_err *err);
/* 両端を含む営業日数。from が後なら負 */
int uf_cal_count_business_days(uf_ymd from, uf_ymd to, const char *calendar, long long *out, uf_cal_err *err);
/* 営業日の一覧（from が後なら空。*out は uf_calc_free で解放） */
int uf_cal_list_business_days(uf_ymd from, uf_ymd to, const char *calendar, uf_ymd **out, size_t *n, uf_cal_err *err);
/* 休みの日と理由の表（列: 日付・理由。uf_table_free で解放） */
int uf_cal_list_closed_days(uf_ymd from, uf_ymd to, const char *calendar, uf_table *out, uf_cal_err *err);
int uf_cal_business_days_in_month(long long year, long long month, const char *calendar, long long *out, uf_cal_err *err);
/* 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ UF_ERR_INVALID */
int uf_cal_nth_business_day(long long year, long long month, long long n, const char *calendar, uf_ymd *out, uf_cal_err *err);
int uf_cal_last_business_day(long long year, long long month, const char *calendar, uf_ymd *out, uf_cal_err *err);
/* 営業時間だけを数えて minutes 分後の日時。buf は 17 バイト以上 */
int uf_cal_add_business_minutes(const char *datetime, long long minutes, const char *hours, const char *calendar,
                                char *buf, size_t size, uf_cal_err *err);
/* 2 つの日時の間の営業時間（分）。from が後なら負 */
int uf_cal_business_minutes_between(const char *from_datetime, const char *to_datetime, const char *hours,
                                    const char *calendar, long long *out, uf_cal_err *err);

/* ---- 祝日の一覧（1955〜2099 年だけ。外は UF_ERR_RANGE。表の列: 日付・名前） ------------------ */

/* その年の祝日（振替休日・国民の休日は「休日」を含む） */
int uf_hol_list_year(long long year, uf_table *out);
int uf_hol_list_range(uf_ymd from, uf_ymd to, uf_table *out);
/* その日より後の最初の祝日。*name は静的な文字列（解放しない）。2099 年を超えるなら UF_ERR_RANGE */
int uf_hol_next_holiday(uf_ymd d, uf_ymd *date, const char **name);

/* ---- 内部の部品（dates_terms が使う。ふつうは直接使わない） ------------------------------------ */

/* 読み込んだカレンダーの定義（中身は見えない）。ほかの関数の答えは変わらない */
typedef struct uf_cal_def uf_cal_def;
/* 定義を 1 回だけ読む。成功は 1 つの確保した塊を返し（uf_free か free で解放）、*rc は UF_OK。
 * 失敗は NULL を返して *rc に UF_ERR_INVALID（場所は err）・UF_ERR_NOMEM */
uf_cal_def *uf_cal_load(const char *calendar, int *rc, uf_cal_err *err);
/* その日（通日）が営業日なら *bd が 1。祝日を使う定義で 1955〜2099 年の外は UF_ERR_RANGE */
int uf_cal_def_is_bd(const uf_cal_def *cal, long ord, int *bd);
/* ord の次（dir=1）か前（-1）の営業日（3,700 日探して無ければ UF_ERR_RANGE。0001-01-01〜9999-12-31 の外も RANGE） */
int uf_cal_def_step(const uf_cal_def *cal, long ord, int dir, long *out);

#ifdef __cplusplus
}
#endif

#endif /* UF_DATES_CALENDAR_H */
