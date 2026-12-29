/* JP Hikari Kit 帳票の組み立て report（C 版）。手本は python/hikarikit/report/report.py。 */
#include "uf_report.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "uf_report_errors.h"
#include "uf_bizcore_errors.h"
#include "uf_com_errors.h"
#include "uf_look.h"
#include "uf_report_look.h"

#define KEY_MAX 8
#define PER_PAGE_MAX 1000

typedef struct { long long *v; size_t n; } cols_t;

/* `1,2,3`（1 始まりの列番号）。重複・0・形の誤りは !INVALID@what */
static cols_t cols_of(uf_ctx *c, const char *s, const char *what)
{
    cols_t r;
    const char *p = s;
    r.v = (long long *)uf_alloc(c, (strlen(s) / 2 + 2) * sizeof *r.v);
    r.n = 0;
    if (s[0] == '\0') return r;
    for (;;) {
        const char *q = strchr(p, ',');
        size_t len = q ? (size_t)(q - p) : strlen(p), i;
        long long v = 0;
        if (len == 0 || len > 4) uf_invalid_code(c, UF_REPORT_E_BAD_COLUMN_LIST, what);
        for (i = 0; i < len; i++) {
            if (p[i] < '0' || p[i] > '9') uf_invalid_code(c, UF_REPORT_E_BAD_COLUMN_LIST, what);
            v = v * 10 + (p[i] - '0');
        }
        if (v < 1) uf_invalid_code(c, UF_REPORT_E_BAD_COLUMN_LIST, what);
        for (i = 0; i < r.n; i++) if (r.v[i] == v) uf_invalid_code(c, UF_REPORT_E_BAD_COLUMN_LIST, what);
        r.v[r.n++] = v;
        if (!q) break;
        p = q + 1;
    }
    return r;
}

static int has_col(const cols_t *a, long long v)
{
    size_t i;
    for (i = 0; i < a->n; i++) if (a->v[i] == v) return 1;
    return 0;
}

/* 全部の行の列数が同じ（列数を返す） */
static size_t rect(uf_ctx *c, const uf_rows *rows)
{
    size_t i, w;
    if (rows->n == 0) return 0;
    w = rows->rows[0].n;
    for (i = 0; i < rows->n; i++) if (rows->rows[i].n != w) uf_invalid_code(c, UF_REPORT_E_RAGGED_ROWS, NULL);
    if (w < 1) uf_invalid_code(c, UF_REPORT_E_NO_COLUMNS, NULL);
    return w;
}

/* 各行の「ここで切れる」段 */
static int *levels(uf_ctx *c, const uf_rows *rows, const cols_t *keys)
{
    size_t i, j;
    int *lv = (int *)uf_alloc(c, (rows->n ? rows->n : 1) * sizeof *lv);
    for (i = 1; i < rows->n; i++) {
        for (j = 0; j < keys->n; j++) {
            size_t k = (size_t)keys->v[j] - 1;
            if (strcmp(rows->rows[i].cells[k], rows->rows[i - 1].cells[k]) != 0) { lv[i] = (int)j + 1; break; }
        }
    }
    return lv;
}

static void ll_list_out(uf_ctx *c, const long long *v, size_t n, long long **out, size_t *no)
{
    long long *o = (long long *)uf_xalloc(c, (n ? n : 1) * sizeof *o);
    if (n) memcpy(o, v, n * sizeof *o);
    *out = o;
    *no = n;
}

static const char *const BREAK_KNOWN[] = {"keys", "sum", "grand", "labelcol", "single", "detail", "g", "s1", "s2", "s3", "s4",
                                          "s5", "s6", "s7", "s8", NULL};

