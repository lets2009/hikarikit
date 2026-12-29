/* JP Hikari Kit 統計モジュール stats（C 版）。手本は python/hikarikit/stats/basic.py。 */
#include "uf_stats.h"

#include <stdlib.h>
#include <string.h>
#include "uf_bizcore_errors.h"
#include "uf_com_errors.h"
#include "uf_stats_errors.h"
#include "uf_look.h"
#include "uf_stats_look.h"

static int cmp_ll(const void *a, const void *b)
{
    long long x = *(const long long *)a, y = *(const long long *)b;
    return x < y ? -1 : x > y ? 1 : 0;
}

/* 昇順の写し（一時メモリ） */
static long long *sorted_copy(uf_ctx *c, const long long *xs, size_t n)
{
    long long *ys = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *ys);
    if (n) memcpy(ys, xs, n * sizeof *ys);
    qsort(ys, n, sizeof *ys, cmp_ll);
    return ys;
}

/* 合計（多倍長）。64 ビットの足し算を 8000 件ずつまとめてから多倍長へ（|x| < 10^15 なので 8000 件で 8×10^18 未満） */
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

/* n·Σ(x−x0)² − (Σ(x−x0))² と Σ(x−x0) */
static uf_big *ss_big(uf_ctx *c, const long long *xs, size_t n, uf_big **tt)
{
    uf_big *t = uf_big_from_ll(c, 0), *q = uf_big_from_ll(c, 0);
    size_t i;
    for (i = 0; i < n; i++) {
        uf_mark mk = uf_ctx_mark(c);
        long long r = xs[i] - xs[0];
        uf_big *nt = uf_big_add(c, t, uf_big_from_ll(c, r));
        uf_big *nq = uf_big_add(c, q, uf_big_mul(c, uf_big_from_ll(c, r), uf_big_from_ll(c, r)));
        (void)mk; /* 解放すると t・q も消えるので使い回しはしない */
        t = nt;
        q = nq;
    }
    if (tt) *tt = t;
    return uf_big_sub(c, uf_big_mul_ll(c, q, (long long)n), uf_big_mul(c, t, t));
}

static void need_flag(uf_ctx *c, long long v)
{
    if (v < 0 || v > 1) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
}

static long long var_den(size_t n, long long kind)
{
    long long m = (long long)n;
    return kind == 0 ? m * m : m * (m - 1);
}

static int uf_stats_count_body(uf_err *err, char *const *items, size_t n, long long *out)
{
    int S;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    (void)uf_sc_parse_dlist(c, items, n, 0, &S);
    *out = (long long)n;
    return UF_END(cx, err);
}

int uf_stats_count(uf_err *err, char *const *items, size_t n, long long *out)
{
    int rc = uf_stats_count_body(err, items, n, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_COUNT, "n", (size_t)n);
    return rc;
}

static int uf_stats_sum_body(uf_err *err, char *const *items, size_t n, char **out)
{
    int S;
    long long *xs;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    *out = uf_xstrdup(c, uf_sc_fmt_ans_big(c, sum_big(c, xs, n), S));
    return UF_END(cx, err);
}

int uf_stats_sum(uf_err *err, char *const *items, size_t n, char **out)
{
    int rc = uf_stats_sum_body(err, items, n, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_SUM, "n", (size_t)n);
    return rc;
}

static int minmax(uf_err *err, char *const *items, size_t n, int which, char **out)
{
    int S;
    long long *xs, mn, mx;
    size_t i;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    *out = NULL;
    if (n > 0) {
        mn = mx = xs[0];
        for (i = 1; i < n; i++) {
            if (xs[i] < mn) mn = xs[i];
            if (xs[i] > mx) mx = xs[i];
        }
        *out = uf_xstrdup(c, uf_sc_fmt_dec(c, which == 0 ? mn : which == 1 ? mx : mx - mn, S));
    }
    return UF_END(cx, err);
}

static int uf_stats_min_body(uf_err *err, char *const *items, size_t n, char **out) { return minmax(err, items, n, 0, out); }

int uf_stats_min(uf_err *err, char *const *items, size_t n, char **out)
{
    int rc = uf_stats_min_body(err, items, n, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_MIN, "n", (size_t)n);
    return rc;
}
static int uf_stats_max_body(uf_err *err, char *const *items, size_t n, char **out) { return minmax(err, items, n, 1, out); }

