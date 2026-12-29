/*
 * JP Hikari Kit 数の書き方モジュール（C 版）  numtext
 * 使い方は include/uf_numtext.h。手本は Python 版 python/hikarikit/numtext/。
 */
#include "uf_numtext.h"

#include <string.h>
#include "uf_bizcore_errors.h"
#include "uf_com_errors.h"
#include "uf_numtext_errors.h"
#include "uf_look.h"
#include "uf_numtext_look.h"

#define AMOUNT_LIMIT 1000000000000000LL      /* 10^15 */
#define FIXED_LIMIT 1000000000000000000LL    /* 10^18 */
#define TEXT_MAX 100
#define RUN_INT_MAX 18
#define RUN_FRAC_AMOUNT 6
#define RUN_FRAC_FIXED 18
#define KANJI_MAX 60
#define KANJI_VALUE_LIMIT 10000000000000000LL   /* 10^16 */

#define CP_YEN 0xA5u
#define CP_EN 0x5186u
#define CP_TRI_B 0x25B2u   /* ▲ */
#define CP_TRI_W 0x25B3u   /* △ */

static void check_mode(uf_ctx *c, int mode)
{
    if (mode < 0 || mode > 3) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "端数処理の番号が不正です");
}

static void check_enum(uf_ctx *c, int v, int n)
{
    if (v < 0 || v >= n) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "番号が不正です");
}

static uf_big *L(uf_ctx *c, long long v) { return uf_big_from_ll(c, v); }
static uf_big *P(uf_ctx *c, int k) { return uf_big_pow10(c, (unsigned)k); }

/* ---- コードポイントの並び（一部分） ---- */
typedef struct { const unsigned *p; size_t n; } span;

static int is_space(unsigned cp) { return cp == ' ' || cp == 0x3000u; }
static int is_sign(unsigned cp) { return cp == '-' || cp == '+' || cp == CP_TRI_B || cp == CP_TRI_W; }
static int is_neg_mark(unsigned cp) { return cp == '-' || cp == CP_TRI_B || cp == CP_TRI_W; }
static int is_digit(unsigned cp) { return cp >= '0' && cp <= '9'; }

static void strip_both(span *t)
{
    while (t->n && is_space(t->p[0])) { t->p++; t->n--; }
    while (t->n && is_space(t->p[t->n - 1])) t->n--;
}
static void lstrip(span *t) { while (t->n && is_space(t->p[0])) { t->p++; t->n--; } }
static void rstrip(span *t) { while (t->n && is_space(t->p[t->n - 1])) t->n--; }

/* 全角英数・記号と全角の空白を半角に。さらに −（U+2212）を -、￥（U+FFE5）を ¥ に */
static span to_half(uf_ctx *c, const char *text)
{
    unsigned *cps;
    size_t n = uf_utf8_decode(c, text, &cps), i;
    span r;
    for (i = 0; i < n; i++) {
        if (cps[i] >= 0xFF01u && cps[i] <= 0xFF5Eu) cps[i] -= 0xFEE0u;
        else if (cps[i] == 0x3000u) cps[i] = ' ';
        if (cps[i] == 0x2212u) cps[i] = '-';
        else if (cps[i] == 0xFFE5u) cps[i] = CP_YEN;
    }
    r.p = cps;
    r.n = n;
    return r;
}

