/* JP Hikari Kit 突合モジュール（C 版）。仕様は ../説明書_突合モジュール.md、API は include/uf_tsugo.h */
#include "uf_tsugo.h"

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "uf_nayose.h"
#include "uf_com_errors.h"
#include "uf_error.h"
#include "uf_tsugo_errors.h"
#include "uf_look.h"
#include "uf_tsugo_look.h"

#define AMOUNT_MAX 1000000000000000LL

static const char EMPTY[] = "";

/* ---- 数字の読み取り（ASCII の数字だけ。先頭の 0 は「0」ちょうどのときだけ許す） ---- */

/* s[0..n) が [1-9][0-9]{0,maxd-1}（allow0 なら「0」も）なら 1 */
static int read_digits(const char *s, size_t n, size_t maxd, int allow0, long long *out)
{
    size_t i;
    long long v = 0;
    if (n == 0) return 0;
    if (s[0] == '0') {
        if (!allow0 || n != 1) return 0;
        *out = 0;
        return 1;
    }
    if (n > maxd) return 0;
    for (i = 0; i < n; i++) {
        if (s[i] < '0' || s[i] > '9') return 0;
        v = v * 10 + (s[i] - '0');
    }
    *out = v;
    return 1;
}

/* s[0..n) が「左:右」（列の番号 2 つ）なら 1 */
static int read_cols(const char *s, size_t n, size_t *l, size_t *r)
{
    size_t i;
    long long a, b;
    for (i = 0; i < n && s[i] != ':'; i++) {}
    if (i >= n) return 0;
    if (!read_digits(s, i, 9, 0, &a) || !read_digits(s + i + 1, n - i - 1, 9, 0, &b)) return 0;
    *l = (size_t)a;
    *r = (size_t)b;
    return 1;
}

/* ---- reconcile の spec ---- */

enum { K_TEXT = 0, K_AMOUNT, K_DATE, K_NUMBER };

typedef struct { size_t left, right; } keycol;
typedef struct { size_t left, right; int kind; long long tol; } cmpcol;

typedef struct {
    keycol *keys;
    size_t nkeys;
    cmpcol *cmps;
    size_t ncmps;
    int norm;
    int best;
} spec_t;

static void spec_free(spec_t *s)
{
    free(s->keys);
    free(s->cmps);
    s->keys = NULL;
    s->cmps = NULL;
}

static size_t count_char(const char *s, size_t n, char c)
{
    size_t i, k = 0;
    for (i = 0; i < n; i++) if (s[i] == c) k++;
    return k;
}

static int parse_key(const char *s, size_t n, spec_t *sp)
{
    size_t i = 0;
    sp->nkeys = count_char(s, n, ',') + 1;
    sp->keys = (keycol *)malloc(sp->nkeys * sizeof *sp->keys);
    if (!sp->keys) return uf_fail(UF_ERR_BUFFER, NULL);
    for (size_t k = 0; k < sp->nkeys; k++) {
        size_t st = i;
        while (i < n && s[i] != ',') i++;
        if (!read_cols(s + st, i - st, &sp->keys[k].left, &sp->keys[k].right)) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_BAD_KEY);
        i++;
    }
    return UF_OK;
}

