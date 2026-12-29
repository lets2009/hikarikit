/*
 * JP Hikari Kit 番号モジュール（C 版）の実装
 *
 * 仕様は uf_number.h。Java 版（number/CheckDigits・PhoneNumbers）と 1 対 1 で対応する。
 */
#include "uf_number.h"

#include <string.h>
#include "uf_com_errors.h"
#include "uf_error.h"
#include "uf_number_errors.h"
#include "uf_look.h"
#include "uf_number_look.h"

/* 市外局番の規則（uf_phone_table.c。tools/embed_phone.py で生成） */
typedef struct { const char *prefix; int area_length; } uf_phone_rule;
extern const uf_phone_rule uf_phone_rules[];
extern const size_t uf_phone_rule_count;

/* =================================================================== */
/* UTF-8                                                               */
/* =================================================================== */

/* *pp の先頭から 1 文字読む。正しければ 1（*pp を進める）、不正なら 0。
 * 過長表現・サロゲート・U+10FFFF 超え・途中で切れた列は不正（uf_text.c と同じ規則）。 */
static int utf8_next(const unsigned char **pp, unsigned long *cp)
{
    const unsigned char *p = *pp;
    unsigned long c = p[0];
    int n, i;
    unsigned long min;

    if (c < 0x80) { *cp = c; *pp = p + 1; return 1; }
    if (c >= 0xC2 && c <= 0xDF) { n = 1; c &= 0x1F; min = 0x80; }
    else if (c >= 0xE0 && c <= 0xEF) { n = 2; c &= 0x0F; min = 0x800; }
    else if (c >= 0xF0 && c <= 0xF4) { n = 3; c &= 0x07; min = 0x10000; }
    else return 0;
    for (i = 1; i <= n; i++) {
        if ((p[i] & 0xC0) != 0x80) return 0;
        c = (c << 6) | (unsigned long)(p[i] & 0x3F);
    }
    if (c < min || c > 0x10FFFF || (c >= 0xD800 && c <= 0xDFFF)) return 0;
    *cp = c;
    *pp = p + n + 1;
    return 1;
}

static int utf8_valid(const char *s)
{
    const unsigned char *p = (const unsigned char *)s;
    unsigned long c;
    while (*p) {
        if (!utf8_next(&p, &c)) return 0;
    }
    return 1;
}

/* =================================================================== */
/* 検査用数字                                                          */
/* =================================================================== */

/* 半角数字だけの文字列なら、その長さ（1 以上）。空・数字以外を含むなら -1 */
static long digits_len(const char *s)
{
    size_t i;
    if (!s || !s[0]) return -1;
    for (i = 0; s[i]; i++) {
        if (s[i] < '0' || s[i] > '9') return -1;
    }
    return (long)i;
}

/* 検査用数字の入力の検査。len が 0 以上ならその桁数ちょうど。
 * 戻り値: UF_OK / UF_ERR_INVALID（NULL・桁数違い・数字以外）/ UF_ERR_PARSE（不正な UTF-8） */
static int require_digits(const char *s, long len)
{
    long n = digits_len(s);
    if (n >= 0 && (len < 0 || n == len)) return UF_OK;
    if (!s) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!utf8_valid(s)) return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8);
    return uf_fail(UF_ERR_INVALID, UF_NUMBER_E_BAD_DIGITS);
}

/* 後ろから n 番目（1 始まり）の数字 */
#define DIGIT_FROM_END(s, len, n) ((int)((s)[(len) - (n)] - '0'))

static int uf_mynumber_check_digit_body(const char *body)
{
    int rc = require_digits(body, 11);
    int sum = 0, n, r;
    if (rc != UF_OK) return rc;
    for (n = 1; n <= 11; n++) {
        int q = n <= 6 ? n + 1 : n - 5;
        sum += DIGIT_FROM_END(body, 11, n) * q;
    }
    r = sum % 11;
    return r <= 1 ? 0 : 11 - r;
}

int uf_mynumber_check_digit(const char *body)
{
    int rc = uf_mynumber_check_digit_body(body);
    if (rc < 0) UF_LOOK(UF_NUMBER_LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT, "s", body);
    return rc;
}

int uf_is_valid_mynumber(const char *s)
{
    char body[12];
    if (digits_len(s) != 12) return 0;
    memcpy(body, s, 11);
    body[11] = '\0';
    return uf_mynumber_check_digit(body) == s[11] - '0';
}

