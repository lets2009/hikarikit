/* JP Hikari Kit 同一判定モジュール（C 版）。仕様は 説明書_同一判定モジュール.md */
#include "uf_doitsu.h"

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "uf_nayose.h"
#include "uf_com_errors.h"
#include "uf_error.h"
#include "uf_doitsu_errors.h"
#include "uf_look.h"
#include "uf_doitsu_look.h"

enum { K_EXACT, K_COMPANY, K_PERSON, K_KANA, K_ADDRESS, K_PHONE, K_POSTAL, K_SIMILAR, K_COUNT };
static const char *const KIND_NAMES[K_COUNT] = {"exact", "company", "person", "kana", "address", "phone", "postal", "similar"};

#define MAX_FIELDS 100
#define MAX_BLOCKS 10
#define MAX_WEIGHT 1000
#define MAX_BLOCK_LEN 20
#define MAX_PAIRS_LIMIT 10000000L
#define DEFAULT_THRESHOLD 80
#define DEFAULT_MAX_PAIRS 1000000L

typedef struct { long col; int kind; long num; } fld_t;

typedef struct {
    fld_t fields[MAX_FIELDS];
    size_t nfields;
    fld_t block[MAX_BLOCKS];
    size_t nblock;
    int threshold;
    long max_pairs;
} spec_t;

/* ---- spec ------------------------------------------------------------- */

/* s[0..n) が [1-9][0-9]{0,maxd-1} なら値を返す。違えば -1 */
static long parse_uint(const char *s, size_t n, size_t maxd)
{
    size_t i;
    long v = 0;
    if (n == 0 || n > maxd || s[0] < '1' || s[0] > '9') return -1;
    for (i = 0; i < n; i++) {
        if (s[i] < '0' || s[i] > '9') return -1;
        v = v * 10 + (s[i] - '0');
    }
    return v;
}

/* 列:種類:数 を読む */
static int parse_fld(const char *s, size_t n, size_t maxnum, long limit, fld_t *f)
{
    size_t c1 = 0, c2, k;
    while (c1 < n && s[c1] != ':') c1++;
    if (c1 >= n) return 0;
    c2 = c1 + 1;
    while (c2 < n && s[c2] != ':') c2++;
    if (c2 >= n) return 0;
    f->col = parse_uint(s, c1, 9);
    f->num = parse_uint(s + c2 + 1, n - c2 - 1, maxnum);
    if (f->col < 0 || f->num < 0 || f->num > limit) return 0;
    f->kind = -1;
    for (k = 0; k < K_COUNT; k++) {
        if (strlen(KIND_NAMES[k]) == c2 - c1 - 1 && memcmp(KIND_NAMES[k], s + c1 + 1, c2 - c1 - 1) == 0) f->kind = (int)k;
    }
    return f->kind >= 0;
}

static int in_list(const char *name, size_t n, const char *const *allowed)
{
    for (; *allowed; allowed++) {
        if (strlen(*allowed) == n && memcmp(*allowed, name, n) == 0) return 1;
    }
    return 0;
}

