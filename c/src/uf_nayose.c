/* JP Hikari Kit 名寄せモジュール（C 版）。手順は 説明書_名寄せモジュール.md、手本は Java 版 Nayose.java */
#include "uf_nayose.h"

#include <stdlib.h>
#include <string.h>
#include "uf_com_errors.h"
#include "uf_error.h"
#include "uf_nayose_errors.h"
#include "uf_look.h"
#include "uf_nayose_look.h"

/* 表（uf_nayose_table.c。tools/embed_nayose_c.py で生成）。平らな unsigned int の配列で、_n は要素数 */
extern const unsigned int uf_nayose_wide[], uf_nayose_wide_n;
extern const unsigned int uf_nayose_narrow[], uf_nayose_narrow_n;
extern const unsigned int uf_nayose_compose[], uf_nayose_compose_n;
extern const unsigned int uf_nayose_compat[], uf_nayose_compat_n;
extern const unsigned int uf_nayose_kanji[], uf_nayose_kanji_n;
extern const unsigned int uf_nayose_kana_first[], uf_nayose_kana_first_n;
extern const unsigned int uf_nayose_kana_small[], uf_nayose_kana_small_n;
extern const unsigned int uf_nayose_kana_voice[], uf_nayose_kana_voice_n;
extern const unsigned int uf_nayose_corp_formal[], uf_nayose_corp_formal_n;
extern const unsigned int uf_nayose_corp_var[], uf_nayose_corp_var_n;
extern const unsigned int uf_nayose_pool[], uf_nayose_pool_n;
extern const unsigned int uf_nayose_corp_norm[], uf_nayose_corp_norm_n;
extern const unsigned int uf_nayose_normpool[], uf_nayose_normpool_n;

typedef unsigned int cp_t;

/* ------------------------------------------------------------ 作業用の文字列（コードポイントの並び） */

typedef struct {
    cp_t *a;
    size_t n, cap;
} buf;

static void buf_free(buf *b)
{
    free(b->a);
    b->a = NULL;
    b->n = b->cap = 0;
}

static int buf_add(buf *b, cp_t c)
{
    if (b->n == b->cap) {
        size_t nc = b->cap ? b->cap * 2 : 32;
        cp_t *p = (cp_t *)realloc(b->a, nc * sizeof(cp_t));
        if (!p) return 0;
        b->a = p;
        b->cap = nc;
    }
    b->a[b->n++] = c;
    return 1;
}

static int buf_addn(buf *b, const cp_t *s, size_t n)
{
    size_t i;
    for (i = 0; i < n; i++) if (!buf_add(b, s[i])) return 0;
    return 1;
}

/* ------------------------------------------------------------ UTF-8 */

static int decode(const char *s, buf *out)
{
    const unsigned char *p = (const unsigned char *)s;
    while (*p) {
        cp_t c = *p;
        int extra;
        cp_t min;
        if (c < 0x80) { extra = 0; min = 0; }
        else if (c >= 0xC2 && c <= 0xDF) { extra = 1; c &= 0x1F; min = 0x80; }
        else if (c >= 0xE0 && c <= 0xEF) { extra = 2; c &= 0x0F; min = 0x800; }
        else if (c >= 0xF0 && c <= 0xF4) { extra = 3; c &= 0x07; min = 0x10000; }
        else return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8);
        p++;
        while (extra-- > 0) {
            if ((*p & 0xC0) != 0x80) return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8);
            c = (c << 6) | (*p & 0x3F);
            p++;
        }
        if (c < min || c > 0x10FFFF || (c >= 0xD800 && c <= 0xDFFF)) return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8);
        if (!buf_add(out, c)) return uf_fail(UF_ERR_BUFFER, NULL);   /* 作業用の領域が取れない（手本には無い）。番号なし */
    }
    return UF_OK;
}

