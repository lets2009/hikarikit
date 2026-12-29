/*
 * JP Hikari Kit 業務計算の共通部品（C 版）  bizcore
 * 使い方・作りの考え方は include/uf_bizcore.h。手本は Python 版 python/hikarikit/bizcore/。
 */
#include "uf_bizcore.h"
#include "uf_error.h"

#include <limits.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "uf_bizcore_errors.h"
#include "uf_com_errors.h"

/* ======================================================================
 * エラー
 * ====================================================================== */

void uf_err_init(uf_err *e)
{
    if (!e) return;
    e->kind = 0;
    e->where = NULL;
    e->msg[0] = '\0';
    e->code = NULL;
}

void uf_err_free(uf_err *e)
{
    if (!e) return;
    free(e->where);
    e->where = NULL;
    e->kind = 0;
    e->msg[0] = '\0';
    e->code = NULL;
}

static const char *kind_name(int kind)
{
    switch (kind) {
    case UF_ERR_RANGE: return "RANGE";
    case UF_ERR_INVALID: return "INVALID";
    case UF_ERR_PARSE: return "PARSE";
    case UF_ERR_PROTOCOL: return "PROTOCOL";
    case UF_ERR_NOMEM: return "NOMEM";
    default: return "INTERNAL";
    }
}

static const char *default_msg(int kind)
{
    switch (kind) {
    case UF_ERR_RANGE: return "範囲の外です";
    case UF_ERR_INVALID: return "不正な値です";
    case UF_ERR_PARSE: return "読み取れません";
    case UF_ERR_PROTOCOL: return "表の列の数が違います";
    default: return "メモリが足りません";   /* UF_ERR_NOMEM（ほかの種類は uf_throw が INVALID にそろえる） */
    }
}

char *uf_err_code(const uf_err *e)
{
    const char *k = kind_name(e->kind);
    size_t n = strlen(k) + 2 + (e->where ? strlen(e->where) + 1 : 0);
    char *s = (char *)malloc(n);
    if (!s) return NULL;
    strcpy(s, "!");
    strcat(s, k);
    if (e->where) {
        strcat(s, "@");
        strcat(s, e->where);
    }
    return s;
}

/* ======================================================================
 * 文脈
 * ====================================================================== */

struct uf_blk {
    uf_blk *next;
    size_t cap, used;
    /* 続けてデータ（16 バイト境界） */
};

struct uf_xnode {
    uf_xnode *next;
    void *p;
};

#define BLK_HDR ((sizeof(uf_blk) + 15u) & ~(size_t)15u)
#define BLK_MIN (64u * 1024u)

void uf_ctx_init(uf_ctx *c)
{
    c->blocks = NULL;
    c->xs = NULL;
    uf_err_init(&c->scratch);
    uf_err_init(&c->pending);
}

static void free_blocks(uf_ctx *c)
{
    while (c->blocks) {
        uf_blk *b = c->blocks;
        c->blocks = b->next;
        free(b);
    }
}

static void free_xs(uf_ctx *c, int free_values)
{
    while (c->xs) {
        uf_xnode *x = c->xs;
        c->xs = x->next;
        if (free_values) free(x->p);
        free(x);
    }
}

int uf_ctx_fail(uf_ctx *c, uf_err *err)
{
    int kind = c->pending.kind ? c->pending.kind : UF_ERR_INVALID;
    free_blocks(c);
    free_xs(c, 1);
    uf_err_free(&c->scratch);
    if (err) {
        err->kind = kind;
        err->where = c->pending.where;
        snprintf(err->msg, sizeof err->msg, "%s", c->pending.msg);
        err->code = c->pending.code;
    } else {
        free(c->pending.where);
    }
    c->pending.where = NULL;
    return uf_fail(kind, c->pending.code);
}

int uf_ctx_done(uf_ctx *c, uf_err *err)
{
    free_blocks(c);
    free_xs(c, 0);
    uf_err_free(&c->scratch);
    uf_err_free(&c->pending);
    if (err) uf_err_init(err);
    return UF_OK;
}

static void set_pending(uf_ctx *c, int kind, const char *where, const char *msg)
{
    uf_err_free(&c->pending);
    c->pending.kind = kind;
    c->pending.code = NULL;
    if (where) {
        size_t n = strlen(where);
        c->pending.where = (char *)malloc(n + 1);
        if (c->pending.where) memcpy(c->pending.where, where, n + 1);
    }
    snprintf(c->pending.msg, sizeof c->pending.msg, "%s", msg ? msg : default_msg(kind));
}

void uf_throw(uf_ctx *c, int kind, const char *where, const char *msg)
{
    if (kind >= 0) kind = UF_ERR_INVALID;
    if (kind == UF_ERR_BUFFER) kind = UF_ERR_INVALID;
    set_pending(c, kind, where, msg);
    longjmp(c->jb, 1);
}

void uf_throw_code(uf_ctx *c, const char *code, int kind, const char *where, const char *msg)
{
    if (kind >= 0) kind = UF_ERR_INVALID;
    if (kind == UF_ERR_BUFFER) kind = UF_ERR_INVALID;
    set_pending(c, kind, where, msg);
    c->pending.code = code;
    longjmp(c->jb, 1);
}

void uf_range(uf_ctx *c) { uf_throw(c, UF_ERR_RANGE, NULL, NULL); }
void uf_range_msg(uf_ctx *c, const char *msg) { uf_throw(c, UF_ERR_RANGE, NULL, msg); }
void uf_invalid(uf_ctx *c, const char *where) { uf_throw(c, UF_ERR_INVALID, where, NULL); }
void uf_invalid_msg(uf_ctx *c, const char *where, const char *msg) { uf_throw(c, UF_ERR_INVALID, where, msg); }
void uf_parse_err(uf_ctx *c, const char *msg) { uf_throw(c, UF_ERR_PARSE, NULL, msg); }
void uf_shape(uf_ctx *c, const char *msg) { uf_throw(c, UF_ERR_PROTOCOL, NULL, msg); }

void uf_range_code(uf_ctx *c, const char *code) { uf_throw_code(c, code, UF_ERR_RANGE, NULL, NULL); }
void uf_range_msg_code(uf_ctx *c, const char *code, const char *msg) { uf_throw_code(c, code, UF_ERR_RANGE, NULL, msg); }
void uf_invalid_code(uf_ctx *c, const char *code, const char *where) { uf_throw_code(c, code, UF_ERR_INVALID, where, NULL); }
void uf_invalid_msg_code(uf_ctx *c, const char *code, const char *where, const char *msg) { uf_throw_code(c, code, UF_ERR_INVALID, where, msg); }
void uf_parse_code(uf_ctx *c, const char *code, const char *msg) { uf_throw_code(c, code, UF_ERR_PARSE, NULL, msg); }

void uf_invalidf_code(uf_ctx *c, const char *code, const char *msg, const char *where_fmt, ...)
{
    char buf[512];
    va_list ap;
    va_start(ap, where_fmt);
    vsnprintf(buf, sizeof buf, where_fmt, ap);
    va_end(ap);
    uf_throw_code(c, code, UF_ERR_INVALID, buf, msg);
}

void uf_invalidf(uf_ctx *c, const char *msg, const char *where_fmt, ...)
{
    char buf[512];
    va_list ap;
    va_start(ap, where_fmt);
    vsnprintf(buf, sizeof buf, where_fmt, ap);
    va_end(ap);
    uf_throw(c, UF_ERR_INVALID, buf, msg);
}

uf_err *uf_cerr(uf_ctx *c)
{
    uf_err_free(&c->scratch);
    return &c->scratch;
}

void uf_chk(uf_ctx *c, int rc)
{
    if (rc == 0) return;
    if (rc > 0) return;
    if (c->scratch.kind == rc) {
        uf_err_free(&c->pending);
        c->pending.kind = rc;
        c->pending.code = c->scratch.code ? c->scratch.code : uf_last_error_code();
        c->pending.where = c->scratch.where;
        snprintf(c->pending.msg, sizeof c->pending.msg, "%s", c->scratch.msg[0] ? c->scratch.msg : default_msg(rc));
        c->scratch.where = NULL;
        c->scratch.kind = 0;
        longjmp(c->jb, 1);
    }
    uf_err_free(&c->scratch);
    uf_throw_code(c, uf_last_error_code(), rc, NULL, NULL);
}

/* ---- 一時メモリ ---- */

static void *raw_alloc(uf_ctx *c, size_t n)
{
    uf_blk *b = c->blocks;
    void *p;
    if (n > ((size_t)-1) / 4) uf_throw(c, UF_ERR_NOMEM, NULL, NULL);
    n = (n + 15u) & ~(size_t)15u;
    if (n == 0) n = 16;
    if (!b || b->cap - b->used < n) {
        size_t cap = n + BLK_HDR > BLK_MIN ? n + BLK_HDR : BLK_MIN;
        uf_blk *nb = (uf_blk *)malloc(cap);
        if (!nb) uf_throw(c, UF_ERR_NOMEM, NULL, NULL);
        nb->next = c->blocks;
        nb->cap = cap;
        nb->used = BLK_HDR;
        c->blocks = nb;
        b = nb;
    }
    p = (char *)b + b->used;
    b->used += n;
    return p;
}