/* allowed は NULL 終端 */
static int parse_spec(const char *spec, const char *const *allowed, spec_t *sp)
{
    /* 名前ごとの値の位置 */
    static const char *const names[] = {"fields", "threshold", "block", "max_pairs"};
    const char *val[4] = {NULL, NULL, NULL, NULL};
    size_t vlen[4] = {0, 0, 0, 0};
    const char *p = spec;
    size_t k;
    memset(sp, 0, sizeof *sp);
    sp->threshold = DEFAULT_THRESHOLD;
    sp->max_pairs = DEFAULT_MAX_PAIRS;
    for (;;) {
        const char *end = strchr(p, ';');
        size_t len = end ? (size_t)(end - p) : strlen(p);
        const char *eq = (const char *)memchr(p, '=', len);
        size_t nl;
        int idx = -1;
        if (!eq) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_SPEC_SYNTAX);
        nl = (size_t)(eq - p);
        if (!in_list(p, nl, allowed)) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_BAD_SPEC_NAME);
        for (k = 0; k < 4; k++) if (strlen(names[k]) == nl && memcmp(names[k], p, nl) == 0) idx = (int)k;
        if (idx < 0 || val[idx]) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_BAD_SPEC_NAME);
        val[idx] = eq + 1;
        vlen[idx] = len - nl - 1;
        if (!end) break;
        p = end + 1;
    }
    if (!val[0]) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_MISSING_FIELDS);
    {   /* fields */
        const char *s = val[0];
        size_t n = vlen[0], st = 0, i, cnt = 0;
        for (i = 0; i <= n; i++) {
            if (i == n || s[i] == ',') {
                fld_t f;
                if (!parse_fld(s + st, i - st, 4, MAX_WEIGHT, &f)) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_BAD_FIELDS);
                if (cnt < MAX_FIELDS) sp->fields[sp->nfields++] = f;
                cnt++;
                st = i + 1;
            }
        }
        if (cnt > MAX_FIELDS) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_TOO_MANY_FIELDS);   /* 数は、全部の形を確かめたあとで見る（手本と同じ順） */
    }
    if (val[1]) {
        long v = parse_uint(val[1], vlen[1], 3);
        if (v < 1 || v > 100) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_BAD_THRESHOLD);
        sp->threshold = (int)v;
    }
    if (val[2]) {
        const char *s = val[2];
        size_t n = vlen[2], st = 0, i, cnt = 0;
        for (i = 0; i <= n; i++) {
            if (i == n || s[i] == ',') {
                fld_t f;
                if (!parse_fld(s + st, i - st, 2, MAX_BLOCK_LEN, &f)) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_BAD_BLOCK);
                if (cnt < MAX_BLOCKS) sp->block[sp->nblock++] = f;
                cnt++;
                st = i + 1;
            }
        }
        if (cnt > MAX_BLOCKS) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_TOO_MANY_BLOCKS);
    }
    if (val[3]) {
        long v = parse_uint(val[3], vlen[3], 8);
        if (v < 1 || v > MAX_PAIRS_LIMIT) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_BAD_MAX_PAIRS);
        sp->max_pairs = v;
    }
    return UF_OK;
}

/* ---- UTF-8 ------------------------------------------------------------ */

/* s の i 番目から 1 文字読む。不正なら -1。*len に長さ */
static long next_cp(const unsigned char *s, size_t *len)
{
    unsigned c = s[0];
    if (c < 0x80) { *len = 1; return (long)c; }
    if (c >= 0xC2 && c <= 0xDF && (s[1] & 0xC0) == 0x80) { *len = 2; return (long)(((c & 0x1F) << 6) | (s[1] & 0x3F)); }
    if (c >= 0xE0 && c <= 0xEF && (s[1] & 0xC0) == 0x80 && (s[2] & 0xC0) == 0x80) {
        long v = (long)(((c & 0x0F) << 12) | ((s[1] & 0x3F) << 6) | (s[2] & 0x3F));
        if (v < 0x800 || (v >= 0xD800 && v <= 0xDFFF)) return -1;
        *len = 3;
        return v;
    }
    if (c >= 0xF0 && c <= 0xF4 && (s[1] & 0xC0) == 0x80 && (s[2] & 0xC0) == 0x80 && (s[3] & 0xC0) == 0x80) {
        long v = (long)(((c & 0x07) << 18) | ((s[1] & 0x3F) << 12) | ((s[2] & 0x3F) << 6) | (s[3] & 0x3F));
        if (v < 0x10000 || v > 0x10FFFF) return -1;
        *len = 4;
        return v;
    }
    return -1;
}

/* ---- 正規化 ----------------------------------------------------------- */

static char *dupstr(const char *s)
{
    size_t n = strlen(s);
    char *p = (char *)malloc(n + 1);
    if (p) memcpy(p, s, n + 1);
    return p;
}

