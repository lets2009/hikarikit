/* 日付の計算モジュール（dates_calc）の実行役 */
#include <stdio.h>
#include <string.h>

#include "rn.h"
#include "uf_dates_calc.h"

/* 日付の引数。形は合うが存在しない日（2100-02-29・0000-01-01）は !INVALID */
static int dget(const rn_val *v, uf_ymd *d, rn_err *e)
{
    long o;
    int rc;
    d->y = v->dt.y;
    d->m = v->dt.m;
    d->d = v->dt.d;
    rc = uf_calc_ord_of(*d, &o);
    if (rc) return rn_rc_code(e, rc);
    return 0;
}

#define DATE(var, idx) uf_ymd var; do { if (dget(&a[idx], &var, e)) return 1; } while (0)
#define RC(expr) do { int rc_ = (expr); if (rc_) return rn_rc_code(e, rc_); } while (0)
#define OUT_DATE(v_) rn_put_date(o, (v_).y, (v_).m, (v_).d)

static int f_weekday(const rn_val *a, rn_buf *o, rn_err *e)
{
    int v;
    DATE(x, 0);
    RC(uf_calc_weekday(x, rn_int(&a[1]), &v));
    rn_put_ll(o, v);
    return 0;
}

static int f_weekday_name(const rn_val *a, rn_buf *o, rn_err *e)
{
    char b[32];
    DATE(x, 0);
    RC(uf_calc_weekday_name(x, rn_int(&a[1]), b, sizeof b));
    rn_put_str(o, b);
    return 0;
}

static int f_is_weekend(const rn_val *a, rn_buf *o, rn_err *e)
{
    int v;
    DATE(x, 0);
    RC(uf_calc_is_weekend(x, &v));
    rn_put_bool(o, v);
    return 0;
}

static int f_next_weekday(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    DATE(x, 0);
    RC(uf_calc_next_weekday(x, rn_int(&a[1]), (int)a[2].n, &r));
    OUT_DATE(r);
    return 0;
}

static int f_prev_weekday(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    DATE(x, 0);
    RC(uf_calc_prev_weekday(x, rn_int(&a[1]), (int)a[2].n, &r));
    OUT_DATE(r);
    return 0;
}

static int f_nth_weekday(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    RC(uf_calc_nth_weekday(a[0].n, a[1].n, a[2].n, a[3].n, &r));
    OUT_DATE(r);
    return 0;
}

static int f_add_days(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    DATE(x, 0);
    RC(uf_calc_add_days(x, a[1].n, &r));
    OUT_DATE(r);
    return 0;
}

static int f_add_weeks(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    DATE(x, 0);
    RC(uf_calc_add_weeks(x, a[1].n, &r));
    OUT_DATE(r);
    return 0;
}

static int f_add_months(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    DATE(x, 0);
    RC(uf_calc_add_months(x, a[1].n, rn_int(&a[2]), &r));
    OUT_DATE(r);
    return 0;
}

static int f_add_years(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    DATE(x, 0);
    RC(uf_calc_add_years(x, a[1].n, rn_int(&a[2]), &r));
    OUT_DATE(r);
    return 0;
}

static int f_add_ymd(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    DATE(x, 0);
    RC(uf_calc_add_ymd(x, a[1].n, a[2].n, a[3].n, rn_int(&a[4]), &r));
    OUT_DATE(r);
    return 0;
}

#define DIFF_FN(name, call)                                          \
    static int name(const rn_val *a, rn_buf *o, rn_err *e)           \
    {                                                                \
        long long v;                                                 \
        DATE(x, 0);                                                  \
        DATE(y, 1);                                                  \
        RC(call(x, y, &v));                                          \
        rn_put_ll(o, v);                                             \
        return 0;                                                    \
    }
DIFF_FN(f_diff_days, uf_calc_diff_days)
DIFF_FN(f_diff_weeks, uf_calc_diff_weeks)
DIFF_FN(f_diff_months, uf_calc_diff_months)
DIFF_FN(f_diff_years, uf_calc_diff_years)

