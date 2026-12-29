/*
 * JP Hikari Kit 10 進数の形式モジュール（C 版）  decimal_format
 * 使い方は include/uf_decimal_format.h。手本は Python 版 python/hikarikit/decimal_format/。
 */
#include "uf_decimal_format.h"

#include <string.h>
#include "uf_bizcore_errors.h"
#include "uf_com_errors.h"
#include "uf_decimal_format_errors.h"
#include "uf_look.h"
#include "uf_decimal_format_look.h"

#define MAX_DIGITS 18
#define MAX_PACKED_BYTES 16
#define MAX_ZONED_BYTES 31

static void check_digits(uf_ctx *c, int digits)
{
    if (digits < 1 || digits > MAX_DIGITS) uf_invalid_msg_code(c, UF_DECIMAL_FORMAT_E_BAD_DIGIT_COUNT, NULL, "桁数が 1〜18 の外です");
}

static void check_enum(uf_ctx *c, int v, int n)
{
    if (v < 0 || v >= n) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "番号が不正です");
}

static long long pow10_ll(int k)
{
    long long v = 1;
    while (k-- > 0) v *= 10;
    return v;
}

/* 書き込む値 → (絶対値, 負か)。overflow 0 は入らなければ !RANGE、1 は桁数で上位を切り捨てる */
static unsigned long long store_magnitude(uf_ctx *c, long long value, int digits, int is_signed, int overflow, int *neg_out)
{
    long long lim;
    int neg;
    unsigned long long a;
    if (overflow != 0 && overflow != 1) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "あふれの扱いの番号が不正です");
    lim = pow10_ll(digits);
    neg = value < 0;
    a = neg ? (unsigned long long)(-(value + 1)) + 1ULL : (unsigned long long)value;
    if (overflow == 0) {
        if (a >= (unsigned long long)lim || (neg && !is_signed)) uf_range_msg_code(c, UF_DECIMAL_FORMAT_E_DIGITS_OVERFLOW, "桁があふれます");
    } else {
        a %= (unsigned long long)lim;
        if (!is_signed) neg = 0;
        if (a == 0) neg = 0;
    }
    *neg_out = neg;
    return a;
}

static unsigned char *out_bytes(uf_ctx *c, const unsigned char *src, size_t n)
{
    unsigned char *p = (unsigned char *)uf_xalloc(c, n);
    if (n) memcpy(p, src, n);
    return p;
}

/* 数字の列（最初の桁が先頭）を 18 桁までの整数にする。18 桁を超える（先頭の 0 を除いて）なら RANGE */
static long long digits_value(uf_ctx *c, const unsigned char *d, size_t n)
{
    size_t i = 0;
    long long v = 0;
    while (i < n && d[i] == 0) i++;
    if (n - i > 18) uf_range_msg_code(c, UF_DECIMAL_FORMAT_E_VALUE_TOO_MANY_DIGITS, "18 桁を超えます");
    for (; i < n; i++) v = v * 10 + d[i];
    return v;
}

/* ---------------------------------------------------------------- パック 10 進 */

/* 符号の半バイト → 1 負・0 正・-1 不正 */
static int packed_sign(int sign, int style, int is_signed)
{
    if (style == 2) return sign == 0xD;
    if (!is_signed) return sign == 0xF ? 0 : -1;
    if (style == 0) return sign == 0xC ? 0 : sign == 0xD ? 1 : sign == 0xF ? 0 : -1;
    switch (sign) {
    case 0xA: case 0xC: case 0xE: case 0xF: return 0;
    case 0xB: case 0xD: return 1;
    default: return -1;
    }
}