/* 符号・かっこ・通貨記号・円 を取り除いて (本体, 負か)。読めなければ !PARSE */
static span strip_wrappers(uf_ctx *c, const char *text, int *neg)
{
    span t;
    unsigned signs[3];
    int ns = 0, cur = 0;
    unsigned *raw;
    size_t rn = uf_utf8_decode(c, text, &raw);
    if (rn > TEXT_MAX) uf_parse_code(c, UF_NUMTEXT_E_TEXT_TOO_LONG, "文字列が長すぎます");
    t = to_half(c, text);
    strip_both(&t);
    if (t.n >= 2 && t.p[0] == '(' && t.p[t.n - 1] == ')') {
        signs[ns++] = '(';
        t.p++;
        t.n -= 2;
        strip_both(&t);
    }
    if (t.n && is_sign(t.p[0])) {
        signs[ns++] = t.p[0];
        t.p++;
        t.n--;
        lstrip(&t);
    }
    if (t.n && t.p[0] == CP_YEN) {
        cur = 1;
        t.p++;
        t.n--;
        lstrip(&t);
    }
    if (t.n && is_sign(t.p[0])) {
        signs[ns++] = t.p[0];
        t.p++;
        t.n--;
        lstrip(&t);
    }
    if (t.n && t.p[t.n - 1] == CP_EN) {
        if (cur) uf_parse_code(c, UF_NUMTEXT_E_CURRENCY_MARK_CONFLICT, "¥ と 円 が両方あります");
        t.n--;
        rstrip(&t);
    }
    if (ns > 1) uf_parse_code(c, UF_NUMTEXT_E_TOO_MANY_SIGNS, "符号が 2 つあります");
    *neg = ns > 0 && (signs[0] == '(' || is_neg_mark(signs[0]));
    return t;
}

/* 数字の並び（桁区切り・小数点あり）の正規表現  (?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)?  の最長の一致。pos から。一致しなければ 0 */
static int match_num(span t, size_t pos, size_t *end)
{
    size_t k = 0, p;
    while (pos + k < t.n && is_digit(t.p[pos + k])) k++;
    if (k == 0) return 0;
    p = pos + k;
    if (k <= 3 && p + 4 <= t.n && t.p[p] == ',' && is_digit(t.p[p + 1]) && is_digit(t.p[p + 2]) && is_digit(t.p[p + 3])) {
        p++;
        for (;;) {
            p += 3;
            if (p + 4 <= t.n && t.p[p] == ',' && is_digit(t.p[p + 1]) && is_digit(t.p[p + 2]) && is_digit(t.p[p + 3])) p++;
            else break;
        }
    }
    if (p + 1 < t.n && t.p[p] == '.' && is_digit(t.p[p + 1])) {
        p++;
        while (p < t.n && is_digit(t.p[p])) p++;
    }
    *end = p;
    return 1;
}

/* 一致した数字の並び → 整数部と小数部をつなげた整数と小数部の桁数。上限超過は *over を立てて (0, 0) */
static uf_big *num_value(uf_ctx *c, span t, size_t a, size_t b, int frac_max, int *over, int *fdigits)
{
    char *digits = (char *)uf_alloc(c, b - a + 1);
    size_t i, nd = 0, ipn = 0, fpn = 0;
    int seen_dot = 0;
    for (i = a; i < b; i++) {
        unsigned ch = t.p[i];
        if (ch == ',') continue;
        if (ch == '.') { seen_dot = 1; continue; }
        digits[nd++] = (char)ch;
        if (seen_dot) fpn++; else ipn++;
    }
    if (ipn > RUN_INT_MAX || fpn > (size_t)frac_max) {
        *over = 1;
        *fdigits = 0;
        return L(c, 0);
    }
    *fdigits = (int)fpn;
    return uf_big_from_digits(c, digits, nd);
}

/* 千百十の順位（なければ -1）・兆億万の順位 */
static int small_ord(unsigned cp) { return cp == 0x5343u ? 3 : cp == 0x767Eu ? 2 : cp == 0x5341u ? 1 : -1; }
static int big_ord(unsigned cp) { return cp == 0x5146u ? 3 : cp == 0x5104u ? 2 : cp == 0x4E07u ? 1 : -1; }