int uf_stats_max(uf_err *err, char *const *items, size_t n, char **out)
{
    int rc = uf_stats_max_body(err, items, n, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_MAX, "n", (size_t)n);
    return rc;
}
static int uf_stats_range_body(uf_err *err, char *const *items, size_t n, char **out) { return minmax(err, items, n, 2, out); }

int uf_stats_range(uf_err *err, char *const *items, size_t n, char **out)
{
    int rc = uf_stats_range_body(err, items, n, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_RANGE, "n", (size_t)n);
    return rc;
}

static int uf_stats_mean_body(uf_err *err, char *const *items, size_t n, long long digits, long long mode, char **out)
{
    int S, d, m;
    long long *xs, v;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    *out = NULL;
    if (n > 0) {
        v = uf_sc_scaled_div(c, sum_big(c, xs, n), uf_big_from_ll(c, (long long)n), S, d, m);
        *out = uf_xstrdup(c, uf_sc_fmt_dec(c, v, d));
    }
    return UF_END(cx, err);
}

int uf_stats_mean(uf_err *err, char *const *items, size_t n, long long digits, long long mode, char **out)
{
    int rc = uf_stats_mean_body(err, items, n, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_MEAN, "nll", (size_t)n, (long long)digits, (long long)mode);
    return rc;
}

static int uf_stats_median_body(uf_err *err, char *const *items, size_t n, long long digits, long long mode, char **out)
{
    int S, d, m;
    long long *xs, *ys, v;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    *out = NULL;
    if (n > 0) {
        ys = sorted_copy(c, xs, n);
        if (n % 2 == 1) v = uf_sc_scaled_div(c, uf_big_from_ll(c, ys[n / 2]), uf_big_from_ll(c, 1), S, d, m);
        else v = uf_sc_scaled_div(c, uf_big_from_ll(c, ys[n / 2 - 1] + ys[n / 2]), uf_big_from_ll(c, 2), S, d, m);
        *out = uf_xstrdup(c, uf_sc_fmt_dec(c, v, d));
    }
    return UF_END(cx, err);
}

int uf_stats_median(uf_err *err, char *const *items, size_t n, long long digits, long long mode, char **out)
{
    int rc = uf_stats_median_body(err, items, n, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_MEDIAN, "nll", (size_t)n, (long long)digits, (long long)mode);
    return rc;
}

/* 昇順 ys の中の最頻値の候補（昇順）を返す（個数を *ncand。最頻の回数が 1 なら 0 個） */
static long long *mode_cands(uf_ctx *c, const long long *ys, size_t n, size_t *ncand)
{
    size_t i = 0, mx = 0, k = 0;
    long long *cands = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *cands);
    while (i < n) {
        size_t j = i;
        while (j < n && ys[j] == ys[i]) j++;
        if (j - i > mx) mx = j - i;
        i = j;
    }
    *ncand = 0;
    if (mx <= 1) return cands;
    i = 0;
    while (i < n) {
        size_t j = i;
        while (j < n && ys[j] == ys[i]) j++;
        if (j - i == mx) cands[k++] = ys[i];
        i = j;
    }
    *ncand = k;
    return cands;
}

static int uf_stats_mode_body(uf_err *err, char *const *items, size_t n, long long tie, char **out)
{
    int S;
    long long *xs, *cands;
    size_t nc;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    need_flag(c, tie);
    *out = NULL;
    if (n > 0) {
        cands = mode_cands(c, sorted_copy(c, xs, n), n, &nc);
        if (nc > 0) *out = uf_xstrdup(c, uf_sc_fmt_dec(c, tie == 0 ? cands[0] : cands[nc - 1], S));
    }
    return UF_END(cx, err);
}

int uf_stats_mode(uf_err *err, char *const *items, size_t n, long long tie, char **out)
{
    int rc = uf_stats_mode_body(err, items, n, tie, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_MODE, "nl", (size_t)n, (long long)tie);
    return rc;
}

static int uf_stats_modes_body(uf_err *err, char *const *items, size_t n, uf_row *out)
{
    int S;
    long long *xs, *cands;
    size_t nc, i;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    out->cells = NULL;
    out->n = 0;
    if (n > 0) {
        cands = mode_cands(c, sorted_copy(c, xs, n), n, &nc);
        if (nc > 0) {
            char **cells = (char **)uf_xalloc(c, nc * sizeof *cells);
            for (i = 0; i < nc; i++) cells[i] = uf_xstrdup(c, uf_sc_fmt_dec(c, cands[i], S));
            out->cells = cells;
            out->n = nc;
        }
    }
    return UF_END(cx, err);
}

