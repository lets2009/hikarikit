/* 差分の抽出（delta）の実行役 */
#include "rn_bz.h"
#include "uf_delta.h"

#define TABLE_RESULT(CALL)                              \
    uf_err u; uf_rows t; int rc;                        \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_bz_put_table(o, &t);                             \
    uf_rows_free(&t);                                   \
    return 0

static int f_added(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_delta_diff_added(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }
static int f_changed_columns(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_delta_diff_changed_columns(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }
static int f_changed_rows(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_delta_diff_changed_rows(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }
static int f_deleted(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_delta_diff_deleted(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }
static int f_diff(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_delta_diff_diff(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }

static int f_is_same(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int v = 0, rc;
    uf_err_init(&u);
    rc = uf_delta_diff_is_same(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_bool(o, v);
    return 0;
}

static int f_summary(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; long long v[4]; int rc, i;
    uf_err_init(&u);
    rc = uf_delta_diff_summary(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, v);
    if (rc) return rn_bz_rc(e, rc, &u);
    for (i = 0; i < 4; i++) {
        if (i) rn_putc(o, '|');
        rn_put_ll(o, v[i]);
    }
    return 0;
}

static const rn_entry d_funcs[] = {
    {"delta.diff.added", "tts", f_added},
    {"delta.diff.changed_columns", "tts", f_changed_columns},
    {"delta.diff.changed_rows", "tts", f_changed_rows},
    {"delta.diff.deleted", "tts", f_deleted},
    {"delta.diff.diff", "tts", f_diff},
    {"delta.diff.is_same", "tts", f_is_same},
    {"delta.diff.summary", "tts", f_summary},
};

void rn_register_delta(void) { rn_register_ex(d_funcs, sizeof d_funcs / sizeof d_funcs[0]); }
