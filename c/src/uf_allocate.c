/*
 * JP Hikari Kit 按分・単価モジュール（C 版）  allocate
 * 使い方は include/uf_allocate.h。手本は Python 版 python/hikarikit/allocate/。
 */
#include "uf_allocate.h"

#include <stdlib.h>
#include <string.h>

#include "uf_money.h"
#include "uf_allocate_errors.h"
#include "uf_bizcore_errors.h"
#include "uf_com_errors.h"
#include "uf_look.h"
#include "uf_allocate_look.h"

#define AMOUNT_LIMIT 1000000000000000LL      /* 10^15 */
#define FIXED_LIMIT 1000000000000000000LL    /* 10^18 */
#define LIST_MAX 1000
#define QTY_SCALE 3

static uf_big *L(uf_ctx *c, long long v) { return uf_big_from_ll(c, v); }
static uf_big *P(uf_ctx *c, int k) { return uf_big_pow10(c, (unsigned)k); }
static uf_big *MUL(uf_ctx *c, const uf_big *a, const uf_big *b) { return uf_big_mul(c, a, b); }
static uf_big *ADD(uf_ctx *c, const uf_big *a, const uf_big *b) { return uf_big_add(c, a, b); }

static void check_enum(uf_ctx *c, int v, int n)
{
    if (v < 0 || v >= n) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "番号が不正です");
}

static void check_longs(uf_ctx *c, const long long *xs, size_t n)
{
    size_t i;
    for (i = 0; i < n; i++) uf_check_long_arg(c, xs[i]);
}

static void need_items(uf_ctx *c, size_t n)
{
    if (n > LIST_MAX) uf_range_msg_code(c, UF_BIZCORE_E_TOO_MANY_ITEMS, "件数が多すぎます");
}

/* 小数の文字列 → 整数と小数点以下の桁数。形の誤りは !INVALID、桁数（先頭の 0 も数える）の上限超過は !RANGE */
static uf_big *parse_dec(uf_ctx *c, const char *s, int max_digits, int max_frac, int *frac)
{
    uf_big *v = uf_parse_decimal_parts(c, s, NULL, frac);
    size_t digits = strlen(s) - (s[0] == '-' ? 1 : 0) - (strchr(s, '.') ? 1 : 0);
    if (*frac > max_frac || digits > (size_t)max_digits) uf_range_msg_code(c, UF_BIZCORE_E_DECIMAL_TOO_LONG, "桁数が多すぎます");
    return v;
}

static long long amount_ok(uf_ctx *c, long long a)
{
    if (a >= AMOUNT_LIMIT || a <= -AMOUNT_LIMIT) uf_range_msg_code(c, UF_ALLOCATE_E_AMOUNT_OUT_OF_RANGE, "金額が範囲の外です");
    return a;
}

/* big の値が金額（絶対値 10^15 未満）に入るか確かめて long long にする */
static long long amount_big(uf_ctx *c, const uf_big *v)
{
    uf_big *lim = L(c, AMOUNT_LIMIT);
    if (uf_big_cmp(uf_big_abs(c, v), lim) >= 0) uf_range_msg_code(c, UF_ALLOCATE_E_AMOUNT_OUT_OF_RANGE, "金額が範囲の外です");
    return uf_big_to_ll(c, v);
}

static char *fmt_dec_checked(uf_ctx *c, const uf_big *u, int scale)
{
    if (uf_big_cmp(uf_big_abs(c, u), L(c, FIXED_LIMIT)) >= 0) uf_range_msg_code(c, UF_ALLOCATE_E_RESULT_OUT_OF_RANGE, "結果が範囲の外です");
    return uf_format_decimal_big(c, u, scale, 0);
}

static void out_longs(uf_ctx *c, const long long *src, size_t n, long long **out, size_t *nout)
{
    long long *p = (long long *)uf_xalloc(c, n * sizeof(long long));
    if (n) memcpy(p, src, n * sizeof(long long));
    *out = p;
    *nout = n;
}

/* ---------------------------------------------------------------- split */

typedef struct { long long key; size_t idx; } kidx;

static int cmp_kidx(const void *a, const void *b)
{
    const kidx *x = (const kidx *)a, *y = (const kidx *)b;
    if (x->key != y->key) return x->key > y->key ? -1 : 1;   /* 大きい順 */
    return x->idx < y->idx ? -1 : x->idx > y->idx ? 1 : 0;
}

