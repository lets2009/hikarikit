/* JP Hikari Kit 順位・ABC 分析 ranking（C 版）。手本は python/hikarikit/ranking/rank.py。 */
#include "uf_ranking.h"

#include <stdlib.h>
#include <string.h>
#include "uf_com_errors.h"
#include "uf_ranking_errors.h"
#include "uf_look.h"
#include "uf_ranking_look.h"

typedef struct { long long x; size_t i; } kv;

static int cmp_desc(const void *a, const void *b)
{
    const kv *p = (const kv *)a, *q = (const kv *)b;
    if (p->x != q->x) return p->x > q->x ? -1 : 1;
    return p->i < q->i ? -1 : p->i > q->i ? 1 : 0;
}
static int cmp_asc(const void *a, const void *b)
{
    const kv *p = (const kv *)a, *q = (const kv *)b;
    if (p->x != q->x) return p->x < q->x ? -1 : 1;
    return p->i < q->i ? -1 : p->i > q->i ? 1 : 0;
}

/* 順位づけの並び（順位 1 が先頭。同じ値は入力の順）。idx[k] = k 番目の要素の添字 */
static size_t *order_idx(uf_ctx *c, const long long *xs, size_t n, long long order)
{
    kv *a = (kv *)uf_alloc(c, (n ? n : 1) * sizeof *a);
    size_t *idx = (size_t *)uf_alloc(c, (n ? n : 1) * sizeof *idx);
    size_t i;
    for (i = 0; i < n; i++) { a[i].x = xs[i]; a[i].i = i; }
    qsort(a, n, sizeof *a, order == 0 ? cmp_desc : cmp_asc);
    for (i = 0; i < n; i++) idx[i] = a[i].i;
    return idx;
}

/* 各要素の順位（文字列）を入力の順に（rk は n 個）。idx も返す */
static char **ranks(uf_ctx *c, const long long *xs, size_t n, long long order, long long ties, size_t **pidx)
{
    size_t *idx = order_idx(c, xs, n, order);
    char **out = (char **)uf_alloc(c, (n ? n : 1) * sizeof *out);
    size_t pos = 0, t;
    long long dense = 0;
    while (pos < n) {
        size_t q = pos, k;
        while (q < n && xs[idx[q]] == xs[idx[pos]]) q++;
        dense++;
        k = q - pos;
        for (t = pos; t < q; t++) {
            if (ties == 0) out[idx[t]] = uf_sprintf(c, "%lld", (long long)(pos + 1));
            else if (ties == 1) out[idx[t]] = uf_sprintf(c, "%lld", dense);
            else if (ties == 2) {
                long long v2 = 2 * (long long)(pos + 1) + (long long)k - 1;
                out[idx[t]] = uf_sprintf(c, "%lld.%d", v2 / 2, v2 % 2 ? 5 : 0);
            } else out[idx[t]] = uf_sprintf(c, "%lld", (long long)(t + 1));
        }
        pos = q;
    }
    *pidx = idx;
    return out;
}

static void need01(uf_ctx *c, long long v)
{
    if (v < 0 || v > 1) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
}

static void need_ties(uf_ctx *c, long long v)
{
    if (v < 0 || v > 3) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
}

/* 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる */
static long long *col_dec(uf_ctx *c, const uf_rows *t, size_t col, int *S)
{
    size_t i, n = t->n;
    long long *ms = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *ms);
    int *scs = (int *)uf_alloc(c, (n ? n : 1) * sizeof *scs);
    int mx = 0;
    for (i = 0; i < n; i++) {
        if (t->rows[i].n <= col) uf_invalid_code(c, UF_RANKING_E_ROW_TOO_SHORT, NULL);
        ms[i] = uf_sc_parse_dec(c, t->rows[i].cells[col], &scs[i]);
        if (scs[i] > mx) mx = scs[i];
    }
    for (i = 0; i < n; i++) ms[i] = uf_sc_rescale(c, ms[i], scs[i], mx);
    *S = mx;
    return ms;
}