static int encode(const buf *b, char *out, size_t outsize)
{
    size_t i, w = 0;
    for (i = 0; i < b->n; i++) {
        cp_t c = b->a[i];
        unsigned char t[4];
        size_t k, len;
        if (c < 0x80) { t[0] = (unsigned char)c; len = 1; }
        else if (c < 0x800) { t[0] = (unsigned char)(0xC0 | (c >> 6)); t[1] = (unsigned char)(0x80 | (c & 0x3F)); len = 2; }
        else if (c < 0x10000) {
            t[0] = (unsigned char)(0xE0 | (c >> 12)); t[1] = (unsigned char)(0x80 | ((c >> 6) & 0x3F));
            t[2] = (unsigned char)(0x80 | (c & 0x3F)); len = 3;
        } else {
            t[0] = (unsigned char)(0xF0 | (c >> 18)); t[1] = (unsigned char)(0x80 | ((c >> 12) & 0x3F));
            t[2] = (unsigned char)(0x80 | ((c >> 6) & 0x3F)); t[3] = (unsigned char)(0x80 | (c & 0x3F)); len = 4;
        }
        if (w + len + 1 > outsize) { out[0] = '\0'; return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL); }
        for (k = 0; k < len; k++) out[w++] = (char)t[k];
    }
    out[w] = '\0';
    return UF_OK;
}

/* ------------------------------------------------------------ 表の引き当て */

/* (キー, 値...) が stride 個ずつ並ぶ配列から、キーで二分探索。見つかれば先頭の位置、なければ NULL */
static const cp_t *find(const cp_t *t, unsigned int n, unsigned int stride, cp_t key)
{
    size_t lo = 0, hi = n / stride;
    while (lo < hi) {
        size_t mid = (lo + hi) / 2;
        cp_t k = t[mid * stride];
        if (k == key) return t + mid * stride;
        if (k < key) lo = mid + 1; else hi = mid;
    }
    return NULL;
}

/* 表の順のまま（順番に意味がない小さな表）。 */
static const cp_t *find_lin(const cp_t *t, unsigned int n, cp_t key)
{
    unsigned int i;
    for (i = 0; i + 1 < n; i += 2) if (t[i] == key) return t + i;
    return NULL;
}

static int in_list(const cp_t *list, size_t n, cp_t c)
{
    size_t i;
    for (i = 0; i < n; i++) if (list[i] == c) return 1;
    return 0;
}

static int is_space(cp_t c)
{
    return (c >= 0x09 && c <= 0x0D) || c == 0x20 || c == 0xA0 || c == 0x1680 || (c >= 0x2000 && c <= 0x200A) ||
        c == 0x2028 || c == 0x2029 || c == 0x202F || c == 0x205F || c == 0x3000;
}

static int is_symbol(cp_t c)
{
    static const cp_t sym[] = {
        0x30FB, 0xFF65, 0xB7, 0x3001, 0xFF64, 0x3002, 0xFF61, 0x2C, 0xFF0C, 0x2E, 0xFF0E, 0x28, 0x29, 0xFF08, 0xFF09,
        0x5B, 0x5D, 0xFF3B, 0xFF3D, 0x7B, 0x7D, 0xFF5B, 0xFF5D, 0x300C, 0x300D, 0xFF62, 0xFF63, 0x300E, 0x300F,
        0x3010, 0x3011, 0x3014, 0x3015, 0x3008, 0x3009, 0x300A, 0x300B
    };
    return in_list(sym, sizeof sym / sizeof sym[0], c);
}

static int is_hyphen(cp_t c)
{
    static const cp_t hy[] = {0x2D, 0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x2015, 0x2212, 0xFF0D, 0x30FC, 0xFF70,
                              0x2500, 0x2501, 0xFE58, 0xFE63};
    return in_list(hy, sizeof hy / sizeof hy[0], c);
}

static int is_kana(cp_t c)
{
    return (c >= 0x3041 && c <= 0x3096) || (c >= 0x309D && c <= 0x309F) || (c >= 0x30A1 && c <= 0x30FA) ||
        (c >= 0x30FC && c <= 0x30FF) || (c >= 0x31F0 && c <= 0x31FF) || (c >= 0xFF66 && c <= 0xFF9F);
}