/* 数字だけ（全角数字は半角に）。phone なら先頭の + 81 を 0 に。*out は malloc。postal は 7 桁でなければ空 */
static int normalize_digits(const char *v, int kind, char **out)
{
    size_t n = strlen(v), i = 0, w = 0, len;
    char *d = (char *)malloc(n + 2);
    const unsigned char *u = (const unsigned char *)v;
    if (!d) return uf_fail(UF_ERR_BUFFER, NULL);
    while (i < n) {
        long c = next_cp(u + i, &len);
        if (c < 0) { free(d); return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8); }
        if (c >= 0xFF10 && c <= 0xFF19) c -= 0xFEE0;
        if (c >= '0' && c <= '9') d[w++] = (char)c;
        i += len;
    }
    d[w] = '\0';
    if (kind == K_PHONE) {
        size_t k = 0;
        while (k < n && (v[k] == ' ' || (k + 2 < n && u[k] == 0xE3 && u[k + 1] == 0x80 && u[k + 2] == 0x80))) k += v[k] == ' ' ? 1 : 3;
        if (k < n && (v[k] == '+' || (k + 2 < n && u[k] == 0xEF && u[k + 1] == 0xBC && u[k + 2] == 0x8B)) &&
            w >= 2 && d[0] == '8' && d[1] == '1') {
            memmove(d + 1, d + 2, w - 1);
            d[0] = '0';
        }
    } else if (w != 7) {
        d[0] = '\0';
    }
    *out = d;
    return UF_OK;
}

static int normalize(int kind, const char *v, char **out)
{
    size_t cap;
    char *buf;
    int rc;
    if (kind == K_EXACT) {
        *out = dupstr(v);
        return *out ? UF_OK : uf_fail(UF_ERR_BUFFER, NULL);
    }
    if (kind == K_PHONE || kind == K_POSTAL) return normalize_digits(v, kind, out);
    cap = strlen(v) * 8 + 1;
    buf = (char *)malloc(cap);
    if (!buf) return uf_fail(UF_ERR_BUFFER, NULL);
    switch (kind) {
    case K_COMPANY: rc = uf_nayose_normalize_company(v, UF_NAYOSE_STANDARD, UF_NAYOSE_CORP_REMOVE, buf, cap); break;
    case K_PERSON: rc = uf_nayose_normalize_person(v, UF_NAYOSE_STANDARD, buf, cap); break;
    case K_KANA: rc = uf_nayose_normalize_kana(v, UF_NAYOSE_LOOSE, buf, cap); break;
    case K_ADDRESS: rc = uf_nayose_normalize_address(v, UF_NAYOSE_STANDARD, buf, cap); break;
    default: rc = uf_nayose_normalize_text(v, UF_NAYOSE_STANDARD, buf, cap); break;
    }
    if (rc != UF_OK) { free(buf); return rc; }
    *out = buf;
    return UF_OK;
}

static const char *cell_of(const uf_doitsu_row *r, long col)
{
    return (size_t)col <= r->ncells && r->cells[col - 1] ? r->cells[col - 1] : "";
}

/* ---- 点 --------------------------------------------------------------- */

typedef struct {
    char *s;       /* 正規化ずみ */
    int *cp;       /* コードポイントの並び（exact・phone・postal は NULL） */
    size_t ncp;
} nval_t;

typedef struct {
    spec_t sp;
    size_t n;            /* 件数 */
    nval_t *vals;        /* n × nfields */
    int *scratch;        /* 編集距離の作業領域（2 行ぶん） */
} ctx_t;

static void ctx_free(ctx_t *c)
{
    size_t i;
    if (c->vals) {
        for (i = 0; i < c->n * c->sp.nfields; i++) { free(c->vals[i].s); free(c->vals[i].cp); }
    }
    free(c->vals);
    free(c->scratch);
    memset(c, 0, sizeof *c);
}

static int to_cps(const char *s, int **cp, size_t *ncp)
{
    size_t n = strlen(s), i = 0, w = 0, len;
    int *a = (int *)malloc((n + 1) * sizeof *a);
    if (!a) return uf_fail(UF_ERR_BUFFER, NULL);
    while (i < n) {
        long c = next_cp((const unsigned char *)s + i, &len);
        if (c < 0) { free(a); return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8); }
        a[w++] = (int)c;
        i += len;
    }
    *cp = a;
    *ncp = w;
    return UF_OK;
}