void *uf_alloc(uf_ctx *c, size_t n)
{
    void *p = raw_alloc(c, n);
    memset(p, 0, n);
    return p;
}

char *uf_strndup(uf_ctx *c, const char *s, size_t n)
{
    char *p = (char *)raw_alloc(c, n + 1);
    memcpy(p, s, n);
    p[n] = '\0';
    return p;
}

char *uf_strdup(uf_ctx *c, const char *s) { return uf_strndup(c, s, strlen(s)); }

char *uf_sprintf(uf_ctx *c, const char *fmt, ...)
{
    va_list ap, ap2;
    int n;
    char *p;
    va_start(ap, fmt);
    va_copy(ap2, ap);
    n = vsnprintf(NULL, 0, fmt, ap);
    va_end(ap);
    if (n < 0) n = 0;
    p = (char *)raw_alloc(c, (size_t)n + 1);
    vsnprintf(p, (size_t)n + 1, fmt, ap2);
    va_end(ap2);
    return p;
}

uf_mark uf_ctx_mark(uf_ctx *c)
{
    uf_mark m;
    m.blk = c->blocks;
    m.used = c->blocks ? c->blocks->used : 0;
    return m;
}

void uf_ctx_release(uf_ctx *c, uf_mark m)
{
    while (c->blocks != m.blk) {
        uf_blk *b = c->blocks;
        c->blocks = b->next;
        free(b);
    }
    if (c->blocks) c->blocks->used = m.used;
}

/* ---- 呼び出し側へ返すもの ---- */

void *uf_adopt(uf_ctx *c, void *p)
{
    uf_xnode *x;
    if (!p) return p;
    x = (uf_xnode *)malloc(sizeof *x);
    if (!x) {
        free(p);
        uf_throw(c, UF_ERR_NOMEM, NULL, NULL);
    }
    x->p = p;
    x->next = c->xs;
    c->xs = x;
    return p;
}

void *uf_xalloc(uf_ctx *c, size_t n)
{
    void *p = calloc(n ? n : 1, 1);
    if (!p) uf_throw(c, UF_ERR_NOMEM, NULL, NULL);
    return uf_adopt(c, p);
}

char *uf_xstrndup(uf_ctx *c, const char *s, size_t n)
{
    char *p = (char *)uf_xalloc(c, n + 1);
    memcpy(p, s, n);
    return p;
}

char *uf_xstrdup(uf_ctx *c, const char *s) { return uf_xstrndup(c, s, strlen(s)); }

void uf_free(void *p) { free(p); }

/* ======================================================================
 * 多倍長の整数
 * ====================================================================== */

#define B32 4294967296ULL

static size_t trim_n(const uint32_t *d, size_t n)
{
    while (n && d[n - 1] == 0) n--;
    return n;
}

static uf_big *big_make(uf_ctx *c, int neg, uint32_t *d, size_t n)
{
    uf_big *r = (uf_big *)raw_alloc(c, sizeof *r);
    n = trim_n(d, n);
    r->d = d;
    r->n = n;
    r->neg = n ? neg : 0;
    return r;
}

static uint32_t *limbs(uf_ctx *c, size_t n)
{
    return (uint32_t *)uf_alloc(c, (n ? n : 1) * sizeof(uint32_t));
}

uf_big *uf_big_from_ull(uf_ctx *c, unsigned long long v)
{
    uint32_t *d = limbs(c, 2);
    d[0] = (uint32_t)(v & 0xffffffffu);
    d[1] = (uint32_t)(v >> 32);
    return big_make(c, 0, d, 2);
}

uf_big *uf_big_from_ll(uf_ctx *c, long long v)
{
    unsigned long long u = v < 0 ? (unsigned long long)(-(v + 1)) + 1ULL : (unsigned long long)v;
    uf_big *r = uf_big_from_ull(c, u);
    if (v < 0 && r->n) r->neg = 1;
    return r;
}

/* d[0..n) に mul を掛けて add を足す（容量は足りている前提）。新しい長さを返す */
static size_t mag_mul_add_small(uint32_t *d, size_t n, uint32_t mul, uint32_t add)
{
    unsigned long long carry = add;
    size_t i;
    for (i = 0; i < n; i++) {
        unsigned long long t = (unsigned long long)d[i] * mul + carry;
        d[i] = (uint32_t)(t & 0xffffffffu);
        carry = t >> 32;
    }
    if (carry) d[n++] = (uint32_t)carry;
    return n;
}

uf_big *uf_big_from_digits(uf_ctx *c, const char *digits, size_t n)
{
    uint32_t *d = limbs(c, n / 9 + 3);
    size_t len = 0, i = 0;
    while (i < n) {
        size_t k = n - i < 9 ? n - i : 9, j;
        uint32_t chunk = 0, mul = 1;
        for (j = 0; j < k; j++) {
            chunk = chunk * 10 + (uint32_t)(digits[i + j] - '0');
            mul *= 10;
        }
        len = mag_mul_add_small(d, len, mul, chunk);
        i += k;
    }
    return big_make(c, 0, d, len);
}

uf_big *uf_big_pow10(uf_ctx *c, unsigned k)
{
    uint32_t *d = limbs(c, k / 9 + 3);
    size_t len = 1;
    d[0] = 1;
    while (k >= 9) { len = mag_mul_add_small(d, len, 1000000000u, 0); k -= 9; }
    {
        uint32_t m = 1;
        while (k--) m *= 10;
        if (m > 1) len = mag_mul_add_small(d, len, m, 0);
    }
    return big_make(c, 0, d, len);
}

static uint32_t *dup_limbs(uf_ctx *c, const uf_big *a)
{
    uint32_t *d = limbs(c, a->n);
    if (a->n) memcpy(d, a->d, a->n * sizeof(uint32_t));
    return d;
}

uf_big *uf_big_neg(uf_ctx *c, const uf_big *a) { return big_make(c, !a->neg, dup_limbs(c, a), a->n); }
uf_big *uf_big_abs(uf_ctx *c, const uf_big *a) { return big_make(c, 0, dup_limbs(c, a), a->n); }

static int mag_cmp(const uint32_t *a, size_t an, const uint32_t *b, size_t bn)
{
    size_t i;
    if (an != bn) return an < bn ? -1 : 1;
    for (i = an; i-- > 0;) {
        if (a[i] != b[i]) return a[i] < b[i] ? -1 : 1;
    }
    return 0;
}

static uf_big *mag_add(uf_ctx *c, const uf_big *a, const uf_big *b, int neg)
{
    size_t n = a->n > b->n ? a->n : b->n, i;
    uint32_t *d = limbs(c, n + 1);
    unsigned long long carry = 0;
    for (i = 0; i < n; i++) {
        unsigned long long t = carry + (i < a->n ? a->d[i] : 0) + (i < b->n ? b->d[i] : 0);
        d[i] = (uint32_t)(t & 0xffffffffu);
        carry = t >> 32;
    }
    d[n] = (uint32_t)carry;
    return big_make(c, neg, d, n + 1);
}

/* |a| >= |b| */
static uf_big *mag_sub(uf_ctx *c, const uf_big *a, const uf_big *b, int neg)
{
    uint32_t *d = limbs(c, a->n);
    long long borrow = 0;
    size_t i;
    for (i = 0; i < a->n; i++) {
        long long t = (long long)a->d[i] - (i < b->n ? (long long)b->d[i] : 0) - borrow;
        if (t < 0) { t += (long long)B32; borrow = 1; } else borrow = 0;
        d[i] = (uint32_t)t;
    }
    return big_make(c, neg, d, a->n);
}

uf_big *uf_big_add(uf_ctx *c, const uf_big *a, const uf_big *b)
{
    if (a->neg == b->neg) return mag_add(c, a, b, a->neg);
    {
        int m = mag_cmp(a->d, a->n, b->d, b->n);
        if (m == 0) return big_make(c, 0, limbs(c, 1), 0);
        if (m > 0) return mag_sub(c, a, b, a->neg);
        return mag_sub(c, b, a, b->neg);
    }
}

uf_big *uf_big_sub(uf_ctx *c, const uf_big *a, const uf_big *b)
{
    uf_big nb;
    nb.neg = b->n ? !b->neg : 0;
    nb.n = b->n;
    nb.d = b->d;
    return uf_big_add(c, a, &nb);
}

uf_big *uf_big_mul(uf_ctx *c, const uf_big *a, const uf_big *b)
{
    size_t n = a->n + b->n, i, j;
    uint32_t *d;
    if (!a->n || !b->n) return big_make(c, 0, limbs(c, 1), 0);
    d = limbs(c, n);
    for (i = 0; i < a->n; i++) {
        unsigned long long carry = 0, ai = a->d[i];
        for (j = 0; j < b->n; j++) {
            unsigned long long t = ai * b->d[j] + d[i + j] + carry;
            d[i + j] = (uint32_t)(t & 0xffffffffu);
            carry = t >> 32;
        }
        d[i + b->n] = (uint32_t)carry;
    }
    return big_make(c, a->neg != b->neg, d, n);
}

uf_big *uf_big_mul_ll(uf_ctx *c, const uf_big *a, long long b)
{
    return uf_big_mul(c, a, uf_big_from_ll(c, b));
}