/* total（0 以上）を重み w（0 以上・合計は正で 10^15 未満）で配る */
static long long *split_abs(uf_ctx *c, long long total, const long long *w, size_t n, int mode)
{
    long long s = 0, sum = 0, rem;
    size_t i, npos = 0, first = 0, last = 0;
    long long *shares = (long long *)uf_alloc(c, (n ? n : 1) * sizeof(long long));
    for (i = 0; i < n; i++) {
        s += w[i];
        if (w[i] > 0) {
            if (npos == 0) first = i;
            last = i;
            npos++;
        }
    }
    if (mode == 3) {
        for (i = 0; i < n; i++) {
            shares[i] = uf_muldiv(c, total, w[i], s, UF_RM_HALF_UP);
            sum += shares[i];
        }
        shares[last] += total - sum;
        if (shares[last] < 0) uf_range_msg_code(c, UF_ALLOCATE_E_ADJUSTED_NEGATIVE, "調整した値が負になります");
        return shares;
    }
    for (i = 0; i < n; i++) {
        shares[i] = uf_muldiv(c, total, w[i], s, UF_RM_DOWN);
        sum += shares[i];
    }
    rem = total - sum;
    if (mode == 0) {
        kidx *order = (kidx *)uf_alloc(c, (npos ? npos : 1) * sizeof(kidx));
        size_t k = 0;
        for (i = 0; i < n; i++) {
            if (w[i] <= 0) continue;
            {   /* total * w[i] mod s = total*w[i] - shares[i]*s（多倍長で） */
                uf_big *r = uf_big_sub(c, uf_big_mul(c, L(c, total), L(c, w[i])), uf_big_mul(c, L(c, shares[i]), L(c, s)));
                order[k].key = uf_big_to_ll(c, r);
            }
            order[k].idx = i;
            k++;
        }
        qsort(order, npos, sizeof(kidx), cmp_kidx);
        for (i = 0; i < (size_t)rem && i < npos; i++) shares[order[i].idx] += 1;
    } else if (mode == 1) {
        shares[first] += rem;
    } else {
        shares[last] += rem;
    }
    return shares;
}

static long long *by_ratio(uf_ctx *c, long long total, const long long *weights, size_t n, int mode)
{
    uf_big *sum = L(c, 0);
    size_t i;
    long long *sh;
    int neg = 0;
    check_enum(c, mode, 4);
    for (i = 0; i < n; i++) {
        if (weights[i] < 0) neg = 1;
        sum = ADD(c, sum, L(c, weights[i]));
    }
    if (n == 0 || neg || uf_big_sign(sum) == 0) uf_invalid_msg_code(c, UF_ALLOCATE_E_WEIGHTS_INVALID, NULL, "重みが不正です");
    amount_ok(c, total);
    if (uf_big_cmp_ll(sum, AMOUNT_LIMIT) >= 0) uf_range_msg_code(c, UF_ALLOCATE_E_SUM_OUT_OF_RANGE, "重みの合計が範囲の外です");
    sh = split_abs(c, total < 0 ? -total : total, weights, n, mode);
    if (total < 0) for (i = 0; i < n; i++) sh[i] = -sh[i];
    return sh;
}

static int uf_allocate_split_by_ratio_body(uf_err *err, long long total, const long long *weights, size_t nw, int remainder,
                               long long **out, size_t *nout)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *nout = 0;
    check_enum(&c, remainder, 4);
    check_longs(&c, &total, 1);
    check_longs(&c, weights, nw);
    need_items(&c, nw);
    out_longs(&c, by_ratio(&c, total, weights, nw, remainder), nw, out, nout);
    return UF_END(c, err);
}

int uf_allocate_split_by_ratio(uf_err *err, long long total, const long long *weights, size_t nw, int remainder,
                               long long **out, size_t *nout)
{
    int rc = uf_allocate_split_by_ratio_body(err, total, weights, nw, remainder, out, nout);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_SPLIT_BY_RATIO, "lni", (long long)total, (size_t)nw, (int)remainder);
    return rc;
}

static int uf_allocate_split_equal_body(uf_err *err, long long total, int n, int remainder, long long **out, size_t *nout)
{
    UF_BEGIN(c, err);
    long long q, r, a;
    long long *res;
    int i;
    *out = NULL;
    *nout = 0;
    check_enum(&c, remainder, 4);
    check_longs(&c, &total, 1);
    if (n < 1) uf_invalid_msg_code(&c, UF_ALLOCATE_E_PEOPLE_LESS_THAN_1, NULL, "人数が 1 未満です");
    amount_ok(&c, total);
    if (n > 1000) uf_range_msg_code(&c, UF_ALLOCATE_E_PEOPLE_TOO_MANY, "人数が多すぎます");
    a = total < 0 ? -total : total;
    q = a / n;
    r = a % n;
    res = (long long *)uf_alloc(&c, (size_t)n * sizeof(long long));
    for (i = 0; i < n; i++) res[i] = q;
    if (remainder == 0) for (i = 0; i < r; i++) res[i] += 1;
    else if (remainder == 1) for (i = 0; i < r; i++) res[n - 1 - i] += 1;
    else if (remainder == 2) res[0] += r;
    else res[n - 1] += r;
    if (total < 0) for (i = 0; i < n; i++) res[i] = -res[i];
    out_longs(&c, res, (size_t)n, out, nout);
    return UF_END(c, err);
}

