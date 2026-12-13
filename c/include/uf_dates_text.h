/*
 * JP Hikari Kit 日付の読み書きモジュール（C 版）  dates_text
 *
 *   いろいろな書き方の日付・年月を読む / Excel の表示形式の記号で書く / 期間・年月を文字にする
 *
 * - C99。標準ライブラリだけで動く。スレッド安全（内部に状態を持たない）。浮動小数点は使わない。
 * - 文字列はすべて UTF-8（NUL 終端）。不正な UTF-8 を含む入力は UF_ERR_PARSE。
 * - 出力は呼び出し側のバッファ（buf, size）に書く。終端の '\0' を含めて入らなければ UF_ERR_BUFFER。
 * - 読み取りの誤り: 読めない形は UF_ERR_PARSE、形は読めるが存在しない日・元号の期間外・曜日の食い違いは
 *   UF_ERR_INVALID、範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）は UF_ERR_RANGE。
 * - 読み取りでは、全角の英数・記号（U+FF01〜U+FF5E）だけを半角にして読む（Unicode の正規化は使わない）。
 *   英字の判定と大文字小文字は ASCII だけ。数字は半角と漢数字（〇一二…九十百千）だけ。
 * - 仕様の元は Python 版（python/hikarikit/dates_text/）と共通の正解表（tests/vectors/dates_ext_text_*.tsv）。
 *   日付の型・エラー・通日の部品は dates_calc（uf_dates_calc.h）を使う。
 */
#ifndef UF_DATES_TEXT_H
#define UF_DATES_TEXT_H

#include <stddef.h>

#include "uf_dates_calc.h"

#ifdef __cplusplus
extern "C" {
#endif

/* format_range の書式 */
enum {
    UF_RANGE_SEIREKI = 0,        /* 2026年4月1日〜2027年3月31日 */
    UF_RANGE_SEIREKI_SHORT = 1,  /* 2026年4月1日〜30日（同じ年・月を省く） */
    UF_RANGE_WAREKI = 2,         /* 令和8年4月1日〜令和9年3月31日 */
    UF_RANGE_WAREKI_SHORT = 3
};
/* format_year_month の書式 */
enum {
    UF_YM_SEIREKI = 0,           /* 2026年12月 */
    UF_YM_WAREKI = 1,            /* 令和8年12月 */
    UF_YM_ABBR = 2,              /* R8.12 */
    UF_YM_ABBR_ZERO = 3          /* R08.12 */
};

/* 西暦・和暦・漢数字・曜日つきの日付を読む（例: 2026年12月10日 / 令和8年12月10日(木) / R8.12.10 / 二〇二六年十二月十日） */
int uf_text_parse_date(const char *text, uf_ymd *out);

/* Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd と "…"）で書く。
 * 和暦の記号は 1873〜2099 年だけ（外は UF_ERR_RANGE）。閉じていない " は UF_ERR_INVALID */
int uf_text_format_date(uf_ymd d, const char *pattern, char *buf, size_t size);

/* 期間を文字にする。from が後なら UF_ERR_INVALID */
int uf_text_format_range(uf_ymd from, uf_ymd to, int style, char *buf, size_t size);

/* 年月を読んで "YYYY-MM"（8 バイト以上のバッファ）にする */
int uf_text_parse_year_month(const char *text, char *buf, size_t size);

/* "YYYY-MM" を文字にする（元号をまたぐ月は月末の日の元号） */
int uf_text_format_year_month(const char *ym, int style, char *buf, size_t size);

#ifdef __cplusplus
}
#endif

#endif /* UF_DATES_TEXT_H */