/* 絶対値の割り算（Knuth のアルゴリズム D）。v は 0 でない */
static void mag_divmod(uf_ctx *c, const uint32_t *u, size_t un, const uint32_t *v, size_t vn,
                       uint32_t **qd, size_t *qn, uint32_t **rd, size_t *rn)
{
    uint32_t *q, *r;
    size_t i;
    if (mag_cmp(u, un, v, vn) < 0) {
        q = limbs(c, 1);
        r = limbs(c, un);
        if (un) memcpy(r, u, un * sizeof(uint32_t));
        *qd = q; *qn = 0; *rd = r; *rn = un;
        return;
    }
    if (vn == 1) {
        unsigned long long rem = 0, dv = v[0];
        q = limbs(c, un);
        for (i = un; i-- > 0;) {
            unsigned long long cur = (rem << 32) | u[i];
            q[i] = (uint32_t)(cur / dv);
            rem = cur % dv;
        }
        r = limbs(c, 1);
        r[0] = (uint32_t)rem;
        *qd = q; *qn = un; *rd = r; *rn = 1;
        return;
    }
    {
        unsigned s = 0;
        uint32_t top = v[vn - 1];
        uint32_t *vv, *uu;
        size_t j;
        while (!(top & 0x80000000u)) { top <<= 1; s++; }
        vv = limbs(c, vn);
        uu = limbs(c, un + 1);
        if (s) {
            for (i = vn - 1; i > 0; i--) vv[i] = (v[i] << s) | (v[i - 1] >> (32 - s));
            vv[0] = v[0] << s;
            uu[un] = u[un - 1] >> (32 - s);
            for (i = un - 1; i > 0; i--) uu[i] = (u[i] << s) | (u[i - 1] >> (32 - s));
            uu[0] = u[0] << s;
        } else {
            memcpy(vv, v, vn * sizeof(uint32_t));
            memcpy(uu, u, un * sizeof(uint32_t));
            uu[un] = 0;
        }
        q = limbs(c, un - vn + 1);
        for (j = un - vn + 1; j-- > 0;) {
            unsigned long long num = ((unsigned long long)uu[j + vn] << 32) | uu[j + vn - 1];
            unsigned long long qhat = num / vv[vn - 1], rhat = num % vv[vn - 1];
            long long borrow = 0;
            unsigned long long carry = 0;
            while (qhat >= B32 || qhat * vv[vn - 2] > ((rhat << 32) | uu[j + vn - 2])) {
                qhat--;
                rhat += vv[vn - 1];
                if (rhat >= B32) break;
            }
            for (i = 0; i < vn; i++) {
                unsigned long long p = qhat * vv[i] + carry;
                long long t;
                carry = p >> 32;
                t = (long long)uu[i + j] - borrow - (long long)(p & 0xffffffffu);
                if (t < 0) { t += (long long)B32; borrow = 1; } else borrow = 0;
                uu[i + j] = (uint32_t)t;
            }
            {
                long long t = (long long)uu[j + vn] - borrow - (long long)carry;
                if (t < 0) { t += (long long)B32; borrow = 1; } else borrow = 0;
                uu[j + vn] = (uint32_t)t;
            }
            if (borrow) {   /* 引きすぎ: 1 つ戻して足し直す */
                unsigned long long cy = 0;
                qhat--;
                for (i = 0; i < vn; i++) {
                    unsigned long long t = (unsigned long long)uu[i + j] + vv[i] + cy;
                    uu[i + j] = (uint32_t)(t & 0xffffffffu);
                    cy = t >> 32;
                }
                uu[j + vn] = (uint32_t)((unsigned long long)uu[j + vn] + cy);
            }
            q[j] = (uint32_t)qhat;
        }
        r = limbs(c, vn);
        if (s) {
            for (i = 0; i < vn; i++) r[i] = (uu[i] >> s) | (uint32_t)((unsigned long long)uu[i + 1] << (32 - s));
        } else {
            memcpy(r, uu, vn * sizeof(uint32_t));
        }
        *qd = q; *qn = un - vn + 1; *rd = r; *rn = vn;
    }
}

void uf_big_divmod_trunc(uf_ctx *c, const uf_big *a, const uf_big *b, uf_big **q, uf_big **r)
{
    uint32_t *qd, *rd;
    size_t qn, rn;
    if (b->n == 0) uf_throw_code(c, UF_BIZCORE_E_BAD_DIVISOR, UF_ERR_INVALID, NULL, "0 で割ることはできません");
    mag_divmod(c, a->d, a->n, b->d, b->n, &qd, &qn, &rd, &rn);
    if (q) *q = big_make(c, a->neg != b->neg, qd, qn);
    if (r) *r = big_make(c, a->neg, rd, rn);
}

void uf_big_divmod_floor(uf_ctx *c, const uf_big *a, const uf_big *b, uf_big **q, uf_big **r)
{
    uf_big *tq, *tr;
    uf_big_divmod_trunc(c, a, b, &tq, &tr);
    if (tr->n && (a->neg != b->neg)) {
        tq = uf_big_sub(c, tq, uf_big_from_ll(c, 1));
        tr = uf_big_add(c, tr, b);
    }
    if (q) *q = tq;
    if (r) *r = tr;
}

uf_big *uf_big_div_trunc(uf_ctx *c, const uf_big *a, const uf_big *b)
{
    uf_big *q;
    uf_big_divmod_trunc(c, a, b, &q, NULL);
    return q;
}

uf_big *uf_big_div_floor(uf_ctx *c, const uf_big *a, const uf_big *b)
{
    uf_big *q;
    uf_big_divmod_floor(c, a, b, &q, NULL);
    return q;
}

int uf_big_cmp(const uf_big *a, const uf_big *b)
{
    int m;
    if (a->neg != b->neg) return a->neg ? -1 : 1;
    m = mag_cmp(a->d, a->n, b->d, b->n);
    return a->neg ? -m : m;
}

int uf_big_sign(const uf_big *a) { return a->n == 0 ? 0 : (a->neg ? -1 : 1); }

static unsigned long long mag_u64(const uf_big *a) /* n <= 2 の前提 */
{
    unsigned long long v = 0;
    if (a->n > 0) v = a->d[0];
    if (a->n > 1) v |= (unsigned long long)a->d[1] << 32;
    return v;
}

int uf_big_fits_ll(const uf_big *a)
{
    return a->n <= 2 && mag_u64(a) <= (unsigned long long)UF_I64_MAX;
}

int uf_big_cmp_ll(const uf_big *a, long long b)
{
    unsigned long long ub;
    if (b == 0) return uf_big_sign(a);
    if (b > 0 && a->neg) return -1;
    if (b < 0 && !a->neg && a->n) return 1;
    if (b < 0 && a->n == 0) return 1;
    ub = b < 0 ? (unsigned long long)(-(b + 1)) + 1ULL : (unsigned long long)b;
    if (a->n > 2) return a->neg ? -1 : 1;
    {
        unsigned long long ua = mag_u64(a);
        int m = ua < ub ? -1 : ua > ub ? 1 : 0;
        return a->neg ? -m : m;
    }
}

long long uf_big_to_ll(uf_ctx *c, const uf_big *a)
{
    unsigned long long u;
    if (!uf_big_fits_ll(a)) uf_throw_code(c, UF_BIZCORE_E_INT64_OVERFLOW, UF_ERR_RANGE, NULL, "64 ビットの整数に入りません");
    u = mag_u64(a);
    return a->neg ? -(long long)u : (long long)u;
}

char *uf_big_to_str(uf_ctx *c, const uf_big *a)
{
    size_t n = a->n, cap, pos, i;
    uint32_t *t;
    char *buf;
    if (n == 0) return uf_strdup(c, "0");
    t = limbs(c, n);
    memcpy(t, a->d, n * sizeof(uint32_t));
    cap = n * 10 + 3;
    buf = (char *)uf_alloc(c, cap);
    pos = cap - 1;
    buf[pos] = '\0';
    while (n) {
        unsigned long long rem = 0;
        uint32_t chunk;
        int k;
        for (i = n; i-- > 0;) {
            unsigned long long cur = (rem << 32) | t[i];
            t[i] = (uint32_t)(cur / 1000000000u);
            rem = cur % 1000000000u;
        }
        n = trim_n(t, n);
        chunk = (uint32_t)rem;
        for (k = 0; k < 9; k++) {
            if (n == 0 && chunk == 0) break;
            buf[--pos] = (char)('0' + chunk % 10);
            chunk /= 10;
        }
    }
    if (a->neg) buf[--pos] = '-';
    return buf + pos;
}

size_t uf_big_bitlen(const uf_big *a)
{
    size_t bits;
    uint32_t top;
    if (!a->n) return 0;
    bits = (a->n - 1) * 32;
    for (top = a->d[a->n - 1]; top; top >>= 1) bits++;
    return bits;
}

/* ---- 端数処理 ---- */