static int is_kanji(cp_t c)
{
    return (c >= 0x3400 && c <= 0x4DBF) || (c >= 0x4E00 && c <= 0x9FFF) || (c >= 0xF900 && c <= 0xFAFF) ||
        (c >= 0x20000 && c <= 0x2FA1F) || c == 0x3005;
}

static int is_digit(cp_t c) { return c >= '0' && c <= '9'; }

/* ------------------------------------------------------------ normalize_text の各段（in → out に追加） */

static int st_compat(const buf *in, buf *out)
{
    size_t i;
    for (i = 0; i < in->n; i++) {
        const cp_t *e = find(uf_nayose_compat, uf_nayose_compat_n, 3, in->a[i]);
        if (e) { if (!buf_addn(out, uf_nayose_pool + e[1], e[2])) return 0; }
        else if (!buf_add(out, in->a[i])) return 0;
    }
    return 1;
}

static int st_width(const buf *in, buf *out)
{
    size_t i, k;
    for (i = 0; i < in->n; i++) {
        cp_t c = in->a[i];
        const cp_t *e = find(uf_nayose_wide, uf_nayose_wide_n, 2, c);
        if (e) { if (!buf_add(out, e[1])) return 0; continue; }
        e = find(uf_nayose_narrow, uf_nayose_narrow_n, 2, c);
        if (!e) { if (!buf_add(out, c)) return 0; continue; }
        if ((c == 0xFF9E || c == 0xFF9F) && out->n > 0) {
            cp_t mark = c == 0xFF9E ? 0x3099 : 0x309A, prev = out->a[out->n - 1];
            int done = 0;
            for (k = 0; k + 2 < uf_nayose_compose_n; k += 3) {
                if (uf_nayose_compose[k] == prev && uf_nayose_compose[k + 1] == mark) {
                    out->a[out->n - 1] = uf_nayose_compose[k + 2];
                    done = 1;
                    break;
                }
            }
            if (done) continue;
        }
        if (!buf_add(out, e[1])) return 0;
    }
    return 1;
}

static int st_kanji(const buf *in, buf *out)
{
    size_t i;
    for (i = 0; i < in->n; i++) {
        const cp_t *e = find(uf_nayose_kanji, uf_nayose_kanji_n, 2, in->a[i]);
        if (!buf_add(out, e ? e[1] : in->a[i])) return 0;
    }
    return 1;
}

static int st_hyphen(const buf *in, buf *out)
{
    size_t i;
    for (i = 0; i < in->n; i++) {
        cp_t c = in->a[i];
        if (is_hyphen(c)) c = (out->n > 0 && is_kana(out->a[out->n - 1])) ? 0x30FC : 0x2D;
        if (!buf_add(out, c)) return 0;
    }
    return 1;
}