static int norm_row(ctx_t *c, size_t idx, const uf_doitsu_row *row)
{
    size_t k;
    for (k = 0; k < c->sp.nfields; k++) {
        const fld_t *f = &c->sp.fields[k];
        nval_t *v = &c->vals[idx * c->sp.nfields + k];
        int rc = normalize(f->kind, cell_of(row, f->col), &v->s);
        if (rc != UF_OK) return rc;
        if (f->kind != K_EXACT && f->kind != K_PHONE && f->kind != K_POSTAL) {
            rc = to_cps(v->s, &v->cp, &v->ncp);
            if (rc != UF_OK) return rc;
        } else {
            v->ncp = strlen(v->s);
        }
    }
    return UF_OK;
}

static int lev(const int *a, size_t na, const int *b, size_t nb, int *scratch)
{
    int *prev, *cur, *t;
    size_t i, j;
    if (na < nb) { const int *tp = a; size_t tn = na; a = b; na = nb; b = tp; nb = tn; }
    prev = scratch;
    cur = scratch + nb + 1;
    for (j = 0; j <= nb; j++) prev[j] = (int)j;
    for (i = 1; i <= na; i++) {
        cur[0] = (int)i;
        for (j = 1; j <= nb; j++) {
            int cost = a[i - 1] == b[j - 1] ? 0 : 1;
            int v = prev[j] + 1;
            if (cur[j - 1] + 1 < v) v = cur[j - 1] + 1;
            if (prev[j - 1] + cost < v) v = prev[j - 1] + cost;
            cur[j] = v;
        }
        t = prev; prev = cur; cur = t;
    }
    return prev[nb];
}

static int similar(const int *a, size_t na, const int *b, size_t nb, int *scratch)
{
    size_t n = na > nb ? na : nb;
    return (int)(100 * ((long)n - lev(a, na, b, nb, scratch)) / (long)n);
}

static size_t first_digit(const int *s, size_t n)
{
    size_t i;
    for (i = 0; i < n; i++) if (s[i] >= '0' && s[i] <= '9') return i;
    return n;
}

static int cp_equal(const int *a, size_t na, const int *b, size_t nb)
{
    return na == nb && (na == 0 || memcmp(a, b, na * sizeof *a) == 0);
}

static int points(int kind, const nval_t *x, const nval_t *y, int *scratch)
{
    switch (kind) {
    case K_EXACT:
        return strcmp(x->s, y->s) == 0 ? 100 : 0;
    case K_PHONE:
        if (strcmp(x->s, y->s) == 0) return 100;
        return x->ncp >= 4 && y->ncp >= 4 && strcmp(x->s + x->ncp - 4, y->s + y->ncp - 4) == 0 ? 30 : 0;
    case K_POSTAL:
        if (strcmp(x->s, y->s) == 0) return 100;
        return memcmp(x->s, y->s, 3) == 0 ? 30 : 0;
    case K_ADDRESS: {
        size_t da, db;
        if (strcmp(x->s, y->s) == 0) return 100;
        da = first_digit(x->cp, x->ncp);
        db = first_digit(y->cp, y->ncp);
        if ((da == x->ncp && db == y->ncp) || cp_equal(x->cp + da, x->ncp - da, y->cp + db, y->ncp - db))
            return similar(x->cp, x->ncp, y->cp, y->ncp, scratch);
        return cp_equal(x->cp, da, y->cp, db) ? 50 : 0;
    }
    default:
        return similar(x->cp, x->ncp, y->cp, y->ncp, scratch);
    }
}

/* 点数を返す。per[k] は項目ごとの点（比べなかった項目は -1） */
static int score_rows(const ctx_t *c, size_t a, size_t b, int *per)
{
    long long total = 0, wsum = 0;
    size_t k, nf = c->sp.nfields;
    for (k = 0; k < nf; k++) {
        const nval_t *x = &c->vals[a * nf + k], *y = &c->vals[b * nf + k];
        const fld_t *f = &c->sp.fields[k];
        int p;
        if (x->s[0] == '\0' || y->s[0] == '\0') { per[k] = -1; continue; }
        p = points(f->kind, x, y, c->scratch);
        per[k] = p;
        total += (long long)p * f->num;
        wsum += f->num;
    }
    return wsum == 0 ? 0 : (int)(total / wsum);
}

