/* JP Hikari Kit 期間・分類の集計 aggregate（C 版）。手本は python/hikarikit/aggregate/aggregate.py。 */
#include "uf_aggregate.h"

#include <stdlib.h>
#include <string.h>

#include "uf_dates_calc.h"
#include "uf_dates_terms.h"
#include "uf_aggregate_errors.h"
#include "uf_bizcore_errors.h"
#include "uf_com_errors.h"
#include "uf_dates_calc_errors.h"
#include "uf_look.h"
#include "uf_aggregate_look.h"

#define SPAN_MAX 36600
#define AGE_MAX 200
#define HIST_MAX 10000
#define CELL_MAX 50000000L

/* YYYY-MM-DD（ゼロ埋め・半角）→ 年月日。形の誤り・存在しない日・0000 年は !INVALID */
static uf_ymd pdate(uf_ctx *c, const char *s)
{
    uf_ymd d;
    long ord;
    uf_chk(c, uf_calc_parse_iso(s, &ord));   /* 形の誤り・存在しない日の番号は日付の部品のまま（手本と同じ） */
    uf_chk(c, uf_calc_date_of(ord, &d));
    return d;
}

static long long *col_dec(uf_ctx *c, const uf_rows *t, size_t col, int *S)
{
    size_t i, n = t->n;
    long long *ms = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *ms);
    int *scs = (int *)uf_alloc(c, (n ? n : 1) * sizeof *scs);
    int mx = 0;
    for (i = 0; i < n; i++) {
        if (t->rows[i].n <= col) uf_invalid_code(c, UF_AGGREGATE_E_ROW_TOO_SHORT, NULL);
        ms[i] = uf_sc_parse_dec(c, t->rows[i].cells[col], &scs[i]);
        if (scs[i] > mx) mx = scs[i];
    }
    for (i = 0; i < n; i++) ms[i] = uf_sc_rescale(c, ms[i], scs[i], mx);
    *S = mx;
    return ms;
}

static int cmp_str(const void *a, const void *b) { return strcmp(*(const char *const *)a, *(const char *const *)b); }

/* ---- 期間 ---- */
static void period_args(uf_ctx *c, const char *spec, long long unit, long long *start, long long *closing, long long *naming, long long *fill)
{
    static const char *const known[] = {"start", "closing", "naming", "fill", NULL};
    uf_spec *sp = uf_spec_parse(c, spec, known, NULL, NULL);
    if ((unit == 3 || unit == 4 || unit == 5) && !uf_spec_has(sp, "start")) uf_invalid_code(c, UF_BIZCORE_E_SPEC_MISSING_NAME, "start");
    if (unit == 7 && !uf_spec_has(sp, "closing")) uf_invalid_code(c, UF_BIZCORE_E_SPEC_MISSING_NAME, "closing");
    *start = uf_spec_int(c, sp, "start", &(uf_int_opt){.has_lo = 1, .lo = 1, .has_hi = 1, .hi = 12, .has_def = 1, .def = 4});
    *closing = uf_spec_int(c, sp, "closing", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 31, .has_def = 1, .def = 31});
    *naming = uf_spec_int(c, sp, "naming", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 1, .has_def = 1, .def = 0});
    if (unit == 7 && *naming == 1 && *closing > 28) uf_invalid_code(c, UF_AGGREGATE_E_BAD_NAMING_CLOSING, "naming");
    *fill = uf_spec_int(c, sp, "fill", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 1, .has_def = 1, .def = 0});
}

static void need_unit(uf_ctx *c, long long u) { if (u < 0 || u > 7) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL); }

