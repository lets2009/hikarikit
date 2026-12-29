/* 会社のカレンダー・祝日の一覧モジュール（dates_calendar）の実行役 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "rn.h"
#include "uf_dates_calendar.h"
#include "uf_error.h"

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
#define OUT_DATE(v_) rn_put_date(o, (v_).y, (v_).m, (v_).d)

/* rc を実行役のエラーにする。カレンダーの定義の誤りは !INVALID@場所（場所が空文字でも @ は付ける。場所が無ければ付けない） */
static int fail_cal(rn_err *e, int rc, const uf_cal_err *ce)
{
    if (rc == UF_ERR_INVALID && ce->has_where) {
        char code[160];
        snprintf(code, sizeof code, "!INVALID@%s", ce->where);
        if (!uf_last_error_code()) return rn_fail(e, "!INTERNAL", "エラー番号がありません");
        return rn_failf(e, code, "[%s] カレンダーの定義が不正です%s", uf_last_error_code(), uf_last_error_detail());
    }
    return rn_rc_code(e, rc);
}

#define RCC(expr) do { int rc_ = (expr); if (rc_) return fail_cal(e, rc_, &ce); } while (0)
#define RC(expr) do { int rc_ = (expr); if (rc_) return rn_rc_code(e, rc_); } while (0)

static void put_table(rn_buf *o, const uf_table *t)
{
    size_t r, c;
    for (r = 0; r < t->nrows; r++) {
        if (r) rn_putc(o, ';');
        for (c = 0; c < t->ncols; c++) {
            if (c) rn_putc(o, '|');
            rn_put_cell(o, t->cells[r * t->ncols + c]);
        }
    }
}

static int f_normalize(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    size_t n = strlen(a[0].s) + 1024;
    char *b = (char *)malloc(n);
    int rc;
    if (!b) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    rc = uf_cal_normalize(a[0].s, b, n, &ce);
    if (rc) { free(b); return fail_cal(e, rc, &ce); }
    rn_put_str(o, b);
    free(b);
    return 0;
}

static int f_is_business_day(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    int v;
    DATE(x, 0);
    RCC(uf_cal_is_business_day(x, a[1].s, &v, &ce));
    rn_put_bool(o, v);
    return 0;
}

static int f_closed_reason(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    char b[128];
    int closed;
    DATE(x, 0);
    RCC(uf_cal_closed_reason(x, a[1].s, b, sizeof b, &closed, &ce));
    if (closed) rn_put_str(o, b); else rn_put_null(o);
    return 0;
}

static int f_next_business_day(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    uf_ymd r;
    DATE(x, 0);
    RCC(uf_cal_next_business_day(x, a[1].s, &r, &ce));
    OUT_DATE(r);
    return 0;
}

static int f_prev_business_day(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    uf_ymd r;
    DATE(x, 0);
    RCC(uf_cal_prev_business_day(x, a[1].s, &r, &ce));
    OUT_DATE(r);
    return 0;
}

static int f_add_business_days(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    uf_ymd r;
    DATE(x, 0);
    RCC(uf_cal_add_business_days(x, a[1].n, a[2].s, &r, &ce));
    OUT_DATE(r);
    return 0;
}

static int f_adjust(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    uf_ymd r;
    DATE(x, 0);
    RCC(uf_cal_adjust(x, rn_int(&a[1]), a[2].s, &r, &ce));
    OUT_DATE(r);
    return 0;
}

static int f_count_business_days(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    long long v;
    DATE(x, 0);
    DATE(y, 1);
    RCC(uf_cal_count_business_days(x, y, a[2].s, &v, &ce));
    rn_put_ll(o, v);
    return 0;
}

static int f_list_business_days(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    uf_ymd *l;
    size_t n, i;
    DATE(x, 0);
    DATE(y, 1);
    RCC(uf_cal_list_business_days(x, y, a[2].s, &l, &n, &ce));
    for (i = 0; i < n; i++) {
        if (i) rn_putc(o, '|');
        OUT_DATE(l[i]);
    }
    uf_calc_free(l);
    return 0;
}

static int f_list_closed_days(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    uf_table t;
    DATE(x, 0);
    DATE(y, 1);
    RCC(uf_cal_list_closed_days(x, y, a[2].s, &t, &ce));
    put_table(o, &t);
    uf_table_free(&t);
    return 0;
}

static int f_business_days_in_month(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    long long v;
    RCC(uf_cal_business_days_in_month(a[0].n, a[1].n, a[2].s, &v, &ce));
    rn_put_ll(o, v);
    return 0;
}

static int f_nth_business_day(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    uf_ymd r;
    RCC(uf_cal_nth_business_day(a[0].n, a[1].n, a[2].n, a[3].s, &r, &ce));
    OUT_DATE(r);
    return 0;
}

static int f_last_business_day(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    uf_ymd r;
    RCC(uf_cal_last_business_day(a[0].n, a[1].n, a[2].s, &r, &ce));
    OUT_DATE(r);
    return 0;
}

static int f_add_business_minutes(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    char b[32];
    RCC(uf_cal_add_business_minutes(a[0].s, a[1].n, a[2].s, a[3].s, b, sizeof b, &ce));
    rn_put_str(o, b);
    return 0;
}

static int f_business_minutes_between(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_cal_err ce;
    long long v;
    RCC(uf_cal_business_minutes_between(a[0].s, a[1].s, a[2].s, a[3].s, &v, &ce));
    rn_put_ll(o, v);
    return 0;
}

static int f_list_year(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_table t;
    RC(uf_hol_list_year(a[0].n, &t));
    put_table(o, &t);
    uf_table_free(&t);
    return 0;
}

static int f_list_range(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_table t;
    DATE(x, 0);
    DATE(y, 1);
    RC(uf_hol_list_range(x, y, &t));
    put_table(o, &t);
    uf_table_free(&t);
    return 0;
}

static int f_next_holiday(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    const char *name = NULL;
    DATE(x, 0);
    RC(uf_hol_next_holiday(x, &r, &name));
    OUT_DATE(r);
    rn_putc(o, '|');
    rn_put_cell(o, name);
    return 0;
}

void rn_register_dates_calendar(void)
{
    static const rn_entry tbl[] = {
        {"dates.calendar.normalize", "s", f_normalize},
        {"dates.calendar.is_business_day", "ds", f_is_business_day},
        {"dates.calendar.closed_reason", "ds", f_closed_reason},
        {"dates.calendar.next_business_day", "ds", f_next_business_day},
        {"dates.calendar.prev_business_day", "ds", f_prev_business_day},
        {"dates.calendar.add_business_days", "dis", f_add_business_days},
        {"dates.calendar.adjust", "des", f_adjust},
        {"dates.calendar.count_business_days", "dds", f_count_business_days},
        {"dates.calendar.list_business_days", "dds", f_list_business_days},
        {"dates.calendar.list_closed_days", "dds", f_list_closed_days},
        {"dates.calendar.business_days_in_month", "iis", f_business_days_in_month},
        {"dates.calendar.nth_business_day", "iiis", f_nth_business_day},
        {"dates.calendar.last_business_day", "iis", f_last_business_day},
        {"dates.calendar.add_business_minutes", "siss", f_add_business_minutes},
        {"dates.calendar.business_minutes_between", "ssss", f_business_minutes_between},
        {"dates.holidays.list_year", "i", f_list_year},
        {"dates.holidays.list_range", "dd", f_list_range},
        {"dates.holidays.next_holiday", "d", f_next_holiday},
    };
    rn_register(tbl, sizeof tbl / sizeof tbl[0]);
}