/* 項目ごとの点の文字列。size は書ける最大。入らなければ UF_ERR_BUFFER */
static int format_detail(const spec_t *sp, const int *per, char *out, size_t size)
{
    size_t k, w = 0;
    for (k = 0; k < sp->nfields; k++) {
        char tmp[48];
        int n;
        if (per[k] < 0) n = sprintf(tmp, "%s%ld:-", k ? "," : "", sp->fields[k].col);
        else n = sprintf(tmp, "%s%ld:%d", k ? "," : "", sp->fields[k].col, per[k]);
        if (w + (size_t)n + 1 > size) { if (size) out[0] = '\0'; return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL); }
        memcpy(out + w, tmp, (size_t)n);
        w += (size_t)n;
    }
    if (w + 1 > size) { if (size) out[0] = '\0'; return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL); }
    out[w] = '\0';
    return UF_OK;
}

static int scratch_alloc(ctx_t *c)
{
    size_t i, maxn = 0;
    for (i = 0; i < c->n * c->sp.nfields; i++) if (c->vals[i].ncp > maxn) maxn = c->vals[i].ncp;
    c->scratch = (int *)malloc((2 * (maxn + 1)) * sizeof *c->scratch);
    return c->scratch ? UF_OK : uf_fail(UF_ERR_BUFFER, NULL);
}

/* ---- score.pair ------------------------------------------------------- */

static int uf_doitsu_score_pair_body(const uf_doitsu_row *a, const uf_doitsu_row *b, const char *spec,
                         int *score, char *detail, size_t detailsize)
{
    static const char *const allowed[] = {"fields", NULL};
    ctx_t c;
    int per[MAX_FIELDS];
    int rc;
    if (!a || !b || !spec || !score || !detail) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    memset(&c, 0, sizeof c);
    rc = parse_spec(spec, allowed, &c.sp);
    if (rc != UF_OK) return rc;
    c.n = 2;
    c.vals = (nval_t *)calloc(2 * c.sp.nfields, sizeof *c.vals);
    if (!c.vals) return uf_fail(UF_ERR_BUFFER, NULL);
    rc = norm_row(&c, 0, a);
    if (rc == UF_OK) rc = norm_row(&c, 1, b);
    if (rc == UF_OK) rc = scratch_alloc(&c);
    if (rc == UF_OK) {
        *score = score_rows(&c, 0, 1, per);
        rc = format_detail(&c.sp, per, detail, detailsize);
    }
    ctx_free(&c);
    return rc;
}

int uf_doitsu_score_pair(const uf_doitsu_row *a, const uf_doitsu_row *b, const char *spec, int *score, char *detail,
                         size_t detailsize)
{
    int rc = uf_doitsu_score_pair_body(a, b, spec, score, detail, detailsize);
    if (rc < 0) UF_LOOK(UF_DOITSU_LOOK_SCORE_PAIR, "nns", (a ? a->ncells : (size_t)0), (b ? b->ncells : (size_t)0), spec);
    return rc;
}

/* ---- 比べる組 --------------------------------------------------------- */

typedef struct { char *key; size_t idx; } keyed_t;

static int cmp_keyed(const void *p, const void *q)
{
    const keyed_t *a = (const keyed_t *)p, *b = (const keyed_t *)q;
    int c = strcmp(a->key, b->key);
    if (c) return c;
    return a->idx < b->idx ? -1 : a->idx > b->idx;
}

static int cmp_u64(const void *p, const void *q)
{
    uint64_t a = *(const uint64_t *)p, b = *(const uint64_t *)q;
    return a < b ? -1 : a > b;
}

/* 並べて重なりを除く。新しい個数を返す */
static size_t sort_unique(uint64_t *v, size_t n)
{
    size_t i, w = 0;
    if (n == 0) return 0;
    qsort(v, n, sizeof *v, cmp_u64);
    for (i = 0; i < n; i++) if (i == 0 || v[i] != v[i - 1]) v[w++] = v[i];
    return w;
}