static int uf_report_insert_totals_body(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_spec *sp;
    cols_t keys, sums, lcs;
    long long grand, single, detail, labelcol = 0;
    const char *v, *glabel;
    size_t n_keys, w, i, j, lev, s;
    char *labels[KEY_MAX + 1];
    long long **sc_x;
    int *sc;
    int *lvl;
    uf_big ***acc;
    long long *cnt;
    uf_tb tb;
    size_t k2;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_rows(c, table->n, 0);
    sp = uf_spec_parse(c, spec, BREAK_KNOWN, NULL, NULL);
    keys = cols_of(c, (v = uf_spec_get(sp, "keys")) ? v : "", "keys");
    sums = cols_of(c, (v = uf_spec_get(sp, "sum")) ? v : "", "sum");
    grand = uf_spec_int(c, sp, "grand", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 1, .has_def = 1, .def = 1});
    single = uf_spec_int(c, sp, "single", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 1, .has_def = 1, .def = 1});
    detail = uf_spec_int(c, sp, "detail", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 1, .has_def = 1, .def = 1});
    if ((v = uf_spec_get(sp, "labelcol")) != NULL) {
        lcs = cols_of(c, v, "labelcol");
        if (lcs.n != 1) uf_invalid_code(c, UF_REPORT_E_BAD_LABEL_COLUMN, "labelcol");
        labelcol = lcs.v[0];
    }
    if (keys.n > KEY_MAX) uf_invalid_code(c, UF_REPORT_E_TOO_MANY_KEYS, "keys");
    for (i = 0; i < sums.n; i++) if (has_col(&keys, sums.v[i])) uf_invalid_code(c, UF_REPORT_E_SUM_KEY_OVERLAP, "sum");
    if (labelcol && (has_col(&keys, labelcol) || has_col(&sums, labelcol))) uf_invalid_code(c, UF_REPORT_E_BAD_LABEL_COLUMN, "labelcol");
    n_keys = keys.n;
    for (j = 1; j <= n_keys; j++) {
        char nm[8];
        sprintf(nm, "s%lu", (unsigned long)j);
        labels[j] = (char *)((v = uf_spec_get(sp, nm)) ? v : "小計");
    }
    glabel = (v = uf_spec_get(sp, "g")) ? v : "合計";
    for (i = 0; i < sp->n; i++) {
        const char *nm = sp->names[i];
        if (nm[0] == 's' && nm[1] >= '0' && nm[1] <= '9' && nm[2] == '\0' && (size_t)(nm[1] - '0') > n_keys) uf_invalid_code(c, UF_REPORT_E_BAD_LEVEL_LABEL, nm);
    }
    w = rect(c, table);
    for (i = 0; i < keys.n; i++) if ((size_t)keys.v[i] > w) uf_invalid_code(c, UF_REPORT_E_COLUMN_OUT_OF_TABLE, NULL);
    for (i = 0; i < sums.n; i++) if ((size_t)sums.v[i] > w) uf_invalid_code(c, UF_REPORT_E_COLUMN_OUT_OF_TABLE, NULL);
    if (labelcol && (size_t)labelcol > w) uf_invalid_code(c, UF_REPORT_E_COLUMN_OUT_OF_TABLE, NULL);
    if (table->n == 0) {
        uf_tb_init(&tb);
        uf_rows_out(c, &tb, out);
        return UF_END(cx, err);
    }
    sc_x = (long long **)uf_alloc(c, (sums.n ? sums.n : 1) * sizeof *sc_x);
    sc = (int *)uf_alloc(c, (sums.n ? sums.n : 1) * sizeof *sc);
    for (k2 = 0; k2 < sums.n; k2++) {
        long long *ms = (long long *)uf_alloc(c, table->n * sizeof *ms);
        int *scs = (int *)uf_alloc(c, table->n * sizeof *scs), S = 0;
        for (i = 0; i < table->n; i++) {
            ms[i] = uf_sc_parse_dec(c, table->rows[i].cells[sums.v[k2] - 1], &scs[i]);
            if (scs[i] > S) S = scs[i];
        }
        for (i = 0; i < table->n; i++) ms[i] = uf_sc_rescale(c, ms[i], scs[i], S);
        sc_x[k2] = ms;
        sc[k2] = S;
    }
    lvl = levels(c, table, &keys);
    acc = (uf_big ***)uf_alloc(c, (n_keys + 1) * sizeof *acc);
    cnt = (long long *)uf_alloc(c, (n_keys + 1) * sizeof *cnt);
    for (lev = 0; lev <= n_keys; lev++) {
        acc[lev] = (uf_big **)uf_alloc(c, (sums.n ? sums.n : 1) * sizeof **acc);
        for (k2 = 0; k2 < sums.n; k2++) acc[lev][k2] = uf_big_from_ll(c, 0);
    }
    uf_tb_init(&tb);
    /* 1 行の出力を作る */
