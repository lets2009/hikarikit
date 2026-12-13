/*
 * JP Hikari Kit 統計モジュール stats（C 版）。説明書 docs/analytics.md・設計 docs/analytics-design.md、手本 python/hikarikit/stats/basic.py。
 *
 * 値の一覧は小数の文字列（-?[0-9]+(\.[0-9]+)?。数字 15 個・小数点以下 9 桁まで）の並び（items・n）。空の一覧は n=0。
 * 戻り値の文字列は確保して返す（uf_free で解放）。値が無いとき（空の一覧など）は *out が NULL（実行役は !NULL）。
 * 端数処理 mode は 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。digits は小数点以下の桁数 0〜9。
 * 128 ビットを超える途中の計算（2 乗の和など）は uf_big で行い、答えが 64 ビットに入れば返す。
 * 関数は成功で 0、失敗で負のエラー番号（err に種類と場所）。
 */
#ifndef UF_STATS_H
#define UF_STATS_H

#include "uf_bizcore.h"
#include "uf_lists.h"

#ifdef __cplusplus
extern "C" {
#endif

int uf_stats_count(uf_err *err, char *const *items, size_t n, long long *out);
int uf_stats_sum(uf_err *err, char *const *items, size_t n, char **out);
int uf_stats_min(uf_err *err, char *const *items, size_t n, char **out);
int uf_stats_max(uf_err *err, char *const *items, size_t n, char **out);
int uf_stats_range(uf_err *err, char *const *items, size_t n, char **out);
int uf_stats_mean(uf_err *err, char *const *items, size_t n, long long digits, long long mode, char **out);
int uf_stats_median(uf_err *err, char *const *items, size_t n, long long digits, long long mode, char **out);
/* tie: 0 同数なら小さい方・1 大きい方。どの値も 1 回なら NULL */
int uf_stats_mode(uf_err *err, char *const *items, size_t n, long long tie, char **out);
/* 最頻値の全部（昇順）。無ければ out->cells が NULL。uf_row_free で解放 */
int uf_stats_modes(uf_err *err, char *const *items, size_t n, uf_row *out);
/* p は 0〜1（小数点以下 4 桁まで）の小数の文字列。method は 1〜9（Hyndman & Fan） */
int uf_stats_quantile(uf_err *err, char *const *items, size_t n, const char *p, long long method, long long digits,
                      long long mode, char **out);
int uf_stats_iqr(uf_err *err, char *const *items, size_t n, long long method, long long digits, long long mode, char **out);
/* kind: 0 母集団・1 標本 */
int uf_stats_variance(uf_err *err, char *const *items, size_t n, long long kind, long long digits, long long mode, char **out);
int uf_stats_stddev(uf_err *err, char *const *items, size_t n, long long kind, long long digits, long long mode, char **out);
int uf_stats_covariance(uf_err *err, char *const *xs, size_t nx, char *const *ys, size_t ny, long long kind, long long digits,
                        long long mode, char **out);
int uf_stats_weighted_mean(uf_err *err, char *const *values, size_t nv, char *const *weights, size_t nw, long long digits,
                           long long mode, char **out);
int uf_stats_sqrt(uf_err *err, const char *value, long long digits, long long mode, char **out);
int uf_stats_round(uf_err *err, const char *value, long long digits, long long mode, char **out);

#ifdef __cplusplus
}
#endif

#endif /* UF_STATS_H */
