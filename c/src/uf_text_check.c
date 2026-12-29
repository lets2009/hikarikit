/*
 * JP Hikari Kit 文字の検査・整えモジュールの C 版  text_check
 * 使い方は include/uf_text_check.h。手本は Python 版 python/hikarikit/text_check/_api.py。CP932 の表は uf_encoding（uf_enc_cp932_char）。
 */
#include "uf_text_check.h"

#include <string.h>

#include "uf_encoding.h"
#include "uf_com_errors.h"
#include "uf_text_check_errors.h"
#include "uf_look.h"
#include "uf_text_check_look.h"

#define SPACE_FULL 0x3000u
#define SPACE_HALF 0x20u
#define BOM_CP 0xFEFFu

/* ---------------------------------------------------------------- 文字の集まり */

static int is_zkana(unsigned o) { return (o >= 0x30A1 && o <= 0x30FA) || (o >= 0x30FC && o <= 0x30FE); }
static int is_hkana(unsigned o) { return o >= 0xFF66 && o <= 0xFF9F; }
static int is_hira(unsigned o) { return (o >= 0x3041 && o <= 0x3096) || o == 0x309D || o == 0x309E || o == 0x30FC; }

static void flags_ok(uf_ctx *c, int flags, int mx)
{
    if (flags < 0 || flags > mx) uf_invalid_msg_code(c, UF_TEXT_CHECK_E_BAD_FLAGS, NULL, "flags が不正です");
}

static int alnum_ch(unsigned o, int width, int letters)
{
    int half = (o >= 0x30 && o <= 0x39) || (letters && ((o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A)));
    int full = (o >= 0xFF10 && o <= 0xFF19) || (letters && ((o >= 0xFF21 && o <= 0xFF3A) || (o >= 0xFF41 && o <= 0xFF5A)));
    if (width == 0) return half;
    if (width == 1) return full;
    return half || full;
}

/* CP932 の 2 バイトのコード（無い・1 バイト文字は 0） */
static unsigned cp932_code(unsigned cp)
{
    unsigned char b[2];
    if (uf_enc_cp932_char(cp, b) != 2) return 0;
    return (unsigned)b[0] << 8 | b[1];
}

static int level_of(unsigned o)
{
    unsigned code, lead, trail;
    int row;
    if (o < 0x80 || (o >= 0xFF61 && o <= 0xFF9F)) return 0;
    code = cp932_code(o);
    if (code == 0) return -1;
    lead = code >> 8;
    trail = code & 0xFF;
    row = ((int)lead - (lead <= 0x9F ? 0x81 : 0xC1)) * 2 + 1 + (trail >= 0x9F ? 1 : 0);
    if (row >= 1 && row <= 8) return 1;
    if (row >= 16 && row <= 47) return 2;
    if (row >= 48 && row <= 84) return 3;
    return 4;
}

static int is_invisible(unsigned o)
{
    return o == 0xAD || o == 0x061C || o == 0x180E || o == 0xFEFF || (o >= 0x200B && o <= 0x200F) || (o >= 0x202A && o <= 0x202E) ||
           (o >= 0x2060 && o <= 0x2064) || (o >= 0x2066 && o <= 0x206F);
}

static int is_ctl(unsigned o, int flags)
{
    if ((flags & 1) && ((o <= 0x1F && o != 9 && o != 10 && o != 13) || o == 0x7F || (o >= 0x80 && o <= 0x9F))) return 1;
    if ((flags & 2) && (o == 9 || o == 10 || o == 13)) return 1;
    if ((flags & 4) && is_invisible(o)) return 1;
    if ((flags & 8) && ((o >= 0xE000 && o <= 0xF8FF) || (o >= 0xF0000 && o <= 0xFFFFD) || (o >= 0x100000 && o <= 0x10FFFD))) return 1;
    return 0;
}

