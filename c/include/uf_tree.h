/*
 * JP Hikari Kit 階層（ツリー）tree（C 版）。説明書 docs/hierarchy.md、手本 python/hikarikit/tree/tree.py・_load.py。
 * 親子の表は uf_rows（行 = 子|親|…。親が空なら根。3 列目は path なら表示名・rollup なら値）。再帰は使わない（深い階層でも落ちない）。
 * 確保して返すものは uf_free・uf_row_free・uf_rows_free で解放。値が無いとき: 文字列は *out が NULL。
 * 関数は成功で 0、失敗で負のエラー番号（err に種類と場所）。
 */
#ifndef UF_TREE_H
#define UF_TREE_H

#include "uf_bizcore.h"
#include "uf_lists.h"

#ifdef __cplusplus
extern "C" {
#endif

int uf_tree_check(uf_err *err, const uf_rows *table, uf_rows *out);
int uf_tree_has_cycle(uf_err *err, const uf_rows *table, int *out);
int uf_tree_cycle_members(uf_err *err, const uf_rows *table, uf_row *out);
int uf_tree_roots(uf_err *err, const uf_rows *table, uf_row *out);
int uf_tree_orphans(uf_err *err, const uf_rows *table, uf_row *out);
int uf_tree_children(uf_err *err, const uf_rows *table, const char *id, uf_row *out);
int uf_tree_descendants(uf_err *err, const uf_rows *table, const char *id, int include_self, uf_row *out);
int uf_tree_ancestors(uf_err *err, const uf_rows *table, const char *id, uf_row *out);
int uf_tree_path(uf_err *err, const uf_rows *table, const char *id, const char *sep, char **out);
int uf_tree_depth(uf_err *err, const uf_rows *table, const char *id, long long base, long long *out);
int uf_tree_is_leaf(uf_err *err, const uf_rows *table, const char *id, int *out);
int uf_tree_leaves(uf_err *err, const uf_rows *table, uf_row *out);
int uf_tree_subtree_size(uf_err *err, const uf_rows *table, const char *id, long long *out);
int uf_tree_is_descendant(uf_err *err, const uf_rows *table, const char *id, const char *ancestor, int *out);
/* 共通の祖先が無ければ *out が NULL */
int uf_tree_lowest_common_ancestor(uf_err *err, const uf_rows *table, const char *a, const char *b, char **out);
int uf_tree_would_cycle(uf_err *err, const uf_rows *table, const char *id, const char *new_parent, int *out);
/* sort: 0 表の順・1 id の順 */
int uf_tree_dfs_order(uf_err *err, const uf_rows *table, long long sort, uf_rows *out);
/* agg: 0 合計・1 件数・2 最大・3 最小 */
int uf_tree_rollup(uf_err *err, const uf_rows *table, long long agg, uf_rows *out);

#ifdef __cplusplus
}
#endif

#endif /* UF_TREE_H */
