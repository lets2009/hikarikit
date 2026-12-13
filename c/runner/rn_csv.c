/* CSV モジュール（csv）の実行役 */
#include "rn_bz.h"
#include "uf_csv.h"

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

#define LL_RESULT(CALL)                                 \
    uf_err u; long long v = 0; int rc;                  \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_ll(o, v);                                    \
    return 0

static const uf_rows *tab(const rn_val *v) { return (const uf_rows *)(const void *)&v->tab; }

static int f_quote(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_csv_line_quote_field(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), &s)); }
static int f_neutral(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_csv_line_neutralize_formula(&u, a[0].s, (int)a[1].n, &s)); }
static int f_parse_record(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_csv_line_parse_record(&u, a[0].s, rn_int(&a[1]), &t)); }
static int f_format_record(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_csv_line_format_record(&u, tab(&a[0]), rn_int(&a[1]), rn_int(&a[2]), &s)); }
static int f_sheet_parse(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_csv_sheet_parse(&u, a[0].s, rn_int(&a[1]), (int)a[2].n, &t)); }
static int f_sheet_format(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_csv_sheet_format(&u, tab(&a[0]), rn_int(&a[1]), rn_int(&a[2]), rn_int(&a[3]), rn_int(&a[4]), &s)); }

static int f_detect(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int v = 0, rc;
    uf_err_init(&u);
    rc = uf_csv_sheet_detect_delimiter(&u, a[0].s, &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_record_count(const rn_val *a, rn_buf *o, rn_err *e) { LL_RESULT(uf_csv_sheet_record_count(&u, a[0].s, rn_int(&a[1]), &v)); }

static int f_column_counts(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; long long *p = NULL; size_t n = 0, i; int rc;
    uf_err_init(&u);
    rc = uf_csv_sheet_column_counts(&u, a[0].s, rn_int(&a[1]), &p, &n);
    if (rc) return rn_bz_rc(e, rc, &u);
    for (i = 0; i < n; i++) {
        if (i) rn_putc(o, '|');
        rn_put_ll(o, p[i]);
    }
    uf_free(p);
    return 0;
}

static int f_check_columns(const rn_val *a, rn_buf *o, rn_err *e) { LL_RESULT(uf_csv_sheet_check_columns(&u, a[0].s, rn_int(&a[1]), a[2].n, &v)); }

static int f_get_cell(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; char *s = NULL; int rc;
    uf_err_init(&u);
    rc = uf_csv_sheet_get_cell(&u, a[0].s, rn_int(&a[1]), a[2].n, a[3].n, &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    if (s) rn_put_str(o, s); else rn_put_null(o);
    uf_free(s);
    return 0;
}

static int f_col_to_num(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int v = 0, rc;
    uf_err_init(&u);
    rc = uf_csv_cell_column_to_number(&u, a[0].s, &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_num_to_col(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_csv_cell_number_to_column(&u, a[0].n, &s)); }

static int f_parse_ref(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; long long v[2]; int rc;
    uf_err_init(&u);
    rc = uf_csv_cell_parse_ref(&u, a[0].s, v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v[0]);
    rn_putc(o, '|');
    rn_put_ll(o, v[1]);
    return 0;
}

static int f_format_ref(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_csv_cell_format_ref(&u, a[0].n, a[1].n, rn_int(&a[2]), &s)); }

static int f_parse_range(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; long long v[4]; int rc, i;
    uf_err_init(&u);
    rc = uf_csv_cell_parse_range(&u, a[0].s, v);
    if (rc) return rn_bz_rc(e, rc, &u);
    for (i = 0; i < 4; i++) {
        if (i) rn_putc(o, '|');
        rn_put_ll(o, v[i]);
    }
    return 0;
}

static const rn_entry c_funcs[] = {
    {"csv.line.quote_field", "see", f_quote},
    {"csv.line.neutralize_formula", "sb", f_neutral},
    {"csv.line.parse_record", "se", f_parse_record},
    {"csv.line.format_record", "tee", f_format_record},
    {"csv.sheet.parse", "seb", f_sheet_parse},
    {"csv.sheet.format", "teeei", f_sheet_format},
    {"csv.sheet.detect_delimiter", "s", f_detect},
    {"csv.sheet.record_count", "se", f_record_count},
    {"csv.sheet.column_counts", "se", f_column_counts},
    {"csv.sheet.check_columns", "sel", f_check_columns},
    {"csv.sheet.get_cell", "sell", f_get_cell},
    {"csv.cell.column_to_number", "s", f_col_to_num},
    {"csv.cell.number_to_column", "l", f_num_to_col},
    {"csv.cell.parse_ref", "s", f_parse_ref},
    {"csv.cell.format_ref", "lle", f_format_ref},
    {"csv.cell.parse_range", "s", f_parse_range},
};

void rn_register_csv(void) { rn_register_ex(c_funcs, sizeof c_funcs / sizeof c_funcs[0]); }
