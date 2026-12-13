/*
 * JP Hikari Kit 期間・分類の集計 aggregate（C 版）。説明書 docs/analytics.md、手本 python/hikarikit/aggregate/aggregate.py。
 * 日付は "YYYY-MM-DD" の文字列、値は小数の文字列、表は uf_rows。確保して返すものは uf_free・uf_row_free・uf_rows_free で解放。
 * 関数は成功で 0、失敗で負のエラー番号（err に種類と場所）。
 */
#ifndef UF_AGGREGATE_H
#define UF_AGGREGATE_H

#include "uf_bizcore.h"
#include "uf_lists.h"

#ifdef __cplusplus
extern "C" {
#endif

/* unit: 0 日・1 週・2 月・3 四半期・4 半期・5 年度・6 暦年・7 月度 */
int uf_aggregate_period_of(uf_err *err, const char *date, long long unit, const char *spec, char **out);
int uf_aggregate_list_periods(uf_err *err, const char *from_date, const char *to_date, long long unit, const char *spec, uf_row *out);
int uf_aggregate_by_period(uf_err *err, const uf_rows *table, long long unit, const char *spec, uf_rows *out);
int uf_aggregate_age_band(uf_err *err, long long age, long long width, long long open_from, char **out);
int uf_aggregate_by_age_band(uf_err *err, char *const *births, size_t n, const char *asof, long long width, long long open_from, uf_rows *out);
int uf_aggregate_bins(uf_err *err, char *const *values, size_t n, const char *spec, uf_rows *out);
int uf_aggregate_class_of(uf_err *err, const char *value, const char *width, const char *start, long long right, uf_row *out);
int uf_aggregate_crosstab(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out);
int uf_aggregate_group_by(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out);

#ifdef __cplusplus
}
#endif

#endif /* UF_AGGREGATE_H */