static int st_loose(const buf *in, buf *out)
{
    size_t i;
    for (i = 0; i < in->n; i++) {
        cp_t c = in->a[i];
        const cp_t *e;
        int hira;
        if (c == 0x30FC || (c >= 0x3099 && c <= 0x309C)) continue;
        hira = (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E;
        if (hira) c += 0x60;
        e = find_lin(uf_nayose_kana_first, uf_nayose_kana_first_n, c);
        if (e) c = e[1];
        e = find_lin(uf_nayose_kana_small, uf_nayose_kana_small_n, c);
        if (e) c = e[1];
        e = find_lin(uf_nayose_kana_voice, uf_nayose_kana_voice_n, c);
        if (e) c = e[1];
        if (hira) c -= 0x60;
        if (!buf_add(out, c)) return 0;
    }
    return 1;
}

static int st_symbol(const buf *in, buf *out)
{
    size_t i;
    for (i = 0; i < in->n; i++) if (!is_symbol(in->a[i]) && !buf_add(out, in->a[i])) return 0;
    return 1;
}

static int st_space(const buf *in, buf *out)
{
    size_t i;
    for (i = 0; i < in->n; i++) if (!is_space(in->a[i]) && !buf_add(out, in->a[i])) return 0;
    return 1;
}

static int st_upper(const buf *in, buf *out)
{
    size_t i;
    for (i = 0; i < in->n; i++) {
        cp_t c = in->a[i];
        if ((c >= 0x61 && c <= 0x7A) || (c >= 0xFF41 && c <= 0xFF5A)) c -= 0x20;
        if (!buf_add(out, c)) return 0;
    }
    return 1;
}

typedef int (*step_fn)(const buf *, buf *);

/* cur を flags の順に変換して置き換える（途中の領域は解放する）。失敗したら 0（cur は解放済み） */
static int normalize_buf(buf *cur, int flags)
{
    static const struct { int flag; step_fn fn; } steps[] = {
        {UF_NAYOSE_COMPAT, st_compat}, {UF_NAYOSE_WIDTH, st_width}, {UF_NAYOSE_KANJI, st_kanji},
        {UF_NAYOSE_HYPHEN, st_hyphen}, {UF_NAYOSE_KANA_LOOSE, st_loose}, {UF_NAYOSE_SYMBOL, st_symbol},
        {UF_NAYOSE_SPACE, st_space}, {UF_NAYOSE_CASE, st_upper}
    };
    size_t i;
    for (i = 0; i < sizeof steps / sizeof steps[0]; i++) {
        buf next = {NULL, 0, 0};
        if (!(flags & steps[i].flag)) continue;
        if (!steps[i].fn(cur, &next)) { buf_free(&next); buf_free(cur); return 0; }
        buf_free(cur);
        *cur = next;
    }
    return 1;
}

static void trim_buf(buf *b)
{
    size_t a = 0, e = b->n;
    while (a < e && is_space(b->a[a])) a++;
    while (e > a && is_space(b->a[e - 1])) e--;
    if (a > 0) memmove(b->a, b->a + a, (e - a) * sizeof(cp_t));
    b->n = e - a;
}

static int check_flags(int flags) { return flags >= 0 && flags <= 255; }

/* 入力を読み、前処理（pre）をして normalize し、書き出す。 */
enum { PRE_NONE, PRE_TRIM, PRE_KANA };

static int run_text(const char *in, int flags, int pre, char *out, size_t outsize)
{
    buf cur = {NULL, 0, 0};
    int rc;
    if (!in || !out || outsize == 0) { if (out && outsize) out[0] = '\0'; return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT); }
    out[0] = '\0';
    if (!check_flags(flags)) return uf_fail(UF_ERR_INVALID, UF_NAYOSE_E_BAD_FLAGS);
    rc = decode(in, &cur);
    if (rc != UF_OK) { buf_free(&cur); return rc; }
    if (pre == PRE_TRIM) {
        trim_buf(&cur);
    } else if (pre == PRE_KANA) {
        size_t i;
        for (i = 0; i < cur.n; i++) {
            cp_t c = cur.a[i];
            if ((c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E) cur.a[i] = c + 0x60;
        }
        flags |= UF_NAYOSE_WIDTH;
    }
    if (!normalize_buf(&cur, flags)) return uf_fail(UF_ERR_BUFFER, NULL);
    rc = encode(&cur, out, outsize);
    buf_free(&cur);
    return rc;
}

static int uf_nayose_normalize_text_body(const char *in, int flags, char *out, size_t outsize)
{
    return run_text(in, flags, PRE_NONE, out, outsize);
}

int uf_nayose_normalize_text(const char *in, int flags, char *out, size_t outsize)
{
    int rc = uf_nayose_normalize_text_body(in, flags, out, outsize);
    if (rc < 0) UF_LOOK(UF_NAYOSE_LOOK_NAYOSE_NORMALIZE_TEXT, "si", in, (int)flags);
    return rc;
}

int uf_nayose_standard_kanji(const char *in, char *out, size_t outsize)
{
    return run_text(in, UF_NAYOSE_KANJI, PRE_NONE, out, outsize);
}

static int uf_nayose_normalize_person_body(const char *in, int flags, char *out, size_t outsize)
{
    return run_text(in, flags, PRE_TRIM, out, outsize);
}

int uf_nayose_normalize_person(const char *in, int flags, char *out, size_t outsize)
{
    int rc = uf_nayose_normalize_person_body(in, flags, out, outsize);
    if (rc < 0) UF_LOOK(UF_NAYOSE_LOOK_NAYOSE_NORMALIZE_PERSON, "si", in, (int)flags);
    return rc;
}

static int uf_nayose_normalize_kana_body(const char *in, int flags, char *out, size_t outsize)
{
    return run_text(in, flags, PRE_KANA, out, outsize);
}

int uf_nayose_normalize_kana(const char *in, int flags, char *out, size_t outsize)
{
    int rc = uf_nayose_normalize_kana_body(in, flags, out, outsize);
    if (rc < 0) UF_LOOK(UF_NAYOSE_LOOK_NAYOSE_NORMALIZE_KANA, "si", in, (int)flags);
    return rc;
}

/* ------------------------------------------------------------ 会社・法人 */

static int starts_with(const buf *s, const cp_t *p, size_t n)
{
    return n <= s->n && memcmp(s->a, p, n * sizeof(cp_t)) == 0;
}

static int ends_with(const buf *s, const cp_t *p, size_t n)
{
    return n <= s->n && memcmp(s->a + (s->n - n), p, n * sizeof(cp_t)) == 0;
}

/* d は COMPAT・WIDTH・KANJI をかけて前後の空白を取り除いた形。type・pos・body（追加）を決める */
static int parts_of(const buf *d, int *type, int *pos, buf *body)
{
    size_t i, fl = 0, bl = 0;
    int fid = 0, bid = 0, have_f = 0, have_b = 0;
    for (i = 0; i + 3 < uf_nayose_corp_var_n; i += 4) {
        const cp_t *v = uf_nayose_corp_var + i;
        /* 検出用の形（COMPAT・WIDTH・KANJI 済み）は表に埋め込み済み。呼ぶたびに作り直さない */
        const cp_t *tp = uf_nayose_normpool + uf_nayose_corp_norm[i / 4 * 2];
        size_t len = uf_nayose_corp_norm[i / 4 * 2 + 1];
        int id = (int)v[0], ok;
        if (v[1] == 'A' || v[1] == 'F') {
            ok = starts_with(d, tp, len);
            if (ok && (!have_f || len > fl || (len == fl && id < fid))) { have_f = 1; fl = len; fid = id; }
        }
        if (v[1] == 'A' || v[1] == 'B') {
            ok = ends_with(d, tp, len);
            if (ok && (!have_b || len > bl || (len == bl && id < bid))) { have_b = 1; bl = len; bid = id; }
        }
    }
    {
        buf tmp = {NULL, 0, 0};
        int ok;
        if (have_f) {
            *type = fid; *pos = UF_NAYOSE_POS_FRONT;
            ok = buf_addn(&tmp, d->a + fl, d->n - fl);
        } else if (have_b) {
            *type = bid; *pos = UF_NAYOSE_POS_BACK;
            ok = buf_addn(&tmp, d->a, d->n - bl);
        } else {
            *type = 0; *pos = UF_NAYOSE_POS_NONE;
            ok = buf_addn(&tmp, d->a, d->n);
        }
        if (ok && *pos != UF_NAYOSE_POS_NONE) trim_buf(&tmp);
        if (ok) ok = buf_addn(body, tmp.a, tmp.n);
        buf_free(&tmp);
        return ok;
    }
}

/* s を読み、検出用の形にして parts_of を呼ぶ。body は呼び出し側が解放 */
static int company_core(const char *in, int *type, int *pos, buf *body)
{
    buf d = {NULL, 0, 0};
    int rc = decode(in, &d);
    if (rc != UF_OK) { buf_free(&d); return rc; }
    if (!normalize_buf(&d, UF_NAYOSE_COMPAT | UF_NAYOSE_WIDTH | UF_NAYOSE_KANJI)) return uf_fail(UF_ERR_BUFFER, NULL);
    trim_buf(&d);
    rc = parts_of(&d, type, pos, body) ? UF_OK : uf_fail(UF_ERR_BUFFER, NULL);
    buf_free(&d);
    return rc;
}

int uf_nayose_company_parts(const char *in, int *type, int *position, char *body, size_t bodysize)
{
    buf b = {NULL, 0, 0};
    int t = 0, p = 0, rc;
    if (!in || !body || bodysize == 0) { if (body && bodysize) body[0] = '\0'; return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT); }
    body[0] = '\0';
    rc = company_core(in, &t, &p, &b);
    if (rc == UF_OK) rc = encode(&b, body, bodysize);
    buf_free(&b);
    if (rc == UF_OK) {
        if (type) *type = t;
        if (position) *position = p;
    }
    return rc;
}