static int round_up_flag(int is_odd_q, int cmp_twice_r_d, int mode)
{
    /* cmp_twice_r_d: 2r と d の比べ（-1・0・1）。r != 0 の前提 */
    if (mode == UF_RM_DOWN) return 0;
    if (mode == UF_RM_UP) return 1;
    if (cmp_twice_r_d != 0) return cmp_twice_r_d > 0;
    if (mode == UF_RM_HALF_UP) return 1;
    if (mode == UF_RM_HALF_EVEN) return is_odd_q;
    return 0;   /* UF_RM_HALF_DOWN */
}

uf_big *uf_big_round_div(uf_ctx *c, const uf_big *n, const uf_big *d, int mode)
{
    uf_big *an, *q, *r, *twice;
    if (d->neg || d->n == 0) uf_throw_code(c, UF_BIZCORE_E_BAD_DIVISOR, UF_ERR_INVALID, NULL, "割る数が 0 以下です");
    if (mode < 0 || mode > 4) uf_throw_code(c, UF_COM_E_BAD_ENUM, UF_ERR_INVALID, NULL, "端数処理の番号が不正です");
    an = uf_big_abs(c, n);
    uf_big_divmod_trunc(c, an, d, &q, &r);
    if (r->n) {
        twice = uf_big_mul_ll(c, r, 2);
        if (round_up_flag(q->n && (q->d[0] & 1u), uf_big_cmp(twice, d), mode))
            q = uf_big_add(c, q, uf_big_from_ll(c, 1));
    }
    return n->neg ? uf_big_neg(c, q) : q;
}

uf_big *uf_big_isqrt(uf_ctx *c, const uf_big *n)
{
    uf_big *x, *two;
    size_t bl, k;
    if (n->neg) uf_throw_code(c, UF_BIZCORE_E_NEGATIVE_SQRT, UF_ERR_INVALID, NULL, "負の数の平方根です");
    if (n->n == 0) return uf_big_from_ll(c, 0);
    bl = uf_big_bitlen(n);
    k = (bl + 1) / 2;
    {   /* x = 2^k */
        uint32_t *d = limbs(c, k / 32 + 1);
        d[k / 32] = (uint32_t)1u << (k % 32);
        x = big_make(c, 0, d, k / 32 + 1);
    }
    two = uf_big_from_ll(c, 2);
    for (;;) {
        uf_big *y = uf_big_div_trunc(c, uf_big_add(c, x, uf_big_div_trunc(c, n, x)), two);
        if (uf_big_cmp(y, x) >= 0) return x;
        x = y;
    }
}

/* ======================================================================
 * 整数の部品
 * ====================================================================== */

int uf_is_ascii_digits(const char *s)
{
    if (!s || !*s) return 0;
    for (; *s; s++) if (*s < '0' || *s > '9') return 0;
    return 1;
}

long long uf_check_i64(uf_ctx *c, long long x)
{
    if (x == (-UF_I64_MAX - 1)) uf_throw_code(c, UF_BIZCORE_E_INT64_OVERFLOW, UF_ERR_RANGE, NULL, "64 ビットの整数に入りません");
    return x;
}

void uf_check_long_arg(uf_ctx *c, long long x)
{
    if (x == (-UF_I64_MAX - 1)) uf_throw_code(c, UF_COM_E_INT64_MIN, UF_ERR_INVALID, NULL, "64 ビットの最小値は受けません");
}

int uf_check_round_mode(uf_ctx *c, long long mode, int allow_half_down)
{
    if (mode < 0 || mode > (allow_half_down ? 4 : 3)) uf_throw_code(c, UF_COM_E_BAD_ENUM, UF_ERR_INVALID, NULL, "端数処理の番号が不正です");
    return (int)mode;
}

static unsigned long long abs_u(long long n)
{
    return n < 0 ? (unsigned long long)(-(n + 1)) + 1ULL : (unsigned long long)n;
}

static int valid_mode(int mode) { return mode >= 0 && mode <= 4; }

long long uf_bz_round_div(uf_ctx *c, long long n, long long d, int mode)
{
    unsigned long long a, q, r, ud;
    if (d <= 0) uf_throw_code(c, UF_BIZCORE_E_BAD_DIVISOR, UF_ERR_INVALID, NULL, "割る数が 0 以下です");
    if (!valid_mode(mode)) uf_throw_code(c, UF_COM_E_BAD_ENUM, UF_ERR_INVALID, NULL, "端数処理の番号が不正です");
    a = abs_u(n);
    ud = (unsigned long long)d;
    q = a / ud;
    r = a % ud;
    if (r) {
        unsigned long long twice = r * 2;   /* r < d <= 2^63-1 なので入る */
        if (round_up_flag((int)(q & 1u), twice < ud ? -1 : twice > ud ? 1 : 0, mode)) q++;
    }
    if (q > (unsigned long long)UF_I64_MAX) uf_throw_code(c, UF_BIZCORE_E_ANSWER_OUT_OF_RANGE, UF_ERR_RANGE, NULL, "答えが範囲に入りません");
    return n < 0 ? -(long long)q : (long long)q;
}

/* 64 ビット × 64 ビット → 128 ビット */
static void mul64(unsigned long long a, unsigned long long b, unsigned long long *hi, unsigned long long *lo)
{
    unsigned long long a0 = a & 0xffffffffu, a1 = a >> 32, b0 = b & 0xffffffffu, b1 = b >> 32;
    unsigned long long p00 = a0 * b0, p01 = a0 * b1, p10 = a1 * b0, p11 = a1 * b1;
    unsigned long long mid = (p00 >> 32) + (p01 & 0xffffffffu) + (p10 & 0xffffffffu);
    *lo = (p00 & 0xffffffffu) | (mid << 32);
    *hi = p11 + (p01 >> 32) + (p10 >> 32) + (mid >> 32);
}

long long uf_muldiv_limit_code(uf_ctx *c, long long a, long long b, long long cc, int mode, long long limit, const char *over_code)
{
    unsigned long long hi, lo, ud, q = 0, rem;
    int i;
    if (cc <= 0) uf_throw_code(c, UF_BIZCORE_E_BAD_DIVISOR, UF_ERR_INVALID, NULL, "割る数が 0 以下です");
    if (!valid_mode(mode)) uf_throw_code(c, UF_COM_E_BAD_ENUM, UF_ERR_INVALID, NULL, "端数処理の番号が不正です");
    mul64(abs_u(a), abs_u(b), &hi, &lo);
    ud = (unsigned long long)cc;
    if (hi >= ud) uf_throw_code(c, over_code, UF_ERR_RANGE, NULL, "答えが範囲に入りません");   /* 商が 64 ビットに入らない */
    if (hi == 0) {
        q = lo / ud;
        rem = lo % ud;
    } else {
        rem = hi;
        for (i = 63; i >= 0; i--) {
            rem = (rem << 1) | ((lo >> i) & 1u);   /* rem < ud <= 2^63 なので 64 ビットに入る */
            q <<= 1;
            if (rem >= ud) { rem -= ud; q |= 1u; }
        }
    }
    if (rem) {
        unsigned long long twice = rem * 2;
        if (round_up_flag((int)(q & 1u), twice < ud ? -1 : twice > ud ? 1 : 0, mode)) {
            if (q == (unsigned long long)-1) uf_throw_code(c, over_code, UF_ERR_RANGE, NULL, "答えが範囲に入りません");
            q++;
        }
    }
    if (q > (unsigned long long)UF_I64_MAX) uf_throw_code(c, over_code, UF_ERR_RANGE, NULL, "答えが範囲に入りません");
    {
        long long v = ((a < 0) != (b < 0)) ? -(long long)q : (long long)q;
        if (v > limit || v < -limit) uf_throw_code(c, over_code, UF_ERR_RANGE, NULL, "答えが範囲に入りません");
        return v;
    }
}

long long uf_muldiv_limit(uf_ctx *c, long long a, long long b, long long cc, int mode, long long limit)
{
    return uf_muldiv_limit_code(c, a, b, cc, mode, limit, UF_BIZCORE_E_ANSWER_OUT_OF_RANGE);
}

long long uf_muldiv(uf_ctx *c, long long a, long long b, long long cc, int mode)
{
    return uf_muldiv_limit(c, a, b, cc, mode, UF_I64_MAX);
}

unsigned long long uf_isqrt_ull(unsigned long long n)
{
    unsigned long long res = 0, bit = 1ULL << 62;
    while (bit > n) bit >>= 2;
    while (bit) {
        if (n >= res + bit) {
            n -= res + bit;
            res = (res >> 1) + bit;
        } else {
            res >>= 1;
        }
        bit >>= 2;
    }
    return res;
}

long long uf_pow10(uf_ctx *c, int k)
{
    long long v = 1;
    if (k < 0 || k > 18) uf_throw_code(c, UF_BIZCORE_E_VALUE_TOO_LARGE, UF_ERR_RANGE, NULL, "桁が大きすぎます");
    while (k--) v *= 10;
    return v;
}

long long uf_floor_div(long long a, long long b)
{
    long long q = a / b, r = a % b;
    if (r != 0 && ((r < 0) != (b < 0))) q--;
    return q;
}

long long uf_floor_mod(long long a, long long b)
{
    long long r = a % b;
    if (r != 0 && ((r < 0) != (b < 0))) r += b;
    return r;
}

