/*
 * JP Hikari Kit 会社のカレンダー・祝日の一覧モジュール（C 版） 実装
 * 仕様は uf_dates_calendar.h と 説明書_日付の拡充モジュール.md を参照。手本は Python 版 python/hikarikit/dates_calendar/。
 */
#include "uf_dates_calendar.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "uf_com_errors.h"
#include "uf_error.h"
#include "uf_dates_calendar_errors.h"
#include "uf_date_errors.h"
#include "uf_dates_calc_errors.h"
#include "uf_look.h"
#include "uf_dates_calendar_look.h"

typedef long long ll;

#define MIN_ORD UF_CALC_MIN_ORD
#define MAX_ORD UF_CALC_MAX_ORD
#define HOL_MIN 1955
#define HOL_MAX 2099

static const char *const CAL_WD[7] = {"mon", "tue", "wed", "thu", "fri", "sat", "sun"};
static const char *const CAL_NAMES[7] = {"base", "weekly", "nth", "yearly", "holiday", "dates", "work"};
static const char *const CAL_BASES[4] = {"none", "std", "bank", "gov"};

typedef struct { int n, w; } nth_t;
typedef struct { int m1, d1, m2, d2; } yr_t;
typedef struct { long a, b; } rng_t;

/* 読み込んだカレンダーの定義 */
typedef struct uf_cal_def {
    int base;               /* 0 none 1 std 2 bank 3 gov */
    int holiday;            /* 0 none 1 jp */
    unsigned seen;          /* 現れた名前（CAL_NAMES の位置のビット） */
    unsigned weekly;        /* ISO の曜日 w のビット (1 << (w - 1)) */
    nth_t *nth; size_t nnth;
    yr_t *yearly; size_t nyearly;
    rng_t *dates; size_t ndates;
    rng_t *work; size_t nwork;
    int uses_holiday;
    char *text;
} cal_t;

static void cal_free(cal_t *c)
{
    free(c->nth);
    free(c->yearly);
    free(c->dates);
    free(c->work);
    free(c->text);
    memset(c, 0, sizeof *c);
}

static void err_clear(uf_cal_err *e)
{
    if (e) { e->has_where = 0; e->where[0] = '\0'; }
}

/* 場所つきの INVALID。idx が 0 以下なら名前だけ */
static int bad(uf_cal_err *e, const char *name, int idx, const char *code)
{
    if (e) {
        e->has_where = 1;
        if (idx > 0) snprintf(e->where, sizeof e->where, "%.100s:%d", name, idx);
        else snprintf(e->where, sizeof e->where, "%.120s", name);
    }
    return uf_fail(UF_ERR_INVALID, code);
}

/* 配列に 1 つ足す（失敗は 0） */
static int push(void **arr, size_t *n, size_t esz, const void *item)
{
    void *np = realloc(*arr, (*n + 1) * esz);
    if (!np) return 0;
    *arr = np;
    memcpy((char *)np + *n * esz, item, esz);
    (*n)++;
    return 1;
}

static int cmp_nth(const void *x, const void *y)
{
    const nth_t *a = (const nth_t *)x, *b = (const nth_t *)y;
    if (a->w != b->w) return a->w < b->w ? -1 : 1;
    return a->n < b->n ? -1 : a->n > b->n ? 1 : 0;
}

static int cmp_yr(const void *x, const void *y)
{
    const yr_t *a = (const yr_t *)x, *b = (const yr_t *)y;
    int ka = a->m1 * 100 + a->d1, kb = b->m1 * 100 + b->d1;
    if (ka != kb) return ka < kb ? -1 : 1;
    ka = a->m2 * 100 + a->d2;
    kb = b->m2 * 100 + b->d2;
    return ka < kb ? -1 : ka > kb ? 1 : 0;
}

static int cmp_rng(const void *x, const void *y)
{
    const rng_t *a = (const rng_t *)x, *b = (const rng_t *)y;
    if (a->a != b->a) return a->a < b->a ? -1 : 1;
    return a->b < b->b ? -1 : a->b > b->b ? 1 : 0;
}

/* 並べて重複を取る */
static void sort_uniq(void *arr, size_t *n, size_t esz, int (*cmp)(const void *, const void *))
{
    size_t i, w = 0;
    char *p = (char *)arr;
    if (*n == 0) return;
    qsort(arr, *n, esz, cmp);
    for (i = 1; i < *n; i++) {
        if (cmp(p + w * esz, p + i * esz) != 0) {
            w++;
            if (w != i) memcpy(p + w * esz, p + i * esz, esz);
        }
    }
    *n = w + 1;
}

static int all_digits(const char *s, size_t n)
{
    size_t i;
    for (i = 0; i < n; i++) if (s[i] < '0' || s[i] > '9') return 0;
    return n > 0;
}

static int parse_md(const char *t, const char *name, int idx, uf_cal_err *e, int *m, int *d)
{
    if (strlen(t) != 5 || t[2] != '-' || !all_digits(t, 2) || !all_digits(t + 3, 2)) return bad(e, name, idx, UF_DATES_CALENDAR_E_BAD_YEARLY_ITEM);
    *m = (t[0] - '0') * 10 + (t[1] - '0');
    *d = (t[3] - '0') * 10 + (t[4] - '0');
    if (*m < 1 || *m > 12 || *d < 1 || *d > uf_calc_dim(2000, *m)) return bad(e, name, idx, UF_DATES_CALENDAR_E_BAD_YEARLY_ITEM);   /* 2/29 は書いてよい */
    return UF_OK;
}

static int parse_date_item(char *t, const char *name, int idx, uf_cal_err *e, rng_t *r)
{
    char *dd = strstr(t, "..");
    long a, b;
    if (dd) {
        *dd = '\0';
        if (strstr(dd + 2, "..")) return bad(e, name, idx, UF_DATES_CALENDAR_E_BAD_DATE_ITEM);       /* 3 つ以上に分かれる */
    }
    if (uf_calc_parse_iso(t, &a) != 0) return bad(e, name, idx, UF_DATES_CALENDAR_E_BAD_DATE_ITEM);
    if (dd) { if (uf_calc_parse_iso(dd + 2, &b) != 0) return bad(e, name, idx, UF_DATES_CALENDAR_E_BAD_DATE_ITEM); } else b = a;
    if (a > b) return bad(e, name, idx, UF_DATES_CALENDAR_E_BAD_DATE_ITEM);
    r->a = a;
    r->b = b;
    return UF_OK;
}