/* ブロックのキー（malloc。空なら NULL にして *out に NULL） */
static int block_key(const fld_t *b, const char *cell, char **out)
{
    char *nv = NULL;
    size_t len, i, cps = 0, n;
    int rc = normalize(b->kind, cell, &nv);
    *out = NULL;
    if (rc != UF_OK) return rc;
    len = strlen(nv);
    if (len == 0) { free(nv); return UF_OK; }
    if (b->kind == K_PHONE) {
        if ((size_t)b->num < len) memmove(nv, nv + len - (size_t)b->num, (size_t)b->num + 1);
    } else {
        n = (size_t)b->num;
        for (i = 0; i < len; i++) {
            if (((unsigned char)nv[i] & 0xC0) != 0x80) {
                if (cps == n) { nv[i] = '\0'; break; }
                cps++;
            }
        }
    }
    *out = nv;
    return UF_OK;
}

/* 比べる組を (i<<32|j) の昇順で *out に作る */
static int candidates(const ctx_t *c, const uf_doitsu_table *t, uint64_t **out, size_t *outn)
{
    size_t n = t->nrows, i, j, b;
    uint64_t *v;
    size_t len = 0, cap;
    *out = NULL;
    *outn = 0;
    if (c->sp.nblock == 0) {
        unsigned long long total = (unsigned long long)n * (n ? n - 1 : 0) / 2;
        if (total > (unsigned long long)c->sp.max_pairs) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_TOO_MANY_PAIRS);
        v = (uint64_t *)malloc((total ? total : 1) * sizeof *v);
        if (!v) return uf_fail(UF_ERR_BUFFER, NULL);
        for (i = 0; i < n; i++) for (j = i + 1; j < n; j++) v[len++] = ((uint64_t)i << 32) | (uint64_t)j;
        *out = v;
        *outn = len;
        return UF_OK;
    }
    cap = (size_t)c->sp.max_pairs * 2 + 16;
    v = (uint64_t *)malloc(cap * sizeof *v);
    if (!v) return uf_fail(UF_ERR_BUFFER, NULL);
    for (b = 0; b < c->sp.nblock; b++) {
        keyed_t *ks = (keyed_t *)malloc((n + 1) * sizeof *ks);
        size_t nk = 0, x, y, z;
        int rc = UF_OK;
        if (!ks) { free(v); return uf_fail(UF_ERR_BUFFER, NULL); }
        for (i = 0; i < n && rc == UF_OK; i++) {
            char *k = NULL;
            rc = block_key(&c->sp.block[b], cell_of(&t->rows[i], c->sp.block[b].col), &k);
            if (rc == UF_OK && k) { ks[nk].key = k; ks[nk].idx = i; nk++; }
        }
        if (rc == UF_OK) {
            qsort(ks, nk, sizeof *ks, cmp_keyed);
            for (x = 0; x < nk && rc == UF_OK; x = z) {
                for (z = x + 1; z < nk && strcmp(ks[z].key, ks[x].key) == 0; z++) {}
                for (y = x; y < z && rc == UF_OK; y++) {
                    size_t w;
                    for (w = y + 1; w < z; w++) {
                        if (len >= cap) {
                            len = sort_unique(v, len);
                            if (len > (size_t)c->sp.max_pairs) { rc = uf_fail(UF_ERR_INVALID, UF_DOITSU_E_TOO_MANY_PAIRS); break; }
                        }
                        v[len++] = ((uint64_t)ks[y].idx << 32) | (uint64_t)ks[w].idx;
                    }
                }
            }
        }
        for (i = 0; i < nk; i++) free(ks[i].key);
        free(ks);
        if (rc != UF_OK) { free(v); return rc; }
    }
    len = sort_unique(v, len);
    if (len > (size_t)c->sp.max_pairs) { free(v); return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_TOO_MANY_PAIRS); }
    *out = v;
    *outn = len;
    return UF_OK;
}

typedef struct { size_t i, j; int score; } edge_t;