static int ws_has(unsigned o, int scope)
{
    if (scope == 0) return o == 0x20 || o == 0x3000 || o == 0xA0 || o == 0x09;
    return (o >= 0x09 && o <= 0x0D) || o == 0x20 || o == 0x85 || o == 0xA0 || o == 0x1680 || (o >= 0x2000 && o <= 0x200A) || o == 0x2028 ||
           o == 0x2029 || o == 0x202F || o == 0x205F || o == 0x3000;
}

static void check_scope(uf_ctx *c, int scope)
{
    if (scope != 0 && scope != 1) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "空白の範囲の番号が不正です");
}

static char *out_cps(uf_ctx *c, const unsigned *cps, size_t n)
{
    char *t = uf_utf8_encode(c, cps, n);
    return uf_xstrdup(c, t);
}

/* ---------------------------------------------------------------- Kind */

static int uf_text_check_kind_is_zenkaku_kana_body(uf_err *err, const char *s, int flags, int *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n, i;
    int ok = 1;
    *out = 0;
    flags_ok(&c, flags, 3);
    n = uf_utf8_decode(&c, s, &cps);
    if (n == 0) ok = 0;
    for (i = 0; ok && i < n; i++) {
        unsigned o = cps[i];
        if (is_zkana(o)) continue;
        if ((flags & 1) && (o == SPACE_FULL || o == SPACE_HALF)) continue;
        if ((flags & 2) && o == 0x30FB) continue;
        ok = 0;
    }
    *out = ok;
    return UF_END(c, err);
}

int uf_text_check_kind_is_zenkaku_kana(uf_err *err, const char *s, int flags, int *out)
{
    int rc = uf_text_check_kind_is_zenkaku_kana_body(err, s, flags, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_KIND_IS_ZENKAKU_KANA, "si", s, (int)flags);
    return rc;
}

static int uf_text_check_kind_is_hankaku_kana_body(uf_err *err, const char *s, int flags, int *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n, i;
    int ok = 1;
    *out = 0;
    flags_ok(&c, flags, 7);
    n = uf_utf8_decode(&c, s, &cps);
    if (n == 0) ok = 0;
    for (i = 0; ok && i < n; i++) {
        unsigned o = cps[i];
        if (is_hkana(o)) continue;
        if ((flags & 1) && o == SPACE_HALF) continue;
        if ((flags & 2) && o == 0xFF65) continue;
        if ((flags & 4) && o >= 0xFF61 && o <= 0xFF64) continue;
        ok = 0;
    }
    *out = ok;
    return UF_END(c, err);
}

int uf_text_check_kind_is_hankaku_kana(uf_err *err, const char *s, int flags, int *out)
{
    int rc = uf_text_check_kind_is_hankaku_kana_body(err, s, flags, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_KIND_IS_HANKAKU_KANA, "si", s, (int)flags);
    return rc;
}

static int uf_text_check_kind_is_hiragana_body(uf_err *err, const char *s, int flags, int *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n, i;
    int ok = 1;
    *out = 0;
    flags_ok(&c, flags, 3);
    n = uf_utf8_decode(&c, s, &cps);
    if (n == 0) ok = 0;
    for (i = 0; ok && i < n; i++) {
        unsigned o = cps[i];
        if (is_hira(o)) continue;
        if ((flags & 1) && (o == SPACE_FULL || o == SPACE_HALF)) continue;
        if ((flags & 2) && o == 0x30FB) continue;
        ok = 0;
    }
    *out = ok;
    return UF_END(c, err);
}

int uf_text_check_kind_is_hiragana(uf_err *err, const char *s, int flags, int *out)
{
    int rc = uf_text_check_kind_is_hiragana_body(err, s, flags, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_KIND_IS_HIRAGANA, "si", s, (int)flags);
    return rc;
}

static void alnum_common(uf_ctx *c, const char *s, int width, int letters, int *out)
{
    unsigned *cps;
    size_t n, i;
    int ok;
    *out = 0;
    if (width < 0 || width > 2) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "幅の番号が不正です");
    n = uf_utf8_decode(c, s, &cps);
    ok = n > 0;
    for (i = 0; ok && i < n; i++) ok = alnum_ch(cps[i], width, letters);
    *out = ok;
}