typedef struct { char *p; size_t n, cap; int oom; } sb;

static void sb_s(sb *b, const char *s)
{
    size_t n = strlen(s);
    if (b->oom) return;
    if (b->n + n + 1 > b->cap) {
        size_t nc = b->cap ? b->cap : 64;
        char *np;
        while (nc < b->n + n + 1) nc *= 2;
        np = (char *)realloc(b->p, nc);
        if (!np) { b->oom = 1; return; }
        b->p = np;
        b->cap = nc;
    }
    memcpy(b->p + b->n, s, n + 1);
    b->n += n;
}

static void fmt_md(char *t, int m, int d) { sprintf(t, "%02d-%02d", m, d); }

/* 定義を読む。誤りは INVALID（場所は e）。成功したら cal_free で解放する */
static int cal_parse(const char *text, cal_t *c, uf_cal_err *e)
{
    size_t len = strlen(text), i, w = 0;
    char *s, *seg;
    int rc = UF_OK;
    sb out;

    err_clear(e);
    memset(c, 0, sizeof *c);
    s = (char *)malloc(len + 1);
    if (!s) return uf_fail(UF_ERR_NOMEM, NULL);
    for (i = 0; i < len; i++) {      /* 空白（半角・タブ・改行・全角空白）を取り除く */
        unsigned char ch = (unsigned char)text[i];
        if (ch == ' ' || ch == '\t' || ch == '\r' || ch == '\n') continue;
        if (ch == 0xE3 && i + 2 < len && (unsigned char)text[i + 1] == 0x80 && (unsigned char)text[i + 2] == 0x80) { i += 2; continue; }
        s[w++] = (char)ch;
    }
    s[w] = '\0';

    seg = s;
    for (;;) {
        char *semi = strchr(seg, ';');
        char *eq, *value, *p;
        int k, idx;
        if (semi) *semi = '\0';
        if (*seg != '\0') {
            eq = strchr(seg, '=');
            if (eq) { *eq = '\0'; value = eq + 1; } else value = seg + strlen(seg);
            for (k = 0; k < 7; k++) if (strcmp(seg, CAL_NAMES[k]) == 0) break;
            if (k == 7) { rc = bad(e, seg, 0, UF_DATES_CALENDAR_E_UNKNOWN_OR_DUPLICATE_NAME); goto fail; }
            if (c->seen & (1u << k)) { rc = bad(e, seg, 0, UF_DATES_CALENDAR_E_UNKNOWN_OR_DUPLICATE_NAME); goto fail; }
            c->seen |= 1u << k;
            if (!eq) { rc = bad(e, seg, 0, UF_DATES_CALENDAR_E_MISSING_EQUALS); goto fail; }
            if (k == 0) {
                int b;
                for (b = 0; b < 4; b++) if (strcmp(value, CAL_BASES[b]) == 0) break;
                if (b == 4) { rc = bad(e, seg, 0, UF_DATES_CALENDAR_E_BAD_BASE_OR_HOLIDAY); goto fail; }
                c->base = b;
            } else if (k == 4) {
                if (strcmp(value, "jp") == 0) c->holiday = 1;
                else if (strcmp(value, "none") == 0) c->holiday = 0;
                else { rc = bad(e, seg, 0, UF_DATES_CALENDAR_E_BAD_BASE_OR_HOLIDAY); goto fail; }
            } else if (*value != '\0') {
                p = value;
                idx = 0;
                for (;;) {
                    char *comma = strchr(p, ',');
                    if (comma) *comma = '\0';
                    idx++;
                    if (k == 1) {
                        int q;
                        for (q = 0; q < 7; q++) if (strcmp(p, CAL_WD[q]) == 0) break;
                        if (q == 7) { rc = bad(e, "weekly", idx, UF_DATES_CALENDAR_E_BAD_WEEKLY_OR_NTH); goto fail; }
                        c->weekly |= 1u << q;
                    } else if (k == 2) {
                        size_t tl = strlen(p);
                        const char *wd = tl >= 3 ? p + tl - 3 : p;
                        size_t hl = tl >= 3 ? tl - 3 : 0;
                        int q, nn = 0, okh = 0;
                        static const char *const HEADS[10] = {"1", "2", "3", "4", "5", "-1", "-2", "-3", "-4", "-5"};
                        nth_t it;
                        for (q = 0; q < 7; q++) if (strcmp(wd, CAL_WD[q]) == 0) break;
                        for (nn = 0; nn < 10; nn++) if (strlen(HEADS[nn]) == hl && strncmp(p, HEADS[nn], hl) == 0) { okh = 1; break; }
                        if (q == 7 || !okh) { rc = bad(e, "nth", idx, UF_DATES_CALENDAR_E_BAD_WEEKLY_OR_NTH); goto fail; }
                        it.n = nn < 5 ? nn + 1 : -(nn - 4);
                        it.w = q + 1;
                        if (!push((void **)&c->nth, &c->nnth, sizeof it, &it)) { rc = uf_fail(UF_ERR_NOMEM, NULL); goto fail; }
                    } else if (k == 3) {
                        yr_t it;
                        char *dd = strstr(p, "..");
                        if (dd) {
                            *dd = '\0';
                            if (strstr(dd + 2, "..")) { rc = bad(e, "yearly", idx, UF_DATES_CALENDAR_E_BAD_YEARLY_ITEM); goto fail; }
                        }
                        if ((rc = parse_md(p, "yearly", idx, e, &it.m1, &it.d1)) != 0) goto fail;
                        if (dd) { if ((rc = parse_md(dd + 2, "yearly", idx, e, &it.m2, &it.d2)) != 0) goto fail; }
                        else { it.m2 = it.m1; it.d2 = it.d1; }
                        if (!push((void **)&c->yearly, &c->nyearly, sizeof it, &it)) { rc = uf_fail(UF_ERR_NOMEM, NULL); goto fail; }
                    } else {                /* dates / work */
                        rng_t it;
                        if ((rc = parse_date_item(p, CAL_NAMES[k], idx, e, &it)) != 0) goto fail;
                        if (k == 5) { if (!push((void **)&c->dates, &c->ndates, sizeof it, &it)) { rc = uf_fail(UF_ERR_NOMEM, NULL); goto fail; } }
                        else if (!push((void **)&c->work, &c->nwork, sizeof it, &it)) { rc = uf_fail(UF_ERR_NOMEM, NULL); goto fail; }
                    }
                    if (!comma) break;
                    p = comma + 1;
                }
            }
        }
        if (!semi) break;
        seg = semi + 1;
    }
    free(s);
    s = NULL;

    sort_uniq(c->nth, &c->nnth, sizeof(nth_t), cmp_nth);
    sort_uniq(c->yearly, &c->nyearly, sizeof(yr_t), cmp_yr);
    sort_uniq(c->dates, &c->ndates, sizeof(rng_t), cmp_rng);
    sort_uniq(c->work, &c->nwork, sizeof(rng_t), cmp_rng);
    c->uses_holiday = c->base != 0 || c->holiday == 1;

    /* 決まった形 */
    memset(&out, 0, sizeof out);
    {
        int first = 1;
        char t[64], u[64];
#define PART_START() do { if (!first) sb_s(&out, ";"); first = 0; } while (0)
        if (c->seen & 1u) { PART_START(); sb_s(&out, "base="); sb_s(&out, CAL_BASES[c->base]); }
        if (c->weekly) {
            int q, f2 = 1;
            PART_START();
            sb_s(&out, "weekly=");
            for (q = 0; q < 7; q++) if (c->weekly & (1u << q)) { if (!f2) sb_s(&out, ","); f2 = 0; sb_s(&out, CAL_WD[q]); }
        }
        if (c->nnth) {
            size_t q;
            PART_START();
            sb_s(&out, "nth=");
            for (q = 0; q < c->nnth; q++) {
                sprintf(t, "%d", c->nth[q].n);
                if (q) sb_s(&out, ",");
                sb_s(&out, t);
                sb_s(&out, CAL_WD[c->nth[q].w - 1]);
            }
        }
        if (c->nyearly) {
            size_t q;
            PART_START();
            sb_s(&out, "yearly=");
            for (q = 0; q < c->nyearly; q++) {
                yr_t *y = &c->yearly[q];
                if (q) sb_s(&out, ",");
                fmt_md(t, y->m1, y->d1);
                sb_s(&out, t);
                if (y->m1 != y->m2 || y->d1 != y->d2) { fmt_md(u, y->m2, y->d2); sb_s(&out, ".."); sb_s(&out, u); }
            }
        }
        if (c->seen & 16u) { PART_START(); sb_s(&out, "holiday="); sb_s(&out, c->holiday ? "jp" : "none"); }
        {
            int which;
            for (which = 0; which < 2; which++) {
                const rng_t *v = which == 0 ? c->dates : c->work;
                size_t nv = which == 0 ? c->ndates : c->nwork, q;
                if (!nv) continue;
                PART_START();
                sb_s(&out, which == 0 ? "dates=" : "work=");
                for (q = 0; q < nv; q++) {
                    if (q) sb_s(&out, ",");
                    uf_calc_fmt_date(v[q].a, t);
                    sb_s(&out, t);
                    if (v[q].a != v[q].b) { uf_calc_fmt_date(v[q].b, u); sb_s(&out, ".."); sb_s(&out, u); }
                }
            }
        }
#undef PART_START
    }
    if (out.oom) { free(out.p); cal_free(c); return uf_fail(UF_ERR_NOMEM, NULL); }
    if (!out.p) { out.p = (char *)malloc(1); if (!out.p) { cal_free(c); return uf_fail(UF_ERR_NOMEM, NULL); } out.p[0] = '\0'; }
    c->text = out.p;
    return UF_OK;
fail:
    free(s);
    cal_free(c);
    return rc;
}