int uf_allocate_split_equal(uf_err *err, long long total, int n, int remainder, long long **out, size_t *nout)
{
    int rc = uf_allocate_split_equal_body(err, total, n, remainder, out, nout);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_SPLIT_EQUAL, "lii", (long long)total, (int)n, (int)remainder);
    return rc;
}

static long long *discount_shares(uf_ctx *c, const long long *amounts, size_t n, long long disc, int mode)
{
    long long total = 0, sum = 0, rem;
    size_t i, k;
    long long *sh = (long long *)uf_alloc(c, (n ? n : 1) * sizeof(long long));
    for (i = 0; i < n; i++) {
        if (total > UF_I64_MAX - amounts[i]) uf_range_code(c, UF_ALLOCATE_E_SUM_OUT_OF_RANGE);
        total += amounts[i];
    }
    if (disc == 0 || total == 0) return sh;
    if (mode == 3) {
        long long carry;
        for (i = 0; i < n; i++) {
            sh[i] = uf_muldiv(c, disc, amounts[i], total, UF_RM_HALF_UP);
            sum += sh[i];
        }
        carry = disc - sum;
        for (i = n; i-- > 0;) {
            long long v = sh[i] + carry;
            sh[i] = v < 0 ? 0 : v > amounts[i] ? amounts[i] : v;
            carry = v - sh[i];
        }
        return sh;
    }
    for (i = 0; i < n; i++) {
        sh[i] = uf_muldiv(c, disc, amounts[i], total, UF_RM_DOWN);
        sum += sh[i];
    }
    rem = disc - sum;
    if (mode == 0) {
        size_t npos = 0, kn = 0;
        kidx *order;
        for (i = 0; i < n; i++) if (amounts[i] > 0) npos++;
        order = (kidx *)uf_alloc(c, (npos ? npos : 1) * sizeof(kidx));
        for (i = 0; i < n; i++) {
            if (amounts[i] <= 0) continue;
            {
                uf_big *r = uf_big_sub(c, uf_big_mul(c, L(c, disc), L(c, amounts[i])), uf_big_mul(c, L(c, sh[i]), L(c, total)));
                order[kn].key = uf_big_to_ll(c, r);
            }
            order[kn].idx = i;
            kn++;
        }
        qsort(order, npos, sizeof(kidx), cmp_kidx);
        for (i = 0; i < (size_t)rem && i < npos; i++) sh[order[i].idx] += 1;
    } else {
        for (k = 0; k < n; k++) {
            size_t idx = mode == 1 ? k : n - 1 - k;
            long long room = amounts[idx] - sh[idx], take = rem < room ? rem : room;
            sh[idx] += take;
            rem -= take;
        }
    }
    return sh;
}

/* 値引きの検査（明細が空・負の金額・値引きが負・値引きが合計より大きいは !INVALID） */
static void check_discount_args(uf_ctx *c, const long long *amounts, size_t n, long long discount)
{
    uf_big *sum = L(c, 0);
    size_t i;
    int bad = n == 0 || discount < 0;
    for (i = 0; i < n; i++) {
        if (amounts[i] < 0) bad = 1;
        sum = ADD(c, sum, L(c, amounts[i]));
    }
    if (bad || uf_big_cmp(L(c, discount), sum) > 0) uf_invalid_msg_code(c, UF_ALLOCATE_E_LINES_DISCOUNT_INVALID, NULL, "明細・値引きが不正です");
}

int uf_allocate_split_discount_shares(uf_err *err, const long long *amounts, size_t na, long long discount, int remainder,
                                      long long **out, size_t *nout)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *nout = 0;
    check_enum(&c, remainder, 4);
    check_longs(&c, amounts, na);
    check_longs(&c, &discount, 1);
    check_discount_args(&c, amounts, na, discount);
    out_longs(&c, discount_shares(&c, amounts, na, discount, remainder), na, out, nout);
    return UF_END(c, err);
}