static int uf_text_check_kind_is_alnum_body(uf_err *err, const char *s, int width, int *out)
{
    UF_BEGIN(c, err);
    alnum_common(&c, s, width, 1, out);
    return UF_END(c, err);
}

int uf_text_check_kind_is_alnum(uf_err *err, const char *s, int width, int *out)
{
    int rc = uf_text_check_kind_is_alnum_body(err, s, width, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_KIND_IS_ALNUM, "si", s, (int)width);
    return rc;
}

static int uf_text_check_kind_is_digits_body(uf_err *err, const char *s, int width, int *out)
{
    UF_BEGIN(c, err);
    alnum_common(&c, s, width, 0, out);
    return UF_END(c, err);
}

int uf_text_check_kind_is_digits(uf_err *err, const char *s, int width, int *out)
{
    int rc = uf_text_check_kind_is_digits_body(err, s, width, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_KIND_IS_DIGITS, "si", s, (int)width);
    return rc;
}

int uf_text_check_kind_find_platform_dependent(uf_err *err, const char *s, long long *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n, i;
    *out = -1;
    n = uf_utf8_decode(&c, s, &cps);
    for (i = 0; i < n; i++) {
        unsigned code = cp932_code(cps[i]), lead = code >> 8;
        if (code != 0 && (lead == 0x87 || lead == 0xFA || lead == 0xFB || lead == 0xFC)) { *out = (long long)i; break; }
    }
    return UF_END(c, err);
}

static int uf_text_check_kind_jis_level_body(uf_err *err, const char *ch, int *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n;
    *out = 0;
    n = uf_utf8_decode(&c, ch, &cps);
    if (n != 1) uf_invalid_msg_code(&c, UF_TEXT_CHECK_E_NOT_ONE_CHAR, NULL, "1 文字ではありません");
    *out = level_of(cps[0]);
    return UF_END(c, err);
}

int uf_text_check_kind_jis_level(uf_err *err, const char *ch, int *out)
{
    int rc = uf_text_check_kind_jis_level_body(err, ch, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_KIND_JIS_LEVEL, "s", ch);
    return rc;
}

static int uf_text_check_kind_is_jis_x0208_body(uf_err *err, const char *s, int max_level, int single_byte, int *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n, i;
    int ok = 1;
    *out = 0;
    if (max_level != 1 && max_level != 2) uf_invalid_msg_code(&c, UF_TEXT_CHECK_E_BAD_LEVEL, NULL, "水準が不正です");
    n = uf_utf8_decode(&c, s, &cps);
    if (n == 0) ok = 0;
    for (i = 0; ok && i < n; i++) {
        int lv = level_of(cps[i]);
        if (lv == 0) { if (!single_byte) ok = 0; }
        else if (lv == 1 || lv == 2) { /* 通す */ }
        else if (lv == 3) { if (max_level < 2) ok = 0; }
        else ok = 0;
    }
    *out = ok;
    return UF_END(c, err);
}

int uf_text_check_kind_is_jis_x0208(uf_err *err, const char *s, int max_level, int single_byte, int *out)
{
    int rc = uf_text_check_kind_is_jis_x0208_body(err, s, max_level, single_byte, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_KIND_IS_JIS_X0208, "siB", s, (int)max_level, (int)single_byte);
    return rc;
}

int uf_text_check_kind_find_nonbmp(uf_err *err, const char *s, long long *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n, i;
    *out = -1;
    n = uf_utf8_decode(&c, s, &cps);
    for (i = 0; i < n; i++)
        if (cps[i] >= 0x10000) { *out = (long long)i; break; }
    return UF_END(c, err);
}

int uf_text_check_kind_count_nonbmp(uf_err *err, const char *s, long long *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n, i;
    long long k = 0;
    *out = 0;
    n = uf_utf8_decode(&c, s, &cps);
    for (i = 0; i < n; i++)
        if (cps[i] >= 0x10000) k++;
    *out = k;
    return UF_END(c, err);
}