static char *period_label(uf_ctx *c, uf_ymd d, long long unit, long long start, long long closing, long long naming)
{
    long long a, b;
    if (unit == 0) return uf_sprintf(c, "%04d-%02d-%02d", d.y, d.m, d.d);
    if (unit == 1) {
        uf_chk(c, uf_calc_iso_week_year(d, &a));
        uf_chk(c, uf_calc_iso_week(d, &b));
        return uf_sprintf(c, "%04lld-W%02lld", a, b);
    }
    if (unit == 2) return uf_sprintf(c, "%04d-%02d", d.y, d.m);
    if (unit == 3) {
        uf_chk(c, uf_calc_fiscal_year(d, start, &a));
        uf_chk(c, uf_calc_fiscal_quarter(d, start, &b));
        return uf_sprintf(c, "%04lld-Q%lld", a, b);
    }
    if (unit == 4) {
        uf_chk(c, uf_calc_fiscal_year(d, start, &a));
        uf_chk(c, uf_calc_fiscal_half(d, start, &b));
        return uf_sprintf(c, "%04lld-H%lld", a, b);
    }
    if (unit == 5) {
        uf_chk(c, uf_calc_fiscal_year(d, start, &a));
        return uf_sprintf(c, "%04lld", a);
    }
    if (unit == 6) return uf_sprintf(c, "%04d", d.y);
    {
        char *s = NULL;
        uf_chk(c, uf_dates_terms_fiscal_month(uf_cerr(c), d, (int)closing, (int)naming, &s));
        (void)uf_adopt(c, s);
        return s;
    }
}

/* d1〜d2 の日に現れる期間の名前（重複なし・昇順） */
static char **all_labels(uf_ctx *c, uf_ymd d1, uf_ymd d2, long long unit, long long start, long long closing, long long naming, size_t *n)
{
    long n1 = uf_calc_to_ord(d1.y, d1.m, d1.d), n2 = uf_calc_to_ord(d2.y, d2.m, d2.d), k;
    char **labs;
    size_t cnt = 0, i, u = 0;
    if (n2 - n1 > SPAN_MAX) uf_range_code(c, UF_AGGREGATE_E_PERIOD_TOO_LONG);
    labs = (char **)uf_alloc(c, (size_t)(n2 - n1 + 1) * sizeof *labs);
    for (k = n1; k <= n2; k++) {
        uf_ymd d;
        uf_chk(c, uf_calc_date_of(k, &d));
        labs[cnt++] = period_label(c, d, unit, start, closing, naming);
    }
    qsort(labs, cnt, sizeof *labs, cmp_str);
    for (i = 0; i < cnt; i++) if (i == 0 || strcmp(labs[i], labs[u - 1]) != 0) labs[u++] = labs[i];
    *n = u;
    return labs;
}

static int uf_aggregate_period_of_body(uf_err *err, const char *date, long long unit, const char *spec, char **out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_ymd d = pdate(c, date);
    long long st, cl, nm, fl;
    need_unit(c, unit);
    period_args(c, spec, unit, &st, &cl, &nm, &fl);
    *out = uf_xstrdup(c, period_label(c, d, unit, st, cl, nm));
    return UF_END(cx, err);
}

int uf_aggregate_period_of(uf_err *err, const char *date, long long unit, const char *spec, char **out)
{
    int rc = uf_aggregate_period_of_body(err, date, unit, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_AGGREGATE_LOOK_PERIOD_PERIOD_OF, "sls", date, (long long)unit, spec);
    return rc;
}

static int uf_aggregate_list_periods_body(uf_err *err, const char *from_date, const char *to_date, long long unit, const char *spec, uf_row *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_ymd a = pdate(c, from_date), b = pdate(c, to_date);
    long long st, cl, nm, fl;
    char **labs, **cells;
    size_t n, i;
    out->cells = NULL;
    out->n = 0;
    need_unit(c, unit);
    period_args(c, spec, unit, &st, &cl, &nm, &fl);
    if (uf_calc_to_ord(a.y, a.m, a.d) > uf_calc_to_ord(b.y, b.m, b.d)) uf_invalid_code(c, UF_DATES_CALC_E_PERIOD_REVERSED, NULL);
    labs = all_labels(c, a, b, unit, st, cl, nm, &n);
    cells = (char **)uf_xalloc(c, (n ? n : 1) * sizeof *cells);
    for (i = 0; i < n; i++) cells[i] = uf_xstrdup(c, labs[i]);
    out->cells = cells;
    out->n = n;
    return UF_END(cx, err);
}

int uf_aggregate_list_periods(uf_err *err, const char *from_date, const char *to_date, long long unit,
                              const char *spec, uf_row *out)
{
    int rc = uf_aggregate_list_periods_body(err, from_date, to_date, unit, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_AGGREGATE_LOOK_PERIOD_LIST_PERIODS, "ssls", from_date, to_date, (long long)unit, spec);
    return rc;
}