long long uf_parse_int(uf_ctx *c, const char *s, long long lo, long long hi, const char *where, int range_is_error)
{
    size_t i = 0, n = s ? strlen(s) : 0;
    int neg = 0;
    long long v = 0;
    if (n && s[0] == '-') { neg = 1; i = 1; }
    if (i >= n || n - i > 18) uf_throw_code(c, UF_BIZCORE_E_NOT_INTEGER, UF_ERR_INVALID, where, "整数ではありません");
    for (; i < n; i++) {
        if (s[i] < '0' || s[i] > '9') uf_throw_code(c, UF_BIZCORE_E_NOT_INTEGER, UF_ERR_INVALID, where, "整数ではありません");
        v = v * 10 + (s[i] - '0');
    }
    if (neg) v = -v;
    if (lo != UF_NOLIM_LO && v < lo) uf_throw_code(c, UF_BIZCORE_E_INTEGER_NOT_ALLOWED, UF_ERR_INVALID, where, "範囲の外です");
    if (hi != UF_NOLIM_HI && v > hi) {
        if (range_is_error) uf_throw_code(c, UF_BIZCORE_E_INTEGER_TOO_LARGE, UF_ERR_RANGE, NULL, "範囲の外です");
        uf_throw_code(c, UF_BIZCORE_E_INTEGER_NOT_ALLOWED, UF_ERR_INVALID, where, "範囲の外です");
    }
    return v;
}

/* ======================================================================
 * 小数
 * ====================================================================== */

int uf_split_decimal(const char *s, int *neg, const char **ip, size_t *ip_n, const char **fp, size_t *fp_n)
{
    const char *p = s, *q;
    int ng = 0;
    if (!s) return 0;
    if (*p == '-') { ng = 1; p++; }
    q = p;
    while (*q >= '0' && *q <= '9') q++;
    if (q == p) return 0;
    if (neg) *neg = ng;
    if (ip) *ip = p;
    if (ip_n) *ip_n = (size_t)(q - p);
    if (*q == '\0') {
        if (fp) *fp = q;
        if (fp_n) *fp_n = 0;
        return 1;
    }
    if (*q != '.') return 0;
    q++;
    p = q;
    while (*q >= '0' && *q <= '9') q++;
    if (q == p || *q != '\0') return 0;
    if (fp) *fp = p;
    if (fp_n) *fp_n = (size_t)(q - p);
    return 1;
}

uf_big *uf_parse_decimal_parts(uf_ctx *c, const char *s, const char *where, int *scale)
{
    int neg;
    const char *ip, *fp;
    size_t ipn, fpn;
    char *digits;
    uf_big *v;
    if (!uf_split_decimal(s, &neg, &ip, &ipn, &fp, &fpn)) uf_throw_code(c, UF_BIZCORE_E_NOT_DECIMAL, UF_ERR_INVALID, where, "小数ではありません");
    digits = (char *)uf_alloc(c, ipn + fpn + 1);
    memcpy(digits, ip, ipn);
    memcpy(digits + ipn, fp, fpn);
    v = uf_big_from_digits(c, digits, ipn + fpn);
    if (neg) v = uf_big_neg(c, v);
    if (scale) *scale = (int)fpn;
    return v;
}

static long long parse_dec(uf_ctx *c, const char *s, int scale, int allow_neg, const char *where, int max_int_digits, int sat);

long long uf_parse_decimal(uf_ctx *c, const char *s, int scale, int allow_neg, const char *where, int max_int_digits)
{
    return parse_dec(c, s, scale, allow_neg, where, max_int_digits, 0);
}

long long uf_parse_decimal_sat(uf_ctx *c, const char *s, int scale, const char *where)
{
    return parse_dec(c, s, scale, 0, where, 0, 1);
}

static long long parse_dec(uf_ctx *c, const char *s, int scale, int allow_neg, const char *where, int max_int_digits, int sat)
{
    int neg;
    const char *ip, *fp;
    size_t ipn, fpn, lead = 0, i;
    char *digits;
    uf_big *v;
    if (!uf_split_decimal(s, &neg, &ip, &ipn, &fp, &fpn) || (neg && !allow_neg))
        uf_throw_code(c, UF_BIZCORE_E_NOT_DECIMAL, UF_ERR_INVALID, where, "小数ではありません");
    if (scale < 0) scale = 0;
    if (fpn > (size_t)scale) uf_throw_code(c, UF_BIZCORE_E_TOO_MANY_DECIMALS, UF_ERR_INVALID, where, "小数点以下の桁が多すぎます");
    while (lead < ipn && ip[lead] == '0') lead++;
    if (max_int_digits > 0 && ipn - lead > (size_t)max_int_digits) uf_throw_code(c, UF_BIZCORE_E_TOO_MANY_INT_DIGITS, UF_ERR_INVALID, where, "桁が多すぎます");
    digits = (char *)uf_alloc(c, ipn + (size_t)scale + 1);
    memcpy(digits, ip, ipn);
    memcpy(digits + ipn, fp, fpn);
    for (i = ipn + fpn; i < ipn + (size_t)scale; i++) digits[i] = '0';
    v = uf_big_from_digits(c, digits, ipn + (size_t)scale);
    if (neg) v = uf_big_neg(c, v);
    if (!uf_big_fits_ll(v)) {
        if (sat) return LLONG_MAX;
        uf_throw_code(c, UF_BIZCORE_E_TOO_MANY_INT_DIGITS, UF_ERR_INVALID, where, "桁が多すぎます");
    }
    return uf_big_to_ll(c, v);
}

static char *format_digits(uf_ctx *c, int neg, const char *digits, int scale, int trim)
{
    uf_sb b;
    size_t dn = strlen(digits), ipn, i;
    int nonzero = 0;
    for (i = 0; i < dn; i++) if (digits[i] != '0') { nonzero = 1; break; }
    uf_sb_init(c, &b);
    if (neg && nonzero) uf_sb_putc(c, &b, '-');
    if (scale <= 0) {
        uf_sb_put(c, &b, digits);
    } else {
        size_t sc = (size_t)scale, fn;
        const char *fpart;
        char *pad = NULL;
        if (dn < sc + 1) {
            pad = (char *)uf_alloc(c, sc + 2);
            memset(pad, '0', sc + 1 - dn);
            memcpy(pad + (sc + 1 - dn), digits, dn);
            digits = pad;
            dn = sc + 1;
        }
        ipn = dn - sc;
        fpart = digits + ipn;
        fn = sc;
        if (trim) while (fn > 0 && fpart[fn - 1] == '0') fn--;
        uf_sb_putn(c, &b, digits, ipn);
        if (fn) {
            uf_sb_putc(c, &b, '.');
            uf_sb_putn(c, &b, fpart, fn);
        }
    }
    return (char *)uf_sb_str(c, &b);
}

char *uf_format_decimal(uf_ctx *c, long long v, int scale, int trim)
{
    char tmp[32];
    snprintf(tmp, sizeof tmp, "%llu", abs_u(v));
    return format_digits(c, v < 0, tmp, scale, trim);
}

char *uf_format_decimal_big(uf_ctx *c, const uf_big *v, int scale, int trim)
{
    uf_big *a = uf_big_abs(c, v);
    return format_digits(c, v->neg, uf_big_to_str(c, a), scale, trim);
}

/* ======================================================================
 * spec
 * ====================================================================== */

static int in_list(const char *const *list, const char *name, size_t n)
{
    if (!list) return 0;
    for (; *list; list++) if (strlen(*list) == n && memcmp(*list, name, n) == 0) return 1;
    return 0;
}

uf_spec *uf_spec_parse(uf_ctx *c, const char *text, const char *const *allowed, const char *const *required, const char *where)
{
    uf_spec *sp = (uf_spec *)uf_alloc(c, sizeof *sp);
    size_t cap = 0;
    const char *p = text ? text : "";
    if (!where) where = "spec";
    while (*p) {
        const char *e = strchr(p, ';');
        size_t len = e ? (size_t)(e - p) : strlen(p), i;
        const char *eq;
        if (len > 0) {
            eq = (const char *)memchr(p, '=', len);
            if (!eq || eq == p) uf_throw_code(c, UF_BIZCORE_E_SPEC_SYNTAX, UF_ERR_INVALID, where, "spec の書き方が不正です");
            {
                size_t nl = (size_t)(eq - p);
                char *name = uf_strndup(c, p, nl);
                if (!in_list(allowed, p, nl)) uf_throw_code(c, UF_BIZCORE_E_SPEC_UNKNOWN_NAME, UF_ERR_INVALID, name, "spec の名前が不正です");
                for (i = 0; i < sp->n; i++)
                    if (strcmp(sp->names[i], name) == 0) uf_throw_code(c, UF_BIZCORE_E_SPEC_UNKNOWN_NAME, UF_ERR_INVALID, name, "spec の名前が不正です");
                if (sp->n == cap) {
                    size_t c1 = cap, c2 = cap;
                    sp->names = (char **)uf_grow(c, sp->names, &c1, sp->n + 1, sizeof(char *));
                    sp->values = (char **)uf_grow(c, sp->values, &c2, sp->n + 1, sizeof(char *));
                    cap = c1;
                }
                sp->names[sp->n] = name;
                sp->values[sp->n] = uf_strndup(c, eq + 1, len - nl - 1);
                sp->n++;
            }
        }
        if (!e) break;
        p = e + 1;
    }
    if (required) {
        const char *const *r;
        for (r = required; *r; r++)
            if (!uf_spec_has(sp, *r)) uf_throw_code(c, UF_BIZCORE_E_SPEC_MISSING_NAME, UF_ERR_INVALID, *r, "spec に必要な名前がありません");
    }
    return sp;
}

