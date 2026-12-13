/* 締め・支払い・契約の期間モジュール（dates_terms）の実行役 */
#include "rn_bz.h"
#include "uf_dates_terms.h"

/* 日付の引数。形は合うが存在しない日は !INVALID（製品側の検査より先に、実行役で uf_calc_ord_of と同じ判定） */
static uf_ymd dget(const rn_val *v)
{
    uf_ymd d;
    d.y = v->dt.y; d.m = v->dt.m; d.d = v->dt.d;
    return d;
}

static void put_ymd(rn_buf *o, uf_ymd d) { rn_put_date(o, d.y, d.m, d.d); }

static void put_list(rn_buf *o, const uf_ymd *l, size_t n)
{
    size_t i;
    for (i = 0; i < n; i++) {
        if (i) rn_putc(o, '|');
        put_ymd(o, l[i]);
    }
}

static int f_parse(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    char *s = NULL;
    uf_err_init(&u);
    rc = uf_dates_terms_parse(&u, a[0].s, &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_str(o, s);
    uf_free(s);
    return 0;
}

static int f_format(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    char *s = NULL;
    uf_err_init(&u);
    rc = uf_dates_terms_format(&u, a[0].s, &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_str(o, s);
    uf_free(s);
    return 0;
}

static int f_closing_date(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd r;
    uf_err_init(&u);
    rc = uf_dates_terms_closing_date(&u, dget(&a[0]), a[1].n, &r);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_ymd(o, r);
    return 0;
}

static int f_closing_period(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd r[2];
    uf_err_init(&u);
    rc = uf_dates_terms_closing_period(&u, dget(&a[0]), a[1].n, r);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_list(o, r, 2);
    return 0;
}

static int f_closing_dates(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd *l = NULL; size_t n = 0;
    uf_err_init(&u);
    rc = uf_dates_terms_closing_dates(&u, a[0].s, a[1].s, rn_int(&a[2]), &l, &n);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_list(o, l, n);
    uf_free(l);
    return 0;
}

static int f_fiscal_month(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    char *s = NULL;
    uf_err_init(&u);
    rc = uf_dates_terms_fiscal_month(&u, dget(&a[0]), rn_int(&a[1]), rn_int(&a[2]), &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_str(o, s);
    uf_free(s);
    return 0;
}

static int f_fiscal_month_range(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd r[2];
    uf_err_init(&u);
    rc = uf_dates_terms_fiscal_month_range(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), r);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_list(o, r, 2);
    return 0;
}

static int f_payment_date(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd r;
    uf_err_init(&u);
    rc = uf_dates_terms_payment_date(&u, dget(&a[0]), a[1].s, a[2].s, rn_int(&a[3]), &r);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_ymd(o, r);
    return 0;
}

static int f_payment_dates(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd *l = NULL; size_t n = 0;
    uf_err_init(&u);
    rc = uf_dates_terms_payment_dates(&u, a[0].s, a[1].s, a[2].s, a[3].s, rn_int(&a[4]), &l, &n);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_list(o, l, n);
    uf_free(l);
    return 0;
}

static int f_bill_due_date(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd r;
    uf_err_init(&u);
    rc = uf_dates_terms_bill_due_date(&u, dget(&a[0]), a[1].s, a[2].s, rn_int(&a[3]), &r);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_ymd(o, r);
    return 0;
}

static int f_contract_end(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd r;
    uf_err_init(&u);
    rc = uf_dates_terms_contract_end(&u, dget(&a[0]), a[1].s, rn_int(&a[2]), &r);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_ymd(o, r);
    return 0;
}

static int f_warranty_end(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd r;
    uf_err_init(&u);
    rc = uf_dates_terms_warranty_end(&u, dget(&a[0]), a[1].s, &r);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_ymd(o, r);
    return 0;
}

static int f_renewal_end(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd r;
    uf_err_init(&u);
    rc = uf_dates_terms_renewal_end(&u, dget(&a[0]), a[1].s, rn_int(&a[2]), rn_int(&a[3]), &r);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_ymd(o, r);
    return 0;
}

static int f_current_term(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd r[2];
    uf_err_init(&u);
    rc = uf_dates_terms_current_term(&u, dget(&a[0]), a[1].s, dget(&a[2]), rn_int(&a[3]), r);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_list(o, r, 2);
    return 0;
}

static int f_notice_deadline(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd r;
    uf_err_init(&u);
    rc = uf_dates_terms_notice_deadline(&u, dget(&a[0]), a[1].s, rn_int(&a[2]), a[3].s, rn_int(&a[4]), &r);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_ymd(o, r);
    return 0;
}

static int f_prorate(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    long long v = 0;
    uf_err_init(&u);
    rc = uf_dates_terms_prorate(&u, a[0].n, dget(&a[1]), dget(&a[2]), rn_int(&a[3]), rn_int(&a[4]), &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_prorate_business(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    long long v = 0;
    uf_err_init(&u);
    rc = uf_dates_terms_prorate_business(&u, a[0].n, dget(&a[1]), dget(&a[2]), a[3].s, rn_int(&a[4]), &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_recur_next(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    uf_ymd *l = NULL; size_t n = 0;
    uf_err_init(&u);
    rc = uf_dates_terms_recur_next(&u, a[0].s, dget(&a[1]), dget(&a[2]), rn_int(&a[3]), a[4].s, &l, &n);
    if (rc) return rn_bz_rc(e, rc, &u);
    put_list(o, l, n);
    uf_free(l);
    return 0;
}

static const rn_entry dt_funcs[] = {
    {"dates.terms.parse", "s", f_parse},
    {"dates.terms.format", "s", f_format},
    {"dates.terms.closing_date", "dl", f_closing_date},
    {"dates.terms.closing_period", "dl", f_closing_period},
    {"dates.terms.closing_dates", "ssi", f_closing_dates},
    {"dates.terms.fiscal_month", "die", f_fiscal_month},
    {"dates.terms.fiscal_month_range", "sie", f_fiscal_month_range},
    {"dates.terms.payment_date", "dsse", f_payment_date},
    {"dates.terms.payment_dates", "sssse", f_payment_dates},
    {"dates.terms.bill_due_date", "dsse", f_bill_due_date},
    {"dates.terms.contract_end", "dse", f_contract_end},
    {"dates.terms.warranty_end", "ds", f_warranty_end},
    {"dates.terms.renewal_end", "dsie", f_renewal_end},
    {"dates.terms.current_term", "dsde", f_current_term},
    {"dates.terms.notice_deadline", "dsese", f_notice_deadline},
    {"dates.terms.prorate", "lddee", f_prorate},
    {"dates.terms.prorate_business", "lddse", f_prorate_business},
    {"dates.terms.recur_next", "sddis", f_recur_next},
};

void rn_register_dates_terms(void) { rn_register_ex(dt_funcs, sizeof dt_funcs / sizeof dt_funcs[0]); }