/* ====================================================================== */
/* 休みの判定                                                             */
/* ====================================================================== */

static int in_ranges(long n, const rng_t *v, size_t nv)
{
    size_t i;
    for (i = 0; i < nv; i++) if (v[i].a <= n && n <= v[i].b) return 1;
    return 0;
}

/* 休みなら *closed = 1 で reason（96 バイト以上）に理由。範囲外は UF_ERR_RANGE */
static int closed_reason(const cal_t *c, long n, char *reason, int *closed)
{
    ll yy;
    int y, m, d, w, k, back, q, md;
    size_t i;
    *closed = 0;
    reason[0] = '\0';
    if (in_ranges(n, c->work, c->nwork)) return UF_OK;       /* work に当たれば祝日の範囲も見ずに営業日 */
    uf_calc_from_ord(n, &yy, &m, &d);
    y = (int)yy;
    if (c->uses_holiday && (y < HOL_MIN || y > HOL_MAX)) return uf_fail(UF_ERR_RANGE, UF_DATE_E_HOLIDAY_YEAR_OUT_OF_RANGE);
    w = uf_calc_iso_wd(n);
    if (c->base != 0) {
        if (w == 6) { strcpy(reason, "土曜"); *closed = 1; return UF_OK; }
        if (w == 7) { strcpy(reason, "日曜"); *closed = 1; return UF_OK; }
    }
    if (c->uses_holiday) {
        const char *h = NULL;
        int rc = uf_calc_holiday_name(n, &h);
        if (rc) return rc;
        if (h) { snprintf(reason, 96, "%s", h); *closed = 1; return UF_OK; }
    }
    if (c->base == 2 && ((m == 12 && d == 31) || (m == 1 && d <= 3))) { strcpy(reason, "年末年始"); *closed = 1; return UF_OK; }
    if (c->base == 3 && ((m == 12 && d >= 29) || (m == 1 && d <= 3))) { strcpy(reason, "年末年始"); *closed = 1; return UF_OK; }
    if (c->weekly & (1u << (w - 1))) { strcpy(reason, "毎週"); *closed = 1; return UF_OK; }
    if (c->nnth) {
        k = (d - 1) / 7 + 1;
        back = (uf_calc_dim(y, m) - d) / 7 + 1;
        for (i = 0; i < c->nnth; i++) {
            int nn = c->nth[i].n, ww = c->nth[i].w;
            if (ww == w && (k == nn || back == -nn)) {
                if (nn > 0) sprintf(reason, "第%d%s曜", nn, uf_calc_wd_kanji[w - 1]);
                else if (nn == -1) sprintf(reason, "最終%s曜", uf_calc_wd_kanji[w - 1]);
                else sprintf(reason, "後ろから第%d%s曜", -nn, uf_calc_wd_kanji[w - 1]);
                *closed = 1;
                return UF_OK;
            }
        }
    }
    md = m * 100 + d;
    for (q = 0; (size_t)q < c->nyearly; q++) {
        int a = c->yearly[q].m1 * 100 + c->yearly[q].d1, b = c->yearly[q].m2 * 100 + c->yearly[q].d2;
        if (a <= b ? (a <= md && md <= b) : (md >= a || md <= b)) { strcpy(reason, "毎年"); *closed = 1; return UF_OK; }
    }
    if (in_ranges(n, c->dates, c->ndates)) { strcpy(reason, "指定日"); *closed = 1; return UF_OK; }
    return UF_OK;
}