#define TOTAL_ROW(level, ilast)                                                                                      \
    do {                                                                                                             \
        char **cells = (char **)uf_alloc(c, (w + 1) * sizeof *cells);                                                \
        size_t q;                                                                                                    \
        for (q = 0; q <= w; q++) cells[q] = (char *)"";                                                              \
        cells[0] = (level) >= 1 ? uf_sprintf(c, "S%lu", (unsigned long)(level)) : (char *)"G";                       \
        for (q = 0; q < (size_t)(level); q++) cells[keys.v[q]] = table->rows[ilast].cells[keys.v[q] - 1];            \
        for (q = 0; q < sums.n; q++) cells[sums.v[q]] = uf_sc_fmt_ans_big(c, acc[level][q], sc[q]);                  \
        if (labelcol) cells[labelcol] = (level) >= 1 ? labels[level] : (char *)glabel;                               \
        uf_tb_add(c, &tb, cells, w + 1);                                                                             \
    } while (0)
    for (i = 0; i < table->n; i++) {
        if (i > 0 && lvl[i] > 0) {
            for (lev = n_keys; lev >= (size_t)lvl[i]; lev--) {
                if (cnt[lev] >= 2 || single == 1) TOTAL_ROW(lev, i - 1);
                for (k2 = 0; k2 < sums.n; k2++) acc[lev][k2] = uf_big_from_ll(c, 0);
                cnt[lev] = 0;
            }
        }
        if (detail == 1) {
            char **cells = (char **)uf_alloc(c, (w + 1) * sizeof *cells);
            cells[0] = (char *)"D";
            for (j = 0; j < w; j++) cells[j + 1] = table->rows[i].cells[j];
            uf_tb_add(c, &tb, cells, w + 1);
        }
        for (lev = 0; lev <= n_keys; lev++) {
            for (k2 = 0; k2 < sums.n; k2++) acc[lev][k2] = uf_big_add(c, acc[lev][k2], uf_big_from_ll(c, sc_x[k2][i]));
            cnt[lev]++;
        }
    }
    for (lev = n_keys; lev >= 1; lev--) {
        if (cnt[lev] >= 2 || single == 1) TOTAL_ROW(lev, table->n - 1);
        for (k2 = 0; k2 < sums.n; k2++) acc[lev][k2] = uf_big_from_ll(c, 0);
        cnt[lev] = 0;
    }
    if (grand == 1) TOTAL_ROW((size_t)0, table->n - 1);
    (void)s;
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_report_insert_totals(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out)
{
    int rc = uf_report_insert_totals_body(err, table, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_REPORT_LOOK_BREAK_INSERT_TOTALS, "ns", (table ? table->n : (size_t)0), spec);
    return rc;
}

static int uf_report_break_levels_body(uf_err *err, const uf_rows *table, const char *keys, long long **out, size_t *n)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cols_t ks;
    size_t w, i;
    int *lv;
    long long *r;
    *out = NULL;
    *n = 0;
    uf_sc_need_rows(c, table->n, 0);
    ks = cols_of(c, keys, "keys");
    if (ks.n > KEY_MAX) uf_invalid_code(c, UF_REPORT_E_TOO_MANY_KEYS, "keys");
    w = rect(c, table);
    for (i = 0; i < ks.n; i++) if ((size_t)ks.v[i] > w) uf_invalid_code(c, UF_REPORT_E_COLUMN_OUT_OF_TABLE, NULL);
    lv = levels(c, table, &ks);
    r = (long long *)uf_alloc(c, (table->n ? table->n : 1) * sizeof *r);
    for (i = 0; i < table->n; i++) r[i] = lv[i];
    ll_list_out(c, r, table->n, out, n);
    return UF_END(cx, err);
}