static int uf_corporate_number_check_digit_body(const char *body)
{
    int rc = require_digits(body, 12);
    int sum = 0, n;
    if (rc != UF_OK) return rc;
    for (n = 1; n <= 12; n++) {
        sum += DIGIT_FROM_END(body, 12, n) * (n % 2 == 1 ? 1 : 2);
    }
    return 9 - sum % 9;
}

int uf_corporate_number_check_digit(const char *body)
{
    int rc = uf_corporate_number_check_digit_body(body);
    if (rc < 0) UF_LOOK(UF_NUMBER_LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT, "s", body);
    return rc;
}

int uf_is_valid_corporate_number(const char *s)
{
    if (digits_len(s) != 13) return 0;
    return uf_corporate_number_check_digit(s + 1) == s[0] - '0';
}

int uf_is_valid_invoice_number(const char *s)
{
    if (!s || s[0] != 'T') return 0;
    return uf_is_valid_corporate_number(s + 1);
}

static int uf_gtin_check_digit_body(const char *body)
{
    int rc = require_digits(body, -1);
    long len;
    int sum = 0, n;
    if (rc != UF_OK) return rc;
    len = (long)strlen(body);
    if (len != 7 && len != 11 && len != 12 && len != 13) return uf_fail(UF_ERR_INVALID, UF_NUMBER_E_BAD_GTIN_LENGTH);
    for (n = 1; n <= (int)len; n++) {
        sum += DIGIT_FROM_END(body, len, n) * (n % 2 == 1 ? 3 : 1);
    }
    return (10 - sum % 10) % 10;
}

int uf_gtin_check_digit(const char *body)
{
    int rc = uf_gtin_check_digit_body(body);
    if (rc < 0) UF_LOOK(UF_NUMBER_LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT, "s", body);
    return rc;
}

int uf_is_valid_gtin(const char *s)
{
    char body[14];
    long len = digits_len(s);
    if (len != 8 && len != 12 && len != 13 && len != 14) return 0;
    memcpy(body, s, (size_t)len - 1);
    body[len - 1] = '\0';
    return uf_gtin_check_digit(body) == s[len - 1] - '0';
}

/* 先頭から len 桁だけを見る Luhn の検査用数字（本体） */
static int luhn_sum(const char *s, long len)
{
    long n;
    int sum = 0;
    for (n = 1; n <= len; n++) {
        int x = DIGIT_FROM_END(s, len, n);
        if (n % 2 == 1) {
            x *= 2;
            if (x > 9) x -= 9;
        }
        sum += x;
    }
    return (10 - sum % 10) % 10;
}

static int uf_luhn_check_digit_body(const char *body)
{
    int rc = require_digits(body, -1);
    if (rc != UF_OK) return rc;
    return luhn_sum(body, (long)strlen(body));
}

int uf_luhn_check_digit(const char *body)
{
    int rc = uf_luhn_check_digit_body(body);
    if (rc < 0) UF_LOOK(UF_NUMBER_LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT, "s", body);
    return rc;
}

int uf_is_valid_luhn(const char *s)
{
    long len = digits_len(s);
    if (len < 2) return 0;
    return luhn_sum(s, len - 1) == s[len - 1] - '0';
}

/* =================================================================== */
/* 出力先・文字の分類                                                  */
/* =================================================================== */

/* 書けなくなっても数え続ける（足りなかったかどうかは最後に判定する） */
typedef struct {
    unsigned char *buf;
    size_t cap; /* 書ける最大バイト数（終端の分を除く） */
    size_t len; /* 書こうとしたバイト数 */
} sink;

static void sink_init(sink *o, char *buf, size_t size)
{
    o->buf = (unsigned char *)buf;
    o->cap = size > 0 ? size - 1 : 0;
    o->len = 0;
}

static void put_byte(sink *o, unsigned b)
{
    if (o->len < o->cap) o->buf[o->len] = (unsigned char)b;
    o->len++;
}

static void put_cp(sink *o, unsigned long c)
{
    if (c < 0x80) {
        put_byte(o, (unsigned)c);
    } else if (c < 0x800) {
        put_byte(o, (unsigned)(0xC0 | (c >> 6)));
        put_byte(o, (unsigned)(0x80 | (c & 0x3F)));
    } else if (c < 0x10000) {
        put_byte(o, (unsigned)(0xE0 | (c >> 12)));
        put_byte(o, (unsigned)(0x80 | ((c >> 6) & 0x3F)));
        put_byte(o, (unsigned)(0x80 | (c & 0x3F)));
    } else {
        put_byte(o, (unsigned)(0xF0 | (c >> 18)));
        put_byte(o, (unsigned)(0x80 | ((c >> 12) & 0x3F)));
        put_byte(o, (unsigned)(0x80 | ((c >> 6) & 0x3F)));
        put_byte(o, (unsigned)(0x80 | (c & 0x3F)));
    }
}

