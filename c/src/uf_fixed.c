/*
 * JP Hikari Kit 固定長モジュールの C 版  fixed
 * 使い方は include/uf_fixed.h。手本は Python 版 python/hikarikit/fixed/_api.py。CP932 の表は uf_encoding（uf_enc_cp932_*）。
 */
#include "uf_fixed.h"

#include <stdlib.h>
#include <string.h>

#include "uf_encoding.h"
#include "uf_com_errors.h"
#include "uf_fixed_errors.h"
#include "uf_look.h"
#include "uf_fixed_look.h"

#define MAX_WIDTH 100000       /* 幅・レコードの長さの上限（バイト） */
#define MAX_FIELDS 1000

/* ---------------------------------------------------------------- 幅 */

/* 1 文字の幅。CP932 に無い文字は other（0 ならエラー） */
static long long char_w(uf_ctx *c, unsigned cp, int other, size_t pos)
{
    int w = uf_enc_cp932_width(cp);
    if (w == 0) {
        if (other == 0) uf_invalidf_code(c, UF_FIXED_E_CHAR_NOT_IN_CP932, "CP932 に無い文字です", "%zu", pos);
        return other;
    }
    return w;
}

static void other_ok(uf_ctx *c, int other)
{
    if (other < 0 || other > 2) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "CP932 に無い文字の扱いが不正です");
}

static void width_arg(uf_ctx *c, long long width)
{
    if (width < 0) uf_invalid_msg_code(c, UF_FIXED_E_BAD_WIDTH, NULL, "幅が負です");
    if (width > MAX_WIDTH) uf_range_msg_code(c, UF_FIXED_E_WIDTH_TOO_LARGE, "幅が大きすぎます");
}

static long long cps_length(uf_ctx *c, const unsigned *cps, size_t n, int other)
{
    long long tot = 0;
    size_t i;
    for (i = 0; i < n; i++) tot += char_w(c, cps[i], other, i);
    return tot;
}

/* width バイトに収まる先頭の文字の数 */
static size_t cps_truncate(uf_ctx *c, const unsigned *cps, size_t n, long long width, int other)
{
    long long tot = 0;
    size_t i;
    for (i = 0; i < n; i++) {
        long long w = char_w(c, cps[i], other, i);
        if (tot + w > width) return i;
        tot += w;
    }
    return n;
}

static char *out_cps(uf_ctx *c, const unsigned *cps, size_t n)
{
    return uf_xstrdup(c, uf_utf8_encode(c, cps, n));
}

static int uf_fixed_width_byte_length_body(uf_err *err, const char *s, int other, long long *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n;
    *out = 0;
    other_ok(&c, other);
    n = uf_utf8_decode(&c, s, &cps);
    *out = cps_length(&c, cps, n, other);
    return UF_END(c, err);
}

int uf_fixed_width_byte_length(uf_err *err, const char *s, int other, long long *out)
{
    int rc = uf_fixed_width_byte_length_body(err, s, other, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_FIXED_LOOK_WIDTH_BYTE_LENGTH, "si", s, (int)other);
    return rc;
}

static int uf_fixed_width_fits_body(uf_err *err, const char *s, long long width, int other, int *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n;
    *out = 0;
    other_ok(&c, other);
    width_arg(&c, width);
    n = uf_utf8_decode(&c, s, &cps);
    *out = cps_length(&c, cps, n, other) <= width;
    return UF_END(c, err);
}

int uf_fixed_width_fits(uf_err *err, const char *s, long long width, int other, int *out)
{
    int rc = uf_fixed_width_fits_body(err, s, width, other, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_FIXED_LOOK_WIDTH_FITS, "sli", s, (long long)width, (int)other);
    return rc;
}

static int uf_fixed_width_truncate_body(uf_err *err, const char *s, long long width, int other, char **out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n, k;
    *out = NULL;
    other_ok(&c, other);
    width_arg(&c, width);
    n = uf_utf8_decode(&c, s, &cps);
    k = cps_truncate(&c, cps, n, width, other);
    *out = out_cps(&c, cps, k);
    return UF_END(c, err);
}

int uf_fixed_width_truncate(uf_err *err, const char *s, long long width, int other, char **out)
{
    int rc = uf_fixed_width_truncate_body(err, s, width, other, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_FIXED_LOOK_WIDTH_TRUNCATE, "sli", s, (long long)width, (int)other);
    return rc;
}

