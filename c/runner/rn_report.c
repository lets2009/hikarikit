/* 帳票の組み立て（report）の実行役 */
#include "rn_bz.h"
#include "uf_report.h"

#define TAB(k) rn_bz_tab(&a[k])
#define LIST(k) rn_bz_list(&a[k]), rn_bz_list_n(&a[k])
#define E0 uf_err err; int rc; uf_err_init(&err);

static void put_ints(rn_buf *o, const long long *v, size_t n)
{
    size_t i;
    for (i = 0; i < n; i++) { if (i) rn_putc(o, '|'); rn_put_ll(o, v[i]); }
}

static int ints_out(rn_buf *o, rn_err *e, int rc, uf_err *err, long long *v, size_t n)
{
    if (rc) return rn_bz_rc(e, rc, err);
    put_ints(o, v, n);
    uf_free(v);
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

/* list:int の引数（型 L）。int の範囲（32 ビット）を外れたら !PROTOCOL */
static int ints_ok(const rn_val *v, rn_err *e)
{
    size_t i;
    for (i = 0; i < v->nll; i++)
        if (v->ll[i] > 2147483647LL || v->ll[i] < -2147483647LL - 1) return !rn_fail(e, "!PROTOCOL", "整数の範囲を超えています");
    return 1;
}

static int f_insert_totals(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 uf_rows r = {NULL, 0};
    rc = uf_report_insert_totals(&err, TAB(0), a[1].s, &r);
    return rows_out(o, e, rc, &err, &r);
}
static int f_break_levels(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 long long *v = NULL; size_t n = 0;
    rc = uf_report_break_levels(&err, TAB(0), a[1].s, &v, &n);
    return ints_out(o, e, rc, &err, v, n);
}
static int f_running_total(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 uf_row r = {NULL, 0};
    rc = uf_report_running_total(&err, TAB(0), a[1].s, &r);
    if (rc) return rn_bz_rc(e, rc, &err);
    rn_bz_put_list(o, &r);
    uf_row_free(&r);
    return 0;
}
static int f_breaks(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 long long *v = NULL; size_t n = 0;
    rc = uf_report_page_breaks(&err, LIST(0), a[1].n, a[2].s, &v, &n);
    return ints_out(o, e, rc, &err, v, n);
}
static int f_numbers(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 long long *v = NULL; size_t n = 0;
    rc = uf_report_page_numbers(&err, LIST(0), a[1].n, a[2].s, &v, &n);
    return ints_out(o, e, rc, &err, v, n);
}
static int f_carry(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 uf_rows r = {NULL, 0};
    if (!ints_ok(&a[1], e)) return 1;
    rc = uf_report_page_carry(&err, LIST(0), a[1].ll, a[1].nll, &r);
    return rows_out(o, e, rc, &err, &r);
}
static int f_blank_repeats(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 uf_rows r = {NULL, 0};
    rc = uf_report_blank_repeats(&err, TAB(0), a[1].s, &r);
    return rows_out(o, e, rc, &err, &r);
}
static int f_display_width(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 long long v = 0;
    rc = uf_report_display_width(&err, a[0].s, &v);
    if (rc) return rn_bz_rc(e, rc, &err);
    rn_put_ll(o, v);
    return 0;
}
static int f_fit(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 char *s = NULL;
    rc = uf_report_fit(&err, a[0].s, a[1].n, a[2].n, a[3].n, &s);
    return str_out(o, e, rc, &err, s);
}
static int f_amount(const rn_val *a, rn_buf *o, rn_err *e)
{
    E0 char *s = NULL;
    rc = uf_report_amount(&err, a[0].s, a[1].n, a[2].n, (int)a[3].n, (int)a[4].n, &s);
    return str_out(o, e, rc, &err, s);
}

void rn_register_report(void)
{
    static const rn_entry tbl[] = {
        {"report.break.insert_totals", "ts", f_insert_totals},
        {"report.break.break_levels", "ts", f_break_levels},
        {"report.break.running_total", "ts", f_running_total},
        {"report.page.breaks", "Sis", f_breaks},
        {"report.page.numbers", "Sis", f_numbers},
        {"report.page.carry", "SL", f_carry},
        {"report.format.blank_repeats", "ts", f_blank_repeats},
        {"report.format.display_width", "s", f_display_width},
        {"report.format.fit", "siee", f_fit},
        {"report.format.amount", "siebb", f_amount},
    };
    rn_register_ex(tbl, sizeof tbl / sizeof tbl[0]);
}
