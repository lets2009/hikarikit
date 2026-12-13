/* 固定長モジュール（fixed）の実行役 */
#include "rn_bz.h"
#include "uf_fixed.h"

#define LONG_RESULT(CALL)                               \
    uf_err u; long long v = 0; int rc;                  \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_ll(o, v);                                    \
    return 0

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

static int f_byte_length(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_fixed_width_byte_length(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_fits(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int v = 0; int rc;
    uf_err_init(&u);
    rc = uf_fixed_width_fits(&u, a[0].s, a[1].n, rn_int(&a[2]), &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_bool(o, v);
    return 0;
}
static int f_truncate(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_fixed_width_truncate(&u, a[0].s, a[1].n, rn_int(&a[2]), &s)); }
static int f_ljust(const rn_val *a, rn_buf *o, rn_err *e)
{ STR_RESULT(uf_fixed_pad_ljust(&u, a[0].s, a[1].n, a[2].s, rn_int(&a[3]), rn_int(&a[4]), &s)); }
static int f_rjust(const rn_val *a, rn_buf *o, rn_err *e)
{ STR_RESULT(uf_fixed_pad_rjust(&u, a[0].s, a[1].n, a[2].s, rn_int(&a[3]), rn_int(&a[4]), &s)); }
static int f_zero_pad(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_fixed_pad_zero_pad(&u, a[0].n, a[1].n, rn_int(&a[2]), &s)); }
static int f_record_length(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_fixed_record_record_length(&u, a[0].s, &v)); }
static int f_split(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_fixed_record_split(&u, a[0].s, a[1].s, &t)); }

/* 表のセル（U+0000 を含みうるので長さつきで書く。\ タブ 改行 CR ; | は書き換える） */
static void put_cell_n(rn_buf *o, const char *s, size_t n)
{
    size_t i;
    for (i = 0; i < n; i++) {
        switch (s[i]) {
        case '\\': rn_put(o, "\\\\"); break;
        case '\t': rn_put(o, "\\t"); break;
        case '\n': rn_put(o, "\\n"); break;
        case '\r': rn_put(o, "\\r"); break;
        case ';': rn_put(o, "\\;"); break;
        case '|': rn_put(o, "\\|"); break;
        default: rn_putc(o, s[i]); break;
        }
    }
}

static int f_split_hex(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; uf_rows t; size_t *vl = NULL, i; int rc;
    uf_err_init(&u);
    rc = uf_fixed_record_split_hex_len(&u, a[0].b, a[0].blen, a[1].s, &t, &vl);
    if (rc) return rn_bz_rc(e, rc, &u);
    for (i = 0; i < t.n; i++) {
        if (i) rn_putc(o, ';');
        rn_put_cell(o, t.rows[i].cells[0]);
        rn_putc(o, '|');
        put_cell_n(o, t.rows[i].cells[1], vl[i]);
    }
    uf_free(vl);
    uf_rows_free(&t);
    return 0;
}
static int f_join_hex(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; unsigned char *p = NULL; size_t n = 0; int rc;
    uf_err_init(&u);
    rc = uf_fixed_record_join_hex(&u, a[0].s, rn_bz_tab(&a[1]), &p, &n);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_hex(o, p, n);
    uf_free(p);
    return 0;
}
static int f_join(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_fixed_record_join(&u, a[0].s, rn_bz_tab(&a[1]), &s)); }

static const rn_entry fx_funcs[] = {
    {"fixed.width.byte_length", "se", f_byte_length},
    {"fixed.width.fits", "sle", f_fits},
    {"fixed.width.truncate", "sle", f_truncate},
    {"fixed.pad.ljust", "slsee", f_ljust},
    {"fixed.pad.rjust", "slsee", f_rjust},
    {"fixed.pad.zero_pad", "lle", f_zero_pad},
    {"fixed.record.record_length", "s", f_record_length},
    {"fixed.record.split", "ss", f_split},
    {"fixed.record.split_hex", "xs", f_split_hex},
    {"fixed.record.join_hex", "st", f_join_hex},
    {"fixed.record.join", "st", f_join},
};

void rn_register_fixed(void) { rn_register_ex(fx_funcs, sizeof fx_funcs / sizeof fx_funcs[0]); }