/* ---------------------------------------------------------------- 埋め */

static void pad_common(uf_ctx *c, const char *s, long long width, const char *fill, int overflow, int other, int left, char **out)
{
    unsigned *cps, *fcps;
    size_t n, fn, k;
    long long len, rem, fw, i;
    uf_sb sb;
    *out = NULL;
    other_ok(c, other);
    width_arg(c, width);
    if (overflow != 0 && overflow != 1) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "あふれたときの扱いが不正です");
    fn = uf_utf8_decode(c, fill, &fcps);
    if (fn != 1) uf_invalid_msg_code(c, UF_FIXED_E_BAD_FILL_LENGTH, NULL, "埋め文字は 1 文字です");
    fw = uf_enc_cp932_width(fcps[0]);
    if (fw == 0) uf_invalid_msg_code(c, UF_FIXED_E_FILL_NOT_IN_CP932, NULL, "埋め文字が CP932 に無い文字です");
    n = uf_utf8_decode(c, s, &cps);
    len = cps_length(c, cps, n, other);
    k = n;
    if (len > width) {
        if (overflow == 0) uf_range_msg_code(c, UF_FIXED_E_VALUE_TOO_LONG, "幅を超えています");
        k = cps_truncate(c, cps, n, width, other);
        len = cps_length(c, cps, k, other);
    }
    rem = width - len;
    uf_sb_init(c, &sb);
    if (!left) for (i = 0; i < (long long)k; i++) uf_sb_put_cp(c, &sb, cps[i]);
    for (i = 0; i < rem / fw; i++) uf_sb_put_cp(c, &sb, fcps[0]);
    if (rem % fw) uf_sb_putc(c, &sb, ' ');            /* 全角の埋め文字で 1 バイト余るときは半角空白 1 つ */
    if (left) for (i = 0; i < (long long)k; i++) uf_sb_put_cp(c, &sb, cps[i]);
    *out = uf_xstrdup(c, uf_sb_str(c, &sb));
}

static int uf_fixed_pad_ljust_body(uf_err *err, const char *s, long long width, const char *fill, int overflow, int other, char **out)
{
    UF_BEGIN(c, err);
    pad_common(&c, s, width, fill, overflow, other, 0, out);
    return UF_END(c, err);
}

int uf_fixed_pad_ljust(uf_err *err, const char *s, long long width, const char *fill, int overflow, int other,
                       char **out)
{
    int rc = uf_fixed_pad_ljust_body(err, s, width, fill, overflow, other, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_FIXED_LOOK_PAD_LJUST, "slsii", s, (long long)width, fill, (int)overflow, (int)other);
    return rc;
}

static int uf_fixed_pad_rjust_body(uf_err *err, const char *s, long long width, const char *fill, int overflow, int other, char **out)
{
    UF_BEGIN(c, err);
    pad_common(&c, s, width, fill, overflow, other, 1, out);
    return UF_END(c, err);
}

int uf_fixed_pad_rjust(uf_err *err, const char *s, long long width, const char *fill, int overflow, int other,
                       char **out)
{
    int rc = uf_fixed_pad_rjust_body(err, s, width, fill, overflow, other, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_FIXED_LOOK_PAD_RJUST, "slsii", s, (long long)width, fill, (int)overflow, (int)other);
    return rc;
}

static int uf_fixed_pad_zero_pad_body(uf_err *err, long long n, long long width, int sign, char **out)
{
    UF_BEGIN(c, err);
    char digits[32];
    size_t dl;
    unsigned long long mag;
    int neg = n < 0;
    uf_sb sb;
    long long i;
    *out = NULL;
    width_arg(&c, width);
    if (sign != 0 && sign != 1) uf_invalid_msg_code(&c, UF_COM_E_BAD_ENUM, NULL, "符号の扱いが不正です");
    if (width < 1) uf_invalid_msg_code(&c, UF_FIXED_E_BAD_WIDTH, NULL, "幅は 1 以上です");
    mag = neg ? 0ULL - (unsigned long long)n : (unsigned long long)n;
    if (neg && sign == 0) uf_invalid_msg_code(&c, UF_FIXED_E_NEGATIVE_NOT_ALLOWED, NULL, "負の数です");
    {
        char tmp[32];
        size_t k = 0;
        if (mag == 0) tmp[k++] = '0';
        while (mag) { tmp[k++] = (char)('0' + mag % 10); mag /= 10; }
        dl = k;
        for (i = 0; (size_t)i < k; i++) digits[i] = tmp[k - 1 - (size_t)i];
        digits[k] = '\0';
    }
    if ((long long)dl + (neg ? 1 : 0) > width) uf_range_msg_code(&c, UF_FIXED_E_DIGITS_OVERFLOW, "桁があふれます");
    uf_sb_init(&c, &sb);
    if (neg) uf_sb_putc(&c, &sb, '-');
    for (i = 0; i < width - (neg ? 1 : 0) - (long long)dl; i++) uf_sb_putc(&c, &sb, '0');
    uf_sb_put(&c, &sb, digits);
    *out = uf_xstrdup(&c, uf_sb_str(&c, &sb));
    return UF_END(c, err);
}