int uf_report_break_levels(uf_err *err, const uf_rows *table, const char *keys, long long **out, size_t *n)
{
    int rc = uf_report_break_levels_body(err, table, keys, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_REPORT_LOOK_BREAK_BREAK_LEVELS, "ns", (table ? table->n : (size_t)0), keys);
    return rc;
}

static int uf_report_running_total_body(uf_err *err, const uf_rows *table, const char *spec, uf_row *out)
{
    static const char *const known[] = {"keys", "sum", NULL};
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_spec *sp;
    cols_t keys, sc;
    const char *v;
    size_t w, i, n = table->n;
    long long *ms, *xs, t = 0;
    int *scs, S = 0, *lv;
    char **cells;
    out->cells = NULL;
    out->n = 0;
    uf_sc_need_rows(c, n, 0);
    sp = uf_spec_parse(c, spec, known, NULL, NULL);
    keys = cols_of(c, (v = uf_spec_get(sp, "keys")) ? v : "", "keys");
    sc = cols_of(c, (v = uf_spec_get(sp, "sum")) ? v : "", "sum");
    if (sc.n != 1) uf_invalid_code(c, UF_REPORT_E_BAD_SUM_COUNT, "sum");
    if (keys.n > KEY_MAX) uf_invalid_code(c, UF_REPORT_E_TOO_MANY_KEYS, "keys");
    w = rect(c, table);
    for (i = 0; i < keys.n; i++) if ((size_t)keys.v[i] > w) uf_invalid_code(c, UF_REPORT_E_COLUMN_OUT_OF_TABLE, NULL);
    if ((size_t)sc.v[0] > w) uf_invalid_code(c, UF_REPORT_E_COLUMN_OUT_OF_TABLE, NULL);
    ms = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *ms);
    scs = (int *)uf_alloc(c, (n ? n : 1) * sizeof *scs);
    for (i = 0; i < n; i++) {
        ms[i] = uf_sc_parse_dec(c, table->rows[i].cells[sc.v[0] - 1], &scs[i]);
        if (scs[i] > S) S = scs[i];
    }
    xs = ms;
    for (i = 0; i < n; i++) xs[i] = uf_sc_rescale(c, ms[i], scs[i], S);
    lv = levels(c, table, &keys);
    cells = (char **)uf_xalloc(c, (n ? n : 1) * sizeof *cells);
    for (i = 0; i < n; i++) {
        if (lv[i] > 0) t = 0;
        if ((xs[i] > 0 && t > UF_I64_MAX - xs[i]) || (xs[i] < 0 && t < -UF_I64_MAX - xs[i])) uf_range_code(c, UF_BIZCORE_E_INT64_OVERFLOW);
        t += xs[i];
        cells[i] = uf_xstrdup(c, uf_sc_fmt_ans(c, t, S));
    }
    out->cells = cells;
    out->n = n;
    return UF_END(cx, err);
}

int uf_report_running_total(uf_err *err, const uf_rows *table, const char *spec, uf_row *out)
{
    int rc = uf_report_running_total_body(err, table, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_REPORT_LOOK_BREAK_RUNNING_TOTAL, "ns", (table ? table->n : (size_t)0), spec);
    return rc;
}

static void need_kinds(uf_ctx *c, char *const *ks, size_t n)
{
    size_t i;
    for (i = 0; i < n; i++) {
        const char *k = ks[i];
        int ok = strcmp(k, "D") == 0 || strcmp(k, "G") == 0 || (k[0] == 'S' && k[1] >= '1' && k[1] <= '8' && k[2] == '\0');
        if (!ok) uf_invalid_code(c, UF_REPORT_E_BAD_ROW_KIND, NULL);
    }
}