static int uf_numtext_parse_fixed_body(uf_err *err, const char *text, int scale, int rounding, long long *out)
{
    UF_BEGIN(c, err);
    span body;
    int neg, over = 0, f = 0;
    size_t end;
    uf_big *u, *v;
    *out = 0;
    check_mode(&c, rounding);
    if (scale < 0 || scale > 9) uf_invalid_msg_code(&c, UF_BIZCORE_E_BAD_DIGITS, NULL, "小数点以下の桁数が 0〜9 の外です");
    body = strip_wrappers(&c, text, &neg);
    if (!match_num(body, 0, &end) || end != body.n) uf_parse_code(&c, UF_NUMTEXT_E_NOT_A_NUMBER, "数字として読めません");
    u = num_value(&c, body, 0, end, RUN_FRAC_FIXED, &over, &f);
    if (over) uf_range_msg_code(&c, UF_NUMTEXT_E_TOO_MANY_DIGITS, "桁数が多すぎます");
    v = uf_big_round_div(&c, uf_big_mul(&c, u, P(&c, scale)), P(&c, f), rounding);
    if (uf_big_cmp_ll(v, FIXED_LIMIT) >= 0) uf_range_msg_code(&c, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE, "範囲の外です");
    *out = neg ? -uf_big_to_ll(&c, v) : uf_big_to_ll(&c, v);
    return UF_END(c, err);
}

int uf_numtext_parse_fixed(uf_err *err, const char *text, int scale, int rounding, long long *out)
{
    int rc = uf_numtext_parse_fixed_body(err, text, scale, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_NUMTEXT_LOOK_PARSE_FIXED, "sii", text, (int)scale, (int)rounding);
    return rc;
}

static int uf_numtext_parse_amount_body(uf_err *err, const char *text, int rounding, long long *out)
{
    UF_BEGIN(c, err);
    span body;
    int neg, over = 0, last_big = 4;
    size_t pos = 0;
    uf_big *total, *k6;
    *out = 0;
    check_mode(&c, rounding);
    body = strip_wrappers(&c, text, &neg);
    if (body.n == 0) uf_parse_code(&c, UF_NUMTEXT_E_NOT_A_NUMBER, "数字がありません");
    total = L(&c, 0);
    k6 = P(&c, RUN_FRAC_AMOUNT);
    for (;;) {
        uf_big *sec = L(&c, 0);
        int last_small = 4, any_term = 0;
        for (;;) {
            uf_big *num = NULL;
            size_t end;
            if (match_num(body, pos, &end)) {
                int f = 0;
                uf_big *u = num_value(&c, body, pos, end, RUN_FRAC_AMOUNT, &over, &f);
                num = uf_big_mul(&c, u, P(&c, RUN_FRAC_AMOUNT - f));
                pos = end;
            }
            if (pos < body.n && small_ord(body.p[pos]) >= 0) {
                int o = small_ord(body.p[pos]);
                if (o >= last_small) uf_parse_code(&c, UF_NUMTEXT_E_BAD_UNIT_ORDER, "単位の順序が不正です");
                sec = uf_big_add(&c, sec, uf_big_mul(&c, num ? num : k6, P(&c, o)));
                last_small = o;
                pos++;
                any_term = 1;
                continue;
            }
            if (num) {
                sec = uf_big_add(&c, sec, num);
                any_term = 1;
            }
            break;
        }
        if (!any_term) uf_parse_code(&c, UF_NUMTEXT_E_NOT_A_NUMBER, "数字がありません");
        if (pos < body.n && big_ord(body.p[pos]) >= 0) {
            int o = big_ord(body.p[pos]);
            if (o >= last_big) uf_parse_code(&c, UF_NUMTEXT_E_BAD_UNIT_ORDER, "単位の順序が不正です");
            total = uf_big_add(&c, total, uf_big_mul(&c, sec, P(&c, 4 * o)));
            last_big = o;
            pos++;
            if (pos == body.n) break;
            continue;
        }
        total = uf_big_add(&c, total, sec);
        if (pos != body.n) uf_parse_code(&c, UF_NUMTEXT_E_NOT_A_NUMBER, "読めない文字があります");
        break;
    }
    if (over) uf_range_msg_code(&c, UF_NUMTEXT_E_TOO_MANY_DIGITS, "桁数が多すぎます");
    {
        uf_big *v = uf_big_round_div(&c, total, k6, rounding);
        if (uf_big_cmp_ll(v, AMOUNT_LIMIT) >= 0) uf_range_msg_code(&c, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE, "範囲の外です");
        *out = neg ? -uf_big_to_ll(&c, v) : uf_big_to_ll(&c, v);
    }
    return UF_END(c, err);
}

