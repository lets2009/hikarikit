/*
 * JP Hikari Kit 比率・伸び率 ratio（C 版）。説明書 docs/analytics.md、手本 python/hikarikit/ratio/rate.py。
 * 値は小数の文字列。確保して返すものは uf_free・uf_row_free・uf_rows_free で解放。
 * 値が無いとき: 文字列は *out が NULL・一覧は out->cells が NULL・表は out->rows が NULL（実行役は !NULL）。
 * 関数は成功で 0、失敗で負のエラー番号（err に種類と場所）。
 */
#ifndef UF_RATIO_H
#define UF_RATIO_H

#include "uf_bizcore.h"
#include "uf_lists.h"

#ifdef __cplusplus
extern "C" {
#endif

/* unit: 0 百分率（×100）・1 千分率（×1000）・2 比（×1） */
int uf_ratio_percent(uf_err *err, const char *numer, const char *denom, long long unit, long long digits, long long mode,
                     char **out);
int uf_ratio_share(uf_err *err, char *const *items, size_t n, long long digits, long long mode, uf_row *out);
/* 最大剰余法で合計がちょうど 100 になる構成比 */
int uf_ratio_share_fit(uf_err *err, char *const *items, size_t n, long long digits, uf_row *out);
int uf_ratio_growth(uf_err *err, const char *current, const char *previous, long long digits, long long mode, char **out);
/* cap は空文字なら上限なし */
int uf_ratio_achievement(uf_err *err, const char *actual, const char *target, const char *cap, long long digits, long long mode,
                         char **out);
/* kind: 0 前期の合計に対して・1 増減の合計に対して */
int uf_ratio_contribution(uf_err *err, char *const *cur, size_t ncur, char *const *prev, size_t nprev, long long kind,
                          long long digits, long long mode, uf_row *out);
int uf_ratio_series_change(uf_err *err, const uf_rows *table, long long lag, long long digits, long long mode, uf_rows *out);
int uf_ratio_moving_average(uf_err *err, char *const *items, size_t n, long long window, long long partial, long long digits,
                            long long mode, uf_row *out);
int uf_ratio_cumulative(uf_err *err, char *const *items, size_t n, uf_row *out);
int uf_ratio_cumulative_share(uf_err *err, char *const *items, size_t n, long long digits, long long mode, uf_row *out);
int uf_ratio_index(uf_err *err, char *const *items, size_t n, long long base_pos, long long digits, long long mode, uf_row *out);

#ifdef __cplusplus
}
#endif

#endif /* UF_RATIO_H */
