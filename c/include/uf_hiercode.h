/*
 * JP Hikari Kit 階層コード hiercode（C 版）。説明書 docs/hierarchy.md、手本 python/hikarikit/hiercode/code.py。
 * コードの定義は spec（widths=段ごとの桁数 "2,2,3"・sep・pad・chars）。確保して返すものは uf_free・uf_row_free・uf_rows_free で解放。
 * 値が無いとき: 文字列は *out が NULL。関数は成功で 0、失敗で負のエラー番号（err に種類と場所）。
 */
#ifndef UF_HIERCODE_H
#define UF_HIERCODE_H

#include "uf_bizcore.h"
#include "uf_lists.h"

#ifdef __cplusplus
extern "C" {
#endif

int uf_hiercode_validate(uf_err *err, const char *code, const char *spec, int *out);
int uf_hiercode_level(uf_err *err, const char *code, const char *spec, long long *out);
int uf_hiercode_segments(uf_err *err, const char *code, const char *spec, uf_row *out);
int uf_hiercode_join(uf_err *err, char *const *segments, size_t n, const char *spec, char **out);
/* 親が無ければ *out が NULL */
int uf_hiercode_parent(uf_err *err, const char *code, const char *spec, char **out);
int uf_hiercode_ancestors(uf_err *err, const char *code, const char *spec, uf_row *out);
int uf_hiercode_is_ancestor(uf_err *err, const char *a, const char *b, const char *spec, int *out);
int uf_hiercode_sort(uf_err *err, char *const *codes, size_t n, const char *spec, uf_row *out);
int uf_hiercode_to_table(uf_err *err, char *const *codes, size_t n, const char *spec, uf_rows *out);
int uf_hiercode_from_table(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out);
/* fill: 0 最大の次・1 最小の空き */
int uf_hiercode_next_sibling(uf_err *err, char *const *codes, size_t n, const char *parent, const char *spec, long long fill,
                             char **out);

#ifdef __cplusplus
}
#endif

#endif /* UF_HIERCODE_H */