static int uf_nayose_normalize_company_body(const char *in, int flags, int corp_mode, char *out, size_t outsize)
{
    buf body = {NULL, 0, 0};
    int t = 0, p = 0, rc;
    if (!in || !out || outsize == 0) { if (out && outsize) out[0] = '\0'; return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT); }
    out[0] = '\0';
    if (!check_flags(flags)) return uf_fail(UF_ERR_INVALID, UF_NAYOSE_E_BAD_FLAGS);
    if (corp_mode < 0 || corp_mode > 2) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    if (corp_mode == UF_NAYOSE_CORP_KEEP) return run_text(in, flags, PRE_NONE, out, outsize);
    rc = company_core(in, &t, &p, &body);
    if (rc != UF_OK) { buf_free(&body); return rc; }
    if (corp_mode == UF_NAYOSE_CORP_UNIFY && t != 0) {
        size_t i;
        const cp_t *f = NULL;
        for (i = 0; i + 2 < uf_nayose_corp_formal_n; i += 3) {
            if ((int)uf_nayose_corp_formal[i] == t) { f = uf_nayose_corp_formal + i; break; }
        }
        if (f) {
            if (p == UF_NAYOSE_POS_FRONT) {
                buf nb = {NULL, 0, 0};
                if (!buf_addn(&nb, uf_nayose_pool + f[1], f[2]) || !buf_addn(&nb, body.a, body.n)) {
                    buf_free(&nb); buf_free(&body);
                    return uf_fail(UF_ERR_BUFFER, NULL);
                }
                buf_free(&body);
                body = nb;
            } else if (!buf_addn(&body, uf_nayose_pool + f[1], f[2])) {
                buf_free(&body);
                return uf_fail(UF_ERR_BUFFER, NULL);
            }
        }
    }
    if (!normalize_buf(&body, flags)) return uf_fail(UF_ERR_BUFFER, NULL);
    rc = encode(&body, out, outsize);
    buf_free(&body);
    return rc;
}

