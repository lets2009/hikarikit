/* 階層（tree）の実行役 */
#include "rn_bz.h"
#include "uf_tree.h"

#define TAB(k) rn_bz_tab(&a[k])
#define E0 uf_err err; int rc; uf_err_init(&err);

static int list_out(rn_buf *o, rn_err *e, int rc, uf_err *err, uf_row *r)
{
    if (rc) return rn_bz_rc(e, rc, err);
    rn_bz_put_list(o, r);
    uf_row_free(r);
    return 0;
}
static int rows_out(rn_buf *o, rn_err *e, int rc, uf_err *err, uf_rows *t)
{
    if (rc) return rn_bz_rc(e, rc, err);
    rn_bz_put_table(o, t);
    uf_rows_free(t);
    return 0;
}
static int str_out(rn_buf *o, rn_err *e, int rc, uf_err *err, char *s)
{
    if (rc) return rn_bz_rc(e, rc, err);
    rn_bz_put_str_or_null(o, s);
    uf_free(s);
    return 0;
}
static int bool_out(rn_buf *o, rn_err *e, int rc, uf_err *err, int v)
{
    if (rc) return rn_bz_rc(e, rc, err);
    rn_put_bool(o, v);
    return 0;
}
static int ll_out(rn_buf *o, rn_err *e, int rc, uf_err *err, long long v)
{
    if (rc) return rn_bz_rc(e, rc, err);
    rn_put_ll(o, v);
    return 0;
}

#define L_(call) E0 uf_row r = {NULL, 0}; rc = (call); return list_out(o, e, rc, &err, &r);
#define T_(call) E0 uf_rows r = {NULL, 0}; rc = (call); return rows_out(o, e, rc, &err, &r);
#define S_(call) E0 char *r = NULL; rc = (call); return str_out(o, e, rc, &err, r);
#define B_(call) E0 int r = 0; rc = (call); return bool_out(o, e, rc, &err, r);
#define I_(call) E0 long long r = 0; rc = (call); return ll_out(o, e, rc, &err, r);

static int f_check(const rn_val *a, rn_buf *o, rn_err *e) { T_(uf_tree_check(&err, TAB(0), &r)) }
static int f_has_cycle(const rn_val *a, rn_buf *o, rn_err *e) { B_(uf_tree_has_cycle(&err, TAB(0), &r)) }
static int f_cycle_members(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_tree_cycle_members(&err, TAB(0), &r)) }
static int f_roots(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_tree_roots(&err, TAB(0), &r)) }
static int f_orphans(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_tree_orphans(&err, TAB(0), &r)) }
static int f_children(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_tree_children(&err, TAB(0), a[1].s, &r)) }
static int f_descendants(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_tree_descendants(&err, TAB(0), a[1].s, (int)a[2].n, &r)) }
static int f_ancestors(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_tree_ancestors(&err, TAB(0), a[1].s, &r)) }
static int f_path(const rn_val *a, rn_buf *o, rn_err *e) { S_(uf_tree_path(&err, TAB(0), a[1].s, a[2].s, &r)) }
static int f_depth(const rn_val *a, rn_buf *o, rn_err *e) { I_(uf_tree_depth(&err, TAB(0), a[1].s, a[2].n, &r)) }
static int f_is_leaf(const rn_val *a, rn_buf *o, rn_err *e) { B_(uf_tree_is_leaf(&err, TAB(0), a[1].s, &r)) }
static int f_leaves(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_tree_leaves(&err, TAB(0), &r)) }
static int f_subtree_size(const rn_val *a, rn_buf *o, rn_err *e) { I_(uf_tree_subtree_size(&err, TAB(0), a[1].s, &r)) }
static int f_is_descendant(const rn_val *a, rn_buf *o, rn_err *e) { B_(uf_tree_is_descendant(&err, TAB(0), a[1].s, a[2].s, &r)) }
static int f_lca(const rn_val *a, rn_buf *o, rn_err *e) { S_(uf_tree_lowest_common_ancestor(&err, TAB(0), a[1].s, a[2].s, &r)) }
static int f_would_cycle(const rn_val *a, rn_buf *o, rn_err *e) { B_(uf_tree_would_cycle(&err, TAB(0), a[1].s, a[2].s, &r)) }
static int f_dfs_order(const rn_val *a, rn_buf *o, rn_err *e) { T_(uf_tree_dfs_order(&err, TAB(0), a[1].n, &r)) }
static int f_rollup(const rn_val *a, rn_buf *o, rn_err *e) { T_(uf_tree_rollup(&err, TAB(0), a[1].n, &r)) }

void rn_register_tree(void)
{
    static const rn_entry tbl[] = {
        {"tree.tree.check", "t", f_check},
        {"tree.tree.has_cycle", "t", f_has_cycle},
        {"tree.tree.cycle_members", "t", f_cycle_members},
        {"tree.tree.roots", "t", f_roots},
        {"tree.tree.orphans", "t", f_orphans},
        {"tree.tree.children", "ts", f_children},
        {"tree.tree.descendants", "tsb", f_descendants},
        {"tree.tree.ancestors", "ts", f_ancestors},
        {"tree.tree.path", "tss", f_path},
        {"tree.tree.depth", "tse", f_depth},
        {"tree.tree.is_leaf", "ts", f_is_leaf},
        {"tree.tree.leaves", "t", f_leaves},
        {"tree.tree.subtree_size", "ts", f_subtree_size},
        {"tree.tree.is_descendant", "tss", f_is_descendant},
        {"tree.tree.lowest_common_ancestor", "tss", f_lca},
        {"tree.tree.would_cycle", "tss", f_would_cycle},
        {"tree.tree.dfs_order", "te", f_dfs_order},
        {"tree.tree.rollup", "te", f_rollup},
    };
    rn_register_ex(tbl, sizeof tbl / sizeof tbl[0]);
}
