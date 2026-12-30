/*
 * JP Hikari Kit 時刻モジュール（C 版）  time（時刻 HH:MM・時間（分）・日時の足し引き）
 *
 * 手本は Python 版 python/hikarikit/time/、説明書は 説明書_時刻モジュール.md、共通の正解表は tests/vectors/time_*.tsv。
 * 依存: bizcore・dates_calc。浮動小数点なし。エラーの作りは uf_bizcore.h の冒頭（int を返し、場所は err に書く）。
 *
 * - 時刻は "HH:MM"（半角・ゼロ埋め・00:00〜47:59。翌日にかかる 25:30 も書ける）。0:00 からの分（0〜2879）で計算する。
 * - 時間（長さ）は分の整数（0〜5,999,999 分 = 99999 時間 59 分）。
 * - 日時は "YYYY-MM-DD HH:MM"（0001-01-01 00:00〜9999-12-31 23:59。時は 00〜23）。
 * - 文字列の答えは確保して *out に返す（uf_free で解放）。失敗したときは何も確保されず *out は NULL。
 * - エラー: 形の誤りは INVALID（時刻の parse など人が書いた文字は PARSE）、範囲の外は RANGE。場所（!INVALID@場所）は付かない。
 *   端数処理 mode は 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型（外は INVALID）。
 */
#ifndef UF_TIME_H
#define UF_TIME_H

#include "uf_bizcore.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ---- 時刻（time.clock.*） ---- */
/* 9:05・0905・9時5分・9時半・午後3時30分・25:30（全角数字も可）→ "HH:MM"。読めない形は PARSE、分 60 以上は INVALID、時 48 以上は RANGE */
int uf_time_clock_parse(uf_err *err, const char *text, char **out);
/* style: 0 HH:MM・1 H:MM・2 H時M分・3 H時（0 分は省く・30 分は半）・4 午前午後（24 時未満だけ。外は RANGE） */
int uf_time_clock_format(uf_err *err, const char *time, int style, char **out);
int uf_time_clock_to_minutes(uf_err *err, const char *time, int *out);
int uf_time_clock_from_minutes(uf_err *err, long long minutes, char **out);   /* 0〜2879。外は RANGE */
/* 2 つの時刻の間の分。終了が前で overnight が 0 なら INVALID、1 なら翌日とみなす */
int uf_time_clock_diff_minutes(uf_err *err, const char *from_time, const char *to_time, int overnight, int *out);
/* 分（負も可。絶対値が 10,000,000 を超えるか結果が 00:00〜47:59 の外なら RANGE） */
int uf_time_clock_add_minutes(uf_err *err, const char *time, long long minutes, char **out);
int uf_time_clock_overlap_minutes(uf_err *err, const char *a_from, const char *a_to, const char *b_from, const char *b_to, int *out);

/* ---- 時間（time.duration.*） ---- */
/* 7:30・7時間30分・7時間半・7.75時間・450分 → 分。読めない形は PARSE、割り切れない小数は INVALID、99999 時間 59 分の外は RANGE */
int uf_time_duration_parse(uf_err *err, const char *text, int *out);
/* style: 0 H:MM・1 HH:MM・2 H時間M分・3 0 の位を省く。minutes は 0〜5,999,999（外は RANGE） */
int uf_time_duration_format(uf_err *err, long long minutes, int style, char **out);
/* digits は小数点以下の桁数 0〜4 */
int uf_time_duration_to_decimal(uf_err *err, long long minutes, int digits, int mode, char **out);
int uf_time_duration_from_decimal(uf_err *err, const char *text, int mode, int *out);
int uf_time_duration_hms_to_seconds(uf_err *err, const char *text, int *out);
int uf_time_duration_seconds_to_hms(uf_err *err, long long seconds, char **out);   /* 0〜359,999,999 */
int uf_time_duration_round_minutes(uf_err *err, long long minutes, int unit, int mode, long long *out);   /* unit は 1〜1440 */

/* ---- 日時（time.datetime.*） ---- */
int uf_time_datetime_add_minutes(uf_err *err, const char *datetime, long long minutes, char **out);   /* 分の絶対値は 10^10 まで */
int uf_time_datetime_diff_minutes(uf_err *err, const char *from_datetime, const char *to_datetime, long long *out);

#ifdef __cplusplus
}
#endif

#endif /* UF_TIME_H */