static uf_big *sum_big(uf_ctx *c, const long long *xs, size_t n)
{
    uf_big *tot = uf_big_from_ll(c, 0);
    size_t i = 0;
    while (i < n) {
        long long part = 0;
        size_t e = i + 8000 < n ? i + 8000 : n;
        for (; i < e; i++) part += xs[i];
        tot = uf_big_add(c, tot, uf_big_from_ll(c, part));
    }
    return tot;
}

static uf_row make_list(uf_ctx *c, char **items, size_t n)
{
    uf_row r;
    size_t i;
    r.cells = (char **)uf_xalloc(c, (n ? n : 1) * sizeof *r.cells);
    for (i = 0; i < n; i++) r.cells[i] = uf_xstrdup(c, items[i]);
    r.n = n;
    return r;
}

static int uf_ranking_rank_body(uf_err *err, char *const *items, size_t n, long long order, long long ties, uf_row *out)
{
    int S;
    long long *xs;
    size_t *idx;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    need01(c, order);
    need_ties(c, ties);
    out->cells = NULL;
    out->n = 0;
    *out = make_list(c, ranks(c, xs, n, order, ties, &idx), n);
    return UF_END(cx, err);
}

int uf_ranking_rank(uf_err *err, char *const *items, size_t n, long long order, long long ties, uf_row *out)
{
    int rc = uf_ranking_rank_body(err, items, n, order, ties, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RANKING_LOOK_RANK_RANK, "nll", (size_t)n, (long long)order, (long long)ties);
    return rc;
}