const char *uf_spec_get(const uf_spec *sp, const char *name)
{
    size_t i;
    for (i = 0; i < sp->n; i++) if (strcmp(sp->names[i], name) == 0) return sp->values[i];
    return NULL;
}

int uf_spec_has(const uf_spec *sp, const char *name) { return uf_spec_get(sp, name) != NULL; }

long long uf_spec_int(uf_ctx *c, const uf_spec *sp, const char *name, const uf_int_opt *o)
{
    const char *v = uf_spec_get(sp, name);
    uf_int_opt z;
    if (!o) { memset(&z, 0, sizeof z); o = &z; }
    if (!v) {
        if (!o->has_def) uf_throw_code(c, UF_BIZCORE_E_SPEC_MISSING_NAME, UF_ERR_INVALID, name, "spec に必要な名前がありません");
        return o->def;
    }
    return uf_parse_int(c, v, o->has_lo ? o->lo : UF_NOLIM_LO, o->has_hi ? o->hi : UF_NOLIM_HI, name, o->range_is_error);
}

long long uf_spec_decimal(uf_ctx *c, const uf_spec *sp, const char *name, int scale, int allow_neg, int has_def, long long def,
                          int max_int_digits)
{
    const char *v = uf_spec_get(sp, name);
    if (!v) {
        if (!has_def) uf_throw_code(c, UF_BIZCORE_E_SPEC_MISSING_NAME, UF_ERR_INVALID, name, "spec に必要な名前がありません");
        return def;
    }
    return uf_parse_decimal(c, v, scale, allow_neg, name, max_int_digits);
}

/* ======================================================================
 * 表
 * ====================================================================== */

void uf_rows_free(uf_rows *t)
{
    size_t i, j;
    if (!t) return;
    for (i = 0; i < t->n; i++) {
        for (j = 0; j < t->rows[i].n; j++) free(t->rows[i].cells[j]);
        free(t->rows[i].cells);
    }
    free(t->rows);
    t->rows = NULL;
    t->n = 0;
}

void uf_need_columns(uf_ctx *c, const uf_rows *t, size_t ncols)
{
    size_t i;
    for (i = 0; i < t->n; i++)
        if (t->rows[i].n != ncols) uf_throw(c, UF_ERR_PROTOCOL, NULL, "表の列の数が違います");
}

void uf_tb_init(uf_tb *t)
{
    t->rows = NULL;
    t->n = 0;
    t->cap = 0;
}

void uf_tb_add(uf_ctx *c, uf_tb *t, char **cells, size_t n)
{
    if (t->n == t->cap) t->rows = (uf_row *)uf_grow(c, t->rows, &t->cap, t->n + 1, sizeof(uf_row));
    t->rows[t->n].cells = cells;
    t->rows[t->n].n = n;
    t->n++;
}

void uf_tb_addv(uf_ctx *c, uf_tb *t, ...)
{
    va_list ap;
    const char *s;
    size_t n = 0, i = 0;
    char **cells;
    va_start(ap, t);
    while (va_arg(ap, const char *) != NULL) n++;
    va_end(ap);
    cells = (char **)uf_alloc(c, (n ? n : 1) * sizeof(char *));
    va_start(ap, t);
    while ((s = va_arg(ap, const char *)) != NULL) cells[i++] = uf_strdup(c, s);
    va_end(ap);
    uf_tb_add(c, t, cells, n);
}

void uf_rows_out(uf_ctx *c, const uf_tb *t, uf_rows *out)
{
    uf_rows r;
    size_t i, j;
    r.n = t->n;
    r.rows = (uf_row *)uf_xalloc(c, (t->n ? t->n : 1) * sizeof(uf_row));
    for (i = 0; i < t->n; i++) {
        r.rows[i].n = t->rows[i].n;
        r.rows[i].cells = (char **)uf_xalloc(c, (t->rows[i].n ? t->rows[i].n : 1) * sizeof(char *));
        for (j = 0; j < t->rows[i].n; j++) r.rows[i].cells[j] = uf_xstrdup(c, t->rows[i].cells[j]);
    }
    *out = r;
}

/* ======================================================================
 * 文字
 * ====================================================================== */

unsigned uf_utf8_next(const char **pp)
{
    const unsigned char *p = (const unsigned char *)*pp;
    unsigned c0 = p[0];
    unsigned cp;
    int need, i;
    if (c0 < 0x80) { *pp += 1; return c0; }
    if (c0 >= 0xC2 && c0 <= 0xDF) { need = 1; cp = c0 & 0x1Fu; }
    else if (c0 >= 0xE0 && c0 <= 0xEF) { need = 2; cp = c0 & 0x0Fu; }
    else if (c0 >= 0xF0 && c0 <= 0xF4) { need = 3; cp = c0 & 0x07u; }
    else { *pp += 1; return 0xFFFD; }
    for (i = 1; i <= need; i++) {
        if ((p[i] & 0xC0u) != 0x80u) { *pp += 1; return 0xFFFD; }
        cp = (cp << 6) | (p[i] & 0x3Fu);
    }
    if ((need == 2 && (cp < 0x800 || (cp >= 0xD800 && cp <= 0xDFFF))) || (need == 3 && (cp < 0x10000 || cp > 0x10FFFF))) {
        *pp += 1;
        return 0xFFFD;
    }
    *pp += need + 1;
    return cp;
}

const char *uf_utf8_skip(const char *s, size_t n)
{
    while (n-- > 0 && *s) uf_utf8_next(&s);
    return s;
}

size_t uf_utf8_len(const char *s)
{
    size_t n = 0;
    while (*s) { uf_utf8_next(&s); n++; }
    return n;
}

size_t uf_utf8_decode_n(uf_ctx *c, const char *s, size_t len, unsigned **cps)
{
    char *tmp = uf_strndup(c, s, len);   /* NUL 終端にそろえる（途中の NUL は文字列の終わりとして扱わない） */
    unsigned *out = (unsigned *)uf_alloc(c, (len + 1) * sizeof(unsigned));
    const char *p = tmp, *end = tmp + len;
    size_t n = 0;
    while (p < end) out[n++] = uf_utf8_next(&p);
    *cps = out;
    return n;
}

size_t uf_utf8_decode(uf_ctx *c, const char *s, unsigned **cps) { return uf_utf8_decode_n(c, s, strlen(s), cps); }

size_t uf_utf8_put(char *out, unsigned cp)
{
    if (cp > 0x10FFFF || (cp >= 0xD800 && cp <= 0xDFFF)) cp = 0xFFFD;
    if (cp < 0x80) { out[0] = (char)cp; return 1; }
    if (cp < 0x800) {
        out[0] = (char)(0xC0 | (cp >> 6));
        out[1] = (char)(0x80 | (cp & 0x3F));
        return 2;
    }
    if (cp < 0x10000) {
        out[0] = (char)(0xE0 | (cp >> 12));
        out[1] = (char)(0x80 | ((cp >> 6) & 0x3F));
        out[2] = (char)(0x80 | (cp & 0x3F));
        return 3;
    }
    out[0] = (char)(0xF0 | (cp >> 18));
    out[1] = (char)(0x80 | ((cp >> 12) & 0x3F));
    out[2] = (char)(0x80 | ((cp >> 6) & 0x3F));
    out[3] = (char)(0x80 | (cp & 0x3F));
    return 4;
}

char *uf_utf8_encode(uf_ctx *c, const unsigned *cps, size_t n)
{
    char *out = (char *)uf_alloc(c, n * 4 + 1), *w = out;
    size_t i;
    for (i = 0; i < n; i++) w += uf_utf8_put(w, cps[i]);
    *w = '\0';
    return out;
}

char *uf_fullwidth_to_half(uf_ctx *c, const char *s)
{
    unsigned *cps;
    size_t n = uf_utf8_decode(c, s, &cps), i;
    for (i = 0; i < n; i++) {
        if (cps[i] >= 0xFF01 && cps[i] <= 0xFF5E) cps[i] -= 0xFEE0;
        else if (cps[i] == 0x3000) cps[i] = ' ';
    }
    return uf_utf8_encode(c, cps, n);
}

/* ======================================================================
 * 文字列の組み立て
 * ====================================================================== */

void *uf_grow(uf_ctx *c, void *p, size_t *pcap, size_t need, size_t elem)
{
    size_t cap = *pcap, nc;
    void *q;
    if (need <= cap && p) return p;
    nc = cap ? cap * 2 : 8;
    if (nc < need) nc = need;
    q = uf_alloc(c, nc * elem);
    if (p && cap) memcpy(q, p, cap * elem);
    *pcap = nc;
    return q;
}

void uf_sb_init(uf_ctx *c, uf_sb *b)
{
    (void)c;
    b->p = NULL;
    b->len = 0;
    b->cap = 0;
}