/* 準備: spec・列の範囲・正規化・比べる組の点数。edges にしきい値以上の組（候補の順）を入れる */
static int prepare(ctx_t *c, const uf_doitsu_table *t, const char *spec, edge_t **edges, size_t *nedges)
{
    static const char *const allowed[] = {"fields", "threshold", "block", "max_pairs", NULL};
    size_t i, w = 0, k, nc = 0;
    uint64_t *cand = NULL;
    edge_t *ed = NULL;
    int per[MAX_FIELDS];
    int rc;
    *edges = NULL;
    *nedges = 0;
    if (!t || !spec || (t->nrows && !t->rows)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    memset(c, 0, sizeof *c);
    rc = parse_spec(spec, allowed, &c->sp);
    if (rc != UF_OK) return rc;
    if (t->nrows) {
        for (i = 0; i < t->nrows; i++) if (t->rows[i].ncells > w) w = t->rows[i].ncells;
        for (k = 0; k < c->sp.nfields; k++) if ((size_t)c->sp.fields[k].col > w) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_COLUMN_BEYOND_WIDTH);
        for (k = 0; k < c->sp.nblock; k++) if ((size_t)c->sp.block[k].col > w) return uf_fail(UF_ERR_INVALID, UF_DOITSU_E_COLUMN_BEYOND_WIDTH);
    }
    c->n = t->nrows;
    c->vals = (nval_t *)calloc((c->n ? c->n : 1) * (c->sp.nfields ? c->sp.nfields : 1), sizeof *c->vals);
    if (!c->vals) return uf_fail(UF_ERR_BUFFER, NULL);
    for (i = 0; i < c->n && rc == UF_OK; i++) rc = norm_row(c, i, &t->rows[i]);
    if (rc == UF_OK) rc = scratch_alloc(c);
    if (rc == UF_OK) rc = candidates(c, t, &cand, &nc);
    if (rc != UF_OK) { free(cand); ctx_free(c); return rc; }
    ed = (edge_t *)malloc((nc ? nc : 1) * sizeof *ed);
    if (!ed) { free(cand); ctx_free(c); return uf_fail(UF_ERR_BUFFER, NULL); }
    for (i = 0; i < nc; i++) {
        size_t a = (size_t)(cand[i] >> 32), b = (size_t)(cand[i] & 0xFFFFFFFFu);
        int s = score_rows(c, a, b, per);
        if (s >= c->sp.threshold) { ed[*nedges].i = a; ed[*nedges].j = b; ed[*nedges].score = s; (*nedges)++; }
    }
    free(cand);
    *edges = ed;
    return UF_OK;
}

static size_t find_root(size_t *parent, size_t x)
{
    while (parent[x] != x) {
        parent[x] = parent[parent[x]];
        x = parent[x];
    }
    return x;
}

/* ---- cluster.group ---------------------------------------------------- */

static int uf_doitsu_cluster_group_body(const uf_doitsu_table *t, const char *spec, uf_doitsu_group_row **out, size_t *outn)
{
    ctx_t c;
    edge_t *ed = NULL;
    size_t ne = 0, n, i, e;
    size_t *parent = NULL;
    int *bscore = NULL;
    long *bwith = NULL;
    uf_doitsu_group_row *res = NULL;
    int per[MAX_FIELDS];
    int rc;
    if (!out || !outn) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    *out = NULL;
    *outn = 0;
    rc = prepare(&c, t, spec, &ed, &ne);
    if (rc != UF_OK) return rc;
    n = t->nrows;
    parent = (size_t *)malloc((n + 1) * sizeof *parent);
    bscore = (int *)calloc(n + 1, sizeof *bscore);
    bwith = (long *)malloc((n + 1) * sizeof *bwith);
    res = (uf_doitsu_group_row *)calloc(n + 1, sizeof *res);
    if (!parent || !bscore || !bwith || !res) { rc = uf_fail(UF_ERR_BUFFER, NULL); goto done; }
    for (i = 0; i < n; i++) { parent[i] = i; bwith[i] = -1; }
    for (e = 0; e < ne; e++) {
        size_t ri = find_root(parent, ed[e].i), rj = find_root(parent, ed[e].j);
        int k;
        if (ri != rj) {
            if (ri < rj) parent[rj] = ri; else parent[ri] = rj;
        }
        for (k = 0; k < 2; k++) {
            size_t a = k == 0 ? ed[e].i : ed[e].j, b = k == 0 ? ed[e].j : ed[e].i;
            if (bwith[a] < 0 || ed[e].score > bscore[a] || (ed[e].score == bscore[a] && (long)b < bwith[a])) {
                bscore[a] = ed[e].score;
                bwith[a] = (long)b;
            }
        }
    }
    for (i = 0; i < n; i++) {
        size_t rep = find_root(parent, i);
        int rs = rep == i ? 100 : score_rows(&c, i, rep, per);
        res[i].index = i + 1;
        res[i].cluster = rep + 1;
        res[i].representative = rep + 1;
        res[i].representative_score = rs;
        if (bwith[i] >= 0) { res[i].partner = (size_t)bwith[i] + 1; res[i].partner_score = bscore[i]; }
    }
    *out = res;
    *outn = n;
    res = NULL;
done:
    free(res);
    free(parent);
    free(bscore);
    free(bwith);
    free(ed);
    ctx_free(&c);
    return rc;
}

