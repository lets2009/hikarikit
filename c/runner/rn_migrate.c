/* データ移行の変換（migrate）の実行役 */
#include "rn_bz.h"
#include "uf_migrate.h"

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

static int f_is_blank(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int v = 0, rc;
    uf_err_init(&u);
    rc = uf_migrate_value_is_blank(&u, a[0].s, &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_bool(o, v);
    return 0;
}

static int f_parse_bool(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int v = 0, rc;
    uf_err_init(&u);
    rc = uf_migrate_value_parse_bool(&u, a[0].s, &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    if (v < 0) rn_put_null(o); else rn_put_bool(o, v);
    return 0;
}

static int f_parse_number(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_migrate_value_parse_number(&u, a[0].s, rn_int(&a[1]), &s)); }
static int f_set_scale(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_migrate_value_set_scale(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), &s)); }
static int f_fit_decimal(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_migrate_value_fit_decimal(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), rn_int(&a[3]), &s)); }
static int f_fit_int(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_migrate_value_fit_int(&u, a[0].s, rn_int(&a[1]), (int)a[2].n, &s)); }

static int f_length(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int v = 0, rc;
    uf_err_init(&u);
    rc = uf_migrate_value_length(&u, a[0].s, rn_int(&a[1]), &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_fit_text(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_migrate_value_fit_text(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), rn_int(&a[3]), &s)); }
static int f_pad(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_migrate_value_pad(&u, a[0].s, rn_int(&a[1]), a[2].s, rn_int(&a[3]), &s)); }
static int f_substr(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_migrate_value_substr(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), &s)); }
static int f_split_part(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_migrate_value_split_part(&u, a[0].s, a[1].s, rn_int(&a[2]), &s)); }

static int f_value(const rn_val *a, rn_buf *o, rn_err *e)
{ STR_RESULT(uf_migrate_convert_value(&u, a[0].s, a[1].s, rn_bz_list(&a[2]), rn_bz_list_n(&a[2]), &s)); }

static int f_kinds(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; uf_row r; int rc;
    (void)a;
    uf_err_init(&u);
    rc = uf_migrate_convert_kinds(&u, &r);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_bz_put_list(o, &r);
    uf_row_free(&r);
    return 0;
}

static int f_apply(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_migrate_convert_apply(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }
static int f_apply_column(const rn_val *a, rn_buf *o, rn_err *e)
{ TABLE_RESULT(uf_migrate_convert_apply_column(&u, rn_bz_tab(&a[0]), rn_int(&a[1]), a[2].s, rn_bz_list(&a[3]), rn_bz_list_n(&a[3]), a[4].s, &t)); }

static int f_check_defs(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int v = 0, rc;
    uf_err_init(&u);
    rc = uf_migrate_convert_check_defs(&u, rn_bz_tab(&a[0]), rn_int(&a[1]), &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_errors(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_migrate_convert_errors(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }
static int f_find_overflow(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_migrate_convert_find_overflow(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }

static const rn_entry m_funcs[] = {
    {"migrate.convert.apply", "tts", f_apply},
    {"migrate.convert.apply_column", "tisSs", f_apply_column},
    {"migrate.convert.check_defs", "ti", f_check_defs},
    {"migrate.convert.errors", "tts", f_errors},
    {"migrate.convert.find_overflow", "tts", f_find_overflow},
    {"migrate.convert.kinds", "", f_kinds},
    {"migrate.convert.value", "ssS", f_value},
    {"migrate.value.fit_decimal", "siie", f_fit_decimal},
    {"migrate.value.fit_int", "sib", f_fit_int},
    {"migrate.value.fit_text", "siee", f_fit_text},
    {"migrate.value.is_blank", "s", f_is_blank},
    {"migrate.value.length", "se", f_length},
    {"migrate.value.pad", "sise", f_pad},
    {"migrate.value.parse_bool", "s", f_parse_bool},
    {"migrate.value.parse_number", "se", f_parse_number},
    {"migrate.value.set_scale", "sie", f_set_scale},
    {"migrate.value.split_part", "ssi", f_split_part},
    {"migrate.value.substr", "sii", f_substr},
};

void rn_register_migrate(void) { rn_register_ex(m_funcs, sizeof m_funcs / sizeof m_funcs[0]); }