int uf_numtext_parse_amount(uf_err *err, const char *text, int rounding, long long *out)
{
    int rc = uf_numtext_parse_amount_body(err, text, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_NUMTEXT_LOOK_PARSE_AMOUNT, "si", text, (int)rounding);
    return rc;
}

/* ---- 漢数字・大字 ---- */

static int kd(unsigned cp)   /* 数字の値。なければ -1 */
{
    switch (cp) {
    case 0x3007u: return 0;
    case 0x4E00u: case 0x58F1u: return 1;
    case 0x4E8Cu: case 0x5F10u: return 2;
    case 0x4E09u: case 0x53C2u: return 3;
    case 0x56DBu: return 4;
    case 0x4E94u: return 5;
    case 0x516Du: return 6;
    case 0x4E03u: return 7;
    case 0x516Bu: return 8;
    case 0x4E5Du: return 9;
    default: return -1;
    }
}
static int ks(unsigned cp) { return (cp == 0x5341u || cp == 0x62FEu) ? 1 : cp == 0x767Eu ? 2 : cp == 0x5343u ? 3 : -1; }
static int kb(unsigned cp) { return cp == 0x4E07u ? 1 : cp == 0x5104u ? 2 : cp == 0x5146u ? 3 : -1; }

static int uf_numtext_kanji_parse_body(uf_err *err, const char *text, long long *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n = uf_utf8_decode(&c, text, &cps), pos = 0, i;
    const unsigned *t = cps;
    int last_big = 4, all_d = 1;
    long long total = 0;
    *out = 0;
    if (n > KANJI_MAX) uf_parse_code(&c, UF_NUMTEXT_E_TEXT_TOO_LONG, "文字列が長すぎます");
    if (n && t[0] == 0x91D1u) { t++; n--; }
    if (n >= 2 && t[n - 2] == CP_EN && t[n - 1] == 0x4E5Fu) n -= 2;
    else if (n && t[n - 1] == CP_EN) n--;
    if (n == 0) uf_parse_code(&c, UF_NUMTEXT_E_NOT_A_NUMBER, "数字がありません");
    if (n == 1 && t[0] == 0x96F6u) goto done;
    for (i = 0; i < n; i++) if (kd(t[i]) < 0) all_d = 0;
    if (all_d) {   /* 位取りの書き方（二〇二六）。一桁だけ（一）もここ */
        long long v = 0;
        if (n > 16) uf_range_msg_code(&c, UF_NUMTEXT_E_TOO_MANY_DIGITS, "桁数が多すぎます");
        for (i = 0; i < n; i++) v = v * 10 + kd(t[i]);
        total = v;
        goto done;
    }
    for (;;) {
        long long sec = 0;
        int last_small = 4, any_term = 0;
        for (;;) {
            int d = -1;
            if (pos < n && kd(t[pos]) >= 0 && t[pos] != 0x3007u) {
                d = kd(t[pos]);
                pos++;
            }
            if (pos < n && ks(t[pos]) >= 0) {
                int o = ks(t[pos]);
                long long m = 1;
                int q;
                if (o >= last_small) uf_parse_code(&c, UF_NUMTEXT_E_BAD_UNIT_ORDER, "単位の順序が不正です");
                for (q = 0; q < o; q++) m *= 10;
                sec += (d < 0 ? 1 : d) * m;
                last_small = o;
                pos++;
                any_term = 1;
                continue;
            }
            if (d >= 0) {
                sec += d;
                any_term = 1;
            }
            break;
        }
        if (!any_term) uf_parse_code(&c, UF_NUMTEXT_E_NOT_A_NUMBER, "数字がありません");
        if (pos < n && kb(t[pos]) >= 0) {
            int o = kb(t[pos]);
            long long m = 1;
            int q;
            if (o >= last_big) uf_parse_code(&c, UF_NUMTEXT_E_BAD_UNIT_ORDER, "単位の順序が不正です");
            for (q = 0; q < 4 * o; q++) m *= 10;
            total += sec * m;
            last_big = o;
            pos++;
            if (pos == n) break;
            continue;
        }
        total += sec;
        if (pos != n) uf_parse_code(&c, UF_NUMTEXT_E_NOT_A_NUMBER, "読めない文字があります");
        break;
    }
done:
    *out = total;
    return UF_END(c, err);
}