int uf_doitsu_cluster_group(const uf_doitsu_table *t, const char *spec, uf_doitsu_group_row **out, size_t *outn)
{
    int rc = uf_doitsu_cluster_group_body(t, spec, out, outn);
    if (rc < 0) UF_LOOK(UF_DOITSU_LOOK_CLUSTER_GROUP, "ns", (t ? t->nrows : (size_t)0), spec);
    return rc;
}

void uf_doitsu_free_group(uf_doitsu_group_row *rows, size_t n)
{
    (void)n;
    free(rows);
}

/* ---- cluster.pairs ---------------------------------------------------- */

static int uf_doitsu_cluster_pairs_body(const uf_doitsu_table *t, const char *spec, uf_doitsu_pair_row **out, size_t *outn)
{
    ctx_t c;
    edge_t *ed = NULL;
    size_t ne = 0, e;
    uf_doitsu_pair_row *res = NULL;
    int per[MAX_FIELDS];
    int rc;
    if (!out || !outn) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    *out = NULL;
    *outn = 0;
    rc = prepare(&c, t, spec, &ed, &ne);
    if (rc != UF_OK) return rc;
    res = (uf_doitsu_pair_row *)calloc(ne + 1, sizeof *res);
    if (!res) { rc = uf_fail(UF_ERR_BUFFER, NULL); goto done; }
    for (e = 0; e < ne; e++) {
        char buf[UF_DOITSU_DETAIL_MAX];
        (void)score_rows(&c, ed[e].i, ed[e].j, per);
        rc = format_detail(&c.sp, per, buf, sizeof buf);
        if (rc != UF_OK) break;
        res[e].a = ed[e].i + 1;
        res[e].b = ed[e].j + 1;
        res[e].score = ed[e].score;
        res[e].detail = dupstr(buf);
        if (!res[e].detail) { rc = uf_fail(UF_ERR_BUFFER, NULL); break; }
    }
    if (rc != UF_OK) {
        uf_doitsu_free_pairs(res, ne);
        res = NULL;
    } else {
        *out = res;
        *outn = ne;
        res = NULL;
    }
done:
    free(res);
    free(ed);
    ctx_free(&c);
    return rc;
}

int uf_doitsu_cluster_pairs(const uf_doitsu_table *t, const char *spec, uf_doitsu_pair_row **out, size_t *outn)
{
    int rc = uf_doitsu_cluster_pairs_body(t, spec, out, outn);
    if (rc < 0) UF_LOOK(UF_DOITSU_LOOK_CLUSTER_PAIRS, "ns", (t ? t->nrows : (size_t)0), spec);
    return rc;
}

void uf_doitsu_free_pairs(uf_doitsu_pair_row *rows, size_t n)
{
    size_t i;
    if (!rows) return;
    for (i = 0; i < n; i++) free(rows[i].detail);
    free(rows);
}