static long long per_page_of(uf_ctx *c, long long v)
{
    if (v < 1) uf_invalid_code(c, UF_REPORT_E_PER_PAGE_TOO_SMALL, NULL);
    if (v > PER_PAGE_MAX) uf_range_code(c, UF_REPORT_E_PER_PAGE_TOO_LARGE);
    return v;
}

/* 各ページの先頭の行（0 始まり）。返す個数は *ns */
static size_t *page_starts(uf_ctx *c, char *const *kinds, size_t n, long long per_page, const uf_spec *sp, size_t *ns)
{
    long long head = uf_spec_int(c, sp, "head", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = PER_PAGE_MAX, .has_def = 1, .def = 0});
    long long keep = uf_spec_int(c, sp, "keep", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 1, .has_def = 1, .def = 1});
    long long newpage = uf_spec_int(c, sp, "newpage", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = KEY_MAX, .has_def = 1, .def = 0});
    long long cap = per_page - head;
    size_t *starts = (size_t *)uf_alloc(c, (n + 1) * sizeof *starts);
    size_t page_start = 0, i;
    int forced = 0;
    if (cap < 1) uf_invalid_code(c, UF_REPORT_E_HEAD_TOO_LARGE, "head");
    *ns = 0;
    if (n == 0) return starts;
    starts[(*ns)++] = 0;
    for (i = 0; i < n; i++) {
        if (i > page_start) {
            long long cnt = (long long)(i - page_start);
            int newp = 0;
            size_t j = i;
            if (forced) newp = 1;
            else if (cnt >= cap) {
                newp = 1;
                if (keep == 1 && strcmp(kinds[i], "D") != 0) {
                    size_t t = i;
                    while (t > page_start + 1 && strcmp(kinds[t], "D") != 0) t--;
                    if (strcmp(kinds[t], "D") == 0) j = t;
                }
            }
            if (newp) { starts[(*ns)++] = j; page_start = j; }
        }
        forced = newpage > 0 && kinds[i][0] == 'S' && (kinds[i][1] - '0') <= newpage;
    }
    return starts;
}

static const char *const PAGE_KNOWN[] = {"head", "keep", "newpage", NULL};

static int uf_report_page_breaks_body(uf_err *err, char *const *kinds, size_t nk, long long per_page, const char *spec, long long **out, size_t *n)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_spec *sp;
    size_t *st, ns, i;
    long long *r;
    *out = NULL;
    *n = 0;
    uf_sc_need_list(c, nk, 0);
    need_kinds(c, kinds, nk);
    per_page = per_page_of(c, per_page);
    sp = uf_spec_parse(c, spec, PAGE_KNOWN, NULL, NULL);
    st = page_starts(c, kinds, nk, per_page, sp, &ns);
    r = (long long *)uf_alloc(c, (ns ? ns : 1) * sizeof *r);
    for (i = 0; i < ns; i++) r[i] = (long long)st[i] + 1;
    ll_list_out(c, r, ns, out, n);
    return UF_END(cx, err);
}

int uf_report_page_breaks(uf_err *err, char *const *kinds, size_t nk, long long per_page, const char *spec,
                          long long **out, size_t *n)
{
    int rc = uf_report_page_breaks_body(err, kinds, nk, per_page, spec, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_REPORT_LOOK_PAGE_BREAKS, "nls", (size_t)nk, (long long)per_page, spec);
    return rc;
}

static int uf_report_page_numbers_body(uf_err *err, char *const *kinds, size_t nk, long long per_page, const char *spec, long long **out, size_t *n)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_spec *sp;
    size_t *st, ns, i, nxt = 0;
    long long *r, pg = 0;
    *out = NULL;
    *n = 0;
    uf_sc_need_list(c, nk, 0);
    need_kinds(c, kinds, nk);
    per_page = per_page_of(c, per_page);
    sp = uf_spec_parse(c, spec, PAGE_KNOWN, NULL, NULL);
    st = page_starts(c, kinds, nk, per_page, sp, &ns);
    r = (long long *)uf_alloc(c, (nk ? nk : 1) * sizeof *r);
    for (i = 0; i < nk; i++) {
        while (nxt < ns && st[nxt] <= i) { pg++; nxt++; }
        r[i] = pg;
    }
    ll_list_out(c, r, nk, out, n);
    return UF_END(cx, err);
}

