/*
 * JP Hikari Kit 帳票の組み立て report（C 版）。説明書 docs/report.md、手本 python/hikarikit/report/report.py。
 * 表は uf_rows。確保して返すものは uf_free・uf_rows_free・uf_row_free で解放。関数は成功で 0、失敗で負のエラー番号（err に種類と場所）。
 */
#ifndef UF_REPORT_H
#define UF_REPORT_H

#include "uf_bizcore.h"
#include "uf_lists.h"

#ifdef __cplusplus
extern "C" {
#endif

int uf_report_insert_totals(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out);
int uf_report_break_levels(uf_err *err, const uf_rows *table, const char *keys, long long **out, size_t *n);
int uf_report_running_total(uf_err *err, const uf_rows *table, const char *spec, uf_row *out);
int uf_report_page_breaks(uf_err *err, char *const *kinds, size_t nk, long long per_page, const char *spec, long long **out, size_t *n);
int uf_report_page_numbers(uf_err *err, char *const *kinds, size_t nk, long long per_page, const char *spec, long long **out, size_t *n);
int uf_report_page_carry(uf_err *err, char *const *amounts, size_t na, const long long *pages, size_t np, uf_rows *out);
int uf_report_blank_repeats(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out);
int uf_report_display_width(uf_err *err, const char *text, long long *out);
int uf_report_fit(uf_err *err, const char *text, long long width, long long align, long long overflow, char **out);
int uf_report_amount(uf_err *err, const char *value, long long width, long long neg_style, int comma, int fullwidth, char **out);

#ifdef __cplusplus
}
#endif

#endif /* UF_REPORT_H */