int uf_numtext_kanji_parse(uf_err *err, const char *text, long long *out)
{
    int rc = uf_numtext_kanji_parse_body(err, text, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_NUMTEXT_LOOK_KANJI_PARSE, "s", text);
    return rc;
}

static int uf_numtext_kanji_to_positional_body(uf_err *err, long long number, char **out)
{
    static const char *const dig[10] = {"〇", "一", "二", "三", "四", "五", "六", "七", "八", "九"};
    UF_BEGIN(c, err);
    uf_sb b;
    char *s;
    size_t i;
    *out = NULL;
    uf_check_long_arg(&c, number);
    if (number < 0 || number >= KANJI_VALUE_LIMIT) uf_range_msg_code(&c, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE, "範囲の外です");
    s = uf_sprintf(&c, "%lld", number);
    uf_sb_init(&c, &b);
    for (i = 0; s[i]; i++) uf_sb_put(&c, &b, dig[s[i] - '0']);
    *out = uf_xstrdup(&c, uf_sb_str(&c, &b));
    return UF_END(c, err);
}

int uf_numtext_kanji_to_positional(uf_err *err, long long number, char **out)
{
    int rc = uf_numtext_kanji_to_positional_body(err, number, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_NUMTEXT_LOOK_KANJI_TO_POSITIONAL, "l", (long long)number);
    return rc;
}

/* ---- 書き出し ---- */

/* 10 進の数字列（符号なし）に 3 桁区切りを入れる */
static char *commas(uf_ctx *c, const char *digits)
{
    size_t n = strlen(digits), i;
    uf_sb b;
    uf_sb_init(c, &b);
    for (i = 0; i < n; i++) {
        if (i && (n - i) % 3 == 0) uf_sb_putc(c, &b, ',');
        uf_sb_putc(c, &b, digits[i]);
    }
    return (char *)uf_sb_str(c, &b);
}

static unsigned long long abs_ull(long long v) { return v < 0 ? (unsigned long long)(-(v + 1)) + 1ULL : (unsigned long long)v; }

static int uf_numtext_format_fixed_body(uf_err *err, long long value, int scale, int with_comma, char **out)
{
    UF_BEGIN(c, err);
    char *s, *ip;
    size_t n, k;
    uf_sb b;
    *out = NULL;
    uf_check_long_arg(&c, value);
    if (scale < 0 || scale > 18) uf_invalid_msg_code(&c, UF_NUMTEXT_E_SCALE_OUT_OF_RANGE, NULL, "小数点以下の桁数が 0〜18 の外です");
    s = uf_sprintf(&c, "%llu", abs_ull(value));
    n = strlen(s);
    if ((size_t)scale + 1 > n) {   /* 0 埋め */
        char *z = (char *)uf_alloc(&c, (size_t)scale + 2);
        memset(z, '0', (size_t)scale + 1 - n);
        memcpy(z + ((size_t)scale + 1 - n), s, n + 1);
        s = z;
        n = (size_t)scale + 1;
    }
    k = n - (size_t)scale;
    ip = uf_strndup(&c, s, k);
    uf_sb_init(&c, &b);
    if (value < 0) uf_sb_putc(&c, &b, '-');
    uf_sb_put(&c, &b, with_comma ? commas(&c, ip) : ip);
    if (scale) {
        uf_sb_putc(&c, &b, '.');
        uf_sb_put(&c, &b, s + k);
    }
    *out = uf_xstrdup(&c, uf_sb_str(&c, &b));
    return UF_END(c, err);
}