static int is_bd(const cal_t *c, long n, int *bd)
{
    char r[96];
    int closed, rc = closed_reason(c, n, r, &closed);
    if (rc) return rc;
    *bd = !closed;
    return UF_OK;
}

/* n の次（dir=1）か前（-1）の営業日。3,700 日探して無ければ UF_ERR_RANGE */
static int step(const cal_t *c, long n, int dir, long *out)
{
    long cur = n;
    int i;
    for (i = 0; i < UF_LIST_LIMIT; i++) {
        int bd, rc;
        cur += dir;
        if (cur < MIN_ORD || cur > MAX_ORD) return uf_fail(UF_ERR_RANGE, UF_DATE_E_DATE_OUT_OF_RANGE);
        if ((rc = is_bd(c, cur, &bd)) != 0) return rc;
        if (bd) { *out = cur; return UF_OK; }
    }
    return uf_fail(UF_ERR_RANGE, UF_DATES_CALENDAR_E_NO_BUSINESS_DAY_IN_LIMIT);
}

/* ---- 内部の部品（uf_dates_calendar.h の「内部の部品」。dates_terms が使う） ---- */

uf_cal_def *uf_cal_load(const char *calendar, int *rc, uf_cal_err *err)
{
    cal_t tmp;
    char *blk, *q;
    cal_t *c;
    size_t tl, total;
    int r = cal_parse(calendar, &tmp, err);
    if (r) { *rc = r; return NULL; }
    tl = strlen(tmp.text ? tmp.text : "") + 1;
    total = sizeof(cal_t) + (tmp.ndates + tmp.nwork) * sizeof(rng_t) + tmp.nnth * sizeof(nth_t) + tmp.nyearly * sizeof(yr_t) + tl;
    blk = (char *)calloc(1, total);
    if (!blk) { cal_free(&tmp); *rc = UF_ERR_NOMEM; return NULL; }
    c = (cal_t *)(void *)blk;
    *c = tmp;
    q = blk + sizeof(cal_t);
    c->dates = (rng_t *)(void *)q; q += tmp.ndates * sizeof(rng_t);
    if (tmp.ndates) memcpy(c->dates, tmp.dates, tmp.ndates * sizeof(rng_t));
    c->work = (rng_t *)(void *)q; q += tmp.nwork * sizeof(rng_t);
    if (tmp.nwork) memcpy(c->work, tmp.work, tmp.nwork * sizeof(rng_t));
    c->nth = (nth_t *)(void *)q; q += tmp.nnth * sizeof(nth_t);
    if (tmp.nnth) memcpy(c->nth, tmp.nth, tmp.nnth * sizeof(nth_t));
    c->yearly = (yr_t *)(void *)q; q += tmp.nyearly * sizeof(yr_t);
    if (tmp.nyearly) memcpy(c->yearly, tmp.yearly, tmp.nyearly * sizeof(yr_t));
    c->text = q;
    memcpy(q, tmp.text ? tmp.text : "", tl);
    cal_free(&tmp);
    *rc = UF_OK;
    return c;
}

int uf_cal_def_is_bd(const uf_cal_def *cal, long ord, int *bd) { return is_bd(cal, ord, bd); }

int uf_cal_def_step(const uf_cal_def *cal, long ord, int dir, long *out) { return step(cal, ord, dir, out); }

/* ====================================================================== */
/* 公開関数                                                               */
/* ====================================================================== */

#define LOAD(c, text, e) cal_t c; do { int rc_ = cal_parse((text), &(c), (e)); if (rc_) return rc_; } while (0)
#define ORD(dv, var) long var; do { int rc_ = uf_calc_ord_of((dv), &(var)); if (rc_) return rc_; } while (0)
#define DONE(c, rc) do { cal_free(&(c)); return (rc); } while (0)

static int uf_cal_normalize_body(const char *calendar, char *buf, size_t size, uf_cal_err *err)
{
    int rc;
    LOAD(c, calendar, err);
    rc = uf_calc_put(buf, size, c.text);
    DONE(c, rc);
}

int uf_cal_normalize(const char *calendar, char *buf, size_t size, uf_cal_err *err)
{
    int rc = uf_cal_normalize_body(calendar, buf, size, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_NORMALIZE, "s", calendar);
    return rc;
}

static int uf_cal_is_business_day_body(uf_ymd d, const char *calendar, int *out, uf_cal_err *err)
{
    int rc;
    ORD(d, n);
    LOAD(c, calendar, err);
    rc = is_bd(&c, n, out);
    DONE(c, rc);
}

int uf_cal_is_business_day(uf_ymd d, const char *calendar, int *out, uf_cal_err *err)
{
    int rc = uf_cal_is_business_day_body(d, calendar, out, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_IS_BUSINESS_DAY, "ds", calendar);
    return rc;
}

static int uf_cal_closed_reason_body(uf_ymd d, const char *calendar, char *buf, size_t size, int *closed, uf_cal_err *err)
{
    char r[96];
    int rc;
    ORD(d, n);
    LOAD(c, calendar, err);
    rc = closed_reason(&c, n, r, closed);
    if (rc == 0) rc = uf_calc_put(buf, size, r);
    DONE(c, rc);
}

int uf_cal_closed_reason(uf_ymd d, const char *calendar, char *buf, size_t size, int *closed, uf_cal_err *err)
{
    int rc = uf_cal_closed_reason_body(d, calendar, buf, size, closed, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_CLOSED_REASON, "ds", calendar);
    return rc;
}