void uf_sb_putn(uf_ctx *c, uf_sb *b, const char *s, size_t n)
{
    if (b->len + n + 1 > b->cap) {
        size_t nc = b->cap ? b->cap : 32;
        char *np;
        while (nc < b->len + n + 1) nc *= 2;
        np = (char *)uf_alloc(c, nc);
        if (b->len) memcpy(np, b->p, b->len);
        b->p = np;
        b->cap = nc;
    }
    if (n) memcpy(b->p + b->len, s, n);
    b->len += n;
    b->p[b->len] = '\0';
}

void uf_sb_put(uf_ctx *c, uf_sb *b, const char *s) { uf_sb_putn(c, b, s, strlen(s)); }
void uf_sb_putc(uf_ctx *c, uf_sb *b, char ch) { uf_sb_putn(c, b, &ch, 1); }

void uf_sb_printf(uf_ctx *c, uf_sb *b, const char *fmt, ...)
{
    va_list ap, ap2;
    int n;
    char *tmp;
    va_start(ap, fmt);
    va_copy(ap2, ap);
    n = vsnprintf(NULL, 0, fmt, ap);
    va_end(ap);
    if (n < 0) n = 0;
    tmp = (char *)uf_alloc(c, (size_t)n + 1);
    vsnprintf(tmp, (size_t)n + 1, fmt, ap2);
    va_end(ap2);
    uf_sb_putn(c, b, tmp, (size_t)n);
}

void uf_sb_put_cp(uf_ctx *c, uf_sb *b, unsigned cp)
{
    char t[4];
    size_t n = uf_utf8_put(t, cp);
    uf_sb_putn(c, b, t, n);
}

const char *uf_sb_str(uf_ctx *c, uf_sb *b)
{
    if (!b->p) uf_sb_putn(c, b, "", 0);
    return b->p;
}

/* ======================================================================
 * SHA-256
 * ====================================================================== */

static const uint32_t K256[64] = {
    0x428a2f98u, 0x71374491u, 0xb5c0fbcfu, 0xe9b5dba5u, 0x3956c25bu, 0x59f111f1u, 0x923f82a4u, 0xab1c5ed5u,
    0xd807aa98u, 0x12835b01u, 0x243185beu, 0x550c7dc3u, 0x72be5d74u, 0x80deb1feu, 0x9bdc06a7u, 0xc19bf174u,
    0xe49b69c1u, 0xefbe4786u, 0x0fc19dc6u, 0x240ca1ccu, 0x2de92c6fu, 0x4a7484aau, 0x5cb0a9dcu, 0x76f988dau,
    0x983e5152u, 0xa831c66du, 0xb00327c8u, 0xbf597fc7u, 0xc6e00bf3u, 0xd5a79147u, 0x06ca6351u, 0x14292967u,
    0x27b70a85u, 0x2e1b2138u, 0x4d2c6dfcu, 0x53380d13u, 0x650a7354u, 0x766a0abbu, 0x81c2c92eu, 0x92722c85u,
    0xa2bfe8a1u, 0xa81a664bu, 0xc24b8b70u, 0xc76c51a3u, 0xd192e819u, 0xd6990624u, 0xf40e3585u, 0x106aa070u,
    0x19a4c116u, 0x1e376c08u, 0x2748774cu, 0x34b0bcb5u, 0x391c0cb3u, 0x4ed8aa4au, 0x5b9cca4fu, 0x682e6ff3u,
    0x748f82eeu, 0x78a5636fu, 0x84c87814u, 0x8cc70208u, 0x90befffau, 0xa4506cebu, 0xbef9a3f7u, 0xc67178f2u};

#define ROR(x, n) (((x) >> (n)) | ((x) << (32 - (n))))

