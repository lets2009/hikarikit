/* 階層コード（hiercode）の実行役 */
#include "rn_bz.h"
#include "uf_hiercode.h"

#define LIST(k) rn_bz_list(&a[k]), rn_bz_list_n(&a[k])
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

#define L_(call) E0 uf_row r = {NULL, 0}; rc = (call); return list_out(o, e, rc, &err, &r);
#define T_(call) E0 uf_rows r = {NULL, 0}; rc = (call); return rows_out(o, e, rc, &err, &r);
#define S_(call) E0 char *r = NULL; rc = (call); return str_out(o, e, rc, &err, r);

static int f_validate(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 int v = 0;
    rc = uf_hiercode_validate(&err, a[0].s, a[1].s, &v);
    if (rc) return rn_bz_rc(e, rc, &err);
    rn_put_bool(o, v);
    return 0;
}
static int f_level(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 long long v = 0;
    rc = uf_hiercode_level(&err, a[0].s, a[1].s, &v);
    if (rc) return rn_bz_rc(e, rc, &err);
    rn_put_ll(o, v);
    return 0;
}
static int f_is_ancestor(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 int v = 0;
    rc = uf_hiercode_is_ancestor(&err, a[0].s, a[1].s, a[2].s, &v);
    if (rc) return rn_bz_rc(e, rc, &err);
    rn_put_bool(o, v);
    return 0;
}
static int f_segments(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_hiercode_segments(&err, a[0].s, a[1].s, &r)) }
static int f_join(const rn_val *a, rn_buf *o, rn_err *e) { S_(uf_hiercode_join(&err, LIST(0), a[1].s, &r)) }
static int f_parent(const rn_val *a, rn_buf *o, rn_err *e) { S_(uf_hiercode_parent(&err, a[0].s, a[1].s, &r)) }
static int f_ancestors(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_hiercode_ancestors(&err, a[0].s, a[1].s, &r)) }
static int f_sort(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_hiercode_sort(&err, LIST(0), a[1].s, &r)) }
static int f_to_table(const rn_val *a, rn_buf *o, rn_err *e) { T_(uf_hiercode_to_table(&err, LIST(0), a[1].s, &r)) }
static int f_from_table(const rn_val *a, rn_buf *o, rn_err *e) { T_(uf_hiercode_from_table(&err, rn_bz_tab(&a[0]), a[1].s, &r)) }
static int f_next_sibling(const rn_val *a, rn_buf *o, rn_err *e)
{
    S_(uf_hiercode_next_sibling(&err, LIST(0), a[1].s, a[2].s, a[3].n, &r))
}

void rn_register_hiercode(void)
{
    static const rn_entry tbl[] = {
        {"hiercode.code.validate", "ss", f_validate},
        {"hiercode.code.level", "ss", f_level},
        {"hiercode.code.segments", "ss", f_segments},
        {"hiercode.code.join", "Ss", f_join},
        {"hiercode.code.parent", "ss", f_parent},
        {"hiercode.code.ancestors", "ss", f_ancestors},
        {"hiercode.code.is_ancestor", "sss", f_is_ancestor},
        {"hiercode.code.sort", "Ss", f_sort},
        {"hiercode.code.to_table", "Ss", f_to_table},
        {"hiercode.code.from_table", "ts", f_from_table},
        {"hiercode.code.next_sibling", "Ssse", f_next_sibling},
    };
    rn_register_ex(tbl, sizeof tbl / sizeof tbl[0]);
}