int uf_nayose_normalize_company(const char *in, int flags, int corp_mode, char *out, size_t outsize)
{
    int rc = uf_nayose_normalize_company_body(in, flags, corp_mode, out, outsize);
    if (rc < 0) UF_LOOK(UF_NAYOSE_LOOK_NAYOSE_NORMALIZE_COMPANY, "sii", in, (int)flags, (int)corp_mode);
    return rc;
}

/* ------------------------------------------------------------ 住所 */

#define K_TEI  0x4E01u /* 丁 */
#define K_ME   0x76EEu /* 目 */
#define K_BAN  0x756Au /* 番 */
#define K_CHI  0x5730u /* 地 */
#define K_GOU  0x53F7u /* 号 */
#define K_KAI  0x968Eu /* 階 */
#define K_SHI  0x5BA4u /* 室 */
#define K_JUU  0x5341u /* 十 */

static int knum_digit(cp_t c)
{
    static const cp_t d[10] = {0x3007, 0x4E00, 0x4E8C, 0x4E09, 0x56DB, 0x4E94, 0x516D, 0x4E03, 0x516B, 0x4E5D};
    int i;
    for (i = 0; i < 10; i++) if (d[i] == c) return i;
    return -1;
}

static int knum_unit(cp_t c) { return c == 0x5341 ? 10 : c == 0x767E ? 100 : c == 0x5343 ? 1000 : 0; }