int uf_stats_modes(uf_err *err, char *const *items, size_t n, uf_row *out)
{
    int rc = uf_stats_modes_body(err, items, n, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_MODES, "n", (size_t)n);
    return rc;
}

/* ---- 分位 ---- */
typedef struct { uf_big *num; uf_big *den; } rat;

static long long qx(const long long *ys, long long n, long long k)
{
    if (k < 1) return ys[0];
    if (k > n) return ys[n - 1];
    return ys[k - 1];
}

/* 昇順の ys の p=a/b 分位を有理数（分子・分母）で。手本 _quantile_rat。途中の積は 64 ビットを超えるので多倍長 */
static rat quantile_rat(uf_ctx *c, const long long *ys, size_t nn, long long a, long long b, long long method)
{
    long long n = (long long)nn, j, r, H, Dn, na;
    rat q;
    q.den = uf_big_from_ll(c, 1);
    if (method == 1) {
        j = (n * a + b - 1) / b;           /* 分子は 0 以上なので / は床と同じ */
        q.num = uf_big_from_ll(c, qx(ys, n, j));
        return q;
    }
    if (method == 2) {
        na = n * a;
        if (na % b == 0) {
            j = na / b;
            q.num = uf_big_add(c, uf_big_from_ll(c, qx(ys, n, j)), uf_big_from_ll(c, qx(ys, n, j + 1)));
            q.den = uf_big_from_ll(c, 2);
            return q;
        }
        q.num = uf_big_from_ll(c, qx(ys, n, (na + b - 1) / b));
        return q;
    }
    if (method == 3) {
        long long D2;
        H = 2 * n * a - b;
        D2 = 2 * b;
        j = uf_floor_div(H, D2);
        r = uf_floor_mod(H, D2);
        q.num = uf_big_from_ll(c, (r == 0 && j % 2 == 0) ? qx(ys, n, j) : qx(ys, n, j + 1));
        return q;
    }
    na = n * a;
    if (method == 4) { H = na; Dn = b; }
    else if (method == 5) { H = 2 * na + b; Dn = 2 * b; }
    else if (method == 6) { H = (n + 1) * a; Dn = b; }
    else if (method == 7) { H = (n - 1) * a + b; Dn = b; }
    else if (method == 8) { H = (3 * n + 1) * a + b; Dn = 3 * b; }
    else { H = (8 * n + 2) * a + 3 * b; Dn = 8 * b; }
    j = uf_floor_div(H, Dn);
    r = uf_floor_mod(H, Dn);
    q.num = uf_big_add(c, uf_big_mul_ll(c, uf_big_from_ll(c, qx(ys, n, j)), Dn - r),
                       uf_big_mul_ll(c, uf_big_from_ll(c, qx(ys, n, j + 1)), r));
    q.den = uf_big_from_ll(c, Dn);
    return q;
}

static void need_method(uf_ctx *c, long long m)
{
    if (m < 1 || m > 9) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
}

static int uf_stats_quantile_body(uf_err *err, char *const *items, size_t n, const char *p, long long method, long long digits,
                      long long mode, char **out)
{
    int S, d, m, ps, i;
    long long *xs, pm, den = 1;
    rat q;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    pm = uf_sc_parse_dec(c, p, &ps);
    if (ps > 4 || pm < 0) uf_invalid_code(c, UF_STATS_E_BAD_QUANTILE_POSITION, NULL);
    for (i = 0; i < ps; i++) den *= 10;
    if (pm > den) uf_invalid_code(c, UF_STATS_E_BAD_QUANTILE_POSITION, NULL);
    need_method(c, method);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    *out = NULL;
    if (n > 0) {
        long long v;
        q = quantile_rat(c, sorted_copy(c, xs, n), n, pm, den, method);
        v = uf_sc_scaled_div(c, q.num, q.den, S, d, m);
        *out = uf_xstrdup(c, uf_sc_fmt_dec(c, v, d));
    }
    return UF_END(cx, err);
}

int uf_stats_quantile(uf_err *err, char *const *items, size_t n, const char *p, long long method, long long digits,
                      long long mode, char **out)
{
    int rc = uf_stats_quantile_body(err, items, n, p, method, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_QUANTILE, "nslll", (size_t)n, p, (long long)method, (long long)digits, (long long)mode);
    return rc;
}