int uf_fixed_pad_zero_pad(uf_err *err, long long n, long long width, int sign, char **out)
{
    int rc = uf_fixed_pad_zero_pad_body(err, n, width, sign, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_FIXED_LOOK_PAD_ZERO_PAD, "lli", (long long)n, (long long)width, (int)sign);
    return rc;
}

/* ---------------------------------------------------------------- 項目の定義 */

typedef struct { char *name; long long pos, len; char kind; size_t idx; } field;

static int is_al(char ch) { return (ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z'); }

static int is_name(const char *p, size_t n)
{
    size_t i;
    if (n == 0 || !(is_al(p[0]) || p[0] == '_')) return 0;
    for (i = 0; i < n; i++)
        if (!(is_al(p[i]) || (p[i] >= '0' && p[i] <= '9') || p[i] == '_')) return 0;
    return 1;
}

/* 位置・長さの数（1〜9 桁の ASCII の数字）。誤りは -1 */
static long long num_tok(const char *p, size_t n)
{
    long long v = 0;
    size_t i;
    if (n == 0 || n > 9) return -1;
    for (i = 0; i < n; i++) {
        if (p[i] < '0' || p[i] > '9') return -1;
        v = v * 10 + (p[i] - '0');
    }
    return v;
}

static int cmp_span(const void *x, const void *y)
{
    const field *a = *(const field *const *)x, *b = *(const field *const *)y;
    long long ea = a->pos + a->len - 1, eb = b->pos + b->len - 1;
    if (a->pos != b->pos) return a->pos < b->pos ? -1 : 1;
    if (ea != eb) return ea < eb ? -1 : 1;
    return a->idx < b->idx ? -1 : a->idx > b->idx ? 1 : 0;
}

/* spec → 項目の並び。誤りは INVALID@何番目（1 始まり）、大きすぎるのは RANGE */
static field *parse_spec(uf_ctx *c, const char *spec, size_t *nf)
{
    size_t count = 1, k;
    const char *p, *q;
    field *f;
    uf_map *names;
    field **order;
    if (spec[0] == '\0') uf_invalid_code(c, UF_FIXED_E_SPEC_EMPTY, "1");
    for (p = spec; *p; p++) if (*p == ',') count++;
    if (count > MAX_FIELDS) uf_range_msg_code(c, UF_FIXED_E_TOO_MANY_FIELDS, "項目が多すぎます");
    f = (field *)uf_alloc(c, count * sizeof(field));
    names = uf_map_new(c);
    p = spec;
    for (k = 1; k <= count; k++) {
        const char *part[4];
        size_t plen[4], np = 0;
        long long pos, ln;
        char kind;
        q = strchr(p, ',');
        if (!q) q = p + strlen(p);
        /* ':' で分ける（ちょうど 4 つ） */
        {
            const char *s0 = p;
            for (;;) {
                const char *colon = memchr(s0, ':', (size_t)(q - s0));
                const char *e = colon ? colon : q;
                if (np >= 4) uf_invalidf_code(c, UF_FIXED_E_BAD_FIELD_DEFINITION, "項目の定義が不正です", "%zu", k);
                part[np] = s0;
                plen[np] = (size_t)(e - s0);
                np++;
                if (!colon) break;
                s0 = colon + 1;
            }
        }
        if (np != 4 || !is_name(part[0], plen[0]) || plen[3] != 1 || !strchr("XMC9S", part[3][0]))
            uf_invalidf_code(c, UF_FIXED_E_BAD_FIELD_DEFINITION, "項目の定義が不正です", "%zu", k);
        pos = num_tok(part[1], plen[1]);
        ln = num_tok(part[2], plen[2]);
        if (pos < 0 || ln < 0) uf_invalidf_code(c, UF_FIXED_E_BAD_FIELD_DEFINITION, "項目の定義が不正です", "%zu", k);
        if (pos < 1 || ln < 1) uf_invalidf_code(c, UF_FIXED_E_BAD_FIELD_DEFINITION, "項目の定義が不正です", "%zu", k);
        if (pos + ln - 1 > MAX_WIDTH) uf_range_msg_code(c, UF_FIXED_E_RECORD_TOO_LONG, "レコードが長すぎます");
        kind = part[3][0];
        if (kind == 'M' && ln % 2) uf_invalidf_code(c, UF_FIXED_E_BAD_FIELD_DEFINITION, "項目の定義が不正です", "%zu", k);
        f[k - 1].name = uf_strndup(c, part[0], plen[0]);
        if (part[0][0] != '_') {
            if (uf_map_has(names, f[k - 1].name)) uf_invalidf_code(c, UF_FIXED_E_BAD_FIELD_DEFINITION, "項目の定義が不正です", "%zu", k);
            uf_map_put(c, names, f[k - 1].name, f, NULL);
        }
        f[k - 1].pos = pos;
        f[k - 1].len = ln;
        f[k - 1].kind = kind;
        f[k - 1].idx = k;
        p = q + 1;
    }
    order = (field **)uf_alloc(c, count * sizeof(field *));
    for (k = 0; k < count; k++) order[k] = &f[k];
    qsort(order, count, sizeof(field *), cmp_span);
    for (k = 0; k + 1 < count; k++) {
        const field *a = order[k], *b = order[k + 1];
        if (b->pos <= a->pos + a->len - 1) uf_invalidf_code(c, UF_FIXED_E_BAD_FIELD_DEFINITION, "項目が重なっています", "%zu", a->idx > b->idx ? a->idx : b->idx);
    }
    *nf = count;
    return f;
}

static long long reclen(const field *f, size_t n)
{
    long long m = 0;
    size_t i;
    for (i = 0; i < n; i++)
        if (f[i].pos + f[i].len - 1 > m) m = f[i].pos + f[i].len - 1;
    return m;
}

static int uf_fixed_record_record_length_body(uf_err *err, const char *spec, long long *out)
{
    UF_BEGIN(c, err);
    size_t nf;
    field *f;
    *out = 0;
    f = parse_spec(&c, spec, &nf);
    *out = reclen(f, nf);
    return UF_END(c, err);
}

int uf_fixed_record_record_length(uf_err *err, const char *spec, long long *out)
{
    int rc = uf_fixed_record_record_length_body(err, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_FIXED_LOOK_RECORD_RECORD_LENGTH, "s", spec);
    return rc;
}

/* ---------------------------------------------------------------- 切り出し */

/* 項目のバイト列 → 値（一時メモリ）。形が合わなければ PARSE */
static const char *decode_field(uf_ctx *c, const unsigned char *raw, size_t n, char kind, size_t *outlen)
{
    uf_sb sb;
    size_t i = 0;
    int all1 = 1, all2 = 1;
    uf_sb_init(c, &sb);
    while (i < n) {
        unsigned cp;
        size_t used = uf_enc_cp932_decode_at(raw, n, i, &cp);
        if (cp == UF_ENC_NONE) uf_parse_code(c, UF_FIXED_E_BAD_CP932_BYTES, "CP932 として読めません");
        if (used != 1) all1 = 0;
        if (used != 2) all2 = 0;
        uf_sb_put_cp(c, &sb, cp);
        i += used;
    }
    if (kind == 'X' || kind == 'M' || kind == 'C') {
        const char *s;
        size_t len;
        if (kind == 'X' && !all1) uf_parse_code(c, UF_FIXED_E_FIELD_KIND_MISMATCH, "半角の項目に全角があります");
        if (kind == 'M' && !all2) uf_parse_code(c, UF_FIXED_E_FIELD_KIND_MISMATCH, "全角の項目に半角があります");
        s = uf_sb_str(c, &sb);
        len = sb.len;
        if (kind == 'M') {
            while (len >= 3 && memcmp(s + len - 3, "\xE3\x80\x80", 3) == 0) len -= 3;
        } else {
            while (len > 0 && s[len - 1] == ' ') len--;
        }
        *outlen = len;
        return uf_strndup(c, s, len);
    }
    {
        /* 9 は右詰め・左ゼロ埋め、S は先頭に符号（負だけ）。前後の空白は許さない（空白だけの項目は空） */
        size_t a = 0, b, nz;
        int neg = 0, blank = 1;
        const char *t = (const char *)raw;
        for (i = 0; i < n; i++) {
            if (raw[i] >= 0x80) uf_parse_code(c, UF_FIXED_E_NOT_A_NUMBER, "数字の項目に半角英数以外があります");
            if (raw[i] != ' ') blank = 0;
        }
        if (blank) { *outlen = 0; return uf_strdup(c, ""); }
        b = n;
        if (kind == 'S' && (t[0] == '-' || t[0] == '+')) { neg = t[0] == '-'; a = 1; }
        if (a >= b) uf_parse_code(c, UF_FIXED_E_NOT_A_NUMBER, "数字の項目が数字ではありません");
        for (i = a; i < b; i++)
            if (t[i] < '0' || t[i] > '9') uf_parse_code(c, UF_FIXED_E_NOT_A_NUMBER, "数字の項目が数字ではありません");
        nz = a;
        while (nz < b && t[nz] == '0') nz++;
        if (nz == b) { *outlen = 1; return uf_strdup(c, "0"); }
        *outlen = (b - nz) + (neg ? 1 : 0);
        return neg ? uf_sprintf(c, "-%.*s", (int)(b - nz), t + nz) : uf_strndup(c, t + nz, b - nz);
    }
}

typedef struct { const char *name; const char *val; size_t vlen; } item;

static item *split_bytes(uf_ctx *c, const unsigned char *data, size_t n, const char *spec, size_t *nitems)
{
    size_t nf, i, k = 0;
    field *f = parse_spec(c, spec, &nf);
    item *it = (item *)uf_alloc(c, (nf + 1) * sizeof(item));
    if ((long long)n != reclen(f, nf)) uf_parse_code(c, UF_FIXED_E_RECORD_LENGTH_MISMATCH, "レコードの長さが定義と違います");
    for (i = 0; i < nf; i++) {
        if (f[i].name[0] == '_') continue;
        it[k].name = f[i].name;
        it[k].val = decode_field(c, data + f[i].pos - 1, (size_t)f[i].len, f[i].kind, &it[k].vlen);
        k++;
    }
    *nitems = k;
    return it;
}

/* 項目 → 出力の表（確保。値は長さつきで写すので U+0000 を含んでもよい）。vlens は値のバイト数（NULL でもよい） */
static void items_out(uf_ctx *c, const item *it, size_t n, uf_rows *out, size_t **vlens)
{
    uf_rows r;
    size_t i;
    size_t *vl = vlens ? (size_t *)uf_xalloc(c, (n ? n : 1) * sizeof(size_t)) : NULL;
    r.n = n;
    r.rows = (uf_row *)uf_xalloc(c, (n ? n : 1) * sizeof(uf_row));
    for (i = 0; i < n; i++) {
        r.rows[i].n = 2;
        r.rows[i].cells = (char **)uf_xalloc(c, 2 * sizeof(char *));
        r.rows[i].cells[0] = uf_xstrdup(c, it[i].name);
        r.rows[i].cells[1] = uf_xstrndup(c, it[i].val, it[i].vlen);
        if (vl) vl[i] = it[i].vlen;
    }
    *out = r;
    if (vlens) *vlens = vl;
}

/* 文字列 → CP932 のバイト列。CP932 に無い文字は INVALID@文字の位置 */
static unsigned char *line_bytes(uf_ctx *c, const char *line, size_t *outn)
{
    unsigned *cps;
    size_t n = uf_utf8_decode(c, line, &cps), i, k = 0;
    unsigned char *buf = (unsigned char *)uf_alloc(c, n * 2 + 1);
    for (i = 0; i < n; i++) {
        int w = uf_enc_cp932_char(cps[i], buf + k);
        if (w == 0) uf_invalidf_code(c, UF_FIXED_E_CHAR_NOT_IN_CP932, "CP932 に無い文字です", "%zu", i);
        k += (size_t)w;
    }
    *outn = k;
    return buf;
}

static int uf_fixed_record_split_body(uf_err *err, const char *line, const char *spec, uf_rows *out)
{
    UF_BEGIN(c, err);
    size_t nf, n = 0, ni = 0;
    item *it;
    unsigned char *b;
    out->rows = NULL;
    out->n = 0;
    parse_spec(&c, spec, &nf);
    b = line_bytes(&c, line, &n);
    it = split_bytes(&c, b, n, spec, &ni);
    items_out(&c, it, ni, out, NULL);
    return UF_END(c, err);
}

int uf_fixed_record_split(uf_err *err, const char *line, const char *spec, uf_rows *out)
{
    int rc = uf_fixed_record_split_body(err, line, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_FIXED_LOOK_RECORD_SPLIT, "ss", line, spec);
    return rc;
}

static int uf_fixed_record_split_hex_len_body(uf_err *err, const unsigned char *data, size_t n, const char *spec, uf_rows *out, size_t **vlens)
{
    UF_BEGIN(c, err);
    size_t ni = 0;
    item *it;
    out->rows = NULL;
    out->n = 0;
    *vlens = NULL;
    it = split_bytes(&c, data, n, spec, &ni);
    items_out(&c, it, ni, out, vlens);
    return UF_END(c, err);
}

int uf_fixed_record_split_hex_len(uf_err *err, const unsigned char *data, size_t n, const char *spec, uf_rows *out,
                                  size_t **vlens)
{
    int rc = uf_fixed_record_split_hex_len_body(err, data, n, spec, out, vlens);
    if (rc < 0) UF_LOOK_ERR(err, UF_FIXED_LOOK_RECORD_SPLIT_HEX, "bs", (size_t)n, spec);
    return rc;
}

int uf_fixed_record_split_hex(uf_err *err, const unsigned char *data, size_t n, const char *spec, uf_rows *out)
{
    size_t *vl = NULL;
    int rc = uf_fixed_record_split_hex_len(err, data, n, spec, out, &vl);
    uf_free(vl);
    return rc;
}

/* ---------------------------------------------------------------- 組み立て */

/* 値 → ちょうど ln バイト（dst に書く） */
static void encode_field(uf_ctx *c, const char *name, const char *value, long long ln, char kind, unsigned char *dst)
{
    unsigned *cps;
    size_t n = uf_utf8_decode(c, value, &cps), i, bl = 0;
    unsigned char *b = (unsigned char *)uf_alloc(c, n * 2 + 1);
    for (i = 0; i < n; i++) {
        int w = uf_enc_cp932_char(cps[i], b + bl);
        if (w == 0) uf_invalid_code(c, UF_FIXED_E_CHAR_NOT_IN_CP932, name);
        bl += (size_t)w;
    }
    if (kind == 'X') {
        for (i = 0; i < bl; i++)
            if (b[i] >= 0x80 && !(b[i] >= 0xA1 && b[i] <= 0xDF)) uf_invalid_code(c, UF_FIXED_E_VALUE_KIND_MISMATCH, name);
        if (bl != n) uf_invalid_code(c, UF_FIXED_E_VALUE_KIND_MISMATCH, name);
    } else if (kind == 'M') {
        if (bl != 2 * n) uf_invalid_code(c, UF_FIXED_E_VALUE_KIND_MISMATCH, name);
    }
    if (kind == '9' || kind == 'S') {
        const char *t = value;
        size_t tl, nz;
        int neg = 0;
        if (value[0] == '\0') {
            memset(dst, ' ', (size_t)ln);
            return;
        }
        if (kind == 'S' && t[0] == '-') { neg = 1; t++; }
        tl = strlen(t);
        if (tl == 0) uf_invalid_code(c, UF_FIXED_E_VALUE_NOT_A_NUMBER, name);
        for (i = 0; i < tl; i++)
            if (t[i] < '0' || t[i] > '9') uf_invalid_code(c, UF_FIXED_E_VALUE_NOT_A_NUMBER, name);
        nz = 0;
        while (nz < tl && t[nz] == '0') nz++;
        if (nz == tl) { nz = tl - 1; neg = 0; }     /* 0 は 1 桁の "0" */
        t += nz;
        tl -= nz;
        if ((long long)tl + (neg ? 1 : 0) > ln) uf_range_msg_code(c, UF_FIXED_E_DIGITS_OVERFLOW, "桁があふれます");
        memset(dst, '0', (size_t)ln);
        if (neg) dst[0] = '-';
        memcpy(dst + (size_t)ln - tl, t, tl);
        return;
    }
    if ((long long)bl > ln) uf_range_msg_code(c, UF_FIXED_E_VALUE_TOO_LONG, "項目の長さを超えています");
    memcpy(dst, b, bl);
    if (kind == 'M') {
        for (i = bl; i < (size_t)ln; i += 2) { dst[i] = 0x81; dst[i + 1] = 0x40; }      /* 全角空白（CP932 の 8140） */
    } else {
        for (i = bl; i < (size_t)ln; i++) dst[i] = ' ';
    }
}

static unsigned char *join_bytes(uf_ctx *c, const char *spec, const uf_rows *table, size_t *outn)
{
    size_t nf, i;
    field *f;
    uf_map *vals, *names;
    unsigned char *buf;
    long long rl;
    uf_need_columns(c, table, 2);
    f = parse_spec(c, spec, &nf);
    vals = uf_map_new(c);
    for (i = 0; i < table->n; i++) {
        const char *k = table->rows[i].cells[0];
        if (uf_map_has(vals, k)) uf_invalid_code(c, UF_FIXED_E_FIELD_NAME_MISMATCH, k);
        uf_map_put(c, vals, k, (void *)table->rows[i].cells[1], NULL);
    }
    names = uf_map_new(c);
    for (i = 0; i < nf; i++)
        if (f[i].name[0] != '_') uf_map_put(c, names, f[i].name, f, NULL);
    for (i = 0; i < uf_map_count(vals); i++) {
        const char *k;
        void *v;
        uf_map_at(vals, i, &k, &v);
        if (!uf_map_has(names, k)) uf_invalid_code(c, UF_FIXED_E_FIELD_NAME_MISMATCH, k);
    }
    rl = reclen(f, nf);
    buf = (unsigned char *)uf_alloc(c, (size_t)rl + 1);
    memset(buf, ' ', (size_t)rl);
    for (i = 0; i < nf; i++) {
        void *v;
        if (f[i].name[0] == '_') continue;
        if (!uf_map_find(vals, f[i].name, &v)) uf_invalid_code(c, UF_FIXED_E_FIELD_NAME_MISMATCH, f[i].name);
        encode_field(c, f[i].name, (const char *)v, f[i].len, f[i].kind, buf + f[i].pos - 1);
    }
    *outn = (size_t)rl;
    return buf;
}

static int uf_fixed_record_join_hex_body(uf_err *err, const char *spec, const uf_rows *table, unsigned char **out, size_t *n)
{
    UF_BEGIN(c, err);
    unsigned char *b;
    size_t bn = 0;
    unsigned char *res;
    *out = NULL;
    *n = 0;
    b = join_bytes(&c, spec, table, &bn);
    res = (unsigned char *)uf_xalloc(&c, bn + 1);
    memcpy(res, b, bn);
    *out = res;
    *n = bn;
    return UF_END(c, err);
}

int uf_fixed_record_join_hex(uf_err *err, const char *spec, const uf_rows *table, unsigned char **out, size_t *n)
{
    int rc = uf_fixed_record_join_hex_body(err, spec, table, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_FIXED_LOOK_RECORD_JOIN_HEX, "sn", spec, (table ? table->n : (size_t)0));
    return rc;
}

static int uf_fixed_record_join_body(uf_err *err, const char *spec, const uf_rows *table, char **out)
{
    UF_BEGIN(c, err);
    unsigned char *b;
    size_t bn = 0, i = 0;
    uf_sb sb;
    *out = NULL;
    b = join_bytes(&c, spec, table, &bn);
    uf_sb_init(&c, &sb);
    while (i < bn) {
        unsigned cp;
        size_t used = uf_enc_cp932_decode_at(b, bn, i, &cp);
        uf_sb_put_cp(&c, &sb, cp == UF_ENC_NONE ? 0xFFFDu : cp);
        i += used;
    }
    *out = uf_xstrdup(&c, uf_sb_str(&c, &sb));
    return UF_END(c, err);
}

int uf_fixed_record_join(uf_err *err, const char *spec, const uf_rows *table, char **out)
{
    int rc = uf_fixed_record_join_body(err, spec, table, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_FIXED_LOOK_RECORD_JOIN, "sn", spec, (table ? table->n : (size_t)0));
    return rc;
}
