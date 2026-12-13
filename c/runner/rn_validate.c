/* 値の検査（validate）の実行役 */
#include "rn_bz.h"
#include "uf_validate.h"

#define TABLE_RESULT(CALL)                              \
    uf_err u; uf_rows t; int rc;                        \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_bz_put_table(o, &t);                             \
    uf_rows_free(&t);                                   \
    return 0

#define BOOL_RESULT(CALL)                               \
    uf_err u; int v = 0, rc;                            \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_bool(o, v);                                  \
    return 0

#define INT_RESULT(CALL)                                \
    uf_err u; int v = 0, rc;                            \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_ll(o, v);                                    \
    return 0

static int f_check_rules(const rn_val *a, rn_buf *o, rn_err *e) { INT_RESULT(uf_validate_rule_check_rules(&u, rn_bz_tab(&a[0]), &v)); }
static int f_check_value(const rn_val *a, rn_buf *o, rn_err *e)
{ INT_RESULT(uf_validate_rule_check_value(&u, a[0].s, a[1].s, rn_bz_list(&a[2]), rn_bz_list_n(&a[2]), &v)); }
static int f_reasons(const rn_val *a, rn_buf *o, rn_err *e) { (void)a; TABLE_RESULT(uf_validate_rule_reasons(&u, &t)); }
static int f_check(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_validate_table_check(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }
static int f_check_ref(const rn_val *a, rn_buf *o, rn_err *e)
{
    TABLE_RESULT(uf_validate_table_check_ref(&u, rn_bz_tab(&a[0]), rn_bz_list(&a[1]), rn_bz_list_n(&a[1]), rn_bz_tab(&a[2]),
                                             rn_bz_list(&a[3]), rn_bz_list_n(&a[3]), a[4].s, &t));
}
static int f_check_rows(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_validate_table_check_rows(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }
static int f_check_sum(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_validate_table_check_sum(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }
static int f_find_duplicates(const rn_val *a, rn_buf *o, rn_err *e)
{ TABLE_RESULT(uf_validate_table_find_duplicates(&u, rn_bz_tab(&a[0]), rn_bz_list(&a[1]), rn_bz_list_n(&a[1]), a[2].s, &t)); }
static int f_summary(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_validate_table_summary(&u, rn_bz_tab(&a[0]), &t)); }
static int f_compare_decimal(const rn_val *a, rn_buf *o, rn_err *e) { INT_RESULT(uf_validate_value_compare_decimal(&u, a[0].s, a[1].s, &v)); }
static int f_is_charset(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_validate_value_is_charset(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_is_date(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_validate_value_is_date(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_is_decimal(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_validate_value_is_decimal(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), &v)); }
static int f_is_email(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_validate_value_is_email(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_is_integer(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_validate_value_is_integer(&u, a[0].s, &v)); }
static int f_is_postal(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_validate_value_is_postal(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_is_time(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_validate_value_is_time(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_is_year_month(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_validate_value_is_year_month(&u, a[0].s, &v)); }
static int f_matches_mask(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_validate_value_matches_mask(&u, a[0].s, a[1].s, &v)); }

static const rn_entry v_funcs[] = {
    {"validate.rule.check_rules", "t", f_check_rules},
    {"validate.rule.check_value", "ssS", f_check_value},
    {"validate.rule.reasons", "", f_reasons},
    {"validate.table.check", "tts", f_check},
    {"validate.table.check_ref", "tStSs", f_check_ref},
    {"validate.table.check_rows", "tts", f_check_rows},
    {"validate.table.check_sum", "tts", f_check_sum},
    {"validate.table.find_duplicates", "tSs", f_find_duplicates},
    {"validate.table.summary", "t", f_summary},
    {"validate.value.compare_decimal", "ss", f_compare_decimal},
    {"validate.value.is_charset", "si", f_is_charset},
    {"validate.value.is_date", "se", f_is_date},
    {"validate.value.is_decimal", "sii", f_is_decimal},
    {"validate.value.is_email", "se", f_is_email},
    {"validate.value.is_integer", "s", f_is_integer},
    {"validate.value.is_postal", "se", f_is_postal},
    {"validate.value.is_time", "se", f_is_time},
    {"validate.value.is_year_month", "s", f_is_year_month},
    {"validate.value.matches_mask", "ss", f_matches_mask},
};

void rn_register_validate(void) { rn_register_ex(v_funcs, sizeof v_funcs / sizeof v_funcs[0]); }