static int f_diff_ymd(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v[3];
    DATE(x, 0);
    DATE(y, 1);
    RC(uf_calc_diff_ymd(x, y, v));
    rn_put_ll(o, v[0]); rn_putc(o, '|'); rn_put_ll(o, v[1]); rn_putc(o, '|'); rn_put_ll(o, v[2]);
    return 0;
}

static int f_first_of_month(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    DATE(x, 0);
    RC(uf_calc_first_of_month(x, &r));
    OUT_DATE(r);
    return 0;
}

static int f_end_of_month(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    DATE(x, 0);
    RC(uf_calc_end_of_month(x, &r));
    OUT_DATE(r);
    return 0;
}

static int f_days_in_month(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v;
    RC(uf_calc_days_in_month(a[0].n, a[1].n, &v));
    rn_put_ll(o, v);
    return 0;
}

static int f_is_leap_year(const rn_val *a, rn_buf *o, rn_err *e)
{
    int v;
    RC(uf_calc_is_leap_year(a[0].n, &v));
    rn_put_bool(o, v);
    return 0;
}

static int f_day_of_year(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v;
    DATE(x, 0);
    RC(uf_calc_day_of_year(x, &v));
    rn_put_ll(o, v);
    return 0;
}

static int f_add_year_month(const rn_val *a, rn_buf *o, rn_err *e)
{
    char b[16];
    RC(uf_calc_add_year_month(a[0].s, a[1].n, b, sizeof b));
    rn_put_str(o, b);
    return 0;
}

static int f_diff_year_month(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v;
    RC(uf_calc_diff_year_month(a[0].s, a[1].s, &v));
    rn_put_ll(o, v);
    return 0;
}

static int f_list_year_months(const rn_val *a, rn_buf *o, rn_err *e)
{
    char *l;
    size_t n, i;
    RC(uf_calc_list_year_months(a[0].s, a[1].s, &l, &n));
    for (i = 0; i < n; i++) {
        if (i) rn_putc(o, '|');
        rn_put_cell(o, l + i * 8);
    }
    uf_calc_free(l);
    return 0;
}

static int f_week_start(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    DATE(x, 0);
    RC(uf_calc_week_start(x, rn_int(&a[1]), &r));
    OUT_DATE(r);
    return 0;
}

static int f_week_end(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    DATE(x, 0);
    RC(uf_calc_week_end(x, rn_int(&a[1]), &r));
    OUT_DATE(r);
    return 0;
}

static int f_iso_week(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v;
    DATE(x, 0);
    RC(uf_calc_iso_week(x, &v));
    rn_put_ll(o, v);
    return 0;
}

static int f_iso_week_year(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v;
    DATE(x, 0);
    RC(uf_calc_iso_week_year(x, &v));
    rn_put_ll(o, v);
    return 0;
}

static int f_week_of_month(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v;
    DATE(x, 0);
    RC(uf_calc_week_of_month(x, rn_int(&a[1]), &v));
    rn_put_ll(o, v);
    return 0;
}

#define FISCAL_INT(name, call)                                       \
    static int name(const rn_val *a, rn_buf *o, rn_err *e)           \
    {                                                                \
        long long v;                                                 \
        DATE(x, 0);                                                  \
        RC(call(x, a[1].n, &v));                                     \
        rn_put_ll(o, v);                                             \
        return 0;                                                    \
    }
FISCAL_INT(f_fiscal_year, uf_calc_fiscal_year)
FISCAL_INT(f_fiscal_quarter, uf_calc_fiscal_quarter)
FISCAL_INT(f_fiscal_half, uf_calc_fiscal_half)

#define FISCAL_DATE(name, call)                                      \
    static int name(const rn_val *a, rn_buf *o, rn_err *e)           \
    {                                                                \
        uf_ymd r;                                                    \
        DATE(x, 0);                                                  \
        RC(call(x, a[1].n, &r));                                     \
        OUT_DATE(r);                                                 \
        return 0;                                                    \
    }
FISCAL_DATE(f_quarter_start, uf_calc_quarter_start)
FISCAL_DATE(f_quarter_end, uf_calc_quarter_end)

static int f_fiscal_year_start(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    RC(uf_calc_fiscal_year_start(a[0].n, a[1].n, &r));
    OUT_DATE(r);
    return 0;
}