/* 終端を付けて、足りなかったかを返す（UF_OK / UF_ERR_BUFFER）。outsize が 0 なら何も書かない */
static int sink_finish(sink *o, size_t outsize)
{
    if (outsize == 0) return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
    o->buf[o->len < o->cap ? o->len : o->cap] = 0;
    return o->len <= o->cap ? UF_OK : uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
}

/* 文字列 s（ASCII のみ）を out に書く。失敗時も outsize が 1 以上なら out は空にする */
static int emit_ascii(const char *s, char *out, size_t outsize)
{
    size_t n = strlen(s);
    if (outsize == 0) return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
    if (n + 1 > outsize) {
        out[0] = '\0';
        return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
    }
    memcpy(out, s, n + 1);
    return UF_OK;
}

/* 取り除く文字: 空白（半角・全角）とハイフン類（- ‐ − ー － ―） */
static int is_strip(unsigned long c)
{
    return c == 0x20 || c == 0x3000 || c == '-' || c == 0x2010 || c == 0x2212
        || c == 0x30FC || c == 0xFF0D || c == 0x2015;
}

/* 全角英数なら半角にして返す */
static unsigned long to_half_alnum(unsigned long c)
{
    if ((c >= 0xFF10 && c <= 0xFF19) || (c >= 0xFF21 && c <= 0xFF3A) || (c >= 0xFF41 && c <= 0xFF5A))
        return c - 0xFEE0;
    return c;
}

/* =================================================================== */
/* 正規化                                                              */
/* =================================================================== */

int uf_number_normalize(const char *in, char *out, size_t outsize)
{
    const unsigned char *p = (const unsigned char *)in;
    unsigned long c;
    sink o;
    if (!in || !out) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!utf8_valid(in)) {
        if (outsize > 0) out[0] = '\0';
        return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8);
    }
    sink_init(&o, out, outsize);
    while (*p) {
        utf8_next(&p, &c);
        if (is_strip(c)) continue;
        put_cp(&o, to_half_alnum(c));
    }
    return sink_finish(&o, outsize);
}

/* =================================================================== */
/* 電話番号                                                            */
/* =================================================================== */

#define PHONE_MAX_DIGITS 32 /* これより長い番号はどの形にも当たらない */

/* 電話番号の数字だけを d に取り出す（+81 は 0 に）。使えない文字があれば 0、よければ 1。
 * 前提: in は正しい UTF-8 */
static int phone_digits(const char *in, char *d, size_t *dlen)
{
    const unsigned char *p = (const unsigned char *)in;
    unsigned long c;
    size_t n = 0;
    int plus_seen = 0;

    while (*p) {
        utf8_next(&p, &c);
        if (c == 0xFF0B) c = '+'; /* ＋ */
        c = to_half_alnum(c);
        if ((c >= '0' && c <= '9') || c == '+') {
            if (c == '+') plus_seen = 1;
            if (n >= PHONE_MAX_DIGITS) return 0;
            d[n++] = (char)c;
        } else if (!(c == ' ' || c == 0x3000 || c == '-' || c == 0x2010 || c == 0x2212
                     || c == 0x30FC || c == 0xFF0D || c == 0x2015 || c == '(' || c == ')'
                     || c == 0xFF08 || c == 0xFF09 || c == '.')) {
            return 0;
        }
    }
    d[n] = '\0';
    if (plus_seen) {
        /* +81 で始まるものだけ許し、0 に直す。+ がほかの所にあれば不可 */
        if (n >= 3 && strncmp(d, "+81", 3) == 0) {
            memmove(d + 1, d + 3, n - 3 + 1);
            d[0] = '0';
            n -= 2;
            if (strchr(d, '+')) return 0;
        } else {
            return 0;
        }
    }
    *dlen = n;
    return 1;
}

/* d[0..n) を a 桁・b 桁・残りに区切って dst に書く */
static void join3(char *dst, const char *d, size_t n, size_t a, size_t b)
{
    memcpy(dst, d, a);
    dst[a] = '-';
    memcpy(dst + a + 1, d + a, b - a);
    dst[b + 1] = '-';
    memcpy(dst + b + 2, d + b, n - b);
    dst[n + 2] = '\0';
}