static int parse_cmp(const char *s, size_t n, spec_t *sp)
{
    size_t i = 0, k;
    sp->ncmps = count_char(s, n, ',') + 1;
    sp->cmps = (cmpcol *)malloc(sp->ncmps * sizeof *sp->cmps);
    if (!sp->cmps) return uf_fail(UF_ERR_BUFFER, NULL);
    for (k = 0; k < sp->ncmps; k++) {
        size_t st = i, len, c1, c2, c3;
        const char *x;
        while (i < n && s[i] != ',') i++;
        x = s + st;
        len = i - st;
        i++;
        if (count_char(x, len, ':') != 3) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_BAD_CMP);
        for (c1 = 0; x[c1] != ':'; c1++) {}
        for (c2 = c1 + 1; x[c2] != ':'; c2++) {}
        for (c3 = c2 + 1; x[c3] != ':'; c3++) {}
        if (!read_cols(x, c2, &sp->cmps[k].left, &sp->cmps[k].right)) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_BAD_CMP);
        {
            const char *kd = x + c2 + 1;
            size_t kn = c3 - c2 - 1;
            if (kn == 4 && memcmp(kd, "text", 4) == 0) sp->cmps[k].kind = K_TEXT;
            else if (kn == 6 && memcmp(kd, "amount", 6) == 0) sp->cmps[k].kind = K_AMOUNT;
            else if (kn == 4 && memcmp(kd, "date", 4) == 0) sp->cmps[k].kind = K_DATE;
            else if (kn == 6 && memcmp(kd, "number", 6) == 0) sp->cmps[k].kind = K_NUMBER;
            else return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_BAD_CMP);
        }
        if (!read_digits(x + c3 + 1, len - c3 - 1, 18, 1, &sp->cmps[k].tol)) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_BAD_CMP);
        if ((sp->cmps[k].kind == K_TEXT || sp->cmps[k].kind == K_NUMBER) && sp->cmps[k].tol != 0) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_BAD_CMP);
    }
    return UF_OK;
}

static int parse_spec(const char *spec, spec_t *sp)
{
    /* 手本と同じ順: まず全部の「名前=値」の形と名前（SPEC_SYNTAX・BAD_SPEC_NAME）、次に key の有無、そのあと key・cmp・norm・match の中身 */
    static const char *const NAMES[4] = {"key", "cmp", "norm", "match"};
    const char *val[4] = {NULL, NULL, NULL, NULL};
    size_t vl[4] = {0, 0, 0, 0};
    size_t i = 0, len = strlen(spec);
    int rc = UF_OK, k;
    memset(sp, 0, sizeof *sp);
    for (;;) {
        size_t st = i, eq, nlen;
        while (i < len && spec[i] != ';') i++;
        for (eq = st; eq < i && spec[eq] != '='; eq++) {}
        if (eq >= i) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_SPEC_SYNTAX);   /* 名前=値 の形でない */
        nlen = eq - st;
        for (k = 0; k < 4; k++) if (strlen(NAMES[k]) == nlen && memcmp(spec + st, NAMES[k], nlen) == 0) break;
        if (k == 4 || val[k]) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_BAD_SPEC_NAME);
        val[k] = spec + eq + 1;
        vl[k] = i - eq - 1;
        if (i >= len) break;
        i++;
    }
    if (!val[0]) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_MISSING_KEY);
    rc = parse_key(val[0], vl[0], sp);
    if (rc != UF_OK) goto fail;
    if (val[1]) {
        rc = parse_cmp(val[1], vl[1], sp);
        if (rc != UF_OK) goto fail;
    }
    if (val[2]) {
        long long nv;
        if (read_digits(val[2], vl[2], 3, 1, &nv) && nv <= 255) sp->norm = (int)nv;
        else { rc = uf_fail(UF_ERR_INVALID, UF_TSUGO_E_BAD_NORM); goto fail; }
    }
    if (val[3]) {
        if (vl[3] == 5 && memcmp(val[3], "order", 5) == 0) sp->best = 0;
        else if (vl[3] == 4 && memcmp(val[3], "best", 4) == 0) sp->best = 1;
        else { rc = uf_fail(UF_ERR_INVALID, UF_TSUGO_E_BAD_MATCH_MODE); goto fail; }
    }
    return UF_OK;
fail:
    spec_free(sp);
    return rc;
}

/* ---- 値の読み取り ---- */

/* 整数に読めれば 1（-?[0-9]{1,18}） */
static int read_int(const char *s, long long *out)
{
    size_t i = 0, n = strlen(s);
    long long v = 0;
    int neg = 0;
    if (n > 0 && s[0] == '-') { neg = 1; i = 1; }
    if (n - i < 1 || n - i > 18) return 0;
    for (; i < n; i++) {
        if (s[i] < '0' || s[i] > '9') return 0;
        v = v * 10 + (s[i] - '0');
    }
    *out = neg ? -v : v;
    return 1;
}

