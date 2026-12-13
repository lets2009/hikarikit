/* 按分・単価モジュール（allocate）の実行役 */
#include "rn_bz.h"
#include "uf_allocate.h"

static const uf_rows *tab(const rn_val *v) { return (const uf_rows *)(const void *)&v->tab; }

static void put_longs(rn_buf *o, const long long *v, size_t n)
{
    size_t i;
    for (i = 0; i < n; i++) {
        if (i) rn_putc(o, '|');
        rn_put_ll(o, v[i]);
    }
}

#define LIST_RESULT(CALL)                              \
    uf_err u; long long *p = NULL; size_t n = 0; int rc; \
    uf_err_init(&u);                                   \
    rc = (CALL);                                       \
    if (rc) return rn_bz_rc(e, rc, &u);                \
    put_longs(o, p, n);                                \
    uf_free(p);                                        \
    return 0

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

#define TABLE_RESULT(CALL)                             \
    uf_err u; uf_rows t; int rc;                       \
    uf_err_init(&u);                                   \
    rc = (CALL);                                       \
    if (rc) return rn_bz_rc(e, rc, &u);                \
    rn_bz_put_table(o, &t);                            \
    uf_rows_free(&t);                                  \
    return 0

static int f_by_ratio(const rn_val *a, rn_buf *o, rn_err *e) { LIST_RESULT(uf_allocate_split_by_ratio(&u, a[0].n, a[1].ll, a[1].nll, rn_int(&a[2]), &p, &n)); }
static int f_equal(const rn_val *a, rn_buf *o, rn_err *e) { LIST_RESULT(uf_allocate_split_equal(&u, a[0].n, rn_int(&a[1]), rn_int(&a[2]), &p, &n)); }
static int f_discount(const rn_val *a, rn_buf *o, rn_err *e) { LIST_RESULT(uf_allocate_split_discount(&u, a[0].ll, a[0].nll, a[1].n, rn_int(&a[2]), &p, &n)); }
static int f_tax_to_lines(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_allocate_split_tax_to_lines(&u, a[0].ll, a[0].nll, rn_int(&a[1]), rn_int(&a[2]), rn_int(&a[3]), &t)); }
static int f_line_total(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_allocate_price_line_total(&u, a[0].s, a[1].s, rn_int(&a[2]), &v)); }
static int f_apply_rate(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_allocate_price_apply_rate(&u, a[0].n, a[1].s, rn_int(&a[2]), &v)); }
static int f_pdiscount(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_allocate_price_discount(&u, a[0].n, rn_int(&a[1]), a[2].s, rn_int(&a[3]), &v)); }
static int f_m2m(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_allocate_price_margin_to_markup(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), &s)); }
static int f_k2m(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_allocate_price_markup_to_margin(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), &s)); }
static int f_from_cost(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_allocate_price_price_from_cost(&u, a[0].n, rn_int(&a[1]), a[2].s, rn_int(&a[3]), &v)); }
static int f_weighted(const rn_val *a, rn_buf *o, rn_err *e)
{ STR_RESULT(uf_allocate_average_weighted(&u, rn_bz_list(&a[0]), rn_bz_list_n(&a[0]), rn_bz_list(&a[1]), rn_bz_list_n(&a[1]), rn_int(&a[2]), rn_int(&a[3]), &s)); }
static int f_moving(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_allocate_average_moving(&u, tab(&a[0]), rn_int(&a[1]), rn_int(&a[2]), &t)); }
static int f_total(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; uf_row r; int rc;
    uf_err_init(&u);
    rc = uf_allocate_average_total(&u, tab(&a[0]), a[1].s, rn_int(&a[2]), rn_int(&a[3]), &r);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_bz_put_list(o, &r);
    uf_row_free(&r);
    return 0;
}

static const rn_entry a_funcs[] = {
    {"allocate.split.by_ratio", "lLe", f_by_ratio},
    {"allocate.split.equal", "lie", f_equal},
    {"allocate.split.discount", "Lle", f_discount},
    {"allocate.split.tax_to_lines", "Liee", f_tax_to_lines},
    {"allocate.price.line_total", "sse", f_line_total},
    {"allocate.price.apply_rate", "lse", f_apply_rate},
    {"allocate.price.discount", "lese", f_pdiscount},
    {"allocate.price.margin_to_markup", "sie", f_m2m},
    {"allocate.price.markup_to_margin", "sie", f_k2m},
    {"allocate.price.price_from_cost", "lese", f_from_cost},
    {"allocate.average.weighted", "SSie", f_weighted},
    {"allocate.average.moving", "tie", f_moving},
    {"allocate.average.total", "tsie", f_total},
};

void rn_register_allocate(void) { rn_register_ex(a_funcs, sizeof a_funcs / sizeof a_funcs[0]); }