static int uf_ranking_rank_table_body(uf_err *err, const uf_rows *table, long long order, long long ties, uf_rows *out)
{
    int S;
    long long *xs;
    size_t *idx, i;
    char **rk;
    uf_tb tb;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_rows(c, table->n, 0);
    need01(c, order);
    need_ties(c, ties);
    xs = col_dec(c, table, 1, &S);
    rk = ranks(c, xs, table->n, order, ties, &idx);
    uf_tb_init(&tb);
    for (i = 0; i < table->n; i++) {
        size_t k = idx[i];
        uf_tb_addv(c, &tb, table->rows[k].cells[0], table->rows[k].cells[1], rk[k], (const char *)NULL);
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_ranking_rank_table(uf_err *err, const uf_rows *table, long long order, long long ties, uf_rows *out)
{
    int rc = uf_ranking_rank_table_body(err, table, order, ties, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RANKING_LOOK_RANK_RANK_TABLE, "nll", (table ? table->n : (size_t)0), (long long)order, (long long)ties);
    return rc;
}

static int uf_ranking_top_n_body(uf_err *err, const uf_rows *table, long long n, long long order, int with_ties, uf_rows *out)
{
    int S;
    long long *xs;
    size_t *idx, i, cut, nrows;
    char **rk;
    uf_tb tb;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_rows(c, table->n, 0);
    if (n < 0) uf_invalid_code(c, UF_RANKING_E_TOP_N_NEGATIVE, NULL);
    if (n > UF_SC_N_MAX) uf_range_code(c, UF_RANKING_E_TOP_N_TOO_LARGE);
    need01(c, order);
    nrows = table->n;
    xs = col_dec(c, table, 1, &S);
    rk = ranks(c, xs, nrows, order, 0, &idx);
    uf_tb_init(&tb);
    if (!(n == 0 || nrows == 0)) {
        cut = (size_t)n < nrows ? (size_t)n : nrows;
        if (with_ties) while (cut < nrows && xs[idx[cut]] == xs[idx[cut - 1]]) cut++;
        for (i = 0; i < cut; i++) {
            size_t k = idx[i];
            uf_tb_addv(c, &tb, rk[k], table->rows[k].cells[0], table->rows[k].cells[1], (const char *)NULL);
        }
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_ranking_top_n(uf_err *err, const uf_rows *table, long long n, long long order, int with_ties, uf_rows *out)
{
    int rc = uf_ranking_top_n_body(err, table, n, order, with_ties, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RANKING_LOOK_RANK_TOP_N, "nllB", (table ? table->n : (size_t)0), (long long)n, (long long)order, (int)with_ties);
    return rc;
}

static int uf_ranking_percent_rank_body(uf_err *err, char *const *items, size_t n, const char *value, long long digits, long long mode,
                            char **out)
{
    int S, vs, S2, d, m;
    long long *xs, vm, v2, less = 0, v;
    size_t i;
    int found = 0;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    vm = uf_sc_parse_dec(c, value, &vs);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    S2 = S > vs ? S : vs;
    uf_sc_realign(c, xs, n, S, S2);
    v2 = uf_sc_rescale(c, vm, vs, S2);
    *out = NULL;
    for (i = 0; i < n; i++) {
        if (xs[i] == v2) found = 1;
        if (xs[i] < v2) less++;
    }
    if (!(n < 2 || !found)) {
        v = uf_sc_scaled_div(c, uf_big_from_ll(c, less * 100), uf_big_from_ll(c, (long long)n - 1), 0, d, m);
        *out = uf_xstrdup(c, uf_sc_fmt_dec(c, v, d));
    }
    return UF_END(cx, err);
}

int uf_ranking_percent_rank(uf_err *err, char *const *items, size_t n, const char *value, long long digits,
                            long long mode, char **out)
{
    int rc = uf_ranking_percent_rank_body(err, items, n, value, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RANKING_LOOK_RANK_PERCENT_RANK, "nsll", (size_t)n, value, (long long)digits, (long long)mode);
    return rc;
}

static int uf_ranking_deviation_score_body(uf_err *err, char *const *items, size_t n, long long digits, long long mode, uf_row *out)
{
    int S, d, m;
    long long *xs, base;
    size_t i;
    char **res;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    out->cells = NULL;
    out->n = 0;
    res = (char **)uf_alloc(c, (n ? n : 1) * sizeof *res);
    if (n > 0) {
        uf_big *t = uf_big_from_ll(c, 0), *q = uf_big_from_ll(c, 0), *w, *bn = uf_big_from_ll(c, (long long)n);
        for (i = 0; i < n; i++) {
            long long r = xs[i] - xs[0];
            t = uf_big_add(c, t, uf_big_from_ll(c, r));
            q = uf_big_add(c, q, uf_big_mul(c, uf_big_from_ll(c, r), uf_big_from_ll(c, r)));
        }
        w = uf_big_sub(c, uf_big_mul(c, bn, q), uf_big_mul(c, t, t));
        base = 50 * uf_pow10(c, d);
        for (i = 0; i < n; i++) {
            if (uf_big_sign(w) == 0) {
                res[i] = uf_sc_fmt_dec(c, base, d);
            } else {
                uf_big *dev = uf_big_sub(c, uf_big_mul_ll(c, bn, xs[i] - xs[0]), t);
                long long v = uf_sc_sqrt_ratio_round(c, uf_big_mul(c, dev, dev), w, d + 1, m);
                uf_big *tot = uf_big_add(c, uf_big_from_ll(c, base), uf_big_from_ll(c, uf_big_sign(dev) < 0 ? -v : v));
                res[i] = uf_sc_fmt_ans_big(c, tot, d);
            }
        }
    }
    *out = make_list(c, res, n);
    return UF_END(cx, err);
}

int uf_ranking_deviation_score(uf_err *err, char *const *items, size_t n, long long digits, long long mode,
                               uf_row *out)
{
    int rc = uf_ranking_deviation_score_body(err, items, n, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RANKING_LOOK_RANK_DEVIATION_SCORE, "nll", (size_t)n, (long long)digits, (long long)mode);
    return rc;
}

/* spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位 */
static long long pct2_spec(uf_ctx *c, const uf_spec *sp, const char *name)
{
    int sc, k;
    long long mm = uf_sc_s_dec(c, sp, name, &sc);
    if (sc > 2) uf_invalid_code(c, UF_RANKING_E_PERCENT_TOO_MANY_DECIMALS, name);
    for (k = sc; k < 2; k++) mm *= 10;
    return mm;
}

static long long pct2_arg(uf_ctx *c, const char *s)
{
    int sc, k;
    long long mm = uf_sc_parse_dec(c, s, &sc);
    if (sc > 2) uf_invalid_code(c, UF_RANKING_E_PERCENT_TOO_MANY_DECIMALS, NULL);
    for (k = sc; k < 2; k++) mm *= 10;
    return mm;
}

static int uf_ranking_abc_classify_body(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out)
{
    static const char *const known[] = {"a", "b", "edge", "digits", "mode", NULL};
    static const char *const req[] = {"a", "b", NULL};
    uf_spec *sp;
    long long a100, b100, edge, d, m, *xs;
    int S;
    size_t n, i, k;
    size_t *idx;
    uf_tb tb;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_rows(c, table->n, 0);
    sp = uf_spec_parse(c, spec, known, req, NULL);
    a100 = pct2_spec(c, sp, "a");
    b100 = pct2_spec(c, sp, "b");
    if (!(0 < a100 && a100 < b100 && b100 <= 10000)) uf_invalid_code(c, UF_RANKING_E_BAD_ABC_BOUNDARY, "b");
    edge = uf_spec_int(c, sp, "edge", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 1, .has_def = 1, .def = 0});
    d = uf_spec_int(c, sp, "digits", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = UF_SC_DIG_FRAC, .has_def = 1, .def = 2});
    m = uf_spec_int(c, sp, "mode", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 3, .has_def = 1, .def = 1});
    n = table->n;
    xs = col_dec(c, table, 1, &S);
    for (i = 0; i < n; i++) if (xs[i] < 0) uf_invalid_code(c, UF_RANKING_E_NEGATIVE_AMOUNT, NULL);
    uf_tb_init(&tb);
    if (n > 0) {
        uf_big *total = sum_big(c, xs, n), *cum = uf_big_from_ll(c, 0);
        uf_big *a_t, *b_t;
        if (uf_big_sign(total) == 0) uf_invalid_code(c, UF_RANKING_E_TOTAL_ZERO, NULL);
        idx = order_idx(c, xs, n, 0);
        a_t = uf_big_mul_ll(c, total, a100);
        b_t = uf_big_mul_ll(c, total, b100);
        for (k = 0; k < n; k++) {
            uf_big *before = cum, *lhs;
            size_t ii = idx[k];
            const char *cls;
            long long share, cs;
            cum = uf_big_add(c, cum, uf_big_from_ll(c, xs[ii]));
            lhs = uf_big_mul_ll(c, edge == 0 ? cum : before, 10000);
            if (edge == 0) cls = uf_big_cmp(lhs, a_t) <= 0 ? "A" : (uf_big_cmp(lhs, b_t) <= 0 ? "B" : "C");
            else cls = uf_big_cmp(lhs, a_t) < 0 ? "A" : (uf_big_cmp(lhs, b_t) < 0 ? "B" : "C");
            share = uf_sc_scaled_div(c, uf_big_from_ll(c, xs[ii] * 100), total, 0, (int)d, (int)m);
            cs = uf_sc_scaled_div(c, uf_big_mul_ll(c, cum, 100), total, 0, (int)d, (int)m);
            uf_tb_addv(c, &tb, uf_sprintf(c, "%lld", (long long)(k + 1)), table->rows[ii].cells[0], uf_sc_fmt_dec(c, xs[ii], S),
                       uf_sc_fmt_dec(c, share, (int)d), uf_sc_fmt_dec(c, cs, (int)d), cls, (const char *)NULL);
        }
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_ranking_abc_classify(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out)
{
    int rc = uf_ranking_abc_classify_body(err, table, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RANKING_LOOK_ABC_CLASSIFY, "ns", (table ? table->n : (size_t)0), spec);
    return rc;
}

static int uf_ranking_abc_summary_body(uf_err *err, const uf_rows *result, long long digits, long long mode, uf_rows *out)
{
    int S, d, m;
    long long *xs;
    size_t n, i, k;
    long long cnt[3] = {0, 0, 0};
    uf_big *amt[3], *total;
    uf_tb tb;
    static const char *const names[3] = {"A", "B", "C"};
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_rows(c, result->n, 0);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    n = result->n;
    xs = col_dec(c, result, 2, &S);
    for (i = 0; i < n; i++) {
        const uf_row *r = &result->rows[i];
        if (r->n < 6 || !(strcmp(r->cells[5], "A") == 0 || strcmp(r->cells[5], "B") == 0 || strcmp(r->cells[5], "C") == 0))
            uf_invalid_code(c, UF_RANKING_E_BAD_CLASSIFY_RESULT, NULL);
    }
    for (k = 0; k < 3; k++) amt[k] = uf_big_from_ll(c, 0);
    total = uf_big_from_ll(c, 0);
    for (i = 0; i < n; i++) {
        k = (size_t)(result->rows[i].cells[5][0] - 'A');
        cnt[k]++;
        amt[k] = uf_big_add(c, amt[k], uf_big_from_ll(c, xs[i]));
        total = uf_big_add(c, total, uf_big_from_ll(c, xs[i]));
    }
    if (uf_big_sign(total) != 0) {
        uf_tb_init(&tb);
        for (k = 0; k < 3; k++) {
            char *a = uf_sc_fmt_ans_big(c, amt[k], S);
            long long sh = uf_sc_scaled_div(c, uf_big_mul_ll(c, amt[k], 100), total, 0, d, m);
            uf_tb_addv(c, &tb, names[k], uf_sprintf(c, "%lld", cnt[k]), a, uf_sc_fmt_dec(c, sh, d), (const char *)NULL);
        }
        uf_rows_out(c, &tb, out);
    }
    return UF_END(cx, err);
}

int uf_ranking_abc_summary(uf_err *err, const uf_rows *result, long long digits, long long mode, uf_rows *out)
{
    int rc = uf_ranking_abc_summary_body(err, result, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RANKING_LOOK_ABC_SUMMARY, "nll", (result ? result->n : (size_t)0), (long long)digits, (long long)mode);
    return rc;
}

static int uf_ranking_abc_pareto_count_body(uf_err *err, char *const *items, size_t n, const char *pct, long long *out, int *found)
{
    int S;
    long long *xs, p, *ys;
    size_t i;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    p = pct2_arg(c, pct);
    if (!(0 < p && p <= 10000)) uf_invalid_code(c, UF_RANKING_E_BAD_PARETO_PERCENT, NULL);
    for (i = 0; i < n; i++) if (xs[i] < 0) uf_invalid_code(c, UF_RANKING_E_NEGATIVE_AMOUNT, NULL);
    *found = 0;
    *out = 0;
    {
        uf_big *total = sum_big(c, xs, n), *cum = uf_big_from_ll(c, 0), *pt;
        if (uf_big_sign(total) != 0) {
            size_t *idx = order_idx(c, xs, n, 0);
            *found = 1;
            pt = uf_big_mul_ll(c, total, p);
            *out = (long long)n;
            for (i = 0; i < n; i++) {
                cum = uf_big_add(c, cum, uf_big_from_ll(c, xs[idx[i]]));
                if (uf_big_cmp(uf_big_mul_ll(c, cum, 10000), pt) >= 0) { *out = (long long)(i + 1); break; }
            }
        }
    }
    (void)ys;
    return UF_END(cx, err);
}

int uf_ranking_abc_pareto_count(uf_err *err, char *const *items, size_t n, const char *pct, long long *out,
                                int *found)
{
    int rc = uf_ranking_abc_pareto_count_body(err, items, n, pct, out, found);
    if (rc < 0) UF_LOOK_ERR(err, UF_RANKING_LOOK_ABC_PARETO_COUNT, "ns", (size_t)n, pct);
    return rc;
}