/* 半バイトの並び（data を 2 倍に展開）を読む。digits（一時メモリ）に桁、*nd に桁数。形が読めなければ !PARSE */
static unsigned char *packed_read(uf_ctx *c, const unsigned char *data, size_t n, int style, int is_signed, size_t *nd, int *neg)
{
    size_t m = n * 2, i;
    unsigned char *digs;
    int s;
    if (n == 0) uf_parse_code(c, UF_DECIMAL_FORMAT_E_EMPTY_DATA, "空です");
    digs = (unsigned char *)uf_alloc(c, m);
    for (i = 0; i < m; i++) digs[i] = (unsigned char)((i & 1) ? (data[i / 2] & 15) : (data[i / 2] >> 4));
    for (i = 0; i + 1 < m; i++) if (digs[i] > 9) uf_parse_code(c, UF_DECIMAL_FORMAT_E_BAD_DIGIT_BYTE, "桁に 0〜9 以外があります");
    s = packed_sign(digs[m - 1], style, is_signed);
    if (s < 0) uf_parse_code(c, UF_DECIMAL_FORMAT_E_BAD_SIGN, "符号の半バイトが不正です");
    *neg = s;
    *nd = m - 1;
    return digs;
}

static int uf_decimal_format_packed_encode_body(uf_err *err, long long value, int digits, int signed_, int positive_sign, int overflow,
                                    unsigned char **out, size_t *n)
{
    UF_BEGIN(c, err);
    unsigned long long a;
    int neg, sign, i;
    unsigned char nib[40];
    size_t nn, total, k;
    unsigned char *buf;
    *out = NULL;
    *n = 0;
    check_enum(&c, positive_sign, 2);
    check_enum(&c, overflow, 2);
    uf_check_long_arg(&c, value);
    check_digits(&c, digits);
    a = store_magnitude(&c, value, digits, signed_, overflow, &neg);
    if (!signed_) sign = 0xF;
    else if (neg) sign = 0xD;
    else sign = positive_sign == 0 ? 0xC : 0xF;
    nn = (size_t)digits + (digits % 2 == 0 ? 1u : 0u);
    memset(nib, 0, sizeof nib);
    for (i = digits - 1, k = nn - 1; i >= 0; i--, k--) {
        nib[k] = (unsigned char)(a % 10);
        a /= 10;
    }
    nib[nn] = (unsigned char)sign;
    total = nn + 1;
    buf = (unsigned char *)uf_alloc(&c, total / 2);
    for (k = 0; k < total; k += 2) buf[k / 2] = (unsigned char)((nib[k] << 4) | nib[k + 1]);
    *out = out_bytes(&c, buf, total / 2);
    *n = total / 2;
    return UF_END(c, err);
}

int uf_decimal_format_packed_encode(uf_err *err, long long value, int digits, int signed_, int positive_sign,
                                    int overflow, unsigned char **out, size_t *n)
{
    int rc = uf_decimal_format_packed_encode_body(err, value, digits, signed_, positive_sign, overflow, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_DECIMAL_FORMAT_LOOK_PACKED_ENCODE, "liBii", (long long)value, (int)digits, (int)signed_, (int)positive_sign, (int)overflow);
    return rc;
}

static int uf_decimal_format_packed_decode_body(uf_err *err, const unsigned char *data, size_t n, int style, int signed_, long long *out)
{
    UF_BEGIN(c, err);
    size_t nd;
    int neg;
    unsigned char *digs;
    long long v;
    *out = 0;
    check_enum(&c, style, 3);
    digs = packed_read(&c, data, n, style, signed_, &nd, &neg);
    if (n > MAX_PACKED_BYTES) uf_range_msg_code(&c, UF_DECIMAL_FORMAT_E_TOO_MANY_BYTES, "バイト数が多すぎます");
    v = digits_value(&c, digs, nd);
    *out = neg ? -v : v;
    return UF_END(c, err);
}

int uf_decimal_format_packed_decode(uf_err *err, const unsigned char *data, size_t n, int style, int signed_,
                                    long long *out)
{
    int rc = uf_decimal_format_packed_decode_body(err, data, n, style, signed_, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DECIMAL_FORMAT_LOOK_PACKED_DECODE, "biB", (size_t)n, (int)style, (int)signed_);
    return rc;
}