int uf_numtext_format_fixed(uf_err *err, long long value, int scale, int with_comma, char **out)
{
    int rc = uf_numtext_format_fixed_body(err, value, scale, with_comma, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_NUMTEXT_LOOK_FORMAT_FIXED, "liB", (long long)value, (int)scale, (int)with_comma);
    return rc;
}

static int uf_numtext_format_negative_body(uf_err *err, long long amount, int style, char **out)
{
    UF_BEGIN(c, err);
    char *s;
    *out = NULL;
    check_enum(&c, style, 4);
    uf_check_long_arg(&c, amount);
    s = commas(&c, uf_sprintf(&c, "%llu", abs_ull(amount)));
    if (amount >= 0) *out = uf_xstrdup(&c, s);
    else if (style == 0) *out = uf_xstrdup(&c, uf_sprintf(&c, "-%s", s));
    else if (style == 1) *out = uf_xstrdup(&c, uf_sprintf(&c, "▲%s", s));
    else if (style == 2) *out = uf_xstrdup(&c, uf_sprintf(&c, "△%s", s));
    else *out = uf_xstrdup(&c, uf_sprintf(&c, "(%s)", s));
    return UF_END(c, err);
}

int uf_numtext_format_negative(uf_err *err, long long amount, int style, char **out)
{
    int rc = uf_numtext_format_negative_body(err, amount, style, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_NUMTEXT_LOOK_FORMAT_NEGATIVE, "li", (long long)amount, (int)style);
    return rc;
}

static int uf_numtext_format_man_oku_body(uf_err *err, long long amount, int style, char **out)
{
    UF_BEGIN(c, err);
    unsigned long long a;
    unsigned long long vals[4];
    static const char *const units[4] = {"兆", "億", "万", ""};
    uf_sb b;
    int i;
    *out = NULL;
    check_enum(&c, style, 2);
    uf_check_long_arg(&c, amount);
    a = abs_ull(amount);
    if (a >= (unsigned long long)KANJI_VALUE_LIMIT) uf_range_msg_code(&c, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE, "範囲の外です");
    vals[0] = a / 1000000000000ULL;
    vals[1] = a / 100000000ULL % 10000ULL;
    vals[2] = a / 10000ULL % 10000ULL;
    vals[3] = a % 10000ULL;
    uf_sb_init(&c, &b);
    for (i = 0; i < 4; i++) {
        if (!vals[i]) continue;
        uf_sb_put(&c, &b, commas(&c, uf_sprintf(&c, "%llu", vals[i])));
        uf_sb_put(&c, &b, units[i]);
    }
    if (b.len == 0) uf_sb_putc(&c, &b, '0');
    if (style == 1) uf_sb_put(&c, &b, "円");
    *out = uf_xstrdup(&c, uf_sprintf(&c, "%s%s", amount < 0 ? "-" : "", uf_sb_str(&c, &b)));
    return UF_END(c, err);
}

int uf_numtext_format_man_oku(uf_err *err, long long amount, int style, char **out)
{
    int rc = uf_numtext_format_man_oku_body(err, amount, style, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_NUMTEXT_LOOK_FORMAT_MAN_OKU, "li", (long long)amount, (int)style);
    return rc;
}

static const long long UNIT_FACTOR[6] = {1, 1000, 10000, 1000000, 10000000, 100000000};

static int uf_numtext_format_to_unit_body(uf_err *err, long long amount, int unit, int scale, int rounding, long long *out)
{
    UF_BEGIN(c, err);
    long long v;
    *out = 0;
    check_enum(&c, unit, 6);
    check_mode(&c, rounding);
    uf_check_long_arg(&c, amount);
    if (scale < 0 || scale > 9) uf_invalid_msg_code(&c, UF_BIZCORE_E_BAD_DIGITS, NULL, "小数点以下の桁数が 0〜9 の外です");
    if (amount >= AMOUNT_LIMIT || amount <= -AMOUNT_LIMIT) uf_range_msg_code(&c, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE, "金額が範囲の外です");
    v = uf_muldiv_limit_code(&c, amount, uf_pow10(&c, scale), UNIT_FACTOR[unit], rounding, FIXED_LIMIT - 1, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE);
    if (v >= FIXED_LIMIT || v <= -FIXED_LIMIT) uf_range_msg_code(&c, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE, "結果が範囲の外です");
    *out = v;
    return UF_END(c, err);
}