static int is_knum(cp_t c) { return knum_digit(c) >= 0 || knum_unit(c) != 0; }

static int is_no(cp_t c) { return c == 0x306E || c == 0x30CE || c == 0x4E4B; }

/* t[i..] が 1〜2 文字のリテラルで始まるか */
static int has1(const buf *t, size_t i, cp_t a) { return i < t->n && t->a[i] == a; }
static int has2(const buf *t, size_t i, cp_t a, cp_t b) { return i + 1 < t->n && t->a[i] == a && t->a[i + 1] == b; }

/* 漢数字の並び t[from..to) を算用数字にして out に追加。1 = 変換した、0 = 読めない、-1 = メモリ不足 */
static int knum_append(const buf *t, size_t from, size_t to, buf *out)
{
    size_t i;
    int pos = 0;
    for (i = from; i < to; i++) if (knum_unit(t->a[i]) != 0) pos = 1;
    if (!pos) {
        for (i = from; i < to; i++) if (!buf_add(out, (cp_t)('0' + knum_digit(t->a[i])))) return -1;
        return 1;
    } else {
        int total = 0, cur = -1, last = 10000;
        char digits[16];
        int nd = 0, k;
        for (i = from; i < to; i++) {
            cp_t c = t->a[i];
            int u = knum_unit(c);
            if (u == 0) {
                if (cur != -1) return 0;
                cur = knum_digit(c);
            } else {
                if (u >= last) return 0;
                total += (cur == -1 ? 1 : cur) * u;
                cur = -1;
                last = u;
            }
        }
        if (cur != -1) total += cur;
        if (total == 0) digits[nd++] = '0';
        while (total > 0 && nd < 15) { digits[nd++] = (char)('0' + total % 10); total /= 10; }
        for (k = nd - 1; k >= 0; k--) if (!buf_add(out, (cp_t)digits[k])) return -1;
        return 1;
    }
}

static int after_hyphen(const buf *out)
{
    size_t k = out->n;
    while (k > 0 && is_digit(out->a[k - 1])) k--;
    return k > 0 && out->a[k - 1] == '-';
}