static long long days_from_civil(long long y, int m, int d)
{
    long long era, yoe, doy, doe;
    if (m <= 2) y -= 1;
    era = y / 400;                       /* 年は 1 以上なので y は 0 以上 */
    yoe = y - era * 400;
    doy = (153LL * (m > 2 ? m - 3 : m + 9) + 2) / 5 + d - 1;
    doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    return era * 146097 + doe - 719468;
}

/* YYYY-MM-DD（暦として正しいもの。年は 0001〜9999）→ 通し日数。読めなければ 0 */
static int read_date(const char *s, long long *out)
{
    static const int dim_base[12] = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31};
    int i, y, m, d, leap, dim;
    if (strlen(s) != 10 || s[4] != '-' || s[7] != '-') return 0;
    for (i = 0; i < 10; i++) {
        if (i == 4 || i == 7) continue;
        if (s[i] < '0' || s[i] > '9') return 0;
    }
    y = (s[0] - '0') * 1000 + (s[1] - '0') * 100 + (s[2] - '0') * 10 + (s[3] - '0');
    m = (s[5] - '0') * 10 + (s[6] - '0');
    d = (s[8] - '0') * 10 + (s[9] - '0');
    if (y < 1 || m < 1 || m > 12) return 0;
    leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
    dim = dim_base[m - 1] + (m == 2 && leap ? 1 : 0);
    if (d < 1 || d > dim) return 0;
    *out = days_from_civil(y, m, d);
    return 1;
}

static const char *cell(const uf_tsugo_row *row, size_t c)
{
    const char *p;
    if (c > row->ncells) return EMPTY;
    p = row->cells[c - 1];
    return p ? p : EMPTY;
}

/* norm があればそろえる。*view が使う文字列、*owned は解放するもの（無ければ NULL） */
static int nz(const char *s, int norm, const char **view, char **owned)
{
    size_t n;
    char *buf;
    int rc;
    *owned = NULL;
    if (!norm) { *view = s; return UF_OK; }
    n = strlen(s) * 8 + 64;
    buf = (char *)malloc(n);
    if (!buf) return uf_fail(UF_ERR_BUFFER, NULL);
    rc = uf_nayose_normalize_text(s, norm, buf, n);
    if (rc != UF_OK) { free(buf); return rc; }
    *owned = buf;
    *view = buf;
    return UF_OK;
}

/* ---- 組 1 つの評価 ---- */

typedef struct {
    const spec_t *sp;
    int *badv;    /* 作業用（ncmps 個） */
    int *diffv;
} ctx_t;

/* 状態と「違う項目の数」を返す。cols が NULL でなければ、違った項目の番号（, でつなぐ）を書く（ncmps * 11 + 1 バイト以上） */
static int eval_pair(const ctx_t *c, const uf_tsugo_row *lrow, const uf_tsugo_row *rrow, int *status, long *cost, char *cols)
{
    const spec_t *sp = c->sp;
    size_t k, nbad = 0, ndiff = 0;
    for (k = 0; k < sp->ncmps; k++) {
        const cmpcol *cc = &sp->cmps[k];
        const char *a = cell(lrow, cc->left), *b = cell(rrow, cc->right);
        int num = (int)k + 1;
        if (cc->kind == K_TEXT) {
            const char *va, *vb;
            char *oa, *ob;
            int rc = nz(a, sp->norm, &va, &oa), same;
            if (rc != UF_OK) return rc;
            rc = nz(b, sp->norm, &vb, &ob);
            if (rc != UF_OK) { free(oa); return rc; }
            same = strcmp(va, vb) == 0;
            free(oa);
            free(ob);
            if (!same) c->diffv[ndiff++] = num;
        } else {
            long long x, y, d;
            int okx, oky;
            if (cc->kind == K_DATE) { okx = read_date(a, &x); oky = read_date(b, &y); }
            else { okx = read_int(a, &x); oky = read_int(b, &y); }
            if (!okx || !oky) { c->badv[nbad++] = num; continue; }
            d = x > y ? x - y : y - x;
            if (d > cc->tol) c->diffv[ndiff++] = num;
        }
    }
    {
        const int *src = NULL;
        size_t n = 0, i;
        if (nbad > 0) { *status = UF_TSUGO_BAD; src = c->badv; n = nbad; }
        else if (ndiff > 0) { *status = UF_TSUGO_DIFF; src = c->diffv; n = ndiff; }
        else *status = UF_TSUGO_MATCH;
        *cost = (long)(nbad + ndiff);
        if (cols) {
            size_t w = 0;
            cols[0] = '\0';
            for (i = 0; i < n; i++) w += (size_t)sprintf(cols + w, i ? ",%d" : "%d", src[i]);
        }
    }
    return UF_OK;
}