static int uf_allocate_split_discount_body(uf_err *err, const long long *amounts, size_t na, long long discount, int remainder,
                               long long **out, size_t *nout)
{
    UF_BEGIN(c, err);
    long long *res, *sh;
    size_t i;
    *out = NULL;
    *nout = 0;
    check_enum(&c, remainder, 4);
    check_longs(&c, amounts, na);
    check_longs(&c, &discount, 1);
    need_items(&c, na);
    check_discount_args(&c, amounts, na, discount);
    res = (long long *)uf_alloc(&c, (na ? na : 1) * sizeof(long long));
    if (discount == 0) {
        for (i = 0; i < na; i++) res[i] = amounts[i];
        out_longs(&c, res, na, out, nout);
        return UF_END(c, err);
    }
    amount_ok(&c, discount);
    {   /* 合計は 1000 件までなので多倍長で確かめる */
        uf_big *sum = L(&c, 0);
        for (i = 0; i < na; i++) sum = ADD(&c, sum, L(&c, amounts[i]));
        if (uf_big_cmp_ll(sum, AMOUNT_LIMIT) >= 0) uf_range_msg_code(&c, UF_ALLOCATE_E_SUM_OUT_OF_RANGE, "明細の合計が範囲の外です");
    }
    sh = discount_shares(&c, amounts, na, discount, remainder);
    for (i = 0; i < na; i++) res[i] = amounts[i] - sh[i];
    out_longs(&c, res, na, out, nout);
    return UF_END(c, err);
}

int uf_allocate_split_discount(uf_err *err, const long long *amounts, size_t na, long long discount, int remainder,
                               long long **out, size_t *nout)
{
    int rc = uf_allocate_split_discount_body(err, amounts, na, discount, remainder, out, nout);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_SPLIT_DISCOUNT, "nli", (size_t)na, (long long)discount, (int)remainder);
    return rc;
}

