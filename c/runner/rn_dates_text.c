/* 日付の読み書きモジュール（dates_text）の実行役 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "rn.h"
#include "uf_dates_text.h"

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

static int f_parse_date(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_ymd r;
    RC(uf_text_parse_date(a[0].s, &r));
    rn_put_date(o, r.y, r.m, r.d);
    return 0;
}

static int f_format_date(const rn_val *a, rn_buf *o, rn_err *e)
{
    /* 書式が長いと出力も長くなる（書式の 1 文字から最大でも 12 バイト弱）ので、出力の入れ物は書式の長さに合わせる */
    size_t cap = strlen(a[1].s) * 12 + 256;
    char *b;
    int rc;
    DATE(x, 0);
    b = (char *)malloc(cap);
    if (!b) return rn_failf(e, "!INTERNAL", "メモリが足りません");
    rc = uf_text_format_date(x, a[1].s, b, cap);
    if (rc) { free(b); return rn_rc_code(e, rc); }
    rn_put_str(o, b);
    free(b);
    return 0;
}

static int f_format_range(const rn_val *a, rn_buf *o, rn_err *e)
{
    char b[512];
    DATE(x, 0);
    DATE(y, 1);
    RC(uf_text_format_range(x, y, rn_int(&a[2]), b, sizeof b));
    rn_put_str(o, b);
    return 0;
}

static int f_parse_year_month(const rn_val *a, rn_buf *o, rn_err *e)
{
    char b[16];
    RC(uf_text_parse_year_month(a[0].s, b, sizeof b));
    rn_put_str(o, b);
    return 0;
}

static int f_format_year_month(const rn_val *a, rn_buf *o, rn_err *e)
{
    char b[128];
    RC(uf_text_format_year_month(a[0].s, rn_int(&a[1]), b, sizeof b));
    rn_put_str(o, b);
    return 0;
}

void rn_register_dates_text(void)
{
    static const rn_entry tbl[] = {
        {"dates.text.parse_date", "s", f_parse_date},
        {"dates.text.format_date", "ds", f_format_date},
        {"dates.text.format_range", "dde", f_format_range},
        {"dates.text.parse_year_month", "s", f_parse_year_month},
        {"dates.text.format_year_month", "se", f_format_year_month},
    };
    rn_register(tbl, sizeof tbl / sizeof tbl[0]);
}