static int address_rules(buf *t)
{
    buf out = {NULL, 0, 0};
    size_t i, k;
    /* 1. 漢数字 → 算用数字 */
    i = 0;
    while (i < t->n) {
        if (is_knum(t->a[i])) {
            size_t j = i, n = out.n;
            int conv = 0, r;
            while (j < t->n && is_knum(t->a[j])) j++;
            if (n >= 2 && is_no(out.a[n - 1])
                && (out.a[n - 2] == K_BAN
                    || (n >= 3 && out.a[n - 3] == K_TEI && out.a[n - 2] == K_ME)
                    || (n >= 3 && out.a[n - 3] == K_BAN && out.a[n - 2] == K_CHI))) {
                conv = 1;
            } else if (has2(t, j, K_TEI, K_ME) || has2(t, j, K_BAN, K_CHI) || has1(t, j, K_GOU) || has1(t, j, K_KAI)) {
                conv = 1;
            } else if (has1(t, j, K_BAN) && !(j - i == 1 && t->a[i] == K_JUU)) {
                if (j + 1 < t->n && (is_digit(t->a[j + 1]) || is_knum(t->a[j + 1]))) conv = 1;
            }
            r = 0;
            if (conv) {
                size_t save = out.n;
                r = knum_append(t, i, j, &out);
                if (r < 0) { buf_free(&out); return 0; }
                if (r == 0) out.n = save;
            }
            if (r != 1) {
                for (k = i; k < j; k++) if (!buf_add(&out, t->a[k])) { buf_free(&out); return 0; }
            }
            i = j;
        } else {
            if (!buf_add(&out, t->a[i])) { buf_free(&out); return 0; }
            i++;
        }
    }
    buf_free(t);
    *t = out;
    out.a = NULL; out.n = out.cap = 0;
    /* 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る */
    i = 0;
    while (i < t->n) {
        cp_t c = t->a[i];
        if (i > 0 && is_digit(t->a[i - 1])) {
            size_t ulen = 0;
            if (has2(t, i, K_TEI, K_ME)) ulen = 2;
            else if (has2(t, i, K_BAN, K_CHI)) ulen = 2;
            else if (has1(t, i, K_BAN)) ulen = 1;
            if (ulen) {
                k = i + ulen;
                if (k < t->n && is_digit(t->a[k])) {
                    if (!buf_add(&out, '-')) { buf_free(&out); return 0; }
                    i = k;
                    continue;
                }
                if (k + 1 < t->n && is_no(t->a[k]) && is_digit(t->a[k + 1])) {
                    if (!buf_add(&out, '-')) { buf_free(&out); return 0; }
                    i = k + 1;
                    continue;
                }
            }
            if (is_no(c) && i + 1 < t->n && is_digit(t->a[i + 1])) {
                if (!buf_add(&out, '-')) { buf_free(&out); return 0; }
                i++;
                continue;
            }
            if (c == K_GOU && (i + 1 == t->n || (t->a[i + 1] != K_SHI && after_hyphen(&out)))) {
                i++;
                continue;
            }
        }
        if (!buf_add(&out, c)) { buf_free(&out); return 0; }
        i++;
    }
    buf_free(t);
    *t = out;
    out.a = NULL; out.n = out.cap = 0;
    /* 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき） */
    for (i = 0; i < t->n; i++) {
        cp_t c = t->a[i];
        int prevk = i > 0 && is_kanji(t->a[i - 1]);
        int nextk = i + 1 < t->n && is_kanji(t->a[i + 1]);
        if (c == 0x30F6 || c == 0x3096) t->a[i] = 0x30B1;
        else if (c == 0x304C && prevk && nextk) t->a[i] = 0x30B1;
        else if (is_no(c) && prevk && nextk) t->a[i] = 0x30CE;
    }
    return 1;
}

static int uf_nayose_normalize_address_body(const char *in, int flags, char *out, size_t outsize)
{
    buf cur = {NULL, 0, 0};
    int rc;
    if (!in || !out || outsize == 0) { if (out && outsize) out[0] = '\0'; return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT); }
    out[0] = '\0';
    if (!check_flags(flags)) return uf_fail(UF_ERR_INVALID, UF_NAYOSE_E_BAD_FLAGS);
    rc = decode(in, &cur);
    if (rc != UF_OK) { buf_free(&cur); return rc; }
    if (!normalize_buf(&cur, flags | UF_NAYOSE_WIDTH | UF_NAYOSE_COMPAT | UF_NAYOSE_HYPHEN)) return uf_fail(UF_ERR_BUFFER, NULL);
    if (!address_rules(&cur)) return uf_fail(UF_ERR_BUFFER, NULL);
    rc = encode(&cur, out, outsize);
    buf_free(&cur);
    return rc;
}

int uf_nayose_normalize_address(const char *in, int flags, char *out, size_t outsize)
{
    int rc = uf_nayose_normalize_address_body(in, flags, out, outsize);
    if (rc < 0) UF_LOOK(UF_NAYOSE_LOOK_NAYOSE_NORMALIZE_ADDRESS, "si", in, (int)flags);
    return rc;
}
