/*
 * JP Hikari Kit 値の検査モジュール（C 版）  validate  — 値 1 つの形の検査
 * 使い方は include/uf_validate.h。手本は Python 版 python/hikarikit/validate/value.py。
 */
#include "uf_validate.h"

#include <stdlib.h>
#include <string.h>

#include "uf_dates_calc.h"
#include "uf_dates_text.h"
#include "uf_com_errors.h"
#include "uf_validate_errors.h"
#include "uf_look.h"
#include "uf_validate_look.h"

static int isdig(const char *p, size_t n)
{
    size_t i;
    if (n == 0) return 0;
    for (i = 0; i < n; i++)
        if (p[i] < '0' || p[i] > '9') return 0;
    return 1;
}

static int num_of(const char *p, size_t n)
{
    int v = 0;
    size_t i;
    for (i = 0; i < n; i++) v = v * 10 + (p[i] - '0');
    return v;
}

/* ---------------------------------------------------------------- 型の検査 */

int uf_vd_is_integer(const char *t)
{
    const char *body = (t[0] == '+' || t[0] == '-') ? t + 1 : t;
    size_t n = strlen(body);
    return isdig(body, n) && n <= 38;
}

int uf_vd_is_decimal(const char *t, int prec, int scale)
{
    const char *body = (t[0] == '+' || t[0] == '-') ? t + 1 : t;
    const char *dot = strchr(body, '.');
    size_t ipn = dot ? (size_t)(dot - body) : strlen(body), fpn = dot ? strlen(dot + 1) : 0;
    const char *ip = body;
    if (!isdig(body, ipn)) return 0;
    if (dot && !isdig(dot + 1, fpn)) return 0;
    while (ipn > 0 && *ip == '0') { ip++; ipn--; }
    return fpn <= (size_t)scale && ipn <= (size_t)(prec - scale);
}

int uf_vd_date_parts(const char *t, char sep)
{
    size_t n = strlen(t);
    const char *y, *m, *d;
    size_t yl = 4, ml = 2, dl = 2;
    int yy, mm, dd;
    if (sep) {
        if (n != 10 || t[4] != sep || t[7] != sep) return 0;
        y = t;
        m = t + 5;
        d = t + 8;
    } else {
        if (n != 8) return 0;
        y = t;
        m = t + 4;
        d = t + 6;
    }
    if (!isdig(y, yl) || !isdig(m, ml) || !isdig(d, dl)) return 0;
    yy = num_of(y, yl);
    mm = num_of(m, ml);
    dd = num_of(d, dl);
    if (yy < 1 || mm < 1 || mm > 12 || dd < 1 || dd > uf_calc_dim(yy, mm)) return 0;
    return 1;
}

int uf_vd_is_date(uf_ctx *c, const char *t, int mode)
{
    (void)c;
    if (mode == 2) {
        uf_ymd d;
        return uf_text_parse_date(t, &d) == 0;
    }
    if (uf_vd_date_parts(t, '-')) return 1;
    return mode == 1 && (uf_vd_date_parts(t, '/') || uf_vd_date_parts(t, 0));
}

int uf_vd_is_time(const char *t, int mode)
{
    size_t n = mode == 2 ? 8 : 5;
    int h, m, s = 0;
    if (strlen(t) != n || t[2] != ':' || (mode == 2 && t[5] != ':')) return 0;
    if (!isdig(t, 2) || !isdig(t + 3, 2)) return 0;
    if (mode == 2 && !isdig(t + 6, 2)) return 0;
    h = num_of(t, 2);
    m = num_of(t + 3, 2);
    if (mode == 2) s = num_of(t + 6, 2);
    if (mode == 1 && h == 24) return m == 0;
    return h <= 23 && m <= 59 && s <= 59;
}