int uf_report_page_numbers(uf_err *err, char *const *kinds, size_t nk, long long per_page, const char *spec,
                           long long **out, size_t *n)
{
    int rc = uf_report_page_numbers_body(err, kinds, nk, per_page, spec, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_REPORT_LOOK_PAGE_NUMBERS, "nls", (size_t)nk, (long long)per_page, spec);
    return rc;
}

static int uf_report_page_carry_body(uf_err *err, char *const *amounts, size_t na, const long long *pages, size_t np, uf_rows *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    long long *ms, *sc, S = 0, npage;
    int *scs, *has;
    uf_big **tot, *cin;
    size_t i, p;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_list(c, na, 0);
    uf_sc_need_list(c, np, 0);
    if (na != np) uf_invalid_code(c, UF_REPORT_E_COUNT_MISMATCH, NULL);
    uf_tb_init(&tb);
    if (np > 0) {
        if (pages[0] != 1) uf_invalid_code(c, UF_REPORT_E_BAD_PAGE_NUMBERS, NULL);
        for (i = 1; i < np; i++) if (pages[i] - pages[i - 1] != 0 && pages[i] - pages[i - 1] != 1) uf_invalid_code(c, UF_REPORT_E_BAD_PAGE_NUMBERS, NULL);
        ms = (long long *)uf_alloc(c, na * sizeof *ms);
        sc = (long long *)uf_alloc(c, na * sizeof *sc);
        scs = (int *)uf_alloc(c, na * sizeof *scs);
        has = (int *)uf_alloc(c, na * sizeof *has);
        for (i = 0; i < na; i++) {
            if (amounts[i][0] != '\0') {
                has[i] = 1;
                ms[i] = uf_sc_parse_dec(c, amounts[i], &scs[i]);
                if (scs[i] > S) S = scs[i];
            }
        }
        for (i = 0; i < na; i++) sc[i] = has[i] ? uf_sc_rescale(c, ms[i], scs[i], (int)S) : 0;
        npage = pages[np - 1];
        tot = (uf_big **)uf_alloc(c, ((size_t)npage + 1) * sizeof *tot);
        for (p = 0; p <= (size_t)npage; p++) tot[p] = uf_big_from_ll(c, 0);
        for (i = 0; i < np; i++) tot[pages[i]] = uf_big_add(c, tot[pages[i]], uf_big_from_ll(c, sc[i]));
        cin = uf_big_from_ll(c, 0);
        for (p = 1; p <= (size_t)npage; p++) {
            uf_big *cout = uf_big_add(c, cin, tot[p]);
            uf_tb_addv(c, &tb, uf_sprintf(c, "%lu", (unsigned long)p), uf_sc_fmt_ans_big(c, cin, (int)S),
                       uf_sc_fmt_ans_big(c, tot[p], (int)S), uf_sc_fmt_ans_big(c, cout, (int)S), (const char *)NULL);
            cin = cout;
        }
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_report_page_carry(uf_err *err, char *const *amounts, size_t na, const long long *pages, size_t np,
                         uf_rows *out)
{
    int rc = uf_report_page_carry_body(err, amounts, na, pages, np, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_REPORT_LOOK_PAGE_CARRY, "nn", (size_t)na, (size_t)np);
    return rc;
}

static int uf_report_blank_repeats_body(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out)
{
    static const char *const known[] = {"cols", "mode", "starts", NULL};
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_spec *sp;
    cols_t cols, st;
    long long mode;
    const char *v;
    size_t w, i, j, k;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_rows(c, table->n, 0);
    sp = uf_spec_parse(c, spec, known, NULL, NULL);
    cols = cols_of(c, (v = uf_spec_get(sp, "cols")) ? v : "", "cols");
    mode = uf_spec_int(c, sp, "mode", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 1, .has_def = 1, .def = 0});
    st = cols_of(c, (v = uf_spec_get(sp, "starts")) ? v : "", "starts");
    w = rect(c, table);
    for (i = 0; i < cols.n; i++) if ((size_t)cols.v[i] > w) uf_invalid_code(c, UF_REPORT_E_COLUMN_OUT_OF_TABLE, NULL);
    uf_tb_init(&tb);
    for (i = 0; i < table->n; i++) {
        char **cells = (char **)uf_alloc(c, (w ? w : 1) * sizeof *cells);
        for (j = 0; j < w; j++) cells[j] = table->rows[i].cells[j];
        if (i > 0 && !has_col(&st, (long long)i + 1)) {
            int same = 1;
            for (k = 0; k < cols.n; k++) {
                size_t cc = (size_t)cols.v[k] - 1;
                int eq = strcmp(table->rows[i].cells[cc], table->rows[i - 1].cells[cc]) == 0;
                if (mode == 0) {
                    same = same && eq;
                    if (same) cells[cc] = (char *)"";
                } else if (eq) cells[cc] = (char *)"";
            }
        }
        uf_tb_add(c, &tb, cells, w);
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_report_blank_repeats(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out)
{
    int rc = uf_report_blank_repeats_body(err, table, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_REPORT_LOOK_FORMAT_BLANK_REPEATS, "ns", (table ? table->n : (size_t)0), spec);
    return rc;
}

static int cp_width(uf_ctx *c, unsigned o)
{
    if (o < 0x20 || o == 0x7F) uf_invalid_code(c, UF_REPORT_E_CONTROL_CHAR, NULL);
    if ((o >= 0x20 && o <= 0x7E) || (o >= 0xFF61 && o <= 0xFF9F)) return 1;
    return 2;
}

static long long text_width(uf_ctx *c, const char *s)
{
    long long w = 0;
    while (*s) w += cp_width(c, uf_utf8_next(&s));
    return w;
}

static int uf_report_display_width_body(uf_err *err, const char *text, long long *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    *out = text_width(c, text);
    return UF_END(cx, err);
}

int uf_report_display_width(uf_err *err, const char *text, long long *out)
{
    int rc = uf_report_display_width_body(err, text, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_REPORT_LOOK_FORMAT_DISPLAY_WIDTH, "s", text);
    return rc;
}

static void need_range(uf_ctx *c, long long v, long long lo, long long hi, const char *code)
{
    if (v < lo || v > hi) uf_invalid_code(c, code, NULL);
}

static int uf_report_fit_body(uf_err *err, const char *text, long long width, long long align, long long overflow, char **out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    long long tw, extra, left;
    uf_sb sb;
    *out = NULL;
    need_range(c, width, 0, 1000, UF_REPORT_E_BAD_WIDTH);
    need_range(c, align, 0, 2, UF_COM_E_BAD_ENUM);
    need_range(c, overflow, 0, 1, UF_COM_E_BAD_ENUM);
    tw = text_width(c, text);
    uf_sb_init(c, &sb);
    if (tw > width) {
        const char *p = text;
        long long acc = 0;
        if (overflow == 0) uf_range_code(c, UF_REPORT_E_TEXT_TOO_WIDE);
        for (;;) {
            const char *q = p;
            unsigned cp;
            int cw;
            if (!*p) break;
            cp = uf_utf8_next(&q);
            cw = cp_width(c, cp);
            if (acc + cw > width) break;
            uf_sb_putn(c, &sb, p, (size_t)(q - p));
            acc += cw;
            p = q;
        }
        tw = acc;
    } else {
        uf_sb_put(c, &sb, text);
    }
    extra = width - tw;
    {
        const char *body = uf_sb_str(c, &sb);
        uf_sb o2;
        long long i;
        uf_sb_init(c, &o2);
        left = align == 0 ? 0 : align == 1 ? extra : extra / 2;
        for (i = 0; i < left; i++) uf_sb_putc(c, &o2, ' ');
        uf_sb_put(c, &o2, body);
        for (i = 0; i < extra - left; i++) uf_sb_putc(c, &o2, ' ');
        *out = uf_xstrdup(c, uf_sb_str(c, &o2));
    }
    return UF_END(cx, err);
}

int uf_report_fit(uf_err *err, const char *text, long long width, long long align, long long overflow, char **out)
{
    int rc = uf_report_fit_body(err, text, width, align, overflow, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_REPORT_LOOK_FORMAT_FIT, "slll", text, (long long)width, (long long)align, (long long)overflow);
    return rc;
}

static int uf_report_amount_body(uf_err *err, const char *value, long long width, long long neg_style, int comma, int fullwidth, char **out)
{
    static const char *const FW[] = {"０", "１", "２", "３", "４", "５", "６", "７", "８", "９"};
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    int sc;
    long long m, tw, k, i;
    char *body, *dot;
    uf_sb sb, o2;
    const char *s;
    *out = NULL;
    m = uf_sc_parse_dec(c, value, &sc);
    need_range(c, width, 0, 1000, UF_REPORT_E_BAD_WIDTH);
    need_range(c, neg_style, 0, 4, UF_COM_E_BAD_ENUM);
    body = uf_sc_fmt_dec(c, m < 0 ? -m : m, sc);
    dot = strchr(body, '.');
    uf_sb_init(c, &sb);
    {
        size_t ipn = dot ? (size_t)(dot - body) : strlen(body), j;
        for (j = 0; j < ipn; j++) {
            if (comma && j > 0 && (ipn - j) % 3 == 0) uf_sb_putc(c, &sb, ',');
            uf_sb_putc(c, &sb, body[j]);
        }
        if (dot) uf_sb_put(c, &sb, dot);
    }
    s = uf_sb_str(c, &sb);
    if (fullwidth) {
        uf_sb f;
        const char *p;
        uf_sb_init(c, &f);
        for (p = s; *p; p++) {
            if (*p == ',') uf_sb_put(c, &f, "，");
            else if (*p == '.') uf_sb_put(c, &f, "．");
            else uf_sb_put(c, &f, FW[*p - '0']);
        }
        s = uf_sb_str(c, &f);
    }
    if (m < 0) {
        if (neg_style == 0) s = uf_sprintf(c, "%s%s", fullwidth ? "－" : "-", s);
        else if (neg_style == 1) s = uf_sprintf(c, "▲%s", s);
        else if (neg_style == 2) s = uf_sprintf(c, "△%s", s);
        else if (neg_style == 3) s = fullwidth ? uf_sprintf(c, "（%s）", s) : uf_sprintf(c, "(%s)", s);
        else s = uf_sprintf(c, "%s%s", s, fullwidth ? "－" : "-");
    }
    tw = text_width(c, s);
    if (tw > width && width > 0) uf_range_code(c, UF_REPORT_E_TEXT_TOO_WIDE);
    uf_sb_init(c, &o2);
    if (width > 0) {
        long long unit = fullwidth ? 2 : 1;
        k = (width - tw) / unit;
        if ((width - tw) % unit) uf_sb_putc(c, &o2, ' ');
        for (i = 0; i < k; i++) uf_sb_put(c, &o2, fullwidth ? "　" : " ");
    }
    uf_sb_put(c, &o2, s);
    *out = uf_xstrdup(c, uf_sb_str(c, &o2));
    return UF_END(cx, err);
}

int uf_report_amount(uf_err *err, const char *value, long long width, long long neg_style, int comma, int fullwidth,
                     char **out)
{
    int rc = uf_report_amount_body(err, value, width, neg_style, comma, fullwidth, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_REPORT_LOOK_FORMAT_AMOUNT, "sllBB", value, (long long)width, (long long)neg_style, (int)comma, (int)fullwidth);
    return rc;
}