static int uf_cal_next_business_day_body(uf_ymd d, const char *calendar, uf_ymd *out, uf_cal_err *err)
{
    long r;
    int rc;
    ORD(d, n);
    LOAD(c, calendar, err);
    rc = step(&c, n, 1, &r);
    if (rc == 0) rc = uf_calc_date_of(r, out);
    DONE(c, rc);
}

int uf_cal_next_business_day(uf_ymd d, const char *calendar, uf_ymd *out, uf_cal_err *err)
{
    int rc = uf_cal_next_business_day_body(d, calendar, out, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_NEXT_BUSINESS_DAY, "ds", calendar);
    return rc;
}

static int uf_cal_prev_business_day_body(uf_ymd d, const char *calendar, uf_ymd *out, uf_cal_err *err)
{
    long r;
    int rc;
    ORD(d, n);
    LOAD(c, calendar, err);
    rc = step(&c, n, -1, &r);
    if (rc == 0) rc = uf_calc_date_of(r, out);
    DONE(c, rc);
}

int uf_cal_prev_business_day(uf_ymd d, const char *calendar, uf_ymd *out, uf_cal_err *err)
{
    int rc = uf_cal_prev_business_day_body(d, calendar, out, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_PREV_BUSINESS_DAY, "ds", calendar);
    return rc;
}

static int uf_cal_add_business_days_body(uf_ymd d, ll k, const char *calendar, uf_ymd *out, uf_cal_err *err)
{
    long n2;
    int rc = UF_OK, dir = k >= 0 ? 1 : -1;
    ll cnt, i;
    ORD(d, n);
    LOAD(c, calendar, err);
    cnt = k >= 0 ? k : -k;
    n2 = n;
    for (i = 0; i < cnt; i++) {
        if ((rc = step(&c, n2, dir, &n2)) != 0) break;
    }
    if (rc == 0) rc = uf_calc_date_of(n2, out);
    DONE(c, rc);
}

int uf_cal_add_business_days(uf_ymd d, ll k, const char *calendar, uf_ymd *out, uf_cal_err *err)
{
    int rc = uf_cal_add_business_days_body(d, k, calendar, out, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_ADD_BUSINESS_DAYS, "dls", (long long)k, calendar);
    return rc;
}

static int uf_cal_adjust_body(uf_ymd d, int mode, const char *calendar, uf_ymd *out, uf_cal_err *err)
{
    long r = 0;
    int rc = UF_OK, bd;
    ORD(d, n);
    if (mode < 0 || mode > 4) { err_clear(err); return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM); }   /* 列挙の番号の誤りは、定義の誤りより先 */
    LOAD(c, calendar, err);
    if (mode == 0) r = n;
    else if ((rc = is_bd(&c, n, &bd)) != 0) { DONE(c, rc); }
    else if (bd) r = n;
    else if (mode == 1) rc = step(&c, n, 1, &r);
    else if (mode == 2) rc = step(&c, n, -1, &r);
    else {
        ll y0, y1;
        int m0, m1, dd;
        uf_calc_from_ord(n, &y0, &m0, &dd);
        rc = step(&c, n, mode == 3 ? 1 : -1, &r);
        if (rc == 0) {
            uf_calc_from_ord(r, &y1, &m1, &dd);
            if (y1 != y0 || m1 != m0) rc = step(&c, n, mode == 3 ? -1 : 1, &r);
        }
    }
    if (rc == 0) rc = uf_calc_date_of(r, out);
    DONE(c, rc);
}

int uf_cal_adjust(uf_ymd d, int mode, const char *calendar, uf_ymd *out, uf_cal_err *err)
{
    int rc = uf_cal_adjust_body(d, mode, calendar, out, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_ADJUST, "dis", (int)mode, calendar);
    return rc;
}

static int uf_cal_count_business_days_body(uf_ymd from, uf_ymd to, const char *calendar, ll *out, uf_cal_err *err)
{
    long n, a, b;
    ll cnt = 0;
    int sign = 1, rc = UF_OK;
    ORD(from, fa);
    ORD(to, tb);
    LOAD(c, calendar, err);
    a = fa;
    b = tb;
    if (a > b) { long t = a; a = b; b = t; sign = -1; }
    for (n = a; n <= b; n++) {
        int bd;
        if ((rc = is_bd(&c, n, &bd)) != 0) break;
        if (bd) cnt++;
    }
    if (rc == 0) *out = cnt * sign;
    DONE(c, rc);
}

int uf_cal_count_business_days(uf_ymd from, uf_ymd to, const char *calendar, ll *out, uf_cal_err *err)
{
    int rc = uf_cal_count_business_days_body(from, to, calendar, out, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_COUNT_BUSINESS_DAYS, "dds", calendar);
    return rc;
}

static int uf_cal_list_business_days_body(uf_ymd from, uf_ymd to, const char *calendar, uf_ymd **out, size_t *cntp, uf_cal_err *err)
{
    long n;
    size_t cnt = 0, cap;
    uf_ymd *v;
    int rc = UF_OK;
    *out = NULL;
    *cntp = 0;
    ORD(from, a);
    ORD(to, b);
    LOAD(c, calendar, err);
    if (a > b) DONE(c, UF_OK);
    cap = (size_t)(b - a + 1);
    if (cap > UF_LIST_LIMIT + 1) cap = UF_LIST_LIMIT + 1;
    v = (uf_ymd *)malloc(cap * sizeof *v);
    if (!v) DONE(c, uf_fail(UF_ERR_INVALID, NULL));
    for (n = a; n <= b; n++) {
        int bd;
        if ((rc = is_bd(&c, n, &bd)) != 0) break;
        if (bd) {
            ll y;
            int m, d;
            uf_calc_from_ord(n, &y, &m, &d);
            v[cnt].y = (int)y; v[cnt].m = m; v[cnt].d = d;
            cnt++;
            if (cnt > UF_LIST_LIMIT) { rc = uf_fail(UF_ERR_RANGE, UF_DATES_CALC_E_LIST_TOO_LONG); break; }
        }
    }
    if (rc != 0 || cnt == 0) { free(v); DONE(c, rc); }
    *out = v;
    *cntp = cnt;
    DONE(c, UF_OK);
}