static int uf_stats_iqr_body(uf_err *err, char *const *items, size_t n, long long method, long long digits, long long mode, char **out)
{
    int S, d, m;
    long long *xs, *ys, v;
    rat q1, q3;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    need_method(c, method);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    *out = NULL;
    if (n > 0) {
        ys = sorted_copy(c, xs, n);
        q1 = quantile_rat(c, ys, n, 1, 4, method);
        q3 = quantile_rat(c, ys, n, 3, 4, method);
        v = uf_sc_scaled_div(c, uf_big_sub(c, uf_big_mul(c, q3.num, q1.den), uf_big_mul(c, q1.num, q3.den)),
                             uf_big_mul(c, q1.den, q3.den), S, d, m);
        *out = uf_xstrdup(c, uf_sc_fmt_dec(c, v, d));
    }
    return UF_END(cx, err);
}

int uf_stats_iqr(uf_err *err, char *const *items, size_t n, long long method, long long digits, long long mode,
                 char **out)
{
    int rc = uf_stats_iqr_body(err, items, n, method, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_IQR, "nlll", (size_t)n, (long long)method, (long long)digits, (long long)mode);
    return rc;
}

static int uf_stats_variance_body(uf_err *err, char *const *items, size_t n, long long kind, long long digits, long long mode, char **out)
{
    int S, d, m;
    long long *xs, v;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    need_flag(c, kind);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    *out = NULL;
    if (!(n == 0 || (kind == 1 && n < 2))) {
        uf_big *w = ss_big(c, xs, n, NULL);
        v = uf_sc_scaled_div(c, w, uf_big_from_ll(c, var_den(n, kind)), 2 * S, d, m);
        *out = uf_xstrdup(c, uf_sc_fmt_dec(c, v, d));
    }
    return UF_END(cx, err);
}

int uf_stats_variance(uf_err *err, char *const *items, size_t n, long long kind, long long digits, long long mode,
                      char **out)
{
    int rc = uf_stats_variance_body(err, items, n, kind, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_VARIANCE, "nlll", (size_t)n, (long long)kind, (long long)digits, (long long)mode);
    return rc;
}

static int uf_stats_stddev_body(uf_err *err, char *const *items, size_t n, long long kind, long long digits, long long mode, char **out)
{
    int S, d, m;
    long long *xs, v;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, items, n, 0, &S);
    need_flag(c, kind);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    *out = NULL;
    if (!(n == 0 || (kind == 1 && n < 2))) {
        uf_big *w = ss_big(c, xs, n, NULL);
        uf_big *den = uf_big_mul(c, uf_big_from_ll(c, var_den(n, kind)), uf_big_pow10(c, (unsigned)(2 * S)));
        v = uf_sc_sqrt_ratio_round(c, w, den, d, m);
        *out = uf_xstrdup(c, uf_sc_fmt_dec(c, v, d));
    }
    return UF_END(cx, err);
}

int uf_stats_stddev(uf_err *err, char *const *items, size_t n, long long kind, long long digits, long long mode,
                    char **out)
{
    int rc = uf_stats_stddev_body(err, items, n, kind, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_STDDEV, "nlll", (size_t)n, (long long)kind, (long long)digits, (long long)mode);
    return rc;
}

static int uf_stats_covariance_body(uf_err *err, char *const *xs_, size_t nx, char *const *ys_, size_t ny, long long kind, long long digits,
                        long long mode, char **out)
{
    int sx, sy, d, m;
    long long *xs, *ys, v;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, xs_, nx, 0, &sx);
    ys = uf_sc_parse_dlist(c, ys_, ny, 0, &sy);
    need_flag(c, kind);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    if (nx != ny) uf_invalid_code(c, UF_STATS_E_COUNT_MISMATCH, NULL);
    *out = NULL;
    if (!(nx == 0 || (kind == 1 && nx < 2))) {
        uf_big *tx = uf_big_from_ll(c, 0), *ty = uf_big_from_ll(c, 0), *q = uf_big_from_ll(c, 0), *num;
        size_t i;
        for (i = 0; i < nx; i++) {
            long long rx = xs[i] - xs[0], ry = ys[i] - ys[0];
            tx = uf_big_add(c, tx, uf_big_from_ll(c, rx));
            ty = uf_big_add(c, ty, uf_big_from_ll(c, ry));
            q = uf_big_add(c, q, uf_big_mul(c, uf_big_from_ll(c, rx), uf_big_from_ll(c, ry)));
        }
        num = uf_big_sub(c, uf_big_mul_ll(c, q, (long long)nx), uf_big_mul(c, tx, ty));
        v = uf_sc_scaled_div(c, num, uf_big_from_ll(c, var_den(nx, kind)), sx + sy, d, m);
        *out = uf_xstrdup(c, uf_sc_fmt_dec(c, v, d));
    }
    return UF_END(cx, err);
}

