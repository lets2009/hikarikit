/*
 * JP Hikari Kit 順位・ABC 分析 ranking（C 版）。説明書 docs/analytics.md、手本 python/hikarikit/ranking/rank.py。
 * 値は小数の文字列（stats と同じ）。表は uf_rows（行 × 文字列の列）。確保して返すものは uf_free・uf_row_free・uf_rows_free で解放。
 * 値が無いとき: 文字列は *out が NULL・表は out->rows が NULL（実行役は !NULL）・一覧は out->cells が NULL。
 * 関数は成功で 0、失敗で負のエラー番号（err に種類と場所）。
 */
#ifndef UF_RANKING_H
#define UF_RANKING_H

#include "uf_bizcore.h"
#include "uf_lists.h"

#ifdef __cplusplus
extern "C" {
#endif

/* order: 0 大きい順・1 小さい順。ties: 0 同順位は最小の順位・1 密な順位・2 平均順位・3 通し番号。結果は入力の順の順位の文字列 */
int uf_ranking_rank(uf_err *err, char *const *items, size_t n, long long order, long long ties, uf_row *out);
/* 表（名前|値）を順位順に並べた表（順位は ties 付きで 3 列目） */
int uf_ranking_rank_table(uf_err *err, const uf_rows *table, long long order, long long ties, uf_rows *out);
int uf_ranking_top_n(uf_err *err, const uf_rows *table, long long n, long long order, int with_ties, uf_rows *out);
int uf_ranking_percent_rank(uf_err *err, char *const *items, size_t n, const char *value, long long digits, long long mode,
                            char **out);
int uf_ranking_deviation_score(uf_err *err, char *const *items, size_t n, long long digits, long long mode, uf_row *out);
int uf_ranking_abc_classify(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out);
int uf_ranking_abc_summary(uf_err *err, const uf_rows *result, long long digits, long long mode, uf_rows *out);
/* 見つからない（合計が 0）ときは *found が 0 */
int uf_ranking_abc_pareto_count(uf_err *err, char *const *items, size_t n, const char *pct, long long *out, int *found);

#ifdef __cplusplus
}
#endif

#endif /* UF_RANKING_H */