int uf_cal_list_business_days(uf_ymd from, uf_ymd to, const char *calendar, uf_ymd **out, size_t *cntp,
                              uf_cal_err *err)
{
    int rc = uf_cal_list_business_days_body(from, to, calendar, out, cntp, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_LIST_BUSINESS_DAYS, "dds", calendar);
    return rc;
}

/* 2 列の表に行を足す */
static int table_add(uf_table *t, size_t *cap, const char *c0, const char *c1)
{
    char *a, *b;
    if (t->nrows == *cap) {
        size_t nc = *cap ? *cap * 2 : 32;
        char **np = (char **)realloc(t->cells, nc * 2 * sizeof(char *));
        if (!np) return 0;
        t->cells = np;
        *cap = nc;
    }
    a = uf_calc_dup(c0);
    b = uf_calc_dup(c1);
    if (!a || !b) { free(a); free(b); return 0; }
    t->cells[t->nrows * 2] = a;
    t->cells[t->nrows * 2 + 1] = b;
    t->nrows++;
    return 1;
}

static int uf_cal_list_closed_days_body(uf_ymd from, uf_ymd to, const char *calendar, uf_table *out, uf_cal_err *err)
{
    long n;
    size_t cap = 0;
    int rc = UF_OK;
    out->nrows = 0; out->ncols = 2; out->cells = NULL;
    ORD(from, a);
    ORD(to, b);
    LOAD(c, calendar, err);
    for (n = a; n <= b; n++) {
        char r[96], dt[16];
        int closed;
        if ((rc = closed_reason(&c, n, r, &closed)) != 0) break;
        if (closed) {
            uf_calc_fmt_date(n, dt);
            if (!table_add(out, &cap, dt, r)) { rc = uf_fail(UF_ERR_INVALID, NULL); break; }
            if (out->nrows > UF_LIST_LIMIT) { rc = uf_fail(UF_ERR_RANGE, UF_DATES_CALC_E_LIST_TOO_LONG); break; }
        }
    }
    if (rc != 0) uf_table_free(out);
    if (rc == 0 && out->nrows == 0) { free(out->cells); out->cells = NULL; out->ncols = 0; }
    DONE(c, rc);
}

int uf_cal_list_closed_days(uf_ymd from, uf_ymd to, const char *calendar, uf_table *out, uf_cal_err *err)
{
    int rc = uf_cal_list_closed_days_body(from, to, calendar, out, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_LIST_CLOSED_DAYS, "dds", calendar);
    return rc;
}

/* 月の日の通日の範囲。年・月の誤りは INVALID / RANGE */
static int month_range(ll y, ll m, long *first, int *dm)
{
    if (m < 1 || m > 12) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_BAD_MONTH);
    if (y < 1 || y > 9999) return uf_fail(UF_ERR_RANGE, UF_DATE_E_YEAR_OUT_OF_RANGE);
    *first = uf_calc_to_ord(y, (int)m, 1);
    *dm = uf_calc_dim(y, (int)m);
    return UF_OK;
}

static int uf_cal_business_days_in_month_body(ll year, ll month, const char *calendar, ll *out, uf_cal_err *err)
{
    long first;
    int dm, rc, i;
    ll cnt = 0;
    LOAD(c, calendar, err);
    if ((rc = month_range(year, month, &first, &dm)) != 0) DONE(c, rc);
    for (i = 0; i < dm; i++) {
        int bd;
        if ((rc = is_bd(&c, first + i, &bd)) != 0) DONE(c, rc);
        if (bd) cnt++;
    }
    *out = cnt;
    DONE(c, UF_OK);
}

int uf_cal_business_days_in_month(ll year, ll month, const char *calendar, ll *out, uf_cal_err *err)
{
    int rc = uf_cal_business_days_in_month_body(year, month, calendar, out, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH, "lls", (long long)year, (long long)month, calendar);
    return rc;
}

static int nth_bd(const cal_t *c, ll y, ll m, ll k, uf_ymd *out)
{
    long first;
    int dm, rc, i;
    ll cnt = 0, want;
    if (k == 0) return uf_fail(UF_ERR_INVALID, UF_DATE_E_BAD_NTH_OR_MONTH);
    if ((rc = month_range(y, m, &first, &dm)) != 0) return rc;
    want = k < 0 ? -k : k;
    for (i = 0; i < dm; i++) {
        long n = k < 0 ? first + dm - 1 - i : first + i;
        int bd;
        if ((rc = is_bd(c, n, &bd)) != 0) return rc;
        if (bd) {
            cnt++;
            if (cnt == want) return uf_calc_date_of(n, out);
        }
    }
    return uf_fail(UF_ERR_INVALID, UF_DATE_E_NOT_ENOUGH_BUSINESS_DAYS);
}

static int uf_cal_nth_business_day_body(ll year, ll month, ll n, const char *calendar, uf_ymd *out, uf_cal_err *err)
{
    int rc;
    LOAD(c, calendar, err);
    rc = nth_bd(&c, year, month, n, out);
    DONE(c, rc);
}

int uf_cal_nth_business_day(ll year, ll month, ll n, const char *calendar, uf_ymd *out, uf_cal_err *err)
{
    int rc = uf_cal_nth_business_day_body(year, month, n, calendar, out, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_NTH_BUSINESS_DAY, "llls", (long long)year, (long long)month, (long long)n, calendar);
    return rc;
}

static int uf_cal_last_business_day_body(ll year, ll month, const char *calendar, uf_ymd *out, uf_cal_err *err)
{
    int rc;
    LOAD(c, calendar, err);
    rc = nth_bd(&c, year, month, -1, out);
    DONE(c, rc);
}

int uf_cal_last_business_day(ll year, ll month, const char *calendar, uf_ymd *out, uf_cal_err *err)
{
    int rc = uf_cal_last_business_day_body(year, month, calendar, out, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_LAST_BUSINESS_DAY, "lls", (long long)year, (long long)month, calendar);
    return rc;
}

/* ---- 営業時間 ---- */

typedef struct { int s, e; } period;

static int hm(const char *t, int allow24, int *out, const char *code)
{
    int h, mi;
    if (strlen(t) < 5 || t[2] != ':' || !all_digits(t, 2) || !all_digits(t + 3, 2)) return uf_fail(UF_ERR_INVALID, code);
    h = (t[0] - '0') * 10 + (t[1] - '0');
    mi = (t[3] - '0') * 10 + (t[4] - '0');
    if (mi > 59 || h > 24 || (h == 24 && (mi != 0 || !allow24))) return uf_fail(UF_ERR_INVALID, code);
    *out = h * 60 + mi;
    return UF_OK;
}