static int uf_text_check_kind_find_control_body(uf_err *err, const char *s, int flags, long long *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n, i;
    *out = -1;
    flags_ok(&c, flags, 15);
    n = uf_utf8_decode(&c, s, &cps);
    for (i = 0; i < n; i++)
        if (is_ctl(cps[i], flags)) { *out = (long long)i; break; }
    return UF_END(c, err);
}

int uf_text_check_kind_find_control(uf_err *err, const char *s, int flags, long long *out)
{
    int rc = uf_text_check_kind_find_control_body(err, s, flags, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_KIND_FIND_CONTROL, "si", s, (int)flags);
    return rc;
}

/* 郵便番号の数字だけ（7 桁。形が違えば NULL）。style の誤りは INVALID */
static char *postal_digits(uf_ctx *c, const char *s, int style)
{
    unsigned *cps;
    size_t n, i;
    char *d;
    size_t k = 0;
    if (style < 0 || style > 2) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "形の番号が不正です");
    n = uf_utf8_decode(c, s, &cps);
    if (n == 8 && cps[3] == '-' && (style == 0 || style == 2)) { /* 123-4567 */ }
    else if (n == 7 && (style == 1 || style == 2)) { /* 1234567 */ }
    else return NULL;
    d = (char *)uf_alloc(c, 8);
    for (i = 0; i < n; i++) {
        if (n == 8 && i == 3) continue;
        if (cps[i] < '0' || cps[i] > '9') return NULL;
        d[k++] = (char)cps[i];
    }
    d[k] = '\0';
    return d;
}

static int uf_text_check_kind_is_postal_code_body(uf_err *err, const char *s, int style, int *out)
{
    UF_BEGIN(c, err);
    *out = 0;
    *out = postal_digits(&c, s, style) != NULL;
    return UF_END(c, err);
}

int uf_text_check_kind_is_postal_code(uf_err *err, const char *s, int style, int *out)
{
    int rc = uf_text_check_kind_is_postal_code_body(err, s, style, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_KIND_IS_POSTAL_CODE, "si", s, (int)style);
    return rc;
}

static int uf_text_check_kind_format_postal_code_body(uf_err *err, const char *s, int hyphen, char **out)
{
    UF_BEGIN(c, err);
    char *d;
    *out = NULL;
    d = postal_digits(&c, s, 2);
    if (!d) uf_invalid_msg_code(&c, UF_TEXT_CHECK_E_BAD_POSTAL_FORMAT, NULL, "郵便番号の形ではありません");
    if (hyphen) *out = uf_xstrdup(&c, uf_sprintf(&c, "%.3s-%s", d, d + 3));
    else *out = uf_xstrdup(&c, d);
    return UF_END(c, err);
}

int uf_text_check_kind_format_postal_code(uf_err *err, const char *s, int hyphen, char **out)
{
    int rc = uf_text_check_kind_format_postal_code_body(err, s, hyphen, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_KIND_FORMAT_POSTAL_CODE, "sB", s, (int)hyphen);
    return rc;
}