/* ---- キーの作成と、同じキーごとの束ね ---- */

typedef struct {
    char *key;      /* 列ごとに '\0' で区切った文字列。NULL ならキーが空 */
    size_t klen;
    size_t gid;
} keyed;

static int make_key(const uf_tsugo_row *row, const spec_t *sp, int side, keyed *out)
{
    size_t k, cap = 64, len = 0;
    char *buf = (char *)malloc(cap);
    if (!buf) return uf_fail(UF_ERR_BUFFER, NULL);
    for (k = 0; k < sp->nkeys; k++) {
        const char *view;
        char *owned;
        size_t n;
        int rc = nz(cell(row, side == 0 ? sp->keys[k].left : sp->keys[k].right), sp->norm, &view, &owned);
        if (rc != UF_OK) { free(buf); return rc; }
        n = strlen(view);
        if (n == 0) { free(owned); free(buf); out->key = NULL; out->klen = 0; return UF_OK; }
        if (len + n + 1 > cap) {
            char *nb;
            while (len + n + 1 > cap) cap *= 2;
            nb = (char *)realloc(buf, cap);
            if (!nb) { free(owned); free(buf); return uf_fail(UF_ERR_BUFFER, NULL); }
            buf = nb;
        }
        memcpy(buf + len, view, n);
        len += n;
        buf[len++] = '\0';
        free(owned);
    }
    out->key = buf;
    out->klen = len;
    return UF_OK;
}

static uint64_t fnv1a(const char *p, size_t n)
{
    uint64_t h = 1469598103934665603ULL;
    size_t i;
    for (i = 0; i < n; i++) { h ^= (unsigned char)p[i]; h *= 1099511628211ULL; }
    return h;
}

typedef struct { long cost; size_t l, r; } pairc;

static int cmp_pairc(const void *x, const void *y)
{
    const pairc *a = (const pairc *)x, *b = (const pairc *)y;
    if (a->cost != b->cost) return a->cost < b->cost ? -1 : 1;
    if (a->l != b->l) return a->l < b->l ? -1 : 1;
    return a->r < b->r ? -1 : a->r > b->r ? 1 : 0;
}

static size_t table_width(const uf_tsugo_table *t)
{
    size_t i, w = 0;
    for (i = 0; i < t->nrows; i++) if (t->rows[i].ncells > w) w = t->rows[i].ncells;
    return w;
}

void uf_tsugo_free_rows(uf_tsugo_match_row *rows, size_t n)
{
    size_t i;
    if (!rows) return;
    for (i = 0; i < n; i++) if (rows[i].columns != EMPTY) free(rows[i].columns);
    free(rows);
}