static int f_fiscal_year_end(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    RC(uf_calc_fiscal_year_end(a[0].n, a[1].n, &r));
    OUT_DATE(r);
    return 0;
}

static int f_overlaps(const rn_val *a, rn_buf *o, rn_err *e)
{
    int v;
    DATE(p, 0); DATE(q, 1); DATE(r, 2); DATE(s, 3);
    RC(uf_calc_overlaps(p, q, r, s, &v));
    rn_put_bool(o, v);
    return 0;
}

static int f_overlap_days(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v;
    DATE(p, 0); DATE(q, 1); DATE(r, 2); DATE(s, 3);
    RC(uf_calc_overlap_days(p, q, r, s, &v));
    rn_put_ll(o, v);
    return 0;
}

static int f_list_days(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd *l;
    size_t n, i;
    DATE(x, 0);
    DATE(y, 1);
    RC(uf_calc_list_days(x, y, a[2].n, &l, &n));
    for (i = 0; i < n; i++) {
        if (i) rn_putc(o, '|');
        OUT_DATE(l[i]);
    }
    uf_calc_free(l);
    return 0;
}

static int f_is_valid_date(const rn_val *a, rn_buf *o, rn_err *e)
{
    (void)e;
    rn_put_bool(o, uf_calc_is_valid_date(a[0].s));
    return 0;
}

static int f_era_of(const rn_val *a, rn_buf *o, rn_err *e)
{
    char b[32];
    DATE(x, 0);
    RC(uf_calc_era_of(x, b, sizeof b));
    rn_put_str(o, b);
    return 0;
}

static int f_era_year(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v;
    DATE(x, 0);
    RC(uf_calc_era_year(x, &v));
    rn_put_ll(o, v);
    return 0;
}

static int f_eras(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_table t;
    size_t r, c;
    (void)a;
    RC(uf_calc_eras(&t));
    for (r = 0; r < t.nrows; r++) {
        if (r) rn_putc(o, ';');
        for (c = 0; c < t.ncols; c++) {
            if (c) rn_putc(o, '|');
            rn_put_cell(o, t.cells[r * t.ncols + c]);
        }
    }
    uf_table_free(&t);
    return 0;
}

static int f_to_seireki(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v;
    RC(uf_calc_to_seireki(a[0].s, a[1].n, &v));
    rn_put_ll(o, v);
    return 0;
}

static int f_year_from_code(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v;
    RC(uf_calc_year_from_code(a[0].s, rn_int(&a[1]), &v));
    rn_put_ll(o, v);
    return 0;
}

static int f_from_code(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    RC(uf_calc_from_code(a[0].s, rn_int(&a[1]), &r));
    OUT_DATE(r);
    return 0;
}

static int f_to_code(const rn_val *a, rn_buf *o, rn_err *e)
{
    char b[32];
    DATE(x, 0);
    RC(uf_calc_to_code(x, rn_int(&a[1]), b, sizeof b));
    rn_put_str(o, b);
    return 0;
}

static int f_code_to_ymd(const rn_val *a, rn_buf *o, rn_err *e)
{
    char b[32];
    RC(uf_calc_code_to_ymd(a[0].s, rn_int(&a[1]), b, sizeof b));
    rn_put_str(o, b);
    return 0;
}

static int f_ymd_to_code(const rn_val *a, rn_buf *o, rn_err *e)
{
    char b[32];
    RC(uf_calc_ymd_to_code(a[0].s, rn_int(&a[1]), b, sizeof b));
    rn_put_str(o, b);
    return 0;
}

static int f_format_with_rule(const rn_val *a, rn_buf *o, rn_err *e)
{
    char b[64];
    DATE(x, 0);
    RC(uf_calc_format_with_rule(x, rn_int(&a[1]), rn_int(&a[2]), b, sizeof b));
    rn_put_str(o, b);
    return 0;
}

static int f_eto_of_year(const rn_val *a, rn_buf *o, rn_err *e)
{
    char b[32];
    RC(uf_calc_eto_of_year(a[0].n, b, sizeof b));
    rn_put_str(o, b);
    return 0;
}