typedef struct { long long count; uf_big *total; } agg_t;

static int uf_aggregate_by_period_body(uf_err *err, const uf_rows *table, long long unit, const char *spec, uf_rows *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    long long st, cl, nm, fill, *xs;
    int S;
    size_t i, n = table->n, nl, nk;
    uf_ymd *ds;
    uf_map *m;
    char **labs, **keys;
    agg_t *ag;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_rows(c, n, 0);
    need_unit(c, unit);
    period_args(c, spec, unit, &st, &cl, &nm, &fill);
    ds = (uf_ymd *)uf_alloc(c, (n ? n : 1) * sizeof *ds);
    for (i = 0; i < n; i++) {
        if (table->rows[i].n < 2) uf_invalid_code(c, UF_AGGREGATE_E_ROW_TOO_SHORT, NULL);
        ds[i] = pdate(c, table->rows[i].cells[0]);
    }
    xs = col_dec(c, table, 1, &S);
    uf_tb_init(&tb);
    if (n > 0) {
        m = uf_map_new(c);
        ag = (agg_t *)uf_alloc(c, n * sizeof *ag);
        keys = (char **)uf_alloc(c, n * sizeof *keys);
        nk = 0;
        for (i = 0; i < n; i++) {
            char *lab = period_label(c, ds[i], unit, st, cl, nm);
            void *v;
            agg_t *a;
            if (uf_map_find(m, lab, &v)) a = (agg_t *)v;
            else { a = &ag[nk]; a->total = uf_big_from_ll(c, 0); keys[nk++] = lab; uf_map_put(c, m, lab, a, NULL); }
            a->count++;
            a->total = uf_big_add(c, a->total, uf_big_from_ll(c, xs[i]));
        }
        if (fill) {
            uf_ymd mn = ds[0], mx = ds[0];
            for (i = 1; i < n; i++) {
                if (uf_calc_to_ord(ds[i].y, ds[i].m, ds[i].d) < uf_calc_to_ord(mn.y, mn.m, mn.d)) mn = ds[i];
                if (uf_calc_to_ord(ds[i].y, ds[i].m, ds[i].d) > uf_calc_to_ord(mx.y, mx.m, mx.d)) mx = ds[i];
            }
            labs = all_labels(c, mn, mx, unit, st, cl, nm, &nl);
        } else {
            qsort(keys, nk, sizeof *keys, cmp_str);
            labs = keys;
            nl = nk;
        }
        for (i = 0; i < nl; i++) {
            void *v;
            long long cnt = 0;
            uf_big *tot = uf_big_from_ll(c, 0);
            if (uf_map_find(m, labs[i], &v)) { cnt = ((agg_t *)v)->count; tot = ((agg_t *)v)->total; }
            uf_tb_addv(c, &tb, labs[i], uf_sprintf(c, "%lld", cnt), uf_sc_fmt_ans_big(c, tot, S), (const char *)NULL);
        }
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_aggregate_by_period(uf_err *err, const uf_rows *table, long long unit, const char *spec, uf_rows *out)
{
    int rc = uf_aggregate_by_period_body(err, table, unit, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_AGGREGATE_LOOK_PERIOD_BY_PERIOD, "nls", (table ? table->n : (size_t)0), (long long)unit, spec);
    return rc;
}

/* ---- 年齢階級 ---- */
static void need_band(uf_ctx *c, long long width, long long open_from)
{
    if (width < 1 || width > 100) uf_invalid_code(c, UF_AGGREGATE_E_BAD_BAND_WIDTH, NULL);
    if (open_from < 0 || open_from > AGE_MAX) uf_invalid_code(c, UF_AGGREGATE_E_BAD_OPEN_FROM, NULL);
    if (open_from > 0 && open_from % width != 0) uf_invalid_code(c, UF_AGGREGATE_E_BAD_OPEN_FROM, NULL);
}

static int uf_aggregate_age_band_body(uf_err *err, long long age, long long width, long long open_from, char **out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    long long lo;
    if (age < 0) uf_invalid_code(c, UF_AGGREGATE_E_AGE_NEGATIVE, NULL);
    if (age > AGE_MAX) uf_range_code(c, UF_AGGREGATE_E_AGE_TOO_LARGE);
    need_band(c, width, open_from);
    if (open_from > 0 && age >= open_from) *out = uf_xstrdup(c, uf_sprintf(c, "%lld+", open_from));
    else {
        lo = age / width * width;
        *out = uf_xstrdup(c, uf_sprintf(c, "%lld-%lld", lo, lo + width - 1));
    }
    return UF_END(cx, err);
}

int uf_aggregate_age_band(uf_err *err, long long age, long long width, long long open_from, char **out)
{
    int rc = uf_aggregate_age_band_body(err, age, width, open_from, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_AGGREGATE_LOOK_AGE_AGE_BAND, "lll", (long long)age, (long long)width, (long long)open_from);
    return rc;
}

static int uf_aggregate_by_age_band_body(uf_err *err, char *const *births, size_t n, const char *asof, long long width, long long open_from, uf_rows *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_ymd on;
    uf_ymd *ds;
    long long *key, lo, hi, k, *cnt;
    size_t i;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_list(c, n, 0);
    on = pdate(c, asof);
    need_band(c, width, open_from);
    ds = (uf_ymd *)uf_alloc(c, (n ? n : 1) * sizeof *ds);
    for (i = 0; i < n; i++) ds[i] = pdate(c, births[i]);
    for (i = 0; i < n; i++)
        if (uf_calc_to_ord(ds[i].y, ds[i].m, ds[i].d) > uf_calc_to_ord(on.y, on.m, on.d)) uf_invalid_code(c, UF_AGGREGATE_E_BIRTH_AFTER_BASE_DATE, NULL);
    uf_tb_init(&tb);
    if (n > 0) {
        long long mxa = -1;
        key = (long long *)uf_alloc(c, n * sizeof *key);
        for (i = 0; i < n; i++) {
            long long a = on.y - ds[i].y;
            if (on.m * 100 + on.d < ds[i].m * 100 + ds[i].d) a--;
            if (a > mxa) mxa = a;
            key[i] = a;
        }
        if (mxa > AGE_MAX) uf_range_code(c, UF_AGGREGATE_E_AGE_TOO_LARGE);
        lo = hi = -1;
        for (i = 0; i < n; i++) {
            key[i] = (open_from > 0 && key[i] >= open_from) ? open_from : key[i] / width * width;
            if (lo < 0 || key[i] < lo) lo = key[i];
            if (key[i] > hi) hi = key[i];
        }
        cnt = (long long *)uf_alloc(c, ((size_t)hi + 1) * sizeof *cnt);
        for (i = 0; i < n; i++) cnt[key[i]]++;
        for (k = lo; k <= hi; k += width) {
            const char *lab = (open_from > 0 && k >= open_from) ? uf_sprintf(c, "%lld+", open_from) : uf_sprintf(c, "%lld-%lld", k, k + width - 1);
            uf_tb_addv(c, &tb, lab, uf_sprintf(c, "%lld", cnt[k]), (const char *)NULL);
        }
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_aggregate_by_age_band(uf_err *err, char *const *births, size_t n, const char *asof, long long width,
                             long long open_from, uf_rows *out)
{
    int rc = uf_aggregate_by_age_band_body(err, births, n, asof, width, open_from, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_AGGREGATE_LOOK_AGE_BY_AGE_BAND, "nsll", (size_t)n, asof, (long long)width, (long long)open_from);
    return rc;
}

/* ---- 度数分布 ---- */
static long long class_index(long long x, long long w, long long st, int right)
{
    long long q = x - st;
    if (right == 0) return uf_floor_div(q, w);
    return -uf_floor_div(-q, w) - 1;
}

static int uf_aggregate_bins_body(uf_err *err, char *const *values, size_t n, const char *spec, uf_rows *out)
{
    static const char *const known[] = {"width", "start", "right", NULL};
    static const char *const req[] = {"width", NULL};
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    long long *xs, wm, sm = 0, w, st, k0, k1, *ks, *cnt, right, k;
    int S, ws, ss = 0, sh;
    uf_spec *sp;
    size_t i;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    xs = uf_sc_parse_dlist(c, values, n, 0, &S);
    sp = uf_spec_parse(c, spec, known, req, NULL);
    wm = uf_sc_s_dec(c, sp, "width", &ws);
    if (uf_spec_has(sp, "start")) sm = uf_sc_s_dec(c, sp, "start", &ss);
    right = uf_spec_int(c, sp, "right", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 1, .has_def = 1, .def = 0});
    if (wm <= 0) uf_invalid_code(c, UF_AGGREGATE_E_BAD_CLASS_WIDTH, "width");
    uf_tb_init(&tb);
    if (n > 0) {
        sh = S > ws ? S : ws;
        if (ss > sh) sh = ss;
        uf_sc_realign(c, xs, n, S, sh);
        w = uf_sc_rescale(c, wm, ws, sh);
        st = uf_sc_rescale(c, sm, ss, sh);
        ks = (long long *)uf_alloc(c, n * sizeof *ks);
        k0 = k1 = 0;
        for (i = 0; i < n; i++) {
            ks[i] = class_index(xs[i], w, st, (int)right);
            if (i == 0 || ks[i] < k0) k0 = ks[i];
            if (i == 0 || ks[i] > k1) k1 = ks[i];
        }
        if (k1 - k0 + 1 > HIST_MAX) uf_range_code(c, UF_AGGREGATE_E_TOO_MANY_CLASSES);
        cnt = (long long *)uf_alloc(c, (size_t)(k1 - k0 + 1) * sizeof *cnt);
        for (i = 0; i < n; i++) cnt[ks[i] - k0]++;
        for (k = k0; k <= k1; k++) {
            long long lo = st + k * w;
            uf_tb_addv(c, &tb, uf_sc_fmt_ans(c, lo, sh), uf_sc_fmt_ans(c, lo + w, sh), uf_sprintf(c, "%lld", cnt[k - k0]), (const char *)NULL);
        }
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_aggregate_bins(uf_err *err, char *const *values, size_t n, const char *spec, uf_rows *out)
{
    int rc = uf_aggregate_bins_body(err, values, n, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_AGGREGATE_LOOK_HISTOGRAM_BINS, "ns", (size_t)n, spec);
    return rc;
}

static int uf_aggregate_class_of_body(uf_err *err, const char *value, const char *width, const char *start, long long right, uf_row *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    long long vm, wm, sm, x, w, st, k, lo;
    int vs, ws, ss, sh;
    char **cells;
    out->cells = NULL;
    out->n = 0;
    vm = uf_sc_parse_dec(c, value, &vs);
    wm = uf_sc_parse_dec(c, width, &ws);
    sm = uf_sc_parse_dec(c, start, &ss);
    if (right < 0 || right > 1) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
    if (wm <= 0) uf_invalid_code(c, UF_AGGREGATE_E_BAD_CLASS_WIDTH, NULL);
    sh = vs > ws ? vs : ws;
    if (ss > sh) sh = ss;
    x = uf_sc_rescale(c, vm, vs, sh);
    w = uf_sc_rescale(c, wm, ws, sh);
    st = uf_sc_rescale(c, sm, ss, sh);
    k = class_index(x, w, st, (int)right);
    lo = st + k * w;
    cells = (char **)uf_xalloc(c, 2 * sizeof *cells);
    cells[0] = uf_xstrdup(c, uf_sc_fmt_ans(c, lo, sh));
    cells[1] = uf_xstrdup(c, uf_sc_fmt_ans(c, lo + w, sh));
    out->cells = cells;
    out->n = 2;
    return UF_END(cx, err);
}

int uf_aggregate_class_of(uf_err *err, const char *value, const char *width, const char *start, long long right,
                          uf_row *out)
{
    int rc = uf_aggregate_class_of_body(err, value, width, start, right, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_AGGREGATE_LOOK_HISTOGRAM_CLASS_OF, "sssl", value, width, start, (long long)right);
    return rc;
}

/* ---- クロス集計・グループ ---- */
/* r[col] の値を最初に出た順（asc なら昇順）に並べた重複なしの一覧 */
static char **uniq_keys(uf_ctx *c, const uf_rows *t, size_t col, int asc, size_t *nk, uf_map *idx)
{
    size_t i, k = 0;
    char **keys = (char **)uf_alloc(c, (t->n ? t->n : 1) * sizeof *keys);
    uf_map *seen = uf_map_new(c);
    for (i = 0; i < t->n; i++) {
        const char *s = t->rows[i].cells[col];
        if (!uf_map_has(seen, s)) { uf_map_put(c, seen, s, NULL, NULL); keys[k++] = (char *)s; }
    }
    if (asc) qsort(keys, k, sizeof *keys, cmp_str);
    {
        size_t *iv = (size_t *)uf_alloc(c, (k ? k : 1) * sizeof *iv);
        for (i = 0; i < k; i++) { iv[i] = i; uf_map_put(c, idx, keys[i], &iv[i], NULL); }
    }
    *nk = k;
    return keys;
}

static int uf_aggregate_crosstab_body(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out)
{
    static const char *const known[] = {"agg", "order", "total", "label", NULL};
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_spec *sp = NULL;
    const char *agg, *order, *label, *v;
    long long total, *xs = NULL;
    int S = 0, is_sum, asc;
    size_t n = table->n, i, j, nr, nc;
    char **rkeys, **ckeys;
    uf_map *ridx, *cidx;
    uf_big **cell, **coltot, *grand;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_rows(c, n, 0);
    sp = uf_spec_parse(c, spec, known, NULL, NULL);
    agg = (v = uf_spec_get(sp, "agg")) ? v : "sum";
    order = (v = uf_spec_get(sp, "order")) ? v : "first";
    total = uf_spec_int(c, sp, "total", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 1, .has_def = 1, .def = 0});
    label = (v = uf_spec_get(sp, "label")) ? v : "合計";
    if (strcmp(agg, "sum") != 0 && strcmp(agg, "count") != 0) uf_invalid_code(c, UF_AGGREGATE_E_BAD_AGG, "agg");
    if (strcmp(order, "first") != 0 && strcmp(order, "asc") != 0) uf_invalid_code(c, UF_AGGREGATE_E_BAD_ORDER, "order");
    is_sum = strcmp(agg, "sum") == 0;
    asc = strcmp(order, "asc") == 0;
    for (i = 0; i < n; i++) if (table->rows[i].n < (is_sum ? 3u : 2u)) uf_invalid_code(c, UF_AGGREGATE_E_ROW_TOO_SHORT, NULL);
    if (is_sum) xs = col_dec(c, table, 2, &S);
    uf_tb_init(&tb);
    if (n > 0) {
        ridx = uf_map_new(c);
        cidx = uf_map_new(c);
        rkeys = uniq_keys(c, table, 0, asc, &nr, ridx);
        ckeys = uniq_keys(c, table, 1, asc, &nc, cidx);
        if ((long)nr * (long)nc > CELL_MAX) uf_range_code(c, UF_BIZCORE_E_TOO_MANY_ROWS);
        cell = (uf_big **)uf_alloc(c, nr * nc * sizeof *cell);
        for (i = 0; i < n; i++) {
            void *a, *b;
            size_t k;
            (void)uf_map_find(ridx, table->rows[i].cells[0], &a);
            (void)uf_map_find(cidx, table->rows[i].cells[1], &b);
            k = *(size_t *)a * nc + *(size_t *)b;
            if (!cell[k]) cell[k] = uf_big_from_ll(c, 0);
            cell[k] = uf_big_add(c, cell[k], uf_big_from_ll(c, is_sum ? xs[i] : 1));
        }
        {
            char **hd = (char **)uf_alloc(c, (nc + 2) * sizeof *hd);
            hd[0] = (char *)"";
            for (j = 0; j < nc; j++) hd[j + 1] = ckeys[j];
            if (total) hd[nc + 1] = (char *)label;
            uf_tb_add(c, &tb, hd, nc + 1 + (total ? 1 : 0));
        }
        coltot = (uf_big **)uf_alloc(c, nc * sizeof *coltot);
        for (j = 0; j < nc; j++) coltot[j] = uf_big_from_ll(c, 0);
        grand = uf_big_from_ll(c, 0);
#define FMT(b) (is_sum ? uf_sc_fmt_ans_big(c, (b), S) : uf_sprintf(c, "%lld", uf_big_to_ll(c, (b))))
        for (i = 0; i < nr; i++) {
            char **line = (char **)uf_alloc(c, (nc + 2) * sizeof *line);
            uf_big *rt = uf_big_from_ll(c, 0);
            line[0] = rkeys[i];
            for (j = 0; j < nc; j++) {
                uf_big *vv = cell[i * nc + j] ? cell[i * nc + j] : uf_big_from_ll(c, 0);
                line[j + 1] = FMT(vv);
                rt = uf_big_add(c, rt, vv);
                coltot[j] = uf_big_add(c, coltot[j], vv);
            }
            grand = uf_big_add(c, grand, rt);
            if (total) line[nc + 1] = FMT(rt);
            uf_tb_add(c, &tb, line, nc + 1 + (total ? 1 : 0));
        }
        if (total) {
            char **line = (char **)uf_alloc(c, (nc + 2) * sizeof *line);
            line[0] = (char *)label;
            for (j = 0; j < nc; j++) line[j + 1] = FMT(coltot[j]);
            line[nc + 1] = FMT(grand);
            uf_tb_add(c, &tb, line, nc + 2);
        }
#undef FMT
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_aggregate_crosstab(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out)
{
    int rc = uf_aggregate_crosstab_body(err, table, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_AGGREGATE_LOOK_CROSS_CROSSTAB, "ns", (table ? table->n : (size_t)0), spec);
    return rc;
}

static int uf_aggregate_group_by_body(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out)
{
    static const char *const known[] = {"order", "digits", "mode", NULL};
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_spec *sp;
    const char *order, *v;
    long long d, m, *xs;
    int S, asc;
    size_t n = table->n, i, nk;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_rows(c, n, 0);
    sp = uf_spec_parse(c, spec, known, NULL, NULL);
    order = (v = uf_spec_get(sp, "order")) ? v : "first";
    d = uf_spec_int(c, sp, "digits", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = UF_SC_DIG_FRAC, .has_def = 1, .def = 2});
    m = uf_spec_int(c, sp, "mode", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 3, .has_def = 1, .def = 1});
    if (strcmp(order, "first") != 0 && strcmp(order, "asc") != 0) uf_invalid_code(c, UF_AGGREGATE_E_BAD_ORDER, "order");
    asc = strcmp(order, "asc") == 0;
    xs = col_dec(c, table, 1, &S);
    uf_tb_init(&tb);
    if (n > 0) {
        uf_map *idx = uf_map_new(c);
        char **keys = uniq_keys(c, table, 0, asc, &nk, idx);
        long long *cnt = (long long *)uf_alloc(c, nk * sizeof *cnt), *mn = (long long *)uf_alloc(c, nk * sizeof *mn),
                  *mx = (long long *)uf_alloc(c, nk * sizeof *mx);
        uf_big **tot = (uf_big **)uf_alloc(c, nk * sizeof *tot);
        for (i = 0; i < nk; i++) tot[i] = uf_big_from_ll(c, 0);
        for (i = 0; i < n; i++) {
            void *a;
            size_t k;
            (void)uf_map_find(idx, table->rows[i].cells[0], &a);
            k = *(size_t *)a;
            if (cnt[k] == 0 || xs[i] < mn[k]) mn[k] = xs[i];
            if (cnt[k] == 0 || xs[i] > mx[k]) mx[k] = xs[i];
            cnt[k]++;
            tot[k] = uf_big_add(c, tot[k], uf_big_from_ll(c, xs[i]));
        }
        for (i = 0; i < nk; i++) {
            long long avg = uf_sc_scaled_div(c, tot[i], uf_big_from_ll(c, cnt[i]), S, (int)d, (int)m);
            uf_tb_addv(c, &tb, keys[i], uf_sprintf(c, "%lld", cnt[i]), uf_sc_fmt_ans_big(c, tot[i], S), uf_sc_fmt_dec(c, mn[i], S),
                       uf_sc_fmt_dec(c, mx[i], S), uf_sc_fmt_dec(c, avg, (int)d), (const char *)NULL);
        }
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_aggregate_group_by(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out)
{
    int rc = uf_aggregate_group_by_body(err, table, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_AGGREGATE_LOOK_GROUP_GROUP_BY, "ns", (table ? table->n : (size_t)0), spec);
    return rc;
}
