/* コード変換表（codemap）の実行役 */
#include "rn_bz.h"
#include "uf_codemap.h"

#define STR_RESULT(CALL)                                \
    uf_err u; char *s = NULL; int rc;                   \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_str(o, s);                                   \
    uf_free(s);                                         \
    return 0

#define TABLE_RESULT(CALL)                              \
    uf_err u; uf_rows t; int rc;                        \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_bz_put_table(o, &t);                             \
    uf_rows_free(&t);                                   \
    return 0

#define LIST_RESULT(CALL)                               \
    uf_err u; uf_row r; int rc;                         \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_bz_put_list(o, &r);                              \
    uf_row_free(&r);                                    \
    return 0

static int f_normalize_key(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_codemap_map_normalize_key(&u, a[0].s, rn_int(&a[1]), &s)); }
static int f_apply(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_codemap_map_apply(&u, a[0].s, rn_bz_tab(&a[1]), a[2].s, &s)); }
static int f_apply_all(const rn_val *a, rn_buf *o, rn_err *e)
{ LIST_RESULT(uf_codemap_map_apply_all(&u, rn_bz_list(&a[0]), rn_bz_list_n(&a[0]), rn_bz_tab(&a[1]), a[2].s, &r)); }
static int f_apply_column(const rn_val *a, rn_buf *o, rn_err *e)
{ TABLE_RESULT(uf_codemap_map_apply_column(&u, rn_bz_tab(&a[0]), rn_int(&a[1]), rn_bz_tab(&a[2]), a[3].s, &t)); }
static int f_check(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_codemap_map_check(&u, rn_bz_tab(&a[0]), a[1].s, &t)); }
static int f_find_cycles(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_codemap_map_find_cycles(&u, rn_bz_tab(&a[0]), a[1].s, &t)); }
static int f_many_to_one(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_codemap_map_many_to_one(&u, rn_bz_tab(&a[0]), a[1].s, &t)); }
static int f_one_to_many(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_codemap_map_one_to_many(&u, rn_bz_tab(&a[0]), a[1].s, &t)); }
static int f_invert(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_codemap_map_invert(&u, rn_bz_tab(&a[0]), a[1].s, &t)); }
static int f_compose(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_codemap_map_compose(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }
static int f_unmapped(const rn_val *a, rn_buf *o, rn_err *e)
{ LIST_RESULT(uf_codemap_map_unmapped(&u, rn_bz_list(&a[0]), rn_bz_list_n(&a[0]), rn_bz_tab(&a[1]), a[2].s, &r)); }
static int f_unused(const rn_val *a, rn_buf *o, rn_err *e)
{ LIST_RESULT(uf_codemap_map_unused(&u, rn_bz_list(&a[0]), rn_bz_list_n(&a[0]), rn_bz_tab(&a[1]), a[2].s, &r)); }

static const rn_entry cm_funcs[] = {
    {"codemap.map.apply", "sts", f_apply},
    {"codemap.map.apply_all", "Sts", f_apply_all},
    {"codemap.map.apply_column", "tits", f_apply_column},
    {"codemap.map.check", "ts", f_check},
    {"codemap.map.compose", "tts", f_compose},
    {"codemap.map.find_cycles", "ts", f_find_cycles},
    {"codemap.map.invert", "ts", f_invert},
    {"codemap.map.many_to_one", "ts", f_many_to_one},
    {"codemap.map.normalize_key", "si", f_normalize_key},
    {"codemap.map.one_to_many", "ts", f_one_to_many},
    {"codemap.map.unmapped", "Sts", f_unmapped},
    {"codemap.map.unused", "Sts", f_unused},
};

void rn_register_codemap(void) { rn_register_ex(cm_funcs, sizeof cm_funcs / sizeof cm_funcs[0]); }