int uf_vd_is_year_month(const char *t)
{
    int y, m;
    if (strlen(t) != 7 || t[4] != '-' || !isdig(t, 4) || !isdig(t + 5, 2)) return 0;
    y = num_of(t, 4);
    m = num_of(t + 5, 2);
    return y >= 1 && m >= 1 && m <= 12;
}

int uf_vd_is_postal(const char *t, int mode)
{
    size_t n = strlen(t);
    if (n == 8 && t[3] == '-') return isdig(t, 3) && isdig(t + 4, 4);
    return mode == 1 && n == 7 && isdig(t, 7);
}

static int is_atext(unsigned char ch)
{
    return (ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9') ||
           (ch != 0 && strchr("!#$%&'*+/=?^_`{|}~.-", ch) != NULL);
}

static int is_alnum_ascii(unsigned char ch)
{
    return (ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9');
}

int uf_vd_is_email(const char *t, int mode)
{
    size_t n = strlen(t), i, at = 0, nat = 0, ll, dl;
    const char *domain, *p;
    for (i = 0; i < n; i++)
        if (t[i] == '@') { nat++; at = i; }
    if (n > 254 || nat != 1) return 0;
    ll = at;
    domain = t + at + 1;
    dl = n - at - 1;
    if (ll < 1 || ll > 64) return 0;
    for (i = 0; i < ll; i++)
        if (!is_atext((unsigned char)t[i])) return 0;
    if (mode == 0) {
        if (t[0] == '.' || t[ll - 1] == '.') return 0;
        for (i = 0; i + 1 < ll; i++)
            if (t[i] == '.' && t[i + 1] == '.') return 0;
    }
    /* ドメインのラベル */
    {
        size_t nlabels = 1;
        const char *last = domain;
        for (i = 0; i < dl; i++)
            if (domain[i] == '.') nlabels++;
        if (nlabels < 2) return 0;
        p = domain;
        for (;;) {
            const char *e = (const char *)memchr(p, '.', dl - (size_t)(p - domain));
            size_t len = e ? (size_t)(e - p) : dl - (size_t)(p - domain), j;
            if (len < 1 || len > 63 || p[0] == '-' || p[len - 1] == '-') return 0;
            for (j = 0; j < len; j++)
                if (!is_alnum_ascii((unsigned char)p[j]) && p[j] != '-') return 0;
            last = p;
            if (!e) {
                return !isdig(last, len);
            }
            p = e + 1;
        }
    }
}

static int in_class(unsigned o, int bit)
{
    switch (bit) {
    case 1: return o >= 0x30 && o <= 0x39;
    case 2: return o >= 0x41 && o <= 0x5A;
    case 4: return o >= 0x61 && o <= 0x7A;
    case 8: return o >= 0x21 && o <= 0x7E && !((o >= 0x30 && o <= 0x39) || (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A));
    case 16: return o == 0x20;
    case 32: return (o >= 0x30A1 && o <= 0x30F6) || o == 0x30FB || o == 0x30FC;
    case 64: return (o >= 0x3041 && o <= 0x3096) || o == 0x30FC;
    case 128: return o >= 0xFF61 && o <= 0xFF9F;
    case 256: return o == 0x3000;
    case 512: return (o >= 0xFF10 && o <= 0xFF19) || (o >= 0xFF21 && o <= 0xFF3A) || (o >= 0xFF41 && o <= 0xFF5A);
    default: return (o >= 0x4E00 && o <= 0x9FFF) || (o >= 0x3400 && o <= 0x4DBF) || o == 0x3005 || o == 0x3006;   /* 1024（旗は呼び出し側が 1 つずつ渡す） */
    }
}

int uf_vd_is_charset(const char *t, int classes)
{
    const char *p = t;
    while (*p) {
        unsigned o = uf_utf8_next(&p);
        int bit, ok = 0;
        for (bit = 1; bit <= 1024 && !ok; bit <<= 1)
            if ((classes & bit) && in_class(o, bit)) ok = 1;
        if (!ok) return 0;
    }
    return 1;
}

/* ---------------------------------------------------------------- マスク */

uf_vd_mask *uf_vd_mask_parse(uf_ctx *c, const char *mask)
{
    uf_vd_mask *m = (uf_vd_mask *)uf_alloc(c, sizeof *m);
    unsigned *cps;
    size_t n = uf_utf8_decode(c, mask, &cps), i = 0;
    m->cls = (int *)uf_alloc(c, (n + 1) * sizeof(int));
    m->ch = (unsigned *)uf_alloc(c, (n + 1) * sizeof(unsigned));
    while (i < n) {
        if (cps[i] == '\\') {
            if (i + 1 >= n) uf_invalid_code(c, UF_VALIDATE_E_BAD_MASK, NULL);
            m->cls[m->n] = 0;
            m->ch[m->n] = cps[i + 1];
            m->n++;
            i += 2;
        } else {
            m->cls[m->n] = (cps[i] < 128 && cps[i] != 0 && strchr("9AaZN*K", (int)cps[i]) != NULL) ? 1 : 0;
            m->ch[m->n] = cps[i];
            m->n++;
            i++;
        }
    }
    return m;
}

static int mask_ok(unsigned ch, unsigned o)
{
    switch (ch) {
    case '9': return o >= 0x30 && o <= 0x39;
    case 'A': return o >= 0x41 && o <= 0x5A;
    case 'a': return o >= 0x61 && o <= 0x7A;
    case 'Z': return (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A);
    case 'N': return (o >= 0x30 && o <= 0x39) || (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A);
    case '*': return 1;
    default: return (o >= 0x30A1 && o <= 0x30F6) || o == 0x30FB || o == 0x30FC;   /* 'K'（記号は mask の組み立て時に検査済み） */
    }
}

int uf_vd_mask_match(uf_ctx *c, const uf_vd_mask *m, const char *t)
{
    unsigned *cps;
    size_t n = uf_utf8_decode(c, t, &cps), i;
    if (n != m->n) return 0;
    for (i = 0; i < n; i++) {
        if (m->cls[i] ? !mask_ok(m->ch[i], cps[i]) : cps[i] != m->ch[i]) return 0;
    }
    return 1;
}

/* ---------------------------------------------------------------- 公開関数 */

int uf_validate_value_is_integer(uf_err *err, const char *t, int *out)
{
    UF_BEGIN(c, err);
    *out = uf_vd_is_integer(t);
    return UF_END(c, err);
}

static int uf_validate_value_is_decimal_body(uf_err *err, const char *t, int prec, int scale, int *out)
{
    UF_BEGIN(c, err);
    *out = 0;
    if (prec < 1 || prec > 38 || scale < 0 || scale > prec) uf_invalid_code(&c, UF_VALIDATE_E_BAD_DECIMAL_SPEC, NULL);
    *out = uf_vd_is_decimal(t, prec, scale);
    return UF_END(c, err);
}

int uf_validate_value_is_decimal(uf_err *err, const char *t, int prec, int scale, int *out)
{
    int rc = uf_validate_value_is_decimal_body(err, t, prec, scale, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_VALUE_IS_DECIMAL, "sii", t, (int)prec, (int)scale);
    return rc;
}

static int uf_validate_value_is_date_body(uf_err *err, const char *t, int mode, int *out)
{
    UF_BEGIN(c, err);
    *out = 0;
    if (mode < 0 || mode > 2) uf_invalid_code(&c, UF_COM_E_BAD_ENUM, NULL);
    *out = uf_vd_is_date(&c, t, mode);
    return UF_END(c, err);
}

int uf_validate_value_is_date(uf_err *err, const char *t, int mode, int *out)
{
    int rc = uf_validate_value_is_date_body(err, t, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_VALUE_IS_DATE, "si", t, (int)mode);
    return rc;
}

static int uf_validate_value_is_time_body(uf_err *err, const char *t, int mode, int *out)
{
    UF_BEGIN(c, err);
    *out = 0;
    if (mode < 0 || mode > 2) uf_invalid_code(&c, UF_COM_E_BAD_ENUM, NULL);
    *out = uf_vd_is_time(t, mode);
    return UF_END(c, err);
}

int uf_validate_value_is_time(uf_err *err, const char *t, int mode, int *out)
{
    int rc = uf_validate_value_is_time_body(err, t, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_VALUE_IS_TIME, "si", t, (int)mode);
    return rc;
}

int uf_validate_value_is_year_month(uf_err *err, const char *t, int *out)
{
    UF_BEGIN(c, err);
    *out = uf_vd_is_year_month(t);
    return UF_END(c, err);
}

static int uf_validate_value_is_postal_body(uf_err *err, const char *t, int mode, int *out)
{
    UF_BEGIN(c, err);
    *out = 0;
    if (mode < 0 || mode > 1) uf_invalid_code(&c, UF_COM_E_BAD_ENUM, NULL);
    *out = uf_vd_is_postal(t, mode);
    return UF_END(c, err);
}

int uf_validate_value_is_postal(uf_err *err, const char *t, int mode, int *out)
{
    int rc = uf_validate_value_is_postal_body(err, t, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_VALUE_IS_POSTAL, "si", t, (int)mode);
    return rc;
}

static int uf_validate_value_is_email_body(uf_err *err, const char *t, int mode, int *out)
{
    UF_BEGIN(c, err);
    *out = 0;
    if (mode < 0 || mode > 1) uf_invalid_code(&c, UF_COM_E_BAD_ENUM, NULL);
    *out = uf_vd_is_email(t, mode);
    return UF_END(c, err);
}

int uf_validate_value_is_email(uf_err *err, const char *t, int mode, int *out)
{
    int rc = uf_validate_value_is_email_body(err, t, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_VALUE_IS_EMAIL, "si", t, (int)mode);
    return rc;
}

static int uf_validate_value_is_charset_body(uf_err *err, const char *t, int classes, int *out)
{
    UF_BEGIN(c, err);
    *out = 0;
    if (classes < 1 || classes > 2047) uf_invalid_code(&c, UF_VALIDATE_E_BAD_CHARSET_CLASSES, NULL);
    *out = uf_vd_is_charset(t, classes);
    return UF_END(c, err);
}

int uf_validate_value_is_charset(uf_err *err, const char *t, int classes, int *out)
{
    int rc = uf_validate_value_is_charset_body(err, t, classes, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_VALUE_IS_CHARSET, "si", t, (int)classes);
    return rc;
}

static int uf_validate_value_matches_mask_body(uf_err *err, const char *t, const char *mask, int *out)
{
    UF_BEGIN(c, err);
    uf_vd_mask *m;
    *out = 0;
    m = uf_vd_mask_parse(&c, mask);
    if (m->n == 0) uf_invalid_code(&c, UF_VALIDATE_E_BAD_MASK, NULL);
    *out = uf_vd_mask_match(&c, m, t);
    return UF_END(c, err);
}

int uf_validate_value_matches_mask(uf_err *err, const char *t, const char *mask, int *out)
{
    int rc = uf_validate_value_matches_mask_body(err, t, mask, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_VALUE_MATCHES_MASK, "ss", t, mask);
    return rc;
}

static int uf_validate_value_compare_decimal_body(uf_err *err, const char *a, const char *b, int *out)
{
    UF_BEGIN(c, err);
    uf_mg_dec x, y;
    *out = 0;
    x = uf_mg_read_number(&c, a, 0);
    y = uf_mg_read_number(&c, b, 0);
    *out = uf_mg_dec_cmp(&c, x, y);
    return UF_END(c, err);
}

int uf_validate_value_compare_decimal(uf_err *err, const char *a, const char *b, int *out)
{
    int rc = uf_validate_value_compare_decimal_body(err, a, b, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_VALUE_COMPARE_DECIMAL, "ss", a, b);
    return rc;
}