int uf_numtext_format_to_unit(uf_err *err, long long amount, int unit, int scale, int rounding, long long *out)
{
    int rc = uf_numtext_format_to_unit_body(err, amount, unit, scale, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_NUMTEXT_LOOK_FORMAT_TO_UNIT, "liii", (long long)amount, (int)unit, (int)scale, (int)rounding);
    return rc;
}

static int uf_numtext_format_from_unit_body(uf_err *err, long long value, int scale, int unit, int rounding, long long *out)
{
    UF_BEGIN(c, err);
    long long v;
    *out = 0;
    check_enum(&c, unit, 6);
    check_mode(&c, rounding);
    uf_check_long_arg(&c, value);
    if (scale < 0 || scale > 9) uf_invalid_msg_code(&c, UF_BIZCORE_E_BAD_DIGITS, NULL, "小数点以下の桁数が 0〜9 の外です");
    if (value >= FIXED_LIMIT || value <= -FIXED_LIMIT) uf_range_msg_code(&c, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE, "値が範囲の外です");
    v = uf_muldiv_limit_code(&c, value, UNIT_FACTOR[unit], uf_pow10(&c, scale), rounding, AMOUNT_LIMIT - 1, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE);
    if (v >= AMOUNT_LIMIT || v <= -AMOUNT_LIMIT) uf_range_msg_code(&c, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE, "結果が範囲の外です");
    *out = v;
    return UF_END(c, err);
}

int uf_numtext_format_from_unit(uf_err *err, long long value, int scale, int unit, int rounding, long long *out)
{
    int rc = uf_numtext_format_from_unit_body(err, value, scale, unit, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_NUMTEXT_LOOK_FORMAT_FROM_UNIT, "liii", (long long)value, (int)scale, (int)unit, (int)rounding);
    return rc;
}

static int uf_numtext_fixed_rescale_body(uf_err *err, long long value, int from_scale, int to_scale, int rounding, long long *out)
{
    UF_BEGIN(c, err);
    long long v;
    *out = 0;
    check_mode(&c, rounding);
    uf_check_long_arg(&c, value);
    if (from_scale < 0 || from_scale > 18 || to_scale < 0 || to_scale > 18)
        uf_invalid_msg_code(&c, UF_NUMTEXT_E_SCALE_OUT_OF_RANGE, NULL, "小数点以下の桁数が 0〜18 の外です");
    if (value >= FIXED_LIMIT || value <= -FIXED_LIMIT) uf_range_msg_code(&c, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE, "値が範囲の外です");
    if (to_scale >= from_scale) v = uf_muldiv_limit_code(&c, value, uf_pow10(&c, to_scale - from_scale), 1, 0, FIXED_LIMIT - 1, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE);
    else v = uf_bz_round_div(&c, value, uf_pow10(&c, from_scale - to_scale), rounding);
    if (v >= FIXED_LIMIT || v <= -FIXED_LIMIT) uf_range_msg_code(&c, UF_NUMTEXT_E_VALUE_OUT_OF_RANGE, "結果が範囲の外です");
    *out = v;
    return UF_END(c, err);
}

int uf_numtext_fixed_rescale(uf_err *err, long long value, int from_scale, int to_scale, int rounding, long long *out)
{
    int rc = uf_numtext_fixed_rescale_body(err, value, from_scale, to_scale, rounding, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_NUMTEXT_LOOK_FIXED_RESCALE, "liii", (long long)value, (int)from_scale, (int)to_scale, (int)rounding);
    return rc;
}