static int f_eto_of_day(const rn_val *a, rn_buf *o, rn_err *e)
{
    char b[32];
    DATE(x, 0);
    RC(uf_calc_eto_of_day(x, b, sizeof b));
    rn_put_str(o, b);
    return 0;
}

static int f_school_grade(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v;
    DATE(x, 0);
    DATE(y, 1);
    RC(uf_calc_school_grade(x, y, &v));
    rn_put_ll(o, v);
    return 0;
}

void rn_register_dates_calc(void)
{
    static const rn_entry tbl[] = {
        {"dates.calc.weekday", "de", f_weekday},
        {"dates.calc.weekday_name", "de", f_weekday_name},
        {"dates.calc.is_weekend", "d", f_is_weekend},
        {"dates.calc.next_weekday", "deb", f_next_weekday},
        {"dates.calc.prev_weekday", "deb", f_prev_weekday},
        {"dates.calc.nth_weekday", "iiie", f_nth_weekday},
        {"dates.calc.add_days", "di", f_add_days},
        {"dates.calc.add_weeks", "di", f_add_weeks},
        {"dates.calc.add_months", "die", f_add_months},
        {"dates.calc.add_years", "die", f_add_years},
        {"dates.calc.add_ymd", "diiie", f_add_ymd},
        {"dates.calc.diff_days", "dd", f_diff_days},
        {"dates.calc.diff_weeks", "dd", f_diff_weeks},
        {"dates.calc.diff_months", "dd", f_diff_months},
        {"dates.calc.diff_years", "dd", f_diff_years},
        {"dates.calc.diff_ymd", "dd", f_diff_ymd},
        {"dates.calc.first_of_month", "d", f_first_of_month},
        {"dates.calc.end_of_month", "d", f_end_of_month},
        {"dates.calc.days_in_month", "ii", f_days_in_month},
        {"dates.calc.is_leap_year", "i", f_is_leap_year},
        {"dates.calc.day_of_year", "d", f_day_of_year},
        {"dates.calc.add_year_month", "si", f_add_year_month},
        {"dates.calc.diff_year_month", "ss", f_diff_year_month},
        {"dates.calc.list_year_months", "ss", f_list_year_months},
        {"dates.calc.week_start", "de", f_week_start},
        {"dates.calc.week_end", "de", f_week_end},
        {"dates.calc.iso_week", "d", f_iso_week},
        {"dates.calc.iso_week_year", "d", f_iso_week_year},
        {"dates.calc.week_of_month", "de", f_week_of_month},
        {"dates.calc.fiscal_year", "di", f_fiscal_year},
        {"dates.calc.fiscal_year_start", "ii", f_fiscal_year_start},
        {"dates.calc.fiscal_year_end", "ii", f_fiscal_year_end},
        {"dates.calc.fiscal_quarter", "di", f_fiscal_quarter},
        {"dates.calc.quarter_start", "di", f_quarter_start},
        {"dates.calc.quarter_end", "di", f_quarter_end},
        {"dates.calc.fiscal_half", "di", f_fiscal_half},
        {"dates.calc.overlaps", "dddd", f_overlaps},
        {"dates.calc.overlap_days", "dddd", f_overlap_days},
        {"dates.calc.list_days", "ddi", f_list_days},
        {"dates.calc.is_valid_date", "s", f_is_valid_date},
        {"dates.wareki.era_of", "d", f_era_of},
        {"dates.wareki.era_year", "d", f_era_year},
        {"dates.wareki.eras", "", f_eras},
        {"dates.wareki.to_seireki", "si", f_to_seireki},
        {"dates.wareki.year_from_code", "se", f_year_from_code},
        {"dates.wareki.from_code", "se", f_from_code},
        {"dates.wareki.to_code", "de", f_to_code},
        {"dates.wareki.code_to_ymd", "se", f_code_to_ymd},
        {"dates.wareki.ymd_to_code", "se", f_ymd_to_code},
        {"dates.wareki.format_with_rule", "dee", f_format_with_rule},
        {"dates.calc.eto_of_year", "i", f_eto_of_year},
        {"dates.calc.eto_of_day", "d", f_eto_of_day},
        {"dates.ages.school_grade", "dd", f_school_grade},
    };
    rn_register(tbl, sizeof tbl / sizeof tbl[0]);
}