int uf_stats_covariance(uf_err *err, char *const *xs_, size_t nx, char *const *ys_, size_t ny, long long kind,
                        long long digits, long long mode, char **out)
{
    int rc = uf_stats_covariance_body(err, xs_, nx, ys_, ny, kind, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_COVARIANCE, "nnlll", (size_t)nx, (size_t)ny, (long long)kind, (long long)digits, (long long)mode);
    return rc;
}

static int uf_stats_weighted_mean_body(uf_err *err, char *const *values, size_t nv, char *const *weights, size_t nw, long long digits,
                           long long mode, char **out)
{
    int sx, sw, d, m;
    long long *xs, *ws, v;
    size_t i;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    xs = uf_sc_parse_dlist(c, values, nv, 0, &sx);
    ws = uf_sc_parse_dlist(c, weights, nw, 0, &sw);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    if (nv != nw) uf_invalid_code(c, UF_STATS_E_COUNT_MISMATCH, NULL);
    for (i = 0; i < nw; i++) if (ws[i] < 0) uf_invalid_code(c, UF_STATS_E_NEGATIVE_WEIGHT, NULL);
    *out = NULL;
    if (nv > 0) {
        uf_big *num = uf_big_from_ll(c, 0), *tw = sum_big(c, ws, nw);
        for (i = 0; i < nv; i++) num = uf_big_add(c, num, uf_big_mul(c, uf_big_from_ll(c, xs[i]), uf_big_from_ll(c, ws[i])));
        if (uf_big_sign(tw) != 0) {
            v = uf_sc_scaled_div(c, num, tw, sx, d, m);
            *out = uf_xstrdup(c, uf_sc_fmt_dec(c, v, d));
        }
    }
    return UF_END(cx, err);
}

int uf_stats_weighted_mean(uf_err *err, char *const *values, size_t nv, char *const *weights, size_t nw,
                           long long digits, long long mode, char **out)
{
    int rc = uf_stats_weighted_mean_body(err, values, nv, weights, nw, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_WEIGHTED_MEAN, "nnll", (size_t)nv, (size_t)nw, (long long)digits, (long long)mode);
    return rc;
}

static int uf_stats_sqrt_body(uf_err *err, const char *value, long long digits, long long mode, char **out)
{
    int s, d, m;
    long long mm, v;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    mm = uf_sc_parse_dec(c, value, &s);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    if (mm < 0) uf_invalid_code(c, UF_BIZCORE_E_NEGATIVE_SQRT, NULL);
    v = uf_sc_sqrt_ratio_round(c, uf_big_from_ll(c, mm), uf_big_pow10(c, (unsigned)s), d, m);
    *out = uf_xstrdup(c, uf_sc_fmt_dec(c, v, d));
    return UF_END(cx, err);
}

int uf_stats_sqrt(uf_err *err, const char *value, long long digits, long long mode, char **out)
{
    int rc = uf_stats_sqrt_body(err, value, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_SQRT, "sll", value, (long long)digits, (long long)mode);
    return rc;
}

static int uf_stats_round_body(uf_err *err, const char *value, long long digits, long long mode, char **out)
{
    int s, d, m;
    long long mm, v;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    mm = uf_sc_parse_dec(c, value, &s);
    d = uf_sc_p_digits(c, digits);
    m = uf_sc_p_mode(c, mode);
    if (d >= s) v = uf_big_to_ll(c, uf_big_mul(c, uf_big_from_ll(c, mm), uf_big_pow10(c, (unsigned)(d - s))));
    else v = uf_bz_round_div(c, mm, uf_pow10(c, s - d), m);
    *out = uf_xstrdup(c, uf_sc_fmt_dec(c, v, d));
    return UF_END(cx, err);
}

int uf_stats_round(uf_err *err, const char *value, long long digits, long long mode, char **out)
{
    int rc = uf_stats_round_body(err, value, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_STATS_LOOK_BASIC_ROUND, "sll", value, (long long)digits, (long long)mode);
    return rc;
}
