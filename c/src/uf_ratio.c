/* JP Hikari Kit 比率・伸び率 ratio（C 版）。手本は python/hikarikit/ratio/rate.py。 */
#include "uf_ratio.h"

#include <stdlib.h>
#include <string.h>
#include "uf_com_errors.h"
#include "uf_bizcore_errors.h"
#include "uf_ratio_errors.h"
#include "uf_look.h"
#include "uf_ratio_look.h"

static const long long UNITS[3] = {100, 1000, 1};

/* (mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数に端数処理する（md != 0）。途中は 64 ビットを超えてよい */
static long long dec_ratio_b(uf_ctx *c, const uf_big *mn, int sn, const uf_big *md, int sd, long long factor, int d, int mode)
{
    uf_big *num = uf_big_mul_ll(c, mn, factor);
    const uf_big *den = md;
    if (uf_big_sign(den) < 0) {
        num = uf_big_neg(c, num);
        den = uf_big_neg(c, den);
    }
    return uf_sc_div_round(c, num, den, d + sd - sn, mode);
}

static long long dec_ratio(uf_ctx *c, long long mn, int sn, long long md, int sd, long long factor, int d, int mode)
{
    return dec_ratio_b(c, uf_big_from_ll(c, mn), sn, uf_big_from_ll(c, md), sd, factor, d, mode);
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

static void need_flag(uf_ctx *c, long long v)
{
    if (v < 0 || v > 1) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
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

static void list_null(uf_row *out) { out->cells = NULL; out->n = 0; }

static long long *col_dec(uf_ctx *c, const uf_rows *t, size_t col, int *S)
{
    size_t i, n = t->n;
    long long *ms = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *ms);
    int *scs = (int *)uf_alloc(c, (n ? n : 1) * sizeof *scs);
    int mx = 0;
    for (i = 0; i < n; i++) {
        if (t->rows[i].n <= col) uf_invalid_code(c, UF_RATIO_E_ROW_TOO_SHORT, NULL);
        ms[i] = uf_sc_parse_dec(c, t->rows[i].cells[col], &scs[i]);
        if (scs[i] > mx) mx = scs[i];
    }
    for (i = 0; i < n; i++) ms[i] = uf_sc_rescale(c, ms[i], scs[i], mx);
    *S = mx;
    return ms;
}

static int uf_ratio_percent_body(uf_err *err, const char *numer, const char *denom, long long unit, long long digits, long long mode,
                     char **out)
{
    int ns, ds, d, m;
    long long nm, dm;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    nm = uf_sc_parse_dec(c, numer, &ns);
    dm = uf_sc_parse_dec(c, denom, &ds);
    if (unit < 0 || unit > 2) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    *out = NULL;
    if (dm != 0) *out = uf_xstrdup(c, uf_sc_fmt_dec(c, dec_ratio(c, nm, ns, dm, ds, UNITS[unit], d, m), d));
    return UF_END(cx, err);
}

int uf_ratio_percent(uf_err *err, const char *numer, const char *denom, long long unit, long long digits,
                     long long mode, char **out)
{
    int rc = uf_ratio_percent_body(err, numer, denom, unit, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RATIO_LOOK_RATE_PERCENT, "sslll", numer, denom, (long long)unit, (long long)digits, (long long)mode);
    return rc;
}

static int uf_ratio_share_body(uf_err *err, char *const *items, size_t n, long long digits, long long mode, uf_row *out)
{
    int S, d, m;
    long long *xs;
    size_t i;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    list_null(out);
    if (n == 0) {
        *out = make_list(c, NULL, 0);
    } else {
        uf_big *total = sum_big(c, xs, n);
        if (uf_big_sign(total) != 0) {
            char **res = (char **)uf_alloc(c, n * sizeof *res);
            for (i = 0; i < n; i++) res[i] = uf_sc_fmt_dec(c, dec_ratio_b(c, uf_big_from_ll(c, xs[i]), S, total, S, 100, d, m), d);
            *out = make_list(c, res, n);
        }
    }
    return UF_END(cx, err);
}

int uf_ratio_share(uf_err *err, char *const *items, size_t n, long long digits, long long mode, uf_row *out)
{
    int rc = uf_ratio_share_body(err, items, n, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RATIO_LOOK_RATE_SHARE, "nll", (size_t)n, (long long)digits, (long long)mode);
    return rc;
}

typedef struct { const uf_big *rem; size_t i; } remi;

static int cmp_rem(const void *a, const void *b)
{
    const remi *p = (const remi *)a, *q = (const remi *)b;
    int k = uf_big_cmp(p->rem, q->rem);
    if (k != 0) return -k;    /* 余りの大きい順 */
    return p->i < q->i ? -1 : p->i > q->i ? 1 : 0;
}

static int uf_ratio_share_fit_body(uf_err *err, char *const *items, size_t n, long long digits, uf_row *out)
{
    int S, d;
    long long *xs, u, *fl, left, sumfl = 0;
    size_t i;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    d = uf_sc_p_digits(c, digits);
    for (i = 0; i < n; i++) if (xs[i] < 0) uf_invalid_code(c, UF_RATIO_E_NEGATIVE_VALUE, NULL);
    list_null(out);
    if (n == 0) {
        *out = make_list(c, NULL, 0);
    } else {
        uf_big *total = sum_big(c, xs, n);
        if (uf_big_sign(total) != 0) {
            remi *rm = (remi *)uf_alloc(c, n * sizeof *rm);
            char **res = (char **)uf_alloc(c, n * sizeof *res);
            u = 100 * uf_pow10(c, d);
            fl = (long long *)uf_alloc(c, n * sizeof *fl);
            for (i = 0; i < n; i++) {
                uf_big *q, *r;
                uf_big_divmod_floor(c, uf_big_mul_ll(c, uf_big_from_ll(c, xs[i]), u), total, &q, &r);
                fl[i] = uf_big_to_ll(c, q);
                rm[i].rem = r;
                rm[i].i = i;
                sumfl += fl[i];
            }
            left = u - sumfl;
            qsort(rm, n, sizeof *rm, cmp_rem);
            for (i = 0; i < n && (long long)i < left; i++) fl[rm[i].i] += 1;
            for (i = 0; i < n; i++) res[i] = uf_sc_fmt_dec(c, fl[i], d);
            *out = make_list(c, res, n);
        }
    }
    return UF_END(cx, err);
}

int uf_ratio_share_fit(uf_err *err, char *const *items, size_t n, long long digits, uf_row *out)
{
    int rc = uf_ratio_share_fit_body(err, items, n, digits, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RATIO_LOOK_RATE_SHARE_FIT, "nl", (size_t)n, (long long)digits);
    return rc;
}

static int uf_ratio_growth_body(uf_err *err, const char *current, const char *previous, long long digits, long long mode, char **out)
{
    int cs, ps, s, d, m;
    long long cm, pm, cc, pp;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cm = uf_sc_parse_dec(c, current, &cs);
    pm = uf_sc_parse_dec(c, previous, &ps);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    s = cs > ps ? cs : ps;
    cc = uf_sc_rescale(c, cm, cs, s);
    pp = uf_sc_rescale(c, pm, ps, s);
    *out = NULL;
    if (pp != 0) *out = uf_xstrdup(c, uf_sc_fmt_dec(c, dec_ratio(c, cc - pp, s, pp < 0 ? -pp : pp, s, 100, d, m), d));
    return UF_END(cx, err);
}

int uf_ratio_growth(uf_err *err, const char *current, const char *previous, long long digits, long long mode,
                    char **out)
{
    int rc = uf_ratio_growth_body(err, current, previous, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RATIO_LOOK_RATE_GROWTH, "ssll", current, previous, (long long)digits, (long long)mode);
    return rc;
}

static int uf_ratio_achievement_body(uf_err *err, const char *actual, const char *target, const char *cap, long long digits, long long mode,
                         char **out)
{
    int as, ts, d, m, cs = 0, has_cap = 0;
    long long am, tm, cm = 0, v;
    uf_big *capv = NULL;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    am = uf_sc_parse_dec(c, actual, &as);
    tm = uf_sc_parse_dec(c, target, &ts);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    if (cap[0] != '\0') {
        has_cap = 1;
        cm = uf_sc_parse_dec(c, cap, &cs);
        if (cm < 0) uf_invalid_code(c, UF_RATIO_E_NEGATIVE_VALUE, NULL);
        capv = uf_sc_div_round_nock(c, uf_big_from_ll(c, cm), uf_big_from_ll(c, 1), d - cs, m);
    }
    if (am < 0 || tm < 0) uf_invalid_code(c, UF_RATIO_E_NEGATIVE_VALUE, NULL);
    *out = NULL;
    if (tm != 0) {
        v = dec_ratio(c, am, as, tm, ts, 100, d, m);
        if (has_cap && uf_big_cmp(uf_big_from_ll(c, v), capv) > 0) v = uf_big_to_ll(c, capv);
        *out = uf_xstrdup(c, uf_sc_fmt_dec(c, uf_sc_ck(c, v), d));
    }
    return UF_END(cx, err);
}

int uf_ratio_achievement(uf_err *err, const char *actual, const char *target, const char *cap, long long digits,
                         long long mode, char **out)
{
    int rc = uf_ratio_achievement_body(err, actual, target, cap, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RATIO_LOOK_RATE_ACHIEVEMENT, "sssll", actual, target, cap, (long long)digits, (long long)mode);
    return rc;
}

static int uf_ratio_contribution_body(uf_err *err, char *const *cur, size_t ncur, char *const *prev, size_t nprev, long long kind,
                          long long digits, long long mode, uf_row *out)
{
    int sc, sp, s, d, m;
    long long *cs, *ps;
    size_t i;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cs = uf_sc_parse_dlist(c, cur, ncur, 0, &sc);
    ps = uf_sc_parse_dlist(c, prev, nprev, 0, &sp);
    need_flag(c, kind);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    if (ncur != nprev) uf_invalid_code(c, UF_RATIO_E_COUNT_MISMATCH, NULL);
    list_null(out);
    if (ncur == 0) {
        *out = make_list(c, NULL, 0);
    } else {
        uf_big *call, *pall, *den;
        s = sc > sp ? sc : sp;
        uf_sc_realign(c, cs, ncur, sc, s);
        uf_sc_realign(c, ps, nprev, sp, s);
        call = sum_big(c, cs, ncur);
        pall = sum_big(c, ps, nprev);
        den = kind == 0 ? pall : uf_big_sub(c, call, pall);
        if (uf_big_sign(den) != 0) {
            char **res = (char **)uf_alloc(c, ncur * sizeof *res);
            for (i = 0; i < ncur; i++)
                res[i] = uf_sc_fmt_dec(c, dec_ratio_b(c, uf_big_from_ll(c, cs[i] - ps[i]), s, den, s, 100, d, m), d);
            *out = make_list(c, res, ncur);
        }
    }
    return UF_END(cx, err);
}

int uf_ratio_contribution(uf_err *err, char *const *cur, size_t ncur, char *const *prev, size_t nprev, long long kind,
                          long long digits, long long mode, uf_row *out)
{
    int rc = uf_ratio_contribution_body(err, cur, ncur, prev, nprev, kind, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RATIO_LOOK_RATE_CONTRIBUTION, "nnlll", (size_t)ncur, (size_t)nprev, (long long)kind, (long long)digits, (long long)mode);
    return rc;
}

/* 期の書き方: 4 桁の年 → (0, 年)、YYYY-MM → (1, 年*12+月-1) */
static void series_key(uf_ctx *c, const char *s, int *kind, long long *idx)
{
    size_t n = strlen(s);
    if (n == 4 && uf_is_ascii_digits(s)) {
        long long y = (s[0] - '0') * 1000 + (s[1] - '0') * 100 + (s[2] - '0') * 10 + (s[3] - '0');
        if (y < 1) uf_range_code(c, UF_RATIO_E_YEAR_ZERO);
        *kind = 0;
        *idx = y;
        return;
    }
    if (n == 7 && s[4] == '-' && uf_is_ascii_digits(s + 5) && s[5] != '\0') {
        char head[5];
        long long y, mo;
        memcpy(head, s, 4);
        head[4] = '\0';
        if (uf_is_ascii_digits(head)) {
            y = (s[0] - '0') * 1000 + (s[1] - '0') * 100 + (s[2] - '0') * 10 + (s[3] - '0');
            mo = (s[5] - '0') * 10 + (s[6] - '0');
            if (mo < 1 || mo > 12) uf_invalid_code(c, UF_RATIO_E_BAD_PERIOD_MONTH, NULL);
            if (y < 1) uf_range_code(c, UF_RATIO_E_YEAR_ZERO);
            *kind = 1;
            *idx = y * 12 + mo - 1;
            return;
        }
    }
    uf_invalid_code(c, UF_RATIO_E_BAD_PERIOD_TEXT, NULL);
}

typedef struct { long long idx; long long x; size_t i; } pk;

static int cmp_pk(const void *a, const void *b)
{
    const pk *p = (const pk *)a, *q = (const pk *)b;
    if (p->idx != q->idx) return p->idx < q->idx ? -1 : 1;
    return p->i < q->i ? -1 : p->i > q->i ? 1 : 0;
}

static int uf_ratio_series_change_body(uf_err *err, const uf_rows *table, long long lag, long long digits, long long mode, uf_rows *out)
{
    int S, d, m;
    size_t i, n;
    long long *xs, *idxs;
    int *kinds;
    pk *ps;
    uf_tb tb;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_rows(c, table->n, 0);
    n = table->n;
    if (lag < 1 || lag > 1200) uf_invalid_code(c, UF_RATIO_E_BAD_LAG, NULL);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    for (i = 0; i < n; i++) if (table->rows[i].n < 2) uf_invalid_code(c, UF_RATIO_E_ROW_TOO_SHORT, NULL);
    kinds = (int *)uf_alloc(c, (n ? n : 1) * sizeof *kinds);
    idxs = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *idxs);
    for (i = 0; i < n; i++) series_key(c, table->rows[i].cells[0], &kinds[i], &idxs[i]);
    xs = col_dec(c, table, 1, &S);
    uf_tb_init(&tb);
    if (n > 0) {
        ps = (pk *)uf_alloc(c, n * sizeof *ps);
        for (i = 1; i < n; i++) if (kinds[i] != kinds[0]) uf_invalid_code(c, UF_RATIO_E_PERIOD_STYLE_MIXED, NULL);
        for (i = 0; i < n; i++) { ps[i].idx = idxs[i]; ps[i].x = xs[i]; ps[i].i = i; }
        qsort(ps, n, sizeof *ps, cmp_pk);
        for (i = 1; i < n; i++) if (ps[i].idx == ps[i - 1].idx) uf_invalid_code(c, UF_RATIO_E_DUPLICATE_PERIOD, NULL);
        for (i = 0; i < n; i++) {
            long long target = idxs[i] - lag;
            size_t lo = 0, hi = n;
            int have = 0;
            long long base = 0;
            const char *per = table->rows[i].cells[0];
            while (lo < hi) {
                size_t mid = lo + (hi - lo) / 2;
                if (ps[mid].idx < target) lo = mid + 1; else hi = mid;
            }
            if (lo < n && ps[lo].idx == target) { have = 1; base = ps[lo].x; }
            if (!have) {
                uf_tb_addv(c, &tb, per, uf_sc_fmt_dec(c, xs[i], S), "", "", "", (const char *)NULL);
            } else if (base == 0) {
                uf_tb_addv(c, &tb, per, uf_sc_fmt_dec(c, xs[i], S), uf_sc_fmt_dec(c, base, S), "", "", (const char *)NULL);
            } else {
                long long ratio = dec_ratio(c, xs[i], S, base, S, 100, d, m);
                long long growth = dec_ratio(c, xs[i] - base, S, base < 0 ? -base : base, S, 100, d, m);
                uf_tb_addv(c, &tb, per, uf_sc_fmt_dec(c, xs[i], S), uf_sc_fmt_dec(c, base, S), uf_sc_fmt_dec(c, ratio, d),
                           uf_sc_fmt_dec(c, growth, d), (const char *)NULL);
            }
        }
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_ratio_series_change(uf_err *err, const uf_rows *table, long long lag, long long digits, long long mode,
                           uf_rows *out)
{
    int rc = uf_ratio_series_change_body(err, table, lag, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RATIO_LOOK_RATE_SERIES_CHANGE, "nlll", (table ? table->n : (size_t)0), (long long)lag, (long long)digits, (long long)mode);
    return rc;
}

static int uf_ratio_moving_average_body(uf_err *err, char *const *items, size_t n, long long window, long long partial, long long digits,
                            long long mode, uf_row *out)
{
    int S, d, m;
    long long *xs;
    size_t i;
    uf_big **pre;
    char **res;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    if (window < 1 || window > UF_SC_N_MAX) uf_invalid_code(c, UF_RATIO_E_BAD_WINDOW, NULL);
    need_flag(c, partial);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    list_null(out);
    pre = (uf_big **)uf_alloc(c, (n + 1) * sizeof *pre);
    res = (char **)uf_alloc(c, (n ? n : 1) * sizeof *res);
    pre[0] = uf_big_from_ll(c, 0);
    for (i = 0; i < n; i++) pre[i + 1] = uf_big_add(c, pre[i], uf_big_from_ll(c, xs[i]));
    for (i = 0; i < n; i++) {
        size_t lo = (long long)i - window + 1 > 0 ? (size_t)((long long)i - window + 1) : 0;
        long long cnt = (long long)(i - lo + 1);
        if (cnt < window && partial == 0) {
            res[i] = uf_strdup(c, "");
        } else {
            long long v = uf_sc_div_round(c, uf_big_sub(c, pre[i + 1], pre[lo]), uf_big_from_ll(c, cnt), d - S, m);
            res[i] = uf_sc_fmt_dec(c, v, d);
        }
    }
    *out = make_list(c, res, n);
    return UF_END(cx, err);
}

int uf_ratio_moving_average(uf_err *err, char *const *items, size_t n, long long window, long long partial,
                            long long digits, long long mode, uf_row *out)
{
    int rc = uf_ratio_moving_average_body(err, items, n, window, partial, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RATIO_LOOK_SERIES_MOVING_AVERAGE, "nllll", (size_t)n, (long long)window, (long long)partial, (long long)digits, (long long)mode);
    return rc;
}

static int uf_ratio_cumulative_body(uf_err *err, char *const *items, size_t n, uf_row *out)
{
    int S;
    long long *xs, t = 0;
    size_t i;
    char **res;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    list_null(out);
    res = (char **)uf_alloc(c, (n ? n : 1) * sizeof *res);
    for (i = 0; i < n; i++) {
        /* |t| が 2^63-1 を超えたら !RANGE（fmt_ans）。足す前に確かめてあふれさせない */
        if ((xs[i] > 0 && t > UF_I64_MAX - xs[i]) || (xs[i] < 0 && t < -UF_I64_MAX - xs[i])) uf_range_code(c, UF_BIZCORE_E_INT64_OVERFLOW);
        t += xs[i];
        res[i] = uf_sc_fmt_ans(c, t, S);
    }
    *out = make_list(c, res, n);
    return UF_END(cx, err);
}

int uf_ratio_cumulative(uf_err *err, char *const *items, size_t n, uf_row *out)
{
    int rc = uf_ratio_cumulative_body(err, items, n, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RATIO_LOOK_SERIES_CUMULATIVE, "n", (size_t)n);
    return rc;
}

static int uf_ratio_cumulative_share_body(uf_err *err, char *const *items, size_t n, long long digits, long long mode, uf_row *out)
{
    int S, d, m;
    long long *xs;
    size_t i;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    list_null(out);
    if (n == 0) {
        *out = make_list(c, NULL, 0);
    } else {
        uf_big *total = sum_big(c, xs, n), *t = uf_big_from_ll(c, 0);
        if (uf_big_sign(total) != 0) {
            char **res = (char **)uf_alloc(c, n * sizeof *res);
            for (i = 0; i < n; i++) {
                t = uf_big_add(c, t, uf_big_from_ll(c, xs[i]));
                res[i] = uf_sc_fmt_dec(c, dec_ratio_b(c, t, S, total, S, 100, d, m), d);
            }
            *out = make_list(c, res, n);
        }
    }
    return UF_END(cx, err);
}

int uf_ratio_cumulative_share(uf_err *err, char *const *items, size_t n, long long digits, long long mode,
                              uf_row *out)
{
    int rc = uf_ratio_cumulative_share_body(err, items, n, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RATIO_LOOK_SERIES_CUMULATIVE_SHARE, "nll", (size_t)n, (long long)digits, (long long)mode);
    return rc;
}

static int uf_ratio_index_body(uf_err *err, char *const *items, size_t n, long long base_pos, long long digits, long long mode, uf_row *out)
{
    int S, d, m;
    long long *xs, base;
    size_t i;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    if (base_pos < 1) uf_invalid_code(c, UF_RATIO_E_BAD_BASE_POSITION, NULL);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    if (base_pos > (long long)n) uf_invalid_code(c, UF_RATIO_E_BAD_BASE_POSITION, NULL);
    list_null(out);
    base = xs[base_pos - 1];
    if (base != 0) {
        char **res = (char **)uf_alloc(c, n * sizeof *res);
        for (i = 0; i < n; i++) res[i] = uf_sc_fmt_dec(c, dec_ratio(c, xs[i], S, base, S, 100, d, m), d);
        *out = make_list(c, res, n);
    }
    return UF_END(cx, err);
}

int uf_ratio_index(uf_err *err, char *const *items, size_t n, long long base_pos, long long digits, long long mode,
                   uf_row *out)
{
    int rc = uf_ratio_index_body(err, items, n, base_pos, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RATIO_LOOK_SERIES_INDEX, "nlll", (size_t)n, (long long)base_pos, (long long)digits, (long long)mode);
    return rc;
}