/* 営業時間の定義 → 時間帯の並び（呼び出し側が free）。誤りは INVALID（場所なし） */
static int parse_hours(const char *text, period **out, size_t *n)
{
    size_t i, len = strlen(text), cnt = 0;
    period *v;
    if (len == 0) return uf_fail(UF_ERR_INVALID, UF_DATES_CALENDAR_E_BAD_HOURS);
    v = (period *)malloc((len / 11 + 2) * sizeof *v);
    if (!v) return uf_fail(UF_ERR_INVALID, NULL);   /* 作業用の領域が取れない（手本には無い）。番号なし */
    for (i = 0;; i += 12) {
        char part[16];
        int a, b;
        if (len - i < 11 || (len - i > 11 && text[i + 11] != ',')) { free(v); return uf_fail(UF_ERR_INVALID, UF_DATES_CALENDAR_E_BAD_HOURS); }
        memcpy(part, text + i, 11);
        part[11] = '\0';
        if (part[5] != '-' || strlen(part) != 11) { free(v); return uf_fail(UF_ERR_INVALID, UF_DATES_CALENDAR_E_BAD_HOURS); }
        {
            char left[8], right[8];
            memcpy(left, part, 5); left[5] = '\0';
            memcpy(right, part + 6, 5); right[5] = '\0';
            if (hm(left, 0, &a, UF_DATES_CALENDAR_E_BAD_HOURS) != 0 || hm(right, 1, &b, UF_DATES_CALENDAR_E_BAD_HOURS) != 0) { free(v); return uf_fail(UF_ERR_INVALID, UF_DATES_CALENDAR_E_BAD_HOURS); }
        }
        if (a >= b || (cnt && a < v[cnt - 1].e)) { free(v); return uf_fail(UF_ERR_INVALID, UF_DATES_CALENDAR_E_BAD_HOURS); }
        v[cnt].s = a;
        v[cnt].e = b;
        cnt++;
        if (len - i == 11) break;
    }
    *out = v;
    *n = cnt;
    return UF_OK;
}

/* 長さをコードポイントで数えるための小さな部品（不正なバイトは 1 バイト 1 文字。bizcore に依存しないよう、ここに持つ） */
static void cal_u8_next(const char **pp)
{
    const unsigned char *p = (const unsigned char *)*pp;
    unsigned c0 = p[0], cp;
    int need, i;
    if (c0 < 0x80) { *pp += 1; return; }
    if (c0 >= 0xC2 && c0 <= 0xDF) { need = 1; cp = c0 & 0x1Fu; }
    else if (c0 >= 0xE0 && c0 <= 0xEF) { need = 2; cp = c0 & 0x0Fu; }
    else if (c0 >= 0xF0 && c0 <= 0xF4) { need = 3; cp = c0 & 0x07u; }
    else { *pp += 1; return; }
    for (i = 1; i <= need; i++) {
        if ((p[i] & 0xC0u) != 0x80u) { *pp += 1; return; }
        cp = (cp << 6) | (p[i] & 0x3Fu);
    }
    if ((need == 2 && (cp < 0x800 || (cp >= 0xD800 && cp <= 0xDFFF))) || (need == 3 && (cp < 0x10000 || cp > 0x10FFFF))) { *pp += 1; return; }
    *pp += need + 1;
}
static const char *cal_u8_skip(const char *s, size_t n) { while (n-- > 0 && *s) cal_u8_next(&s); return s; }
static size_t cal_u8_len(const char *s) { size_t n = 0; while (*s) { cal_u8_next(&s); n++; } return n; }

/* "YYYY-MM-DD HH:MM" → (通日, 分) */
int uf_cal_parse_datetime(const char *s, long *n, int *minutes)
{
    char d[64];
    const char *r = cal_u8_skip(s, 10);   /* 長さはコードポイントで数える（手本と同じ） */
    size_t dl = (size_t)(r - s);
    int rc;
    if (cal_u8_len(s) != 16 || r[0] != ' ') return uf_fail(UF_ERR_INVALID, UF_DATES_CALENDAR_E_BAD_DATETIME);
    memcpy(d, s, dl);
    d[dl] = '\0';
    if ((rc = uf_calc_parse_iso(d, n)) != 0) return rc;
    return hm(r + 1, 0, minutes, UF_DATES_CALENDAR_E_BAD_DATETIME);
}

static int uf_cal_add_business_minutes_body(const char *datetime, ll minutes, const char *hours, const char *calendar,
                                char *buf, size_t size, uf_cal_err *err)
{
    long n, day, r;
    int t, rc, bd;
    period *ps = NULL;
    size_t np = 0, i;
    ll remaining;
    char out[32], dt[16];
    err_clear(err);
    if ((rc = uf_cal_parse_datetime(datetime, &n, &t)) != 0) return rc;
    if (minutes < 0) return uf_fail(UF_ERR_INVALID, UF_DATES_CALENDAR_E_NEGATIVE_MINUTES);
    if ((rc = parse_hours(hours, &ps, &np)) != 0) return rc;
    {
        cal_t c;
        if ((rc = cal_parse(calendar, &c, err)) != 0) { free(ps); return rc; }
        day = n;
        if ((rc = is_bd(&c, day, &bd)) != 0) goto done;
        if (!bd) {
            if ((rc = step(&c, day, 1, &r)) != 0) goto done;
            day = r;
            t = 0;
        }
        remaining = minutes;
        for (;;) {
            for (i = 0; i < np; i++) {
                int s = ps[i].s, e = ps[i].e, start;
                if (e <= t) continue;
                start = s > t ? s : t;
                if (remaining <= e - start) {
                    ll hmv = start + remaining;
                    long dd = day;
                    if (hmv >= 1440) {
                        dd = day + 1;
                        hmv -= 1440;
                        if (dd > MAX_ORD) { rc = uf_fail(UF_ERR_RANGE, UF_DATE_E_DATE_OUT_OF_RANGE); goto done; }
                    }
                    uf_calc_fmt_date(dd, dt);
                    sprintf(out, "%s %02d:%02d", dt, (int)(hmv / 60), (int)(hmv % 60));
                    rc = uf_calc_put(buf, size, out);
                    goto done;
                }
                remaining -= e - start;
            }
            if ((rc = step(&c, day, 1, &r)) != 0) goto done;
            day = r;
            t = 0;
        }
done:
        cal_free(&c);
        free(ps);
        return rc;
    }
}