static int uf_decimal_format_packed_is_valid_body(uf_err *err, const unsigned char *data, size_t n, int style, int signed_, int *out)
{
    UF_BEGIN(c, err);
    size_t nd, i, m = n * 2;
    int neg, ok = 1;
    unsigned char *digs;
    *out = 0;
    check_enum(&c, style, 3);
    if (n == 0) ok = 0;
    else {
        digs = (unsigned char *)uf_alloc(&c, m);
        for (i = 0; i < m; i++) digs[i] = (unsigned char)((i & 1) ? (data[i / 2] & 15) : (data[i / 2] >> 4));
        for (i = 0; i + 1 < m; i++) if (digs[i] > 9) ok = 0;
        if (ok && packed_sign(digs[m - 1], style, signed_) < 0) ok = 0;
    }
    (void)nd; (void)neg;
    *out = ok;
    return UF_END(c, err);
}

int uf_decimal_format_packed_is_valid(uf_err *err, const unsigned char *data, size_t n, int style, int signed_,
                                      int *out)
{
    int rc = uf_decimal_format_packed_is_valid_body(err, data, n, style, signed_, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DECIMAL_FORMAT_LOOK_PACKED_IS_VALID, "biB", (size_t)n, (int)style, (int)signed_);
    return rc;
}

/* ---------------------------------------------------------------- ゾーン 10 進 */

static const char POS_LETTERS[] = "{ABCDEFGHI";
static const char NEG_LETTERS[] = "}JKLMNOPQR";

/* 読む。1 バイト 1 桁。失敗は負（-1 空・-2 桁が不正・-3 符号が不正。どれも PARSE）。digs に桁、*neg に負か */
static int zoned_try(const unsigned char *data, size_t n, int style, int is_signed, unsigned char *digs, int *neg)
{
    size_t i;
    *neg = 0;
    if (n == 0) return -1;
    for (i = 0; i < n; i++) {
        int last = i == n - 1, b = data[i], d;
        if (style == 0 || style == 1) {
            int z = b >> 4;
            d = b & 15;
            if (d > 9) return -2;
            if (!last || !is_signed) {
                if (z != 0xF) return -2;
            } else {
                int s = -1;
                if (style == 0) s = z == 0xC ? 0 : z == 0xD ? 1 : z == 0xF ? 0 : -1;
                else s = (z == 0xA || z == 0xC || z == 0xE || z == 0xF) ? 0 : (z == 0xB || z == 0xD) ? 1 : -1;
                if (s < 0) return -3;
                *neg = s;
            }
        } else if (style == 2) {
            if (b >= 0x30 && b <= 0x39) d = b - 0x30;
            else if (last && is_signed && b >= 0x70 && b <= 0x79) { d = b - 0x70; *neg = 1; }
            else return -2;
        } else {
            if (last && is_signed) {
                const char *p = b < 128 && b != 0 ? strchr(POS_LETTERS, b) : NULL;
                const char *q = b < 128 && b != 0 ? strchr(NEG_LETTERS, b) : NULL;
                if (p) d = (int)(p - POS_LETTERS);
                else if (q) { d = (int)(q - NEG_LETTERS); *neg = 1; }
                else return -3;
            } else if (b >= 0x30 && b <= 0x39) d = b - 0x30;
            else return -2;
        }
        digs[i] = (unsigned char)d;
    }
    return 0;
}

static int uf_decimal_format_zoned_encode_body(uf_err *err, long long value, int digits, int signed_, int style, int positive_sign, int overflow,
                                   unsigned char **out, size_t *n)
{
    UF_BEGIN(c, err);
    unsigned long long a;
    int neg, i;
    unsigned char buf[32] = {0};
    *out = NULL;
    *n = 0;
    check_enum(&c, style, 4);
    check_enum(&c, positive_sign, 2);
    check_enum(&c, overflow, 2);
    uf_check_long_arg(&c, value);
    check_digits(&c, digits);
    a = store_magnitude(&c, value, digits, signed_, overflow, &neg);
    for (i = digits - 1; i >= 0; i--) {
        int d = (int)(a % 10), last = i == digits - 1;
        a /= 10;
        if (style == 0 || style == 1) {
            int zone = 0xF;
            if (last && signed_) zone = neg ? 0xD : (positive_sign == 0 ? 0xC : 0xF);
            buf[i] = (unsigned char)(zone * 16 + d);
        } else if (style == 2) {
            buf[i] = (unsigned char)(((last && signed_ && neg) ? 0x70 : 0x30) + d);
        } else if (last && signed_) {
            buf[i] = (unsigned char)(neg ? NEG_LETTERS[d] : POS_LETTERS[d]);
        } else {
            buf[i] = (unsigned char)(0x30 + d);
        }
    }
    *out = out_bytes(&c, buf, (size_t)digits);
    *n = (size_t)digits;
    return UF_END(c, err);
}