static int uf_allocate_split_tax_to_lines_body(uf_err *err, const long long *nets, size_t nn, int rate, int rounding, int remainder, uf_rows *out)
{
    UF_BEGIN(c, err);
    uf_big *sum;
    long long total, tax = 0, *sh;
    size_t i;
    int bad;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    check_enum(&c, rounding, 4);
    check_enum(&c, remainder, 4);
    check_longs(&c, nets, nn);
    need_items(&c, nn);
    bad = nn == 0 || rate < 0 || rate > 100;
    sum = L(&c, 0);
    for (i = 0; i < nn; i++) {
        if (nets[i] < 0) bad = 1;
        sum = ADD(&c, sum, L(&c, nets[i]));
    }
    if (bad) uf_invalid_msg_code(&c, UF_ALLOCATE_E_LINES_TAX_INVALID, NULL, "明細・税率が不正です");
    total = amount_big(&c, sum);
    uf_chk(&c, uf_tax_of_net(total, rate, rounding, &tax));
    if (total > 0) {
        sh = by_ratio(&c, tax, nets, nn, remainder);
    } else {
        sh = (long long *)uf_alloc(&c, (nn ? nn : 1) * sizeof(long long));
    }
    uf_tb_init(&tb);
    for (i = 0; i < nn; i++) {
        char **cells = (char **)uf_alloc(&c, 3 * sizeof(char *));
        cells[0] = uf_sprintf(&c, "%lld", nets[i]);
        cells[1] = uf_sprintf(&c, "%lld", sh[i]);
        cells[2] = uf_sprintf(&c, "%lld", nets[i] + sh[i]);
        uf_tb_add(&c, &tb, cells, 3);
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_allocate_split_tax_to_lines(uf_err *err, const long long *nets, size_t nn, int rate, int rounding,
                                   int remainder, uf_rows *out)
{
    int rc = uf_allocate_split_tax_to_lines_body(err, nets, nn, rate, rounding, remainder, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_SPLIT_TAX_TO_LINES, "niii", (size_t)nn, (int)rate, (int)rounding, (int)remainder);
    return rc;
}

/* ---------------------------------------------------------------- price */

static int uf_allocate_price_line_total_body(uf_err *err, const char *unit_price, const char *quantity, int rounding, long long *out)
{
    UF_BEGIN(c, err);
    int sp, sq;
    uf_big *p, *q;
    *out = 0;
    check_enum(&c, rounding, 4);
    p = parse_dec(&c, unit_price, 18, 9, &sp);
    q = parse_dec(&c, quantity, 18, 9, &sq);
    *out = amount_big(&c, uf_big_round_div(&c, MUL(&c, p, q), P(&c, sp + sq), rounding));
    return UF_END(c, err);
}

int uf_allocate_price_line_total(uf_err *err, const char *unit_price, const char *quantity, int rounding,
                                 long long *out)
{
    int rc = uf_allocate_price_line_total_body(err, unit_price, quantity, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_PRICE_LINE_TOTAL, "ssi", unit_price, quantity, (int)rounding);
    return rc;
}

static int uf_allocate_price_apply_rate_body(uf_err *err, long long amount, const char *rate, int rounding, long long *out)
{
    UF_BEGIN(c, err);
    int s;
    uf_big *r;
    *out = 0;
    check_enum(&c, rounding, 4);
    uf_check_long_arg(&c, amount);
    r = parse_dec(&c, rate, 18, 9, &s);
    if (uf_big_sign(r) < 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_NEGATIVE_VALUE, NULL, "掛け率が負です");
    amount_ok(&c, amount);
    *out = amount_big(&c, uf_big_round_div(&c, MUL(&c, L(&c, amount), r), MUL(&c, L(&c, 100), P(&c, s)), rounding));
    return UF_END(c, err);
}

int uf_allocate_price_apply_rate(uf_err *err, long long amount, const char *rate, int rounding, long long *out)
{
    int rc = uf_allocate_price_apply_rate_body(err, amount, rate, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_PRICE_APPLY_RATE, "lsi", (long long)amount, rate, (int)rounding);
    return rc;
}

static int uf_allocate_price_discount_body(uf_err *err, long long amount, int kind, const char *value, int rounding, long long *out)
{
    UF_BEGIN(c, err);
    int s, has_d = 0;
    uf_big *v;
    long long d = 0;
    *out = 0;
    check_enum(&c, kind, 2);
    check_enum(&c, rounding, 4);
    uf_check_long_arg(&c, amount);
    v = parse_dec(&c, value, 18, 9, &s);
    if (amount < 0 || uf_big_sign(v) < 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_NEGATIVE_VALUE, NULL, "金額・値が負です");
    if (kind == 0) {
        if (uf_big_cmp(v, MUL(&c, L(&c, 100), P(&c, s))) > 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_DISCOUNT_RATE_OVER_100, NULL, "率が 100 を超えています");
    } else {
        if (s != 0 || uf_big_cmp_ll(v, amount) > 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_DISCOUNT_AMOUNT_INVALID, NULL, "値引きの額が不正です");
        d = uf_big_to_ll(&c, v);
        has_d = 1;
    }
    amount_ok(&c, amount);
    if (!has_d) d = uf_big_to_ll(&c, uf_big_round_div(&c, MUL(&c, L(&c, amount), v), MUL(&c, L(&c, 100), P(&c, s)), rounding));
    *out = amount - d;
    return UF_END(c, err);
}

int uf_allocate_price_discount(uf_err *err, long long amount, int kind, const char *value, int rounding,
                               long long *out)
{
    int rc = uf_allocate_price_discount_body(err, amount, kind, value, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_PRICE_DISCOUNT, "lisi", (long long)amount, (int)kind, value, (int)rounding);
    return rc;
}

static int uf_allocate_price_margin_to_markup_body(uf_err *err, const char *margin, int scale, int rounding, char **out)
{
    UF_BEGIN(c, err);
    int s;
    uf_big *m, *hundred, *den;
    *out = NULL;
    check_enum(&c, rounding, 4);
    m = parse_dec(&c, margin, 18, 9, &s);
    hundred = MUL(&c, L(&c, 100), P(&c, s));
    if (scale < 0 || scale > 9 || uf_big_cmp(m, hundred) >= 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_MARGIN_INVALID, NULL, "桁数・利益率が不正です");
    den = uf_big_sub(&c, hundred, m);
    *out = uf_xstrdup(&c, fmt_dec_checked(&c, uf_big_round_div(&c, MUL(&c, MUL(&c, L(&c, 100), m), P(&c, scale)), den, rounding), scale));
    return UF_END(c, err);
}

int uf_allocate_price_margin_to_markup(uf_err *err, const char *margin, int scale, int rounding, char **out)
{
    int rc = uf_allocate_price_margin_to_markup_body(err, margin, scale, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_PRICE_MARGIN_TO_MARKUP, "sii", margin, (int)scale, (int)rounding);
    return rc;
}

static int uf_allocate_price_markup_to_margin_body(uf_err *err, const char *markup, int scale, int rounding, char **out)
{
    UF_BEGIN(c, err);
    int s;
    uf_big *u, *den;
    *out = NULL;
    check_enum(&c, rounding, 4);
    u = parse_dec(&c, markup, 18, 9, &s);
    den = ADD(&c, MUL(&c, L(&c, 100), P(&c, s)), u);
    if (scale < 0 || scale > 9 || uf_big_sign(den) <= 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_MARKUP_INVALID, NULL, "桁数・値入率が不正です");
    *out = uf_xstrdup(&c, fmt_dec_checked(&c, uf_big_round_div(&c, MUL(&c, MUL(&c, L(&c, 100), u), P(&c, scale)), den, rounding), scale));
    return UF_END(c, err);
}

int uf_allocate_price_markup_to_margin(uf_err *err, const char *markup, int scale, int rounding, char **out)
{
    int rc = uf_allocate_price_markup_to_margin_body(err, markup, scale, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_PRICE_MARKUP_TO_MARGIN, "sii", markup, (int)scale, (int)rounding);
    return rc;
}

static int uf_allocate_price_price_from_cost_body(uf_err *err, long long cost, int kind, const char *percent, int rounding, long long *out)
{
    UF_BEGIN(c, err);
    int s;
    uf_big *p, *one, *v;
    *out = 0;
    check_enum(&c, kind, 2);
    check_enum(&c, rounding, 4);
    uf_check_long_arg(&c, cost);
    p = parse_dec(&c, percent, 18, 9, &s);
    one = MUL(&c, L(&c, 100), P(&c, s));
    if (cost < 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_NEGATIVE_VALUE, NULL, "原価が負です");
    if (kind == 0 && uf_big_cmp(p, one) >= 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_MARGIN_INVALID, NULL, "利益率が 100 以上です");
    if (kind == 1 && uf_big_sign(ADD(&c, one, p)) <= 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_MARKUP_INVALID, NULL, "値入率が −100 以下です");
    amount_ok(&c, cost);
    if (kind == 0) v = uf_big_round_div(&c, MUL(&c, L(&c, cost), one), uf_big_sub(&c, one, p), rounding);
    else v = uf_big_round_div(&c, MUL(&c, L(&c, cost), ADD(&c, one, p)), one, rounding);
    *out = amount_big(&c, v);
    return UF_END(c, err);
}

int uf_allocate_price_price_from_cost(uf_err *err, long long cost, int kind, const char *percent, int rounding,
                                      long long *out)
{
    int rc = uf_allocate_price_price_from_cost_body(err, cost, kind, percent, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_PRICE_PRICE_FROM_COST, "lisi", (long long)cost, (int)kind, percent, (int)rounding);
    return rc;
}

/* ---------------------------------------------------------------- average */

/* 小数の一覧 → 整数の並びと桁数 */
static uf_big **parse_dec_list(uf_ctx *c, char *const *items, size_t n, int max_digits, int max_frac, int **scales)
{
    size_t i;
    uf_big **v = (uf_big **)uf_alloc(c, (n ? n : 1) * sizeof(uf_big *));
    int *sc = (int *)uf_alloc(c, (n ? n : 1) * sizeof(int));
    need_items(c, n);
    for (i = 0; i < n; i++) v[i] = parse_dec(c, items[i], max_digits, max_frac, &sc[i]);
    *scales = sc;
    return v;
}

static int uf_allocate_average_weighted_body(uf_err *err, char *const *prices, size_t np, char *const *quantities, size_t nq, int scale,
                                 int rounding, char **out)
{
    UF_BEGIN(c, err);
    uf_big **pr, **qs, *sumq, *num;
    int *ps, *qsc, sp = 0, sq = 0;
    size_t i;
    *out = NULL;
    check_enum(&c, rounding, 4);
    pr = parse_dec_list(&c, prices, np, 12, 6, &ps);
    qs = parse_dec_list(&c, quantities, nq, 12, 6, &qsc);
    if (np == 0 || np != nq || scale < 0 || scale > 6) uf_invalid_msg_code(&c, UF_ALLOCATE_E_WEIGHTED_ARGS_INVALID, NULL, "件数・桁数が不正です");
    for (i = 0; i < np; i++) {
        if (uf_big_sign(pr[i]) < 0 || uf_big_sign(qs[i]) < 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_NEGATIVE_VALUE, NULL, "負の単価・数量です");
        if (ps[i] > sp) sp = ps[i];
        if (qsc[i] > sq) sq = qsc[i];
    }
    sumq = L(&c, 0);
    num = L(&c, 0);
    for (i = 0; i < np; i++) {
        uf_big *pp = MUL(&c, pr[i], P(&c, sp - ps[i])), *qq = MUL(&c, qs[i], P(&c, sq - qsc[i]));
        sumq = ADD(&c, sumq, qq);
        num = ADD(&c, num, MUL(&c, pp, qq));
    }
    if (uf_big_sign(sumq) == 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_QTY_TOTAL_ZERO, NULL, "数量の合計が 0 です");
    *out = uf_xstrdup(&c, fmt_dec_checked(&c, uf_big_round_div(&c, MUL(&c, num, P(&c, scale)), MUL(&c, sumq, P(&c, sp)), rounding), scale));
    return UF_END(c, err);
}

int uf_allocate_average_weighted(uf_err *err, char *const *prices, size_t np, char *const *quantities, size_t nq,
                                 int scale, int rounding, char **out)
{
    int rc = uf_allocate_average_weighted_body(err, prices, np, quantities, nq, scale, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_AVERAGE_WEIGHTED, "nnii", (size_t)np, (size_t)nq, (int)scale, (int)rounding);
    return rc;
}

/* 数量（小数点以下 3 桁にそろえた整数）・金額（0 以上の整数） */
static uf_big *qty_cell(uf_ctx *c, const char *cell)
{
    int s;
    uf_big *q = parse_dec(c, cell, 18, 9, &s);
    if (s > QTY_SCALE) uf_invalid_msg_code(c, UF_ALLOCATE_E_QTY_TOO_MANY_DECIMALS, NULL, "数量は小数点以下 3 桁までです");
    q = MUL(c, q, P(c, QTY_SCALE - s));
    if (uf_big_sign(q) < 0) uf_invalid_msg_code(c, UF_ALLOCATE_E_NEGATIVE_VALUE, NULL, "数量が負です");
    return q;
}

static uf_big *amt_cell(uf_ctx *c, const char *cell)
{
    int s;
    uf_big *a = parse_dec(c, cell, 18, 9, &s);
    if (s != 0 || uf_big_sign(a) < 0) uf_invalid_msg_code(c, UF_ALLOCATE_E_AMOUNT_NOT_NONNEG_INTEGER, NULL, "金額は 0 以上の整数です");
    return a;
}

typedef struct { char kind; uf_big *q, *a; } rec;

static rec *read_rows(uf_ctx *c, const uf_rows *rows, int only_in)
{
    size_t i;
    rec *out;
    if (rows->n == 0) uf_invalid_msg_code(c, UF_ALLOCATE_E_TABLE_EMPTY, NULL, "表が空です");
    out = (rec *)uf_alloc(c, rows->n * sizeof(rec));
    for (i = 0; i < rows->n; i++) {
        const uf_row *r = &rows->rows[i];
        if (r->n == 3 && strcmp(r->cells[0], "I") == 0) {
            uf_big *q = qty_cell(c, r->cells[1]), *a = amt_cell(c, r->cells[2]);
            if (uf_big_sign(q) <= 0) uf_invalid_msg_code(c, UF_ALLOCATE_E_QTY_NOT_POSITIVE, NULL, "数量が 0 以下です");
            out[i].kind = 'I'; out[i].q = q; out[i].a = a;
        } else if (r->n == 2 && strcmp(r->cells[0], "O") == 0 && !only_in) {
            uf_big *q = qty_cell(c, r->cells[1]);
            if (uf_big_sign(q) <= 0) uf_invalid_msg_code(c, UF_ALLOCATE_E_QTY_NOT_POSITIVE, NULL, "数量が 0 以下です");
            out[i].kind = 'O'; out[i].q = q; out[i].a = L(c, 0);
        } else {
            uf_invalid_msg_code(c, UF_ALLOCATE_E_BAD_LEDGER_ROW, NULL, "受払の行の形が不正です");
        }
    }
    return out;
}

static uf_big *avg_price(uf_ctx *c, const uf_big *a, const uf_big *q, int ps, int mode)
{
    return uf_big_round_div(c, MUL(c, a, P(c, ps + QTY_SCALE)), q, mode);   /* q は 0 より大きい（入庫の数量は 1 件ずつ検査済み） */
}

static uf_big *avg_pay(uf_ctx *c, const uf_big *q_out, const uf_big *q_all, const uf_big *a_all, const uf_big *price, int ps, int mode)
{
    uf_big *v;
    if (uf_big_cmp(q_out, q_all) == 0) return (uf_big *)a_all;
    v = uf_big_round_div(c, MUL(c, q_out, price), P(c, ps + QTY_SCALE), mode);
    return uf_big_cmp(a_all, v) < 0 ? (uf_big *)a_all : v;
}

static int uf_allocate_average_moving_body(uf_err *err, const uf_rows *rows, int price_scale, int rounding, uf_rows *out)
{
    UF_BEGIN(c, err);
    rec *rs;
    uf_big *Q, *A, *price, *lim15 = L(&c, AMOUNT_LIMIT), *lim18 = L(&c, FIXED_LIMIT);
    size_t i;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    check_enum(&c, rounding, 4);
    need_items(&c, rows->n);
    if (price_scale < 0 || price_scale > 6) uf_invalid_msg_code(&c, UF_ALLOCATE_E_PRICE_SCALE_OUT_OF_RANGE, NULL, "平均単価の桁数が不正です");
    rs = read_rows(&c, rows, 0);
    Q = L(&c, 0);
    A = L(&c, 0);
    price = L(&c, 0);
    uf_tb_init(&tb);
    for (i = 0; i < rows->n; i++) {
        uf_big *pay = L(&c, 0);
        if (rs[i].kind == 'I') {
            Q = ADD(&c, Q, rs[i].q);
            A = ADD(&c, A, rs[i].a);
            price = avg_price(&c, A, Q, price_scale, rounding);
        } else {
            if (uf_big_cmp(rs[i].q, Q) > 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_ISSUE_MORE_THAN_STOCK, NULL, "在庫より多い払出です");
            pay = avg_pay(&c, rs[i].q, Q, A, price, price_scale, rounding);
            Q = uf_big_sub(&c, Q, rs[i].q);
            A = uf_big_sub(&c, A, pay);
            if (uf_big_sign(Q) == 0) price = L(&c, 0);
        }
        if (uf_big_cmp(Q, lim15) >= 0 || uf_big_cmp(A, lim15) >= 0 || uf_big_cmp(price, lim18) >= 0)
            uf_range_msg_code(&c, UF_ALLOCATE_E_STOCK_OUT_OF_RANGE, "在庫が範囲の外です");
        {
            char **cells = (char **)uf_alloc(&c, 4 * sizeof(char *));
            cells[0] = uf_format_decimal_big(&c, Q, QTY_SCALE, 0);
            cells[1] = uf_big_to_str(&c, A);
            cells[2] = uf_format_decimal_big(&c, price, price_scale, 0);
            cells[3] = uf_big_to_str(&c, pay);
            uf_tb_add(&c, &tb, cells, 4);
        }
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_allocate_average_moving(uf_err *err, const uf_rows *rows, int price_scale, int rounding, uf_rows *out)
{
    int rc = uf_allocate_average_moving_body(err, rows, price_scale, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_AVERAGE_MOVING, "nii", (rows ? rows->n : (size_t)0), (int)price_scale, (int)rounding);
    return rc;
}

static int uf_allocate_average_total_body(uf_err *err, const uf_rows *rows, const char *issue_qty, int price_scale, int rounding, uf_row *out)
{
    UF_BEGIN(c, err);
    rec *rs;
    uf_big *iq, *Q, *A, *price, *pay;
    int isc;
    size_t i;
    out->cells = NULL;
    out->n = 0;
    check_enum(&c, rounding, 4);
    need_items(&c, rows->n);
    iq = parse_dec(&c, issue_qty, 18, 9, &isc);
    if (price_scale < 0 || price_scale > 6) uf_invalid_msg_code(&c, UF_ALLOCATE_E_PRICE_SCALE_OUT_OF_RANGE, NULL, "平均単価の桁数が不正です");
    rs = read_rows(&c, rows, 1);
    if (isc > QTY_SCALE || uf_big_sign(iq) < 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_ISSUE_QTY_INVALID, NULL, "払出数量が不正です");
    iq = MUL(&c, iq, P(&c, QTY_SCALE - isc));
    Q = L(&c, 0);
    A = L(&c, 0);
    for (i = 0; i < rows->n; i++) {
        Q = ADD(&c, Q, rs[i].q);
        A = ADD(&c, A, rs[i].a);
    }
    if (uf_big_cmp(iq, Q) > 0) uf_invalid_msg_code(&c, UF_ALLOCATE_E_ISSUE_MORE_THAN_STOCK, NULL, "払出数量が在庫より多いです");
    if (uf_big_cmp_ll(Q, AMOUNT_LIMIT) >= 0 || uf_big_cmp_ll(A, AMOUNT_LIMIT) >= 0) uf_range_msg_code(&c, UF_ALLOCATE_E_STOCK_OUT_OF_RANGE, "在庫が範囲の外です");
    price = avg_price(&c, A, Q, price_scale, rounding);
    pay = uf_big_sign(iq) > 0 ? avg_pay(&c, iq, Q, A, price, price_scale, rounding) : L(&c, 0);
    {
        char **cells = (char **)uf_xalloc(&c, 4 * sizeof(char *));
        cells[0] = uf_xstrdup(&c, fmt_dec_checked(&c, price, price_scale));
        cells[1] = uf_xstrdup(&c, uf_big_to_str(&c, pay));
        cells[2] = uf_xstrdup(&c, uf_format_decimal_big(&c, uf_big_sub(&c, Q, iq), QTY_SCALE, 0));
        cells[3] = uf_xstrdup(&c, uf_big_to_str(&c, uf_big_sub(&c, A, pay)));
        out->cells = cells;
        out->n = 4;
    }
    return UF_END(c, err);
}

int uf_allocate_average_total(uf_err *err, const uf_rows *rows, const char *issue_qty, int price_scale, int rounding,
                              uf_row *out)
{
    int rc = uf_allocate_average_total_body(err, rows, issue_qty, price_scale, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ALLOCATE_LOOK_AVERAGE_TOTAL, "nsii", (rows ? rows->n : (size_t)0), issue_qty, (int)price_scale, (int)rounding);
    return rc;
}