static void sha256_block(uint32_t h[8], const unsigned char *p)
{
    uint32_t w[64], a, b, c, d, e, f, g, hh;
    int i;
    for (i = 0; i < 16; i++)
        w[i] = ((uint32_t)p[4 * i] << 24) | ((uint32_t)p[4 * i + 1] << 16) | ((uint32_t)p[4 * i + 2] << 8) | p[4 * i + 3];
    for (i = 16; i < 64; i++) {
        uint32_t s0 = ROR(w[i - 15], 7) ^ ROR(w[i - 15], 18) ^ (w[i - 15] >> 3);
        uint32_t s1 = ROR(w[i - 2], 17) ^ ROR(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    a = h[0]; b = h[1]; c = h[2]; d = h[3]; e = h[4]; f = h[5]; g = h[6]; hh = h[7];
    for (i = 0; i < 64; i++) {
        uint32_t S1 = ROR(e, 6) ^ ROR(e, 11) ^ ROR(e, 25);
        uint32_t ch = (e & f) ^ (~e & g);
        uint32_t t1 = hh + S1 + ch + K256[i] + w[i];
        uint32_t S0 = ROR(a, 2) ^ ROR(a, 13) ^ ROR(a, 22);
        uint32_t mj = (a & b) ^ (a & c) ^ (b & c);
        uint32_t t2 = S0 + mj;
        hh = g; g = f; f = e; e = d + t1; d = c; c = b; b = a; a = t1 + t2;
    }
    h[0] += a; h[1] += b; h[2] += c; h[3] += d; h[4] += e; h[5] += f; h[6] += g; h[7] += hh;
}

void uf_sha256(const unsigned char *data, size_t n, unsigned char out[32])
{
    uint32_t h[8] = {0x6a09e667u, 0xbb67ae85u, 0x3c6ef372u, 0xa54ff53au, 0x510e527fu, 0x9b05688cu, 0x1f83d9abu, 0x5be0cd19u};
    unsigned char tail[128];
    size_t full = n / 64, rem = n % 64, i, tl;
    unsigned long long bits = (unsigned long long)n * 8ULL;
    for (i = 0; i < full; i++) sha256_block(h, data + 64 * i);
    memset(tail, 0, sizeof tail);
    if (rem) memcpy(tail, data + 64 * full, rem);
    tail[rem] = 0x80;
    tl = rem < 56 ? 64 : 128;
    for (i = 0; i < 8; i++) tail[tl - 1 - i] = (unsigned char)(bits >> (8 * i));
    sha256_block(h, tail);
    if (tl == 128) sha256_block(h, tail + 64);
    for (i = 0; i < 8; i++) {
        out[4 * i] = (unsigned char)(h[i] >> 24);
        out[4 * i + 1] = (unsigned char)(h[i] >> 16);
        out[4 * i + 2] = (unsigned char)(h[i] >> 8);
        out[4 * i + 3] = (unsigned char)h[i];
    }
}

char *uf_sha256_hex(uf_ctx *c, const unsigned char *data, size_t n)
{
    static const char hx[] = "0123456789abcdef";
    unsigned char d[32];
    char *s = (char *)uf_alloc(c, 65);
    int i;
    uf_sha256(data, n, d);
    for (i = 0; i < 32; i++) {
        s[2 * i] = hx[d[i] >> 4];
        s[2 * i + 1] = hx[d[i] & 15];
    }
    return s;
}

/* ======================================================================
 * ハッシュ表
 * ====================================================================== */

typedef struct { const char *key; void *val; unsigned h; } map_ent;

struct uf_map {
    map_ent *ents;
    size_t n, cap;
    long *slots;       /* エントリの番号 + 1（0 は空き） */
    size_t nslots;     /* 2 の冪 */
};

static unsigned hash_str(const char *s)
{
    unsigned h = 2166136261u;
    for (; *s; s++) h = (h ^ (unsigned char)*s) * 16777619u;
    return h;
}

uf_map *uf_map_new(uf_ctx *c)
{
    uf_map *m = (uf_map *)uf_alloc(c, sizeof *m);
    m->nslots = 16;
    m->slots = (long *)uf_alloc(c, m->nslots * sizeof(long));
    return m;
}

static long map_slot(const uf_map *m, const char *key, unsigned h)
{
    size_t i = h & (m->nslots - 1);
    for (;;) {
        long s = m->slots[i];
        if (s == 0) return (long)i;
        if (m->ents[s - 1].h == h && strcmp(m->ents[s - 1].key, key) == 0) return (long)i;
        i = (i + 1) & (m->nslots - 1);
    }
}

int uf_map_put(uf_ctx *c, uf_map *m, const char *key, void *val, void **old)
{
    unsigned h = hash_str(key);
    long i = map_slot(m, key, h);
    if (m->slots[i]) {
        map_ent *e = &m->ents[m->slots[i] - 1];
        if (old) *old = e->val;
        e->val = val;
        return 1;
    }
    if ((m->n + 1) * 2 > m->nslots) {   /* 作り直し */
        size_t k;
        m->nslots *= 2;
        m->slots = (long *)uf_alloc(c, m->nslots * sizeof(long));
        for (k = 0; k < m->n; k++) {
            size_t j = m->ents[k].h & (m->nslots - 1);
            while (m->slots[j]) j = (j + 1) & (m->nslots - 1);
            m->slots[j] = (long)k + 1;
        }
        i = map_slot(m, key, h);
    }
    if (m->n == m->cap) m->ents = (map_ent *)uf_grow(c, m->ents, &m->cap, m->n + 1, sizeof(map_ent));
    m->ents[m->n].key = key;
    m->ents[m->n].val = val;
    m->ents[m->n].h = h;
    m->n++;
    m->slots[i] = (long)m->n;
    return 0;
}

int uf_map_find(const uf_map *m, const char *key, void **val)
{
    long i = map_slot(m, key, hash_str(key));
    if (!m->slots[i]) return 0;
    if (val) *val = m->ents[m->slots[i] - 1].val;
    return 1;
}

void *uf_map_get(const uf_map *m, const char *key)
{
    void *v = NULL;
    uf_map_find(m, key, &v);
    return v;
}

int uf_map_has(const uf_map *m, const char *key) { return uf_map_find(m, key, NULL); }
size_t uf_map_count(const uf_map *m) { return m->n; }

void uf_map_at(const uf_map *m, size_t i, const char **key, void **val)
{
    if (key) *key = m->ents[i].key;
    if (val) *val = m->ents[i].val;
}

/* ======================================================================
 * 小数の一覧の部品（bizcore.scaled）
 * ====================================================================== */

long long uf_sc_ck(uf_ctx *c, long long x)
{
    if (x == (-UF_I64_MAX - 1)) uf_throw_code(c, UF_BIZCORE_E_INT64_OVERFLOW, UF_ERR_RANGE, NULL, "64 ビットの整数に入りません");
    return x;
}


/* 0: 読めた、1: 形の誤り、2: 桁の超過 */
static int sc_try_parse(const char *s, long long *m, int *scale)
{
    int neg;
    const char *ip, *fp;
    size_t ipn, fpn, i;
    long long v = 0;
    if (!uf_split_decimal(s, &neg, &ip, &ipn, &fp, &fpn)) return 1;
    if (ipn + fpn > (size_t)UF_SC_DIG_TOTAL || fpn > (size_t)UF_SC_DIG_FRAC) return 2;
    for (i = 0; i < ipn; i++) v = v * 10 + (ip[i] - '0');
    for (i = 0; i < fpn; i++) v = v * 10 + (fp[i] - '0');
    *m = neg ? -v : v;
    *scale = (int)fpn;
    return 0;
}

long long uf_sc_parse_dec(uf_ctx *c, const char *s, int *scale)
{
    long long m = 0;
    int sc = 0, r = sc_try_parse(s, &m, &sc);
    if (r == 1) uf_throw_code(c, UF_BIZCORE_E_NOT_DECIMAL, UF_ERR_INVALID, NULL, "小数ではありません");
    if (r == 2) uf_throw_code(c, UF_BIZCORE_E_DECIMAL_TOO_LONG, UF_ERR_RANGE, NULL, "小数の桁が多すぎます");
    if (scale) *scale = sc;
    return m;
}

long long uf_sc_s_dec(uf_ctx *c, const uf_spec *sp, const char *name, int *scale)
{
    long long m = 0;
    int sc = 0;
    const char *v = uf_spec_get(sp, name);
    if (!v || sc_try_parse(v, &m, &sc) != 0) uf_throw_code(c, UF_BIZCORE_E_BAD_DECIMAL_SPEC, UF_ERR_INVALID, name, "小数の指定が不正です");
    if (scale) *scale = sc;
    return m;
}

long long uf_sc_rescale(uf_ctx *c, long long m, int sc, int S)
{
    long long x = m;
    int k;
    if (m == 0) return 0;
    for (k = 0; k < S - sc; k++) {
        x *= 10;
        if (x >= UF_SC_SCALED_MAX || x <= -UF_SC_SCALED_MAX) uf_throw_code(c, UF_BIZCORE_E_VALUE_TOO_LARGE, UF_ERR_RANGE, NULL, "値が大きすぎます");
    }
    if (x >= UF_SC_SCALED_MAX || x <= -UF_SC_SCALED_MAX) uf_throw_code(c, UF_BIZCORE_E_VALUE_TOO_LARGE, UF_ERR_RANGE, NULL, "値が大きすぎます");
    return x;
}

long long *uf_sc_parse_dlist(uf_ctx *c, char *const *items, size_t n, long long nmax, int *S)
{
    long long *ms, *out;
    int *scs, mx = 0;
    size_t i;
    if (nmax <= 0) nmax = UF_SC_N_MAX;
    if (n == 0) {
        if (S) *S = 0;
        return (long long *)uf_alloc(c, sizeof(long long));
    }
    ms = (long long *)uf_alloc(c, n * sizeof(long long));
    scs = (int *)uf_alloc(c, n * sizeof(int));
    for (i = 0; i < n; i++) {
        ms[i] = uf_sc_parse_dec(c, items[i], &scs[i]);
        if (scs[i] > mx) mx = scs[i];
    }
    if ((long long)n > nmax) uf_throw_code(c, UF_BIZCORE_E_TOO_MANY_ITEMS, UF_ERR_RANGE, NULL, "件数が多すぎます");
    out = ms;
    for (i = 0; i < n; i++) out[i] = uf_sc_rescale(c, ms[i], scs[i], mx);
    if (S) *S = mx;
    return out;
}

void uf_sc_realign(uf_ctx *c, long long *xs, size_t n, int S, int S2)
{
    size_t i;
    for (i = 0; i < n; i++) xs[i] = uf_sc_rescale(c, xs[i], S, S2);
}

void uf_sc_need_list(uf_ctx *c, size_t n, long long nmax)
{
    if (nmax <= 0) nmax = UF_SC_N_MAX;
    if ((long long)n > nmax) uf_throw_code(c, UF_BIZCORE_E_TOO_MANY_ITEMS, UF_ERR_RANGE, NULL, "件数が多すぎます");
}

void uf_sc_need_rows(uf_ctx *c, size_t n, long long nmax)
{
    if (nmax <= 0) nmax = UF_SC_N_MAX;
    if ((long long)n > nmax) uf_throw_code(c, UF_BIZCORE_E_TOO_MANY_ROWS, UF_ERR_RANGE, NULL, "行が多すぎます");
}

char *uf_sc_fmt_dec(uf_ctx *c, long long m, int sc) { return uf_format_decimal(c, m, sc, 0); }
char *uf_sc_fmt_dec_big(uf_ctx *c, const uf_big *m, int sc) { return uf_format_decimal_big(c, m, sc, 0); }
char *uf_sc_fmt_ans(uf_ctx *c, long long m, int sc) { return uf_format_decimal(c, uf_sc_ck(c, m), sc, 0); }
char *uf_sc_fmt_ans_big(uf_ctx *c, const uf_big *m, int sc) { return uf_format_decimal(c, uf_big_to_ll(c, m), sc, 0); }

int uf_sc_p_mode(uf_ctx *c, long long mode) { return uf_check_round_mode(c, mode, 0); }

int uf_sc_p_digits(uf_ctx *c, long long d)
{
    if (d < 0 || d > UF_SC_DIG_FRAC) uf_throw_code(c, UF_BIZCORE_E_BAD_DIGITS, UF_ERR_INVALID, NULL, "桁数が 0〜9 ではありません");
    return (int)d;
}

uf_big *uf_sc_div_round_nock(uf_ctx *c, const uf_big *num, const uf_big *den, int e, int mode)
{
    if (e >= 0) return uf_big_round_div(c, uf_big_mul(c, num, uf_big_pow10(c, (unsigned)e)), den, mode);
    return uf_big_round_div(c, num, uf_big_mul(c, den, uf_big_pow10(c, (unsigned)(-e))), mode);
}

long long uf_sc_div_round(uf_ctx *c, const uf_big *num, const uf_big *den, int e, int mode)
{
    return uf_big_to_ll(c, uf_sc_div_round_nock(c, num, den, e, mode));
}

long long uf_sc_scaled_div(uf_ctx *c, const uf_big *num, const uf_big *den, int s_from, int d, int mode)
{
    return uf_sc_div_round(c, num, den, d - s_from, mode);
}

long long uf_sc_sqrt_ratio_round(uf_ctx *c, const uf_big *W, const uf_big *D, int e, int mode)
{
    uf_big *X, *r, *rr, *lhs, *rhs, *t;
    int exact, up;
    X = uf_big_mul(c, W, uf_big_pow10(c, (unsigned)(2 * e)));
    r = uf_big_isqrt(c, uf_big_div_floor(c, X, D));
    if (mode == 0) return uf_big_to_ll(c, r);
    rr = uf_big_mul(c, uf_big_mul(c, r, r), D);
    exact = uf_big_cmp(rr, X) == 0;
    if (mode == 2) return uf_big_to_ll(c, uf_big_add(c, r, uf_big_from_ll(c, exact ? 0 : 1)));
    lhs = uf_big_mul_ll(c, X, 4);
    t = uf_big_add(c, uf_big_mul_ll(c, r, 2), uf_big_from_ll(c, 1));
    rhs = uf_big_mul(c, D, uf_big_mul(c, t, t));
    if (mode == 1) {
        up = uf_big_cmp(lhs, rhs) >= 0;
    } else {
        int m = uf_big_cmp(lhs, rhs);
        up = m > 0 || (m == 0 && r->n && (r->d[0] & 1u));
    }
    return uf_big_to_ll(c, uf_big_add(c, r, uf_big_from_ll(c, up ? 1 : 0)));
}