int uf_decimal_format_zoned_encode(uf_err *err, long long value, int digits, int signed_, int style,
                                   int positive_sign, int overflow, unsigned char **out, size_t *n)
{
    int rc = uf_decimal_format_zoned_encode_body(err, value, digits, signed_, style, positive_sign, overflow, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_DECIMAL_FORMAT_LOOK_ZONED_ENCODE, "liBiii", (long long)value, (int)digits, (int)signed_, (int)style, (int)positive_sign, (int)overflow);
    return rc;
}

static int uf_decimal_format_zoned_decode_body(uf_err *err, const unsigned char *data, size_t n, int style, int signed_, long long *out)
{
    UF_BEGIN(c, err);
    unsigned char *digs;
    int neg, rc;
    long long v;
    *out = 0;
    check_enum(&c, style, 4);
    digs = (unsigned char *)uf_alloc(&c, n + 1);
    rc = zoned_try(data, n, style, signed_, digs, &neg);
    if (rc == -1) uf_parse_code(&c, UF_DECIMAL_FORMAT_E_EMPTY_DATA, "空です");
    if (rc == -2) uf_parse_code(&c, UF_DECIMAL_FORMAT_E_BAD_DIGIT_BYTE, "桁が不正です");
    if (rc < 0) uf_parse_code(&c, UF_DECIMAL_FORMAT_E_BAD_SIGN, "符号が不正です");
    if (n > MAX_ZONED_BYTES) uf_range_msg_code(&c, UF_DECIMAL_FORMAT_E_TOO_MANY_BYTES, "バイト数が多すぎます");
    v = digits_value(&c, digs, n);
    *out = neg ? -v : v;
    return UF_END(c, err);
}

int uf_decimal_format_zoned_decode(uf_err *err, const unsigned char *data, size_t n, int style, int signed_,
                                   long long *out)
{
    int rc = uf_decimal_format_zoned_decode_body(err, data, n, style, signed_, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DECIMAL_FORMAT_LOOK_ZONED_DECODE, "biB", (size_t)n, (int)style, (int)signed_);
    return rc;
}

static int uf_decimal_format_zoned_is_valid_body(uf_err *err, const unsigned char *data, size_t n, int style, int signed_, int *out)
{
    UF_BEGIN(c, err);
    unsigned char *digs;
    int neg;
    *out = 0;
    check_enum(&c, style, 4);
    digs = (unsigned char *)uf_alloc(&c, n + 1);
    *out = zoned_try(data, n, style, signed_, digs, &neg) == 0;
    return UF_END(c, err);
}

int uf_decimal_format_zoned_is_valid(uf_err *err, const unsigned char *data, size_t n, int style, int signed_,
                                     int *out)
{
    int rc = uf_decimal_format_zoned_is_valid_body(err, data, n, style, signed_, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DECIMAL_FORMAT_LOOK_ZONED_IS_VALID, "biB", (size_t)n, (int)style, (int)signed_);
    return rc;
}

/* ---------------------------------------------------------------- バイナリ（COMP） */

static int bin_size(int digits, int table)
{
    if (table == 0) return digits <= 4 ? 2 : digits <= 9 ? 4 : 8;
    return digits <= 2 ? 1 : digits <= 4 ? 2 : digits <= 9 ? 4 : 8;
}

static int uf_decimal_format_binary_size_body(uf_err *err, int digits, int table, int *out)
{
    UF_BEGIN(c, err);
    *out = 0;
    check_enum(&c, table, 2);
    check_digits(&c, digits);
    *out = bin_size(digits, table);
    return UF_END(c, err);
}