static int phone_format(const char *in, char *res)
{
    char d[PHONE_MAX_DIGITS + 4];
    size_t n = 0, k, i;

    if (!phone_digits(in, d, &n) || d[0] != '0') return uf_fail(UF_ERR_INVALID, UF_NUMBER_E_CANNOT_FORMAT_PHONE);
    if (n == 11 && strncmp(d, "0800", 4) == 0) {
        join3(res, d, n, 4, 7);
        return UF_OK;
    }
    if (n == 11) {
        static const char *const MOBILE[] = {"070", "080", "090", "060", "050", "020"};
        for (i = 0; i < sizeof MOBILE / sizeof MOBILE[0]; i++) {
            if (strncmp(d, MOBILE[i], 3) == 0) {
                join3(res, d, n, 3, 7);
                return UF_OK;
            }
        }
    }
    if (n == 10) {
        static const char *const TOLL[] = {"0120", "0570", "0990", "0180"};
        for (i = 0; i < sizeof TOLL / sizeof TOLL[0]; i++) {
            if (strncmp(d, TOLL[i], 4) == 0) {
                join3(res, d, n, 4, 7);
                return UF_OK;
            }
        }
        if (d[1] != '0') {
            for (k = 6; k >= 2; k--) {
                for (i = 0; i < uf_phone_rule_count; i++) {
                    const uf_phone_rule *r = &uf_phone_rules[i];
                    if (strlen(r->prefix) == k && strncmp(r->prefix, d, k) == 0) {
                        join3(res, d, n, (size_t)r->area_length, 6);
                        return UF_OK;
                    }
                }
            }
        }
    }
    return uf_fail(UF_ERR_INVALID, UF_NUMBER_E_CANNOT_FORMAT_PHONE);
}

static int uf_format_phone_body(const char *in, char *out, size_t outsize)
{
    char res[PHONE_MAX_DIGITS + 8];
    int rc;
    if (!in || !out) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!utf8_valid(in)) rc = uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8);
    else rc = phone_format(in, res);
    if (rc != UF_OK) {
        if (outsize > 0) out[0] = '\0';
        return rc;
    }
    return emit_ascii(res, out, outsize);
}

int uf_format_phone(const char *in, char *out, size_t outsize)
{
    int rc = uf_format_phone_body(in, out, outsize);
    if (rc < 0) UF_LOOK(UF_NUMBER_LOOK_PHONE_NUMBERS_FORMAT_PHONE, "s", in);
    return rc;
}

int uf_is_valid_phone(const char *in)
{
    char res[PHONE_MAX_DIGITS + 8];
    if (!in || !utf8_valid(in)) return 0;
    return phone_format(in, res) == UF_OK;
}

/* =================================================================== */
/* 郵便番号                                                            */
/* =================================================================== */

static int uf_format_postal_code_body(const char *in, char *out, size_t outsize)
{
    const unsigned char *p = (const unsigned char *)in;
    const unsigned char *end;
    const unsigned char *q;
    unsigned long c;
    char d[8];
    char res[16];
    size_t n = 0;
    int first = 1, ok = 1;

    if (!in || !out) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!utf8_valid(in)) {
        if (outsize > 0) out[0] = '\0';
        return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8);
    }
    /* 前の空白を読み飛ばし、後ろの空白の手前を end とする */
    q = p;
    while (*q) {
        const unsigned char *r = q;
        utf8_next(&r, &c);
        if (c != 0x20 && c != 0x3000) break;
        q = r;
    }
    p = q;
    end = p;
    while (*q) {
        utf8_next(&q, &c);
        if (c != 0x20 && c != 0x3000) end = q;
    }
    while (p < end) {
        utf8_next(&p, &c);
        if (first) {
            first = 0;
            if (c == 0x3012) continue; /* 〒 */
        }
        if (is_strip(c)) continue;
        c = to_half_alnum(c);
        if (c < '0' || c > '9' || n >= 7) { ok = 0; break; }
        d[n++] = (char)c;
    }
    if (!ok || n != 7) {
        if (outsize > 0) out[0] = '\0';
        return uf_fail(UF_ERR_INVALID, UF_NUMBER_E_CANNOT_FORMAT_POSTAL);
    }
    memcpy(res, d, 3);
    res[3] = '-';
    memcpy(res + 4, d + 3, 4);
    res[8] = '\0';
    return emit_ascii(res, out, outsize);
}

int uf_format_postal_code(const char *in, char *out, size_t outsize)
{
    int rc = uf_format_postal_code_body(in, out, outsize);
    if (rc < 0) UF_LOOK(UF_NUMBER_LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE, "s", in);
    return rc;
}