static int is_atext(unsigned char ch)
{
    return (ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9') || (ch != 0 && strchr("!#$%&'*+-/=?^_`{|}~", ch) != NULL);
}

static int is_label_ch(unsigned char ch)
{
    return (ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9') || ch == '-';
}

/* 全部 ASCII のときだけ true になりうる（非 ASCII は必ず false）ので、バイトで見る */
static int email_ok(const char *s, int legacy)
{
    size_t n = strlen(s), at = 0, i, nat = 0, dn;
    const char *dom;
    int has_nondot_last;
    for (i = 0; i < n; i++) {
        if ((unsigned char)s[i] >= 0x80) return 0;
        if (s[i] == '@') { nat++; at = i; }
    }
    if (nat != 1 || n > 254) return 0;
    if (at < 1 || at > 64) return 0;
    dom = s + at + 1;
    dn = n - at - 1;
    if (dn < 1 || dn > 253) return 0;
    for (i = 0; i < at; i++)
        if (s[i] != '.' && !is_atext((unsigned char)s[i])) return 0;
    if (!legacy) {
        if (s[0] == '.' || s[at - 1] == '.') return 0;
        for (i = 0; i + 1 < at; i++)
            if (s[i] == '.' && s[i + 1] == '.') return 0;
    }
    /* ドメインのラベル */
    {
        size_t start = 0, nl = 0;
        has_nondot_last = 0;
        for (i = 0; i <= dn; i++) {
            if (i == dn || dom[i] == '.') {
                size_t ll = i - start, k;
                if (ll < 1 || ll > 63 || dom[start] == '-' || dom[i - 1] == '-') return 0;
                for (k = start; k < i; k++)
                    if (!is_label_ch((unsigned char)dom[k])) return 0;
                nl++;
                if (i == dn) {
                    for (k = start; k < i; k++)
                        if (dom[k] < '0' || dom[k] > '9') has_nondot_last = 1;
                }
                start = i + 1;
            }
        }
        if (nl < 2) return 0;
    }
    return has_nondot_last;
}

int uf_text_check_kind_is_email(uf_err *err, const char *s, int legacy, int *out)
{
    UF_BEGIN(c, err);
    *out = email_ok(s, legacy);
    return UF_END(c, err);
}

static int kana_part(const unsigned *p, size_t n, int kind)
{
    size_t i;
    if (n == 0) return 0;
    for (i = 0; i < n; i++) {
        int ok = kind == 0 ? is_zkana(p[i]) : kind == 1 ? is_hkana(p[i]) : is_hira(p[i]);
        if (!ok) return 0;
    }
    return 1;
}

static int uf_text_check_kind_is_kana_name_body(uf_err *err, const char *s, int kind, int sep, int *out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n, i, nsp = 0, at = 0;
    *out = 0;
    if (kind < 0 || kind > 2 || sep < 0 || sep > 2) uf_invalid_msg_code(&c, UF_COM_E_BAD_ENUM, NULL, "種類・区切りの番号が不正です");
    n = uf_utf8_decode(&c, s, &cps);
    for (i = 0; i < n; i++)
        if (cps[i] == SPACE_HALF || cps[i] == SPACE_FULL) { if (nsp == 0) at = i; nsp++; }
    if (nsp == 0) *out = (sep == 1 || sep == 2) && kana_part(cps, n, kind);
    else if (nsp != 1 || sep == 1) *out = 0;
    else *out = kana_part(cps, at, kind) && kana_part(cps + at + 1, n - at - 1, kind);
    return UF_END(c, err);
}

int uf_text_check_kind_is_kana_name(uf_err *err, const char *s, int kind, int sep, int *out)
{
    int rc = uf_text_check_kind_is_kana_name_body(err, s, kind, sep, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_KIND_IS_KANA_NAME, "sii", s, (int)kind, (int)sep);
    return rc;
}

/* ---------------------------------------------------------------- Clean */

static int uf_text_check_clean_trim_body(uf_err *err, const char *s, int scope, int mode, char **out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n, a = 0, b;
    *out = NULL;
    check_scope(&c, scope);
    if (mode < 0 || mode > 2) uf_invalid_msg_code(&c, UF_COM_E_BAD_ENUM, NULL, "取り除く側の番号が不正です");
    n = uf_utf8_decode(&c, s, &cps);
    b = n;
    if (mode == 0 || mode == 1)
        while (a < b && ws_has(cps[a], scope)) a++;
    if (mode == 0 || mode == 2)
        while (b > a && ws_has(cps[b - 1], scope)) b--;
    *out = out_cps(&c, cps + a, b - a);
    return UF_END(c, err);
}

int uf_text_check_clean_trim(uf_err *err, const char *s, int scope, int mode, char **out)
{
    int rc = uf_text_check_clean_trim_body(err, s, scope, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_CLEAN_TRIM, "sii", s, (int)scope, (int)mode);
    return rc;
}

static int uf_text_check_clean_squeeze_spaces_body(uf_err *err, const char *s, int scope, int keep, char **out)
{
    UF_BEGIN(c, err);
    unsigned *cps, *res;
    size_t n, i = 0, k = 0;
    *out = NULL;
    check_scope(&c, scope);
    if (keep != 0 && keep != 1) uf_invalid_msg_code(&c, UF_COM_E_BAD_ENUM, NULL, "残し方の番号が不正です");
    n = uf_utf8_decode(&c, s, &cps);
    res = (unsigned *)uf_alloc(&c, (n + 1) * sizeof(unsigned));
    while (i < n) {
        if (ws_has(cps[i], scope)) {
            size_t j = i;
            while (j < n && ws_has(cps[j], scope)) j++;
            res[k++] = keep == 0 ? 0x20u : cps[i];
            i = j;
        } else {
            res[k++] = cps[i++];
        }
    }
    *out = out_cps(&c, res, k);
    return UF_END(c, err);
}

int uf_text_check_clean_squeeze_spaces(uf_err *err, const char *s, int scope, int keep, char **out)
{
    int rc = uf_text_check_clean_squeeze_spaces_body(err, s, scope, keep, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_CLEAN_SQUEEZE_SPACES, "sii", s, (int)scope, (int)keep);
    return rc;
}

static int uf_text_check_clean_normalize_newline_body(uf_err *err, const char *s, int style, char **out)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t n, i = 0;
    const char *nl;
    uf_sb sb;
    *out = NULL;
    if (style < 0 || style > 2) uf_invalid_msg_code(&c, UF_COM_E_BAD_ENUM, NULL, "改行の番号が不正です");
    nl = style == 0 ? "\r\n" : style == 1 ? "\n" : "\r";
    n = uf_utf8_decode(&c, s, &cps);
    uf_sb_init(&c, &sb);
    while (i < n) {
        unsigned ch = cps[i];
        if (ch == '\r') {
            uf_sb_put(&c, &sb, nl);
            i += (i + 1 < n && cps[i + 1] == '\n') ? 2 : 1;
        } else if (ch == '\n') {
            uf_sb_put(&c, &sb, nl);
            i++;
        } else {
            uf_sb_put_cp(&c, &sb, ch);
            i++;
        }
    }
    *out = uf_xstrdup(&c, uf_sb_str(&c, &sb));
    return UF_END(c, err);
}

int uf_text_check_clean_normalize_newline(uf_err *err, const char *s, int style, char **out)
{
    int rc = uf_text_check_clean_normalize_newline_body(err, s, style, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_CLEAN_NORMALIZE_NEWLINE, "si", s, (int)style);
    return rc;
}

static int starts_bom(const char *s) { return strncmp(s, "\xEF\xBB\xBF", 3) == 0; }

int uf_text_check_clean_has_bom(uf_err *err, const char *s, int *out)
{
    UF_BEGIN(c, err);
    *out = starts_bom(s);
    return UF_END(c, err);
}

int uf_text_check_clean_strip_bom(uf_err *err, const char *s, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, starts_bom(s) ? s + 3 : s);
    return UF_END(c, err);
}

int uf_text_check_clean_add_bom(uf_err *err, const char *s, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, starts_bom(s) ? s : uf_sprintf(&c, "\xEF\xBB\xBF%s", s));
    return UF_END(c, err);
}

static int uf_text_check_clean_remove_control_body(uf_err *err, const char *s, int flags, char **out)
{
    UF_BEGIN(c, err);
    unsigned *cps, *res;
    size_t n, i, k = 0;
    *out = NULL;
    flags_ok(&c, flags, 15);
    n = uf_utf8_decode(&c, s, &cps);
    res = (unsigned *)uf_alloc(&c, (n + 1) * sizeof(unsigned));
    for (i = 0; i < n; i++)
        if (!is_ctl(cps[i], flags)) res[k++] = cps[i];
    *out = out_cps(&c, res, k);
    return UF_END(c, err);
}

int uf_text_check_clean_remove_control(uf_err *err, const char *s, int flags, char **out)
{
    int rc = uf_text_check_clean_remove_control_body(err, s, flags, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TEXT_CHECK_LOOK_CLEAN_REMOVE_CONTROL, "si", s, (int)flags);
    return rc;
}