int uf_decimal_format_binary_size(uf_err *err, int digits, int table, int *out)
{
    int rc = uf_decimal_format_binary_size_body(err, digits, table, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DECIMAL_FORMAT_LOOK_BINARY_SIZE, "ii", (int)digits, (int)table);
    return rc;
}

static int uf_decimal_format_binary_encode_body(uf_err *err, long long value, int digits, int signed_, int endian, int table, int overflow,
                                    unsigned char **out, size_t *n)
{
    UF_BEGIN(c, err);
    int size, i;
    unsigned long long v;
    unsigned char buf[8] = {0};
    *out = NULL;
    *n = 0;
    check_enum(&c, endian, 2);
    check_enum(&c, table, 2);
    check_enum(&c, overflow, 3);
    uf_check_long_arg(&c, value);
    check_digits(&c, digits);
    size = bin_size(digits, table);
    if (overflow == 2) {
        v = (unsigned long long)value;   /* 2 の補数の下位ビット */
    } else {
        int neg;
        unsigned long long a = store_magnitude(&c, value, digits, signed_, overflow, &neg);
        v = neg ? (unsigned long long)0 - a : a;
    }
    for (i = 0; i < size; i++) {
        unsigned char byte = (unsigned char)((v >> (8 * i)) & 0xFFu);   /* 下位から */
        buf[endian == 0 ? size - 1 - i : i] = byte;
    }
    *out = out_bytes(&c, buf, (size_t)size);
    *n = (size_t)size;
    return UF_END(c, err);
}

int uf_decimal_format_binary_encode(uf_err *err, long long value, int digits, int signed_, int endian, int table,
                                    int overflow, unsigned char **out, size_t *n)
{
    int rc = uf_decimal_format_binary_encode_body(err, value, digits, signed_, endian, table, overflow, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_DECIMAL_FORMAT_LOOK_BINARY_ENCODE, "liBiii", (long long)value, (int)digits, (int)signed_, (int)endian, (int)table, (int)overflow);
    return rc;
}

static int uf_decimal_format_binary_decode_body(uf_err *err, const unsigned char *data, size_t n, int digits, int signed_, int endian, int table,
                                    int check, long long *out)
{
    UF_BEGIN(c, err);
    int size, i;
    unsigned long long u = 0, mag;
    int neg = 0;
    *out = 0;
    check_enum(&c, endian, 2);
    check_enum(&c, table, 2);
    check_digits(&c, digits);
    size = bin_size(digits, table);
    if (n != (size_t)size) uf_parse_code(&c, UF_DECIMAL_FORMAT_E_BYTE_LENGTH_MISMATCH, "バイト数が合いません");
    for (i = 0; i < size; i++) {
        unsigned char byte = endian == 0 ? data[i] : data[size - 1 - i];
        u = (u << 8) | byte;
    }
    mag = u;
    if (signed_ && (u >> (size * 8 - 1)) & 1u) {   /* 負（2 の補数） */
        neg = 1;
        mag = size == 8 ? (unsigned long long)0 - u : ((1ULL << (size * 8)) - u);
    }
    if (mag > (unsigned long long)UF_I64_MAX) uf_range_msg_code(&c, UF_BIZCORE_E_INT64_OVERFLOW, "64 ビットに入りません");
    if (check && mag >= (unsigned long long)pow10_ll(digits)) uf_range_msg_code(&c, UF_DECIMAL_FORMAT_E_PICTURE_OVERFLOW, "PICTURE の桁数に収まりません");
    *out = neg ? -(long long)mag : (long long)mag;
    return UF_END(c, err);
}

int uf_decimal_format_binary_decode(uf_err *err, const unsigned char *data, size_t n, int digits, int signed_,
                                    int endian, int table, int check, long long *out)
{
    int rc = uf_decimal_format_binary_decode_body(err, data, n, digits, signed_, endian, table, check, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DECIMAL_FORMAT_LOOK_BINARY_DECODE, "biBiiB", (size_t)n, (int)digits, (int)signed_, (int)endian, (int)table, (int)check);
    return rc;
}
