/*
 * JP Hikari Kit 移行の照合モジュール（C 版）  reconcile_totals
 *
 * 移行の前後で突き合わせる、列・行・表のハッシュ（SHA-256 ベース）、合計（小数も正確に）、コントロールトータル、前後の突き合わせ。
 * 手本は Python 版 python/hikarikit/reconcile_totals/、説明書は docs/migrate.md（4.）、設計は docs/migrate-design.md（C）、
 * 共通の正解表は tests/vectors/reconcile_totals_*.tsv。依存: bizcore（SHA-256・多倍長）・migrate（内部の部品 uf_mg_*）。
 *
 * - 作りの考え方（戻り値・エラーの場所 err・確保して返すものの解放）は uf_bizcore.h の冒頭。
 * - 関数名は関数の id（reconcile_totals.total.column_sum）の . を _ にして uf_ を付ける（uf_reconcile_totals_total_column_sum）。
 * - 合計は桁の多い小数なので多倍長（uf_big）で計算し、答えが 64 ビット（±(2^63−1)）に入れば返す（入らない・小数点以下が 9 桁を超えるなら !RANGE）。
 * - 文字列は uf_free、表は uf_rows_free で解放する。失敗したときは何も確保されない。
 */
#ifndef UF_RECONCILE_TOTALS_H
#define UF_RECONCILE_TOTALS_H

#include <stddef.h>

#include "uf_bizcore.h"
#include "uf_migrate.h"

#ifdef __cplusplus
extern "C" {
#endif

/* SHA-256 を小文字 16 進 64 桁で（UTF-8 の文字列そのもの） */
int uf_reconcile_totals_total_sha256_hex(uf_err *err, const char *t, char **out);
/* 列のハッシュ（行の順によらない・順を含む）。options は header・trim・num */
int uf_reconcile_totals_total_column_hash(uf_err *err, const uf_rows *table, int col, const char *options, char **out);
int uf_reconcile_totals_total_column_hash_ordered(uf_err *err, const uf_rows *table, int col, const char *options, char **out);
/* 1 行のハッシュ（32 桁）。options は trim・num */
int uf_reconcile_totals_total_row_hash(uf_err *err, char *const *cells, size_t n, const char *options, char **out);
/* 表のハッシュ（行の順によらない・順を含む）。options は header・trim・num・cols */
int uf_reconcile_totals_total_table_hash(uf_err *err, const uf_rows *table, const char *options, char **out);
int uf_reconcile_totals_total_table_hash_ordered(uf_err *err, const uf_rows *table, const char *options, char **out);
/* 列の合計（小数も正確に）。options は header・blank */
int uf_reconcile_totals_total_column_sum(uf_err *err, const uf_rows *table, int col, const char *options, char **out);
/* キーごとの キー|件数|合計 */
int uf_reconcile_totals_total_group_totals(uf_err *err, const uf_rows *table, int kcol, int vcol, const char *options, uf_rows *out);
/* コントロールトータル 列|種類|値 */
int uf_reconcile_totals_total_control_totals(uf_err *err, const uf_rows *table, const char *spec, const char *options, uf_rows *out);
/* 前後のコントロールトータル（3 列の表）を突き合わせる 列|種類|前|後|OK/NG/前のみ/後のみ */
int uf_reconcile_totals_total_compare_totals(uf_err *err, const uf_rows *a, const uf_rows *b, uf_rows *out);
/* 相手のない行 前か後|行|ハッシュ */
int uf_reconcile_totals_total_unmatched_rows(uf_err *err, const uf_rows *before, const uf_rows *after, const char *options, uf_rows *out);
/* 行を size 行ずつの区間に分けたハッシュ 開始行|終了行|ハッシュ */
int uf_reconcile_totals_total_block_hashes(uf_err *err, const uf_rows *table, int size, const char *options, uf_rows *out);

#ifdef __cplusplus
}
#endif

#endif /* UF_RECONCILE_TOTALS_H */
