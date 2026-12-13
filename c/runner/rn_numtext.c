/* 数の書き方モジュール（numtext）の実行役 */
#include "rn_bz.h"
#include "uf_numtext.h"

#define LONG_RESULT(CALL)                              \
    uf_err u; long long v = 0; int rc;                 \
    uf_err_init(&u);                                   \
    rc = (CALL);                                       \
    if (rc) return rn_bz_rc(e, rc, &u);                \
    rn_put_ll(o, v);                                   \
    return 0

#define STR_RESULT(CALL)                               \
    uf_err u; char *s = NULL; int rc;                  \
    uf_err_init(&u);                                   \
    rc = (CALL);                                       \
    if (rc) return rn_bz_rc(e, rc, &u);                \
    rn_put_str(o, s);                                  \
    uf_free(s);                                        \
    return 0

static int f_amount(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_numtext_parse_amount(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_fixed_parse(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_numtext_parse_fixed(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), &v)); }
static int f_kanji_parse(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_numtext_kanji_parse(&u, a[0].s, &v)); }
static int f_to_positional(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_numtext_kanji_to_positional(&u, a[0].n, &s)); }
static int f_format_fixed(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_numtext_format_fixed(&u, a[0].n, rn_int(&a[1]), (int)a[2].n, &s)); }
static int f_negative(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_numtext_format_negative(&u, a[0].n, rn_int(&a[1]), &s)); }
static int f_man_oku(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_numtext_format_man_oku(&u, a[0].n, rn_int(&a[1]), &s)); }
static int f_to_unit(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_numtext_format_to_unit(&u, a[0].n, rn_int(&a[1]), rn_int(&a[2]), rn_int(&a[3]), &v)); }
static int f_from_unit(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_numtext_format_from_unit(&u, a[0].n, rn_int(&a[1]), rn_int(&a[2]), rn_int(&a[3]), &v)); }
static int f_rescale(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_numtext_fixed_rescale(&u, a[0].n, rn_int(&a[1]), rn_int(&a[2]), rn_int(&a[3]), &v)); }

static const rn_entry n_funcs[] = {
    {"numtext.parse.amount", "se", f_amount},
    {"numtext.parse.fixed", "sie", f_fixed_parse},
    {"numtext.kanji.parse", "s", f_kanji_parse},
    {"numtext.kanji.to_positional", "l", f_to_positional},
    {"numtext.format.fixed", "lib", f_format_fixed},
    {"numtext.format.negative", "le", f_negative},
    {"numtext.format.man_oku", "le", f_man_oku},
    {"numtext.format.to_unit", "leie", f_to_unit},
    {"numtext.format.from_unit", "liee", f_from_unit},
    {"numtext.fixed.rescale", "liie", f_rescale},
};

void rn_register_numtext(void) { rn_register_ex(n_funcs, sizeof n_funcs / sizeof n_funcs[0]); }