static int uf_tsugo_reconcile_body(const uf_tsugo_table *left, const uf_tsugo_table *right, const char *spec,
                       uf_tsugo_match_row **out, size_t *outn)
{
    spec_t sp;
    ctx_t cx = {NULL, NULL, NULL};
    const uf_tsugo_table *tb[2];
    size_t nl, nr, i, j, side, ng = 0, cap, h;
    keyed *lk = NULL, *rk = NULL;
    size_t *tabv = NULL;            /* ハッシュ表（keyed の通し番号 + 1。0 は空き） */
    keyed **allk = NULL;
    size_t *lcnt = NULL, *rcnt = NULL, *loff = NULL, *roff = NULL, *lidx = NULL, *ridx = NULL, *fill = NULL;
    size_t *pairr = NULL;           /* 左 i の組の右（1 始まり。0 は組なし） */
    int *pstat = NULL;
    char **pcols = NULL;
    unsigned char *usedr = NULL;
    char *colbuf = NULL;
    pairc *pc = NULL;
    uf_tsugo_match_row *res = NULL;
    size_t nres = 0;
    int rc;

    if (!left || !right || !spec || !out || !outn) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if ((left->nrows && !left->rows) || (right->nrows && !right->rows)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    rc = parse_spec(spec, &sp);
    if (rc != UF_OK) return rc;
    tb[0] = left;
    tb[1] = right;
    nl = left->nrows;
    nr = right->nrows;
    for (side = 0; side < 2; side++) {
        size_t w;
        if (tb[side]->nrows == 0) continue;
        w = table_width(tb[side]);
        for (i = 0; i < sp.nkeys; i++) if ((side == 0 ? sp.keys[i].left : sp.keys[i].right) > w) { rc = uf_fail(UF_ERR_INVALID, UF_TSUGO_E_COLUMN_BEYOND_WIDTH); goto done; }
        for (i = 0; i < sp.ncmps; i++) if ((side == 0 ? sp.cmps[i].left : sp.cmps[i].right) > w) { rc = uf_fail(UF_ERR_INVALID, UF_TSUGO_E_COLUMN_BEYOND_WIDTH); goto done; }
    }
    cx.sp = &sp;
    cx.badv = (int *)malloc((sp.ncmps + 1) * sizeof(int));
    cx.diffv = (int *)malloc((sp.ncmps + 1) * sizeof(int));
    colbuf = (char *)malloc(sp.ncmps * 11 + 2);
    lk = (keyed *)calloc(nl + 1, sizeof *lk);
    rk = (keyed *)calloc(nr + 1, sizeof *rk);
    allk = (keyed **)malloc((nl + nr + 1) * sizeof *allk);
    cap = 16;
    while (cap < (nl + nr) * 2 + 2) cap *= 2;
    tabv = (size_t *)calloc(cap, sizeof *tabv);
    lcnt = (size_t *)calloc(nl + nr + 1, sizeof *lcnt);
    rcnt = (size_t *)calloc(nl + nr + 1, sizeof *rcnt);
    loff = (size_t *)calloc(nl + nr + 2, sizeof *loff);
    roff = (size_t *)calloc(nl + nr + 2, sizeof *roff);
    lidx = (size_t *)malloc((nl + 1) * sizeof *lidx);
    ridx = (size_t *)malloc((nr + 1) * sizeof *ridx);
    fill = (size_t *)calloc(nl + nr + 1, sizeof *fill);
    pairr = (size_t *)calloc(nl + 1, sizeof *pairr);
    pstat = (int *)calloc(nl + 1, sizeof *pstat);
    pcols = (char **)calloc(nl + 1, sizeof *pcols);
    usedr = (unsigned char *)calloc(nr + 1, 1);
    if (!cx.badv || !cx.diffv || !colbuf || !lk || !rk || !allk || !tabv || !lcnt || !rcnt || !loff || !roff || !lidx || !ridx
        || !fill || !pairr || !pstat || !pcols || !usedr) {
        rc = uf_fail(UF_ERR_BUFFER, NULL);
        goto done;
    }
    /* キーを作り、同じキーに同じ番号（gid）を付ける */
    {
        size_t nall = 0;
        for (side = 0; side < 2; side++) {
            size_t n = side == 0 ? nl : nr;
            keyed *arr = side == 0 ? lk : rk;
            for (i = 0; i < n; i++) {
                rc = make_key(&tb[side]->rows[i], &sp, (int)side, &arr[i]);
                if (rc != UF_OK) goto done;
                if (!arr[i].key) continue;
                h = (size_t)(fnv1a(arr[i].key, arr[i].klen) & (cap - 1));
                for (;;) {
                    if (tabv[h] == 0) {
                        allk[nall++] = &arr[i];
                        tabv[h] = nall;
                        arr[i].gid = ng++;
                        break;
                    }
                    if (allk[tabv[h] - 1]->klen == arr[i].klen && memcmp(allk[tabv[h] - 1]->key, arr[i].key, arr[i].klen) == 0) {
                        arr[i].gid = allk[tabv[h] - 1]->gid;
                        break;
                    }
                    h = (h + 1) & (cap - 1);
                }
                if (side == 0) lcnt[arr[i].gid]++; else rcnt[arr[i].gid]++;
            }
        }
    }
    for (i = 0; i < ng; i++) { loff[i + 1] = loff[i] + lcnt[i]; roff[i + 1] = roff[i] + rcnt[i]; }
    for (i = 0; i < nl; i++) if (lk[i].key) lidx[loff[lk[i].gid] + fill[lk[i].gid]++] = i + 1;
    memset(fill, 0, (nl + nr + 1) * sizeof *fill);
    for (j = 0; j < nr; j++) if (rk[j].key) ridx[roff[rk[j].gid] + fill[rk[j].gid]++] = j + 1;
    /* 同じキーの左右を組にする */
    for (i = 0; i < ng; i++) {
        size_t nls = lcnt[i], nrs = rcnt[i], t;
        const size_t *ls = lidx + loff[i], *rs = ridx + roff[i];
        if (nls == 0 || nrs == 0) continue;
        if (!sp.best) {
            size_t m = nls < nrs ? nls : nrs;
            for (t = 0; t < m; t++) {
                int st;
                long cost;
                rc = eval_pair(&cx, &left->rows[ls[t] - 1], &right->rows[rs[t] - 1], &st, &cost, colbuf);
                if (rc != UF_OK) goto done;
                pairr[ls[t] - 1] = rs[t];
                pstat[ls[t] - 1] = st;
                if (colbuf[0]) {
                    pcols[ls[t] - 1] = (char *)malloc(strlen(colbuf) + 1);
                    if (!pcols[ls[t] - 1]) { rc = uf_fail(UF_ERR_BUFFER, NULL); goto done; }
                    strcpy(pcols[ls[t] - 1], colbuf);
                }
                usedr[rs[t] - 1] = 1;
            }
        } else {
            size_t a, b, np = 0;
            unsigned char *ul, *ur;
            if (nls > SIZE_MAX / nrs / sizeof *pc) { rc = uf_fail(UF_ERR_BUFFER, NULL); goto done; }
            pc = (pairc *)malloc(nls * nrs * sizeof *pc);
            ul = (unsigned char *)calloc(nls, 1);
            ur = (unsigned char *)calloc(nrs, 1);
            if (!pc || !ul || !ur) { free(ul); free(ur); rc = uf_fail(UF_ERR_BUFFER, NULL); goto done; }
            for (a = 0; a < nls; a++) {
                for (b = 0; b < nrs; b++) {
                    int st;
                    rc = eval_pair(&cx, &left->rows[ls[a] - 1], &right->rows[rs[b] - 1], &st, &pc[np].cost, NULL);
                    if (rc != UF_OK) { free(ul); free(ur); goto done; }
                    pc[np].l = a;
                    pc[np].r = b;
                    np++;
                }
            }
            qsort(pc, np, sizeof *pc, cmp_pairc);
            for (t = 0; t < np; t++) {
                int st;
                long cost;
                a = pc[t].l;
                b = pc[t].r;
                if (ul[a] || ur[b]) continue;
                ul[a] = 1;
                ur[b] = 1;
                rc = eval_pair(&cx, &left->rows[ls[a] - 1], &right->rows[rs[b] - 1], &st, &cost, colbuf);
                if (rc != UF_OK) { free(ul); free(ur); goto done; }
                pairr[ls[a] - 1] = rs[b];
                pstat[ls[a] - 1] = st;
                if (colbuf[0]) {
                    pcols[ls[a] - 1] = (char *)malloc(strlen(colbuf) + 1);
                    if (!pcols[ls[a] - 1]) { free(ul); free(ur); rc = uf_fail(UF_ERR_BUFFER, NULL); goto done; }
                    strcpy(pcols[ls[a] - 1], colbuf);
                }
                usedr[rs[b] - 1] = 1;
            }
            free(ul);
            free(ur);
            free(pc);
            pc = NULL;
        }
    }
    /* 結果の表: 左の件番号順、そのあとに右だけのもの */
    res = (uf_tsugo_match_row *)calloc(nl + nr + 1, sizeof *res);
    if (!res) { rc = uf_fail(UF_ERR_BUFFER, NULL); goto done; }
    for (i = 0; i < nl; i++) {
        uf_tsugo_match_row *r = &res[nres++];
        r->columns = (char *)EMPTY;
        r->left = i + 1;
        if (!lk[i].key) { r->status = UF_TSUGO_BAD; }
        else if (pairr[i]) {
            r->status = pstat[i];
            r->right = pairr[i];
            if (pcols[i]) { r->columns = pcols[i]; pcols[i] = NULL; }
        } else r->status = UF_TSUGO_LEFT;
    }
    for (j = 0; j < nr; j++) {
        uf_tsugo_match_row *r;
        if (rk[j].key && usedr[j]) continue;
        r = &res[nres++];
        r->columns = (char *)EMPTY;
        r->right = j + 1;
        r->status = rk[j].key ? UF_TSUGO_RIGHT : UF_TSUGO_BAD;
    }
    *out = res;
    *outn = nres;
    res = NULL;
    rc = UF_OK;
done:
    uf_tsugo_free_rows(res, nres);
    if (pcols) for (i = 0; i < nl; i++) free(pcols[i]);
    if (lk) for (i = 0; i < nl; i++) free(lk[i].key);
    if (rk) for (j = 0; j < nr; j++) free(rk[j].key);
    free(pc);
    free(cx.badv); free(cx.diffv); free(colbuf);
    free(lk); free(rk); free(allk); free(tabv);
    free(lcnt); free(rcnt); free(loff); free(roff); free(lidx); free(ridx); free(fill);
    free(pairr); free(pstat); free(pcols); free(usedr);
    spec_free(&sp);
    return rc;
}

int uf_tsugo_reconcile(const uf_tsugo_table *left, const uf_tsugo_table *right, const char *spec,
                       uf_tsugo_match_row **out, size_t *outn)
{
    int rc = uf_tsugo_reconcile_body(left, right, spec, out, outn);
    if (rc < 0) UF_LOOK(UF_TSUGO_LOOK_MATCH_RECONCILE, "nns", (left ? left->nrows : (size_t)0), (right ? right->nrows : (size_t)0), spec);
    return rc;
}

static int uf_tsugo_summary_body(const uf_tsugo_match_row *rows, size_t n, char *out, size_t outsize)
{
    static const char *const names[5] = {"MATCH", "DIFF", "LEFT", "RIGHT", "BAD"};
    unsigned long long counts[5] = {0, 0, 0, 0, 0};
    char tmp[256];
    size_t i, w = 0, len;
    if (outsize > 0 && out) out[0] = '\0';
    if (!out || outsize == 0 || (n && !rows)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    for (i = 0; i < n; i++) {
        if (rows[i].status < 0 || rows[i].status > 4) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_BAD_STATUS);
        counts[rows[i].status]++;
    }
    for (i = 0; i < 5; i++) w += (size_t)sprintf(tmp + w, i ? "|%s %llu" : "%s %llu", names[i], counts[i]);
    len = strlen(tmp);
    if (len + 1 > outsize) return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
    memcpy(out, tmp, len + 1);
    return UF_OK;
}

int uf_tsugo_summary(const uf_tsugo_match_row *rows, size_t n, char *out, size_t outsize)
{
    int rc = uf_tsugo_summary_body(rows, n, out, outsize);
    if (rc < 0) UF_LOOK(UF_TSUGO_LOOK_MATCH_SUMMARY, "n", n);
    return rc;
}

/* ---- find ---- */

static int read_num_spec(const char *v, size_t vlen, size_t maxd, int allow0, long long *out)
{
    return read_digits(v, vlen, maxd, allow0, out);
}

static int uf_tsugo_find_body(const long long *amounts, size_t n, long long target, const char *spec,
                  size_t *out, size_t outcap, size_t *outn)
{
    long long mx = 5, tol = 0, limit = 1000000;
    unsigned long long examined = 0;
    size_t k, kmax;
    size_t idx[UF_TSUGO_MAX_ITEMS];
    size_t i;
    if (outn) *outn = 0;
    if (!out || !outn || (n && !amounts)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!spec) spec = "";
    if (spec[0] != '\0') {
        int seen_max = 0, seen_tol = 0, seen_limit = 0;
        size_t p = 0, len = strlen(spec);
        for (;;) {
            size_t st = p, eq;
            const char *v;
            size_t nl, vl;
            while (p < len && spec[p] != ';') p++;
            for (eq = st; eq < p && spec[eq] != '='; eq++) {}
            if (eq >= p) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_SPEC_SYNTAX);
            nl = eq - st;
            v = spec + eq + 1;
            vl = p - eq - 1;
            if (nl == 3 && memcmp(spec + st, "max", 3) == 0 && !seen_max && read_num_spec(v, vl, 3, 0, &mx)) seen_max = 1;
            else if (nl == 3 && memcmp(spec + st, "tol", 3) == 0 && !seen_tol && read_num_spec(v, vl, 15, 1, &tol)) seen_tol = 1;
            else if (nl == 5 && memcmp(spec + st, "limit", 5) == 0 && !seen_limit && read_num_spec(v, vl, 12, 0, &limit)) seen_limit = 1;
            else return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_BAD_FIND_SPEC);
            if (p >= len) break;
            p++;
        }
        if (mx > UF_TSUGO_MAX_ITEMS) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_MAX_TOO_LARGE);
    }
    if (target < 0 || target > AMOUNT_MAX) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_AMOUNT_OUT_OF_RANGE);
    for (i = 0; i < n; i++) if (amounts[i] < 0 || amounts[i] > AMOUNT_MAX) return uf_fail(UF_ERR_INVALID, UF_TSUGO_E_AMOUNT_OUT_OF_RANGE);
    kmax = (size_t)mx < n ? (size_t)mx : n;
    for (k = 1; k <= kmax; k++) {
        for (i = 0; i < k; i++) idx[i] = i;
        for (;;) {
            long long total = 0, d;
            size_t p, q;
            examined++;
            for (i = 0; i < k; i++) total += amounts[idx[i]];
            d = total > target ? total - target : target - total;
            if (d <= tol) {
                if (outcap < k) return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
                for (i = 0; i < k; i++) out[i] = idx[i] + 1;
                *outn = k;
                return UF_OK;
            }
            if (examined >= (unsigned long long)limit) return UF_OK;
            p = k;
            while (p > 0 && idx[p - 1] == n - k + (p - 1)) p--;
            if (p == 0) break;
            idx[p - 1]++;
            for (q = p; q < k; q++) idx[q] = idx[q - 1] + 1;
        }
    }
    return UF_OK;
}

int uf_tsugo_find(const long long *amounts, size_t n, long long target, const char *spec, size_t *out, size_t outcap,
                  size_t *outn)
{
    int rc = uf_tsugo_find_body(amounts, n, target, spec, out, outcap, outn);
    if (rc < 0) UF_LOOK(UF_TSUGO_LOOK_COMBINATION_FIND, "nls", (size_t)n, (long long)target, spec);
    return rc;
}