int uf_cal_add_business_minutes(const char *datetime, ll minutes, const char *hours, const char *calendar, char *buf,
                                size_t size, uf_cal_err *err)
{
    int rc = uf_cal_add_business_minutes_body(datetime, minutes, hours, calendar, buf, size, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_ADD_BUSINESS_MINUTES, "slss", datetime, (long long)minutes, hours, calendar);
    return rc;
}

static int uf_cal_business_minutes_between_body(const char *from_datetime, const char *to_datetime, const char *hours,
                                    const char *calendar, ll *out, uf_cal_err *err)
{
    long an, bn, n;
    int at, bt, rc, sign = 1;
    period *ps = NULL;
    size_t np = 0, i;
    ll total = 0;
    err_clear(err);
    if ((rc = uf_cal_parse_datetime(from_datetime, &an, &at)) != 0) return rc;
    if ((rc = uf_cal_parse_datetime(to_datetime, &bn, &bt)) != 0) return rc;
    if ((rc = parse_hours(hours, &ps, &np)) != 0) return rc;
    {
        cal_t c;
        if ((rc = cal_parse(calendar, &c, err)) != 0) { free(ps); return rc; }
        if (an > bn || (an == bn && at > bt)) {
            long tn = an; int tt = at;
            an = bn; at = bt; bn = tn; bt = tt;
            sign = -1;
        }
        for (n = an; n <= bn; n++) {
            int bd, lo, hi;
            if ((rc = is_bd(&c, n, &bd)) != 0) break;
            if (!bd) continue;
            lo = n == an ? at : 0;
            hi = n == bn ? bt : 1440;
            for (i = 0; i < np; i++) {
                int e = ps[i].e < hi ? ps[i].e : hi, s = ps[i].s > lo ? ps[i].s : lo;
                if (e > s) total += e - s;
            }
        }
        if (rc == 0) *out = total * sign;
        cal_free(&c);
        free(ps);
        return rc;
    }
}

int uf_cal_business_minutes_between(const char *from_datetime, const char *to_datetime, const char *hours,
                                    const char *calendar, ll *out, uf_cal_err *err)
{
    int rc = uf_cal_business_minutes_between_body(from_datetime, to_datetime, hours, calendar, out, err);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN, "ssss", from_datetime, to_datetime, hours, calendar);
    return rc;
}

/* ====================================================================== */
/* 祝日の一覧                                                             */
/* ====================================================================== */

static int hol_rows(long a, long b, uf_table *out)
{
    long n;
    size_t cap = 0;
    out->nrows = 0; out->ncols = 2; out->cells = NULL;
    for (n = a; n <= b; n++) {
        const char *h;
        int rc = uf_calc_holiday_name(n, &h);
        if (rc) { uf_table_free(out); return rc; }
        if (h) {
            char dt[16];
            uf_calc_fmt_date(n, dt);
            if (!table_add(out, &cap, dt, h)) { uf_table_free(out); return uf_fail(UF_ERR_INVALID, NULL); }
            if (out->nrows > UF_LIST_LIMIT) { uf_table_free(out); return uf_fail(UF_ERR_RANGE, UF_DATES_CALC_E_LIST_TOO_LONG); }
        }
    }
    if (out->nrows == 0) { free(out->cells); out->cells = NULL; out->ncols = 0; }
    return UF_OK;
}

static int uf_hol_list_year_body(ll year, uf_table *out)
{
    out->nrows = out->ncols = 0; out->cells = NULL;
    if (year < HOL_MIN || year > HOL_MAX) return uf_fail(UF_ERR_RANGE, UF_DATE_E_HOLIDAY_YEAR_OUT_OF_RANGE);
    return hol_rows(uf_calc_to_ord(year, 1, 1), uf_calc_to_ord(year, 12, 31), out);
}

int uf_hol_list_year(ll year, uf_table *out)
{
    int rc = uf_hol_list_year_body(year, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_HOLIDAYS_LIST_YEAR, "l", (long long)year);
    return rc;
}

static int uf_hol_list_range_body(uf_ymd from, uf_ymd to, uf_table *out)
{
    out->nrows = out->ncols = 0; out->cells = NULL;
    {
        ORD(from, a);
        ORD(to, b);
        if (from.y < HOL_MIN || from.y > HOL_MAX || to.y < HOL_MIN || to.y > HOL_MAX) return uf_fail(UF_ERR_RANGE, UF_DATE_E_HOLIDAY_YEAR_OUT_OF_RANGE);
        return hol_rows(a, b, out);
    }
}

int uf_hol_list_range(uf_ymd from, uf_ymd to, uf_table *out)
{
    int rc = uf_hol_list_range_body(from, to, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_HOLIDAYS_LIST_RANGE, "dd");
    return rc;
}

static int uf_hol_next_holiday_body(uf_ymd d, uf_ymd *date, const char **name)
{
    long c, last;
    ORD(d, n);
    if (d.y < HOL_MIN || d.y > HOL_MAX) return uf_fail(UF_ERR_RANGE, UF_DATE_E_HOLIDAY_YEAR_OUT_OF_RANGE);
    last = uf_calc_to_ord(HOL_MAX, 12, 31);
    for (c = n + 1; c <= last; c++) {
        const char *h;
        int rc = uf_calc_holiday_name(c, &h);
        if (rc) return rc;
        if (h) {
            if ((rc = uf_calc_date_of(c, date)) != 0) return rc;
            *name = h;
            return UF_OK;
        }
    }
    return uf_fail(UF_ERR_RANGE, UF_DATE_E_HOLIDAY_YEAR_OUT_OF_RANGE);
}

int uf_hol_next_holiday(uf_ymd d, uf_ymd *date, const char **name)
{
    int rc = uf_hol_next_holiday_body(d, date, name);
    if (rc < 0) UF_LOOK(UF_DATES_CALENDAR_LOOK_HOLIDAYS_NEXT_HOLIDAY, "d");
    return rc;
}
