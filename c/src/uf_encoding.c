/*
 * JP Hikari Kit 文字コードモジュールの C 版  encoding
 * 使い方は include/uf_encoding.h。手本は Python 版 python/hikarikit/encoding/（_api.py・_codec.py・_cp932.py）。
 * 表は uf_encoding_table.c（生成物）。EBCDIC の変換器は static const の表をそのまま使い、利用者の表だけ呼び出しのたびに一時メモリへ作る。
 */
#include "uf_encoding.h"
#include "uf_encoding_errors.h"

#include <stdlib.h>
#include <string.h>
#include "uf_com_errors.h"
#include "uf_look.h"
#include "uf_encoding_look.h"

#define MAX_MAP 10000          /* 置き換え表の項目数の上限 */
#define MAX_TABLE 100000       /* 利用者の変換表の項目数の上限 */
#define SUBCHAR 0x3F           /* 「代わりの文字」（?） */
#define FFFD 0xFFFDu

/* ======================================================================
 * 小さな部品
 * ====================================================================== */

static int hexv(char ch)
{
    if (ch >= '0' && ch <= '9') return ch - '0';
    if (ch >= 'a' && ch <= 'f') return ch - 'a' + 10;
    if (ch >= 'A' && ch <= 'F') return ch - 'A' + 10;
    return -1;
}

/* p[0..n) が 16 進だけで、長さが lo〜hi か。そうなら値（最大 6 桁）、違えば -1 */
static long hex_tok(const char *p, size_t n, size_t lo, size_t hi)
{
    long v = 0;
    size_t i;
    if (n < lo || n > hi) return -1;
    for (i = 0; i < n; i++) {
        int h = hexv(p[i]);
        if (h < 0) return -1;
        v = v * 16 + h;
    }
    return v;
}

static void sb_byte(uf_ctx *c, uf_sb *b, unsigned v) { uf_sb_putc(c, b, (char)(unsigned char)(v & 0xFFu)); }

/* バイト列の答え（長さ 0 でも NULL にしない） */
static unsigned char *out_bytes(uf_ctx *c, const char *p, size_t n)
{
    unsigned char *r = (unsigned char *)uf_xalloc(c, n + 1);
    if (n) memcpy(r, p, n);
    return r;
}

static char *out_str(uf_ctx *c, uf_sb *b, size_t *outlen)
{
    const char *s = uf_sb_str(c, b);
    char *r = uf_xstrndup(c, s, b->len);
    if (outlen) *outlen = b->len;
    return r;
}

static void bytes_out(uf_ctx *c, uf_sb *b, unsigned char **out, size_t *n)
{
    const char *s = uf_sb_str(c, b);
    *out = out_bytes(c, s, b->len);
    *n = b->len;
}

static void where_pos(uf_ctx *c, const char *code, size_t pos) { uf_invalidf_code(c, code, "不正な値です", "%zu", pos); }

/* ======================================================================
 * 外字の置き換え表（`U+XXXX=U+YYYY,U+ZZZZ;…`）
 * ====================================================================== */

typedef struct { unsigned src; unsigned n; unsigned dst[8]; } repl_ent;
typedef struct { repl_ent *ents; size_t n; uint32_t *slots; size_t mask; } repl_map;

static size_t repl_hash(unsigned cp) { return (size_t)(cp * 2654435761u); }

static const repl_ent *repl_find(const repl_map *m, unsigned cp)
{
    size_t h;
    if (!m) return NULL;
    h = (repl_hash(cp) >> 4) & m->mask;
    while (m->slots[h]) {
        const repl_ent *e = &m->ents[m->slots[h] - 1];
        if (e->src == cp) return e;
        h = (h + 1) & m->mask;
    }
    return NULL;
}

/* "U+XXXX"（16 進 4〜6 桁・U+10FFFF 以下・サロゲートでない）→ コードポイント。誤りは -1 */
static long parse_u(const char *p, size_t n)
{
    long v;
    if (n < 2 || p[0] != 'U' || p[1] != '+') return -1;
    v = hex_tok(p + 2, n - 2, 4, 6);
    if (v < 0 || v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF)) return -1;
    return v;
}

static void map_fail(uf_ctx *c, size_t k) { uf_invalidf_code(c, UF_ENCODING_E_BAD_REPLACE_TABLE, "置き換え表が不正です", "map:%zu", k); }

/* 置き換え表を読む。空なら NULL。誤りは INVALID@map:何番目（1 始まり）、項目が多すぎるのは RANGE */
static repl_map *parse_map(uf_ctx *c, const char *m)
{
    repl_map *r;
    size_t count = 1, k, nslots;
    const char *p, *q;
    if (m[0] == '\0') return NULL;
    for (p = m; *p; p++) if (*p == ';') count++;
    if (count > MAX_MAP) uf_range_msg_code(c, UF_ENCODING_E_TABLE_TOO_LARGE, "置き換え表の項目が多すぎます");
    r = (repl_map *)uf_alloc(c, sizeof *r);
    r->ents = (repl_ent *)uf_alloc(c, count * sizeof(repl_ent));
    nslots = 16;
    while (nslots < count * 2) nslots <<= 1;
    r->slots = (uint32_t *)uf_alloc(c, nslots * sizeof(uint32_t));
    r->mask = nslots - 1;
    p = m;
    for (k = 1; k <= count; k++) {
        const char *eq, *rp, *tok;
        long src, v;
        repl_ent *e;
        size_t h;
        q = strchr(p, ';');
        if (!q) q = p + strlen(p);
        eq = memchr(p, '=', (size_t)(q - p));
        if (!eq) map_fail(c, k);
        src = parse_u(p, (size_t)(eq - p));
        if (src < 0) map_fail(c, k);
        e = &r->ents[r->n];
        e->src = (unsigned)src;
        e->n = 0;
        rp = eq + 1;
        if (rp < q) {
            tok = rp;
            for (;;) {
                const char *te = memchr(tok, ',', (size_t)(q - tok));
                if (!te) te = q;
                v = parse_u(tok, (size_t)(te - tok));
                if (v < 0) map_fail(c, k);
                if (e->n >= 8) map_fail(c, k);          /* 9 個目 */
                e->dst[e->n++] = (unsigned)v;
                if (te >= q) break;
                tok = te + 1;
            }
        }
        h = (repl_hash(e->src) >> 4) & r->mask;
        while (r->slots[h]) {
            if (r->ents[r->slots[h] - 1].src == e->src) map_fail(c, k);   /* 同じ元の文字 */
            h = (h + 1) & r->mask;
        }
        r->n++;
        r->slots[h] = (uint32_t)r->n;
        p = q + 1;
    }
    return r;
}

/* 置き換えたあとの 1 文字ずつ（元の位置つき） */
typedef struct { const repl_map *m; const unsigned *cps; size_t n, i; unsigned k; } piece_it;

static void piece_init(piece_it *it, const repl_map *m, const unsigned *cps, size_t n)
{
    it->m = m; it->cps = cps; it->n = n; it->i = 0; it->k = 0;
}

static int piece_next(piece_it *it, unsigned *cp, size_t *pos)
{
    while (it->i < it->n) {
        const repl_ent *r = repl_find(it->m, it->cps[it->i]);
        if (!r) {
            *cp = it->cps[it->i];
            *pos = it->i;
            it->i++;
            it->k = 0;
            return 1;
        }
        if (it->k < r->n) {
            *cp = r->dst[it->k++];
            *pos = it->i;
            return 1;
        }
        it->i++;
        it->k = 0;
    }
    return 0;
}

static int uf_encoding_convert_apply_replace_table_body(uf_err *err, const char *s, const char *replace_map, char **out, size_t *outlen)
{
    UF_BEGIN(c, err);
    repl_map *mp;
    unsigned *cps;
    size_t n, i, j;
    uf_sb sb;
    *out = NULL;
    if (outlen) *outlen = 0;
    mp = parse_map(&c, replace_map);
    n = uf_utf8_decode(&c, s, &cps);
    uf_sb_init(&c, &sb);
    for (i = 0; i < n; i++) {
        const repl_ent *r = repl_find(mp, cps[i]);
        if (!r) uf_sb_put_cp(&c, &sb, cps[i]);
        else for (j = 0; j < r->n; j++) uf_sb_put_cp(&c, &sb, r->dst[j]);
    }
    *out = out_str(&c, &sb, outlen);
    return UF_END(c, err);
}

int uf_encoding_convert_apply_replace_table(uf_err *err, const char *s, const char *replace_map, char **out,
                                            size_t *outlen)
{
    int rc = uf_encoding_convert_apply_replace_table_body(err, s, replace_map, out, outlen);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_CONVERT_APPLY_REPLACE_TABLE, "ss", s, replace_map);
    return rc;
}

/* ======================================================================
 * UTF-8
 * ====================================================================== */

/* 厳密な UTF-8（最短形のみ・サロゲート・U+10FFFF 超は不可）。sb が NULL でなければ文字を足す。誤りなら 0（*errpos に先頭のバイト位置） */
static int utf8_strict(uf_ctx *c, const unsigned char *d, size_t n, uf_sb *sb, size_t *errpos)
{
    size_t i = 0;
    while (i < n) {
        unsigned b = d[i], o;
        size_t need, k;
        unsigned lo, hi;
        if (b < 0x80) {
            if (sb) uf_sb_putc(c, sb, (char)b);
            i++;
            continue;
        }
        if (b >= 0xC2 && b <= 0xDF) { need = 1; lo = 0x80; hi = 0xBF; }
        else if (b == 0xE0) { need = 2; lo = 0xA0; hi = 0xBF; }
        else if ((b >= 0xE1 && b <= 0xEC) || b == 0xEE || b == 0xEF) { need = 2; lo = 0x80; hi = 0xBF; }
        else if (b == 0xED) { need = 2; lo = 0x80; hi = 0x9F; }
        else if (b == 0xF0) { need = 3; lo = 0x90; hi = 0xBF; }
        else if (b >= 0xF1 && b <= 0xF3) { need = 3; lo = 0x80; hi = 0xBF; }
        else if (b == 0xF4) { need = 3; lo = 0x80; hi = 0x8F; }
        else { *errpos = i; return 0; }
        if (i + need >= n) { *errpos = i; return 0; }
        if (d[i + 1] < lo || d[i + 1] > hi) { *errpos = i; return 0; }
        for (k = 2; k <= need; k++)
            if (d[i + k] < 0x80 || d[i + k] > 0xBF) { *errpos = i; return 0; }
        if (need == 1) o = (b & 0x1Fu) << 6 | (d[i + 1] & 0x3Fu);
        else if (need == 2) o = (b & 0x0Fu) << 12 | (d[i + 1] & 0x3Fu) << 6 | (d[i + 2] & 0x3Fu);
        else o = (b & 0x07u) << 18 | (d[i + 1] & 0x3Fu) << 12 | (d[i + 2] & 0x3Fu) << 6 | (d[i + 3] & 0x3Fu);
        if (sb) uf_sb_put_cp(c, sb, o);
        i += need + 1;
    }
    return 1;
}

int uf_encoding_utf8_encode(uf_err *err, const char *s, unsigned char **out, size_t *n)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t cn;
    char *enc;
    *out = NULL;
    *n = 0;
    cn = uf_utf8_decode(&c, s, &cps);
    enc = uf_utf8_encode(&c, cps, cn);
    *out = out_bytes(&c, enc, strlen(enc));
    *n = strlen(enc);
    return UF_END(c, err);
}

static int uf_encoding_utf8_decode_body(uf_err *err, const unsigned char *data, size_t n, char **out, size_t *outlen)
{
    UF_BEGIN(c, err);
    uf_sb sb;
    size_t pos = 0;
    *out = NULL;
    if (outlen) *outlen = 0;
    uf_sb_init(&c, &sb);
    if (!utf8_strict(&c, data, n, &sb, &pos)) where_pos(&c, UF_ENCODING_E_BAD_UTF8, pos);
    *out = out_str(&c, &sb, outlen);
    return UF_END(c, err);
}

int uf_encoding_utf8_decode(uf_err *err, const unsigned char *data, size_t n, char **out, size_t *outlen)
{
    int rc = uf_encoding_utf8_decode_body(err, data, n, out, outlen);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_UTF8_DECODE, "b", (size_t)n);
    return rc;
}

int uf_encoding_utf8_is_valid(uf_err *err, const unsigned char *data, size_t n, int *out)
{
    UF_BEGIN(c, err);
    size_t pos = 0;
    *out = utf8_strict(&c, data, n, NULL, &pos);
    return UF_END(c, err);
}

/* ======================================================================
 * UTF-16
 * ====================================================================== */

static void put16(uf_ctx *c, uf_sb *sb, unsigned u, int endian)
{
    if (endian == 0) { sb_byte(c, sb, u >> 8); sb_byte(c, sb, u); }
    else { sb_byte(c, sb, u); sb_byte(c, sb, u >> 8); }
}

static int uf_encoding_utf16_encode_body(uf_err *err, const char *s, int endian, int bom, unsigned char **out, size_t *n)
{
    UF_BEGIN(c, err);
    unsigned *cps;
    size_t cn, i;
    uf_sb sb;
    *out = NULL;
    *n = 0;
    if (endian != 0 && endian != 1) uf_invalid_msg_code(&c, UF_COM_E_BAD_ENUM, NULL, "バイト順が不正です");
    cn = uf_utf8_decode(&c, s, &cps);
    uf_sb_init(&c, &sb);
    if (bom) put16(&c, &sb, 0xFEFFu, endian);
    for (i = 0; i < cn; i++) {
        unsigned o = cps[i];
        if (o >= 0x10000u) {
            o -= 0x10000u;
            put16(&c, &sb, 0xD800u | (o >> 10), endian);
            put16(&c, &sb, 0xDC00u | (o & 0x3FFu), endian);
        } else {
            put16(&c, &sb, o, endian);
        }
    }
    bytes_out(&c, &sb, out, n);
    return UF_END(c, err);
}

int uf_encoding_utf16_encode(uf_err *err, const char *s, int endian, int bom, unsigned char **out, size_t *n)
{
    int rc = uf_encoding_utf16_encode_body(err, s, endian, bom, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_UTF16_ENCODE, "siB", s, (int)endian, (int)bom);
    return rc;
}

static int uf_encoding_utf16_decode_body(uf_err *err, const unsigned char *d, size_t n, int endian, char **out, size_t *outlen)
{
    UF_BEGIN(c, err);
    uf_sb sb;
    size_t i = 0;
    *out = NULL;
    if (outlen) *outlen = 0;
    if (endian < 0 || endian > 2) uf_invalid_msg_code(&c, UF_COM_E_BAD_ENUM, NULL, "バイト順が不正です");
    if (endian == 2) {
        if (n >= 2 && d[0] == 0xFE && d[1] == 0xFF) endian = 0;
        else if (n >= 2 && d[0] == 0xFF && d[1] == 0xFE) endian = 1;
        else uf_invalid_code(&c, UF_ENCODING_E_NO_BOM, "0");
        i = 2;
    }
    uf_sb_init(&c, &sb);
    while (i < n) {
        unsigned u, v;
        if (i + 1 >= n) where_pos(&c, UF_ENCODING_E_BAD_UTF16, i);
        u = endian == 0 ? ((unsigned)d[i] << 8 | d[i + 1]) : ((unsigned)d[i + 1] << 8 | d[i]);
        if (u >= 0xD800u && u <= 0xDBFFu) {
            if (i + 3 >= n) where_pos(&c, UF_ENCODING_E_BAD_UTF16, i);
            v = endian == 0 ? ((unsigned)d[i + 2] << 8 | d[i + 3]) : ((unsigned)d[i + 3] << 8 | d[i + 2]);
            if (v < 0xDC00u || v > 0xDFFFu) where_pos(&c, UF_ENCODING_E_BAD_UTF16, i);
            uf_sb_put_cp(&c, &sb, 0x10000u + ((u - 0xD800u) << 10) + (v - 0xDC00u));
            i += 4;
        } else if (u >= 0xDC00u && u <= 0xDFFFu) {
            where_pos(&c, UF_ENCODING_E_BAD_UTF16, i);
        } else {
            uf_sb_put_cp(&c, &sb, u);
            i += 2;
        }
    }
    *out = out_str(&c, &sb, outlen);
    return UF_END(c, err);
}

int uf_encoding_utf16_decode(uf_err *err, const unsigned char *d, size_t n, int endian, char **out, size_t *outlen)
{
    int rc = uf_encoding_utf16_decode_body(err, d, n, endian, out, outlen);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_UTF16_DECODE, "bi", (size_t)n, (int)endian);
    return rc;
}

/* ======================================================================
 * BOM
 * ====================================================================== */

static const char *bom_kind(const unsigned char *d, size_t n, size_t *len)
{
    if (n >= 3 && d[0] == 0xEF && d[1] == 0xBB && d[2] == 0xBF) { *len = 3; return "utf8"; }
    if (n >= 4 && d[0] == 0xFF && d[1] == 0xFE && d[2] == 0 && d[3] == 0) { *len = 4; return "utf32le"; }
    if (n >= 4 && d[0] == 0 && d[1] == 0 && d[2] == 0xFE && d[3] == 0xFF) { *len = 4; return "utf32be"; }
    if (n >= 2 && d[0] == 0xFF && d[1] == 0xFE) { *len = 2; return "utf16le"; }
    if (n >= 2 && d[0] == 0xFE && d[1] == 0xFF) { *len = 2; return "utf16be"; }
    *len = 0;
    return "none";
}

int uf_encoding_bom_detect(uf_err *err, const unsigned char *data, size_t n, char **out)
{
    UF_BEGIN(c, err);
    size_t len;
    const char *k;
    *out = NULL;
    k = bom_kind(data, n, &len);
    *out = uf_xstrdup(&c, k);
    return UF_END(c, err);
}

int uf_encoding_bom_strip(uf_err *err, const unsigned char *data, size_t n, unsigned char **out, size_t *outn)
{
    UF_BEGIN(c, err);
    size_t len;
    *out = NULL;
    *outn = 0;
    bom_kind(data, n, &len);
    *out = out_bytes(&c, n > len ? (const char *)data + len : "", n - len);
    *outn = n - len;
    return UF_END(c, err);
}

/* ======================================================================
 * CP932
 * ====================================================================== */

static int cp932_enc_lookup(unsigned o, unsigned *code)
{
    size_t lo = 0, hi = uf_enc_cp932_nenc;
    while (lo < hi) {
        size_t mid = (lo + hi) / 2;
        if (uf_enc_cp932_enc[mid].uni < o) lo = mid + 1;
        else hi = mid;
    }
    if (lo < uf_enc_cp932_nenc && uf_enc_cp932_enc[lo].uni == o) { *code = uf_enc_cp932_enc[lo].code; return 1; }
    return 0;
}

int uf_enc_cp932_char(unsigned o, unsigned char out[2])
{
    unsigned code;
    if (o < 0x80u) { out[0] = (unsigned char)o; return 1; }
    if (o >= 0xFF61u && o <= 0xFF9Fu) { out[0] = (unsigned char)(o - 0xFF61u + 0xA1u); return 1; }
    if (o > 0xFFFFu || !cp932_enc_lookup(o, &code)) return 0;
    out[0] = (unsigned char)(code >> 8);
    out[1] = (unsigned char)(code & 0xFFu);
    return 2;
}

int uf_enc_cp932_width(unsigned o)
{
    unsigned code;
    if (o < 0x80u || (o >= 0xFF61u && o <= 0xFF9Fu)) return 1;
    return (o <= 0xFFFFu && cp932_enc_lookup(o, &code)) ? 2 : 0;
}

unsigned uf_enc_cp932_dec2(unsigned code)
{
    size_t lo = 0, hi = uf_enc_cp932_nranges;
    while (lo < hi) {
        size_t mid = (lo + hi) / 2;
        if (uf_enc_cp932_ranges[mid].code <= code) lo = mid + 1;
        else hi = mid;
    }
    if (lo == 0) return 0;
    {
        const uf_enc_cp932_range *r = &uf_enc_cp932_ranges[lo - 1];
        if (code < (unsigned)r->code + r->n) return (unsigned)r->uni + (code - r->code);
    }
    return 0;
}

static int cp932_lead(unsigned b) { return (b >= 0x81 && b <= 0x9F) || (b >= 0xE0 && b <= 0xFC); }
static int cp932_trail(unsigned b) { return (b >= 0x40 && b <= 0x7E) || (b >= 0x80 && b <= 0xFC); }

size_t uf_enc_cp932_decode_at(const unsigned char *d, size_t n, size_t i, unsigned *cp)
{
    unsigned b = d[i];
    *cp = UF_ENC_NONE;
    if (b < 0x80) { *cp = b; return 1; }
    if (b >= 0xA1 && b <= 0xDF) { *cp = b - 0xA1 + 0xFF61u; return 1; }
    if (cp932_lead(b)) {
        unsigned t, u;
        if (i + 1 >= n) return 1;
        t = d[i + 1];
        if (!cp932_trail(t)) return 1;
        u = uf_enc_cp932_dec2(b << 8 | t);
        if (u == 0) return 2;
        *cp = u;
        return 2;
    }
    return 1;
}

static void check_on_error(uf_ctx *c, int on_error, int mx, const char *msg)
{
    if (on_error < 0 || on_error > mx) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, msg);
}

static int uf_encoding_cp932_encode_body(uf_err *err, const char *s, int on_error, const char *replace_map, unsigned char **out, size_t *n)
{
    UF_BEGIN(c, err);
    repl_map *mp;
    unsigned *cps, cp;
    size_t cn, pos;
    piece_it it;
    uf_sb sb;
    *out = NULL;
    *n = 0;
    check_on_error(&c, on_error, 3, "変換できない文字の扱いが不正です");
    mp = parse_map(&c, replace_map);
    cn = uf_utf8_decode(&c, s, &cps);
    uf_sb_init(&c, &sb);
    piece_init(&it, mp, cps, cn);
    while (piece_next(&it, &cp, &pos)) {
        unsigned char b[2];
        int w = uf_enc_cp932_char(cp, b);
        if (w == 0) {
            if (on_error == 0) where_pos(&c, UF_ENCODING_E_CHAR_NOT_CONVERTIBLE, pos);
            if (on_error == 1) { sb_byte(&c, &sb, SUBCHAR); continue; }
            if (on_error == 2) w = uf_enc_cp932_char(0x3013u, b);     /* 〓 */
            else continue;
        }
        sb_byte(&c, &sb, b[0]);
        if (w == 2) sb_byte(&c, &sb, b[1]);
    }
    bytes_out(&c, &sb, out, n);
    return UF_END(c, err);
}

int uf_encoding_cp932_encode(uf_err *err, const char *s, int on_error, const char *replace_map, unsigned char **out,
                             size_t *n)
{
    int rc = uf_encoding_cp932_encode_body(err, s, on_error, replace_map, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_CP932_ENCODE, "sis", s, (int)on_error, replace_map);
    return rc;
}

static int uf_encoding_cp932_find_unconvertible_body(uf_err *err, const char *s, const char *replace_map, long long *out)
{
    UF_BEGIN(c, err);
    repl_map *mp;
    unsigned *cps, cp;
    size_t cn, pos;
    piece_it it;
    *out = -1;
    mp = parse_map(&c, replace_map);
    cn = uf_utf8_decode(&c, s, &cps);
    piece_init(&it, mp, cps, cn);
    while (piece_next(&it, &cp, &pos)) {
        unsigned char b[2];
        if (uf_enc_cp932_char(cp, b) == 0) { *out = (long long)pos; break; }
    }
    return UF_END(c, err);
}

int uf_encoding_cp932_find_unconvertible(uf_err *err, const char *s, const char *replace_map, long long *out)
{
    int rc = uf_encoding_cp932_find_unconvertible_body(err, s, replace_map, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_CP932_FIND_UNCONVERTIBLE, "ss", s, replace_map);
    return rc;
}

static int uf_encoding_cp932_decode_body(uf_err *err, const unsigned char *d, size_t n, int on_error, char **out, size_t *outlen)
{
    UF_BEGIN(c, err);
    uf_sb sb;
    size_t i = 0;
    *out = NULL;
    if (outlen) *outlen = 0;
    check_on_error(&c, on_error, 2, "読めないバイトの扱いが不正です");
    uf_sb_init(&c, &sb);
    while (i < n) {
        unsigned cp;
        size_t used = uf_enc_cp932_decode_at(d, n, i, &cp);
        if (cp == UF_ENC_NONE) {
            if (on_error == 0) where_pos(&c, UF_ENCODING_E_BAD_BYTES, i);
            if (on_error == 1) uf_sb_put_cp(&c, &sb, FFFD);
        } else {
            uf_sb_put_cp(&c, &sb, cp);
        }
        i += used;
    }
    *out = out_str(&c, &sb, outlen);
    return UF_END(c, err);
}

int uf_encoding_cp932_decode(uf_err *err, const unsigned char *d, size_t n, int on_error, char **out, size_t *outlen)
{
    int rc = uf_encoding_cp932_decode_body(err, d, n, on_error, out, outlen);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_CP932_DECODE, "bi", (size_t)n, (int)on_error);
    return rc;
}

/* ======================================================================
 * 1 バイト・2 バイト＋シフトの表で変換する変換器（EBCDIC と利用者の変換表で共通）
 * ====================================================================== */

static int eent_cmp_key(const uf_enc_seq *a, const uf_enc_seq *b)
{
    if (a->a != b->a) return a->a < b->a ? -1 : 1;
    if (a->b != b->b) return a->b < b->b ? -1 : 1;
    return 0;
}

static const uf_enc_eent *eent_find(const uf_enc_eent *t, size_t n, uint32_t a, uint32_t b)
{
    uf_enc_seq key;
    size_t lo = 0, hi = n;
    key.a = a;
    key.b = b;
    while (lo < hi) {
        size_t mid = (lo + hi) / 2;
        if (eent_cmp_key(&t[mid].key, &key) < 0) lo = mid + 1;
        else hi = mid;
    }
    return (lo < n && eent_cmp_key(&t[lo].key, &key) == 0) ? &t[lo] : NULL;
}

static const uf_enc_dent *dent_find(const uf_enc_dent *t, size_t n, unsigned code)
{
    size_t lo = 0, hi = n;
    while (lo < hi) {
        size_t mid = (lo + hi) / 2;
        if (t[mid].code < code) lo = mid + 1;
        else hi = mid;
    }
    return (lo < n && t[lo].code == code) ? &t[lo] : NULL;
}

/* s[i..] の先頭から変換できる最長の並び。見つかれば 1（*len 文字・*kind 'S' か 'D'・*code） */
static int codec_find(const uf_enc_codec *k, const unsigned *s, size_t n, size_t i, size_t *len, char *kind, unsigned *code)
{
    size_t length;
    for (length = k->maxseq >= 2 ? 2 : 1; length >= 1; length--) {
        const uf_enc_eent *e;
        uint32_t a, b;
        if (i + length > n) continue;
        a = s[i];
        b = length == 2 ? s[i + 1] : UF_ENC_NONE;
        e = eent_find(k->senc, k->nsenc, a, b);
        if (e) { *len = length; *kind = 'S'; *code = e->code; return 1; }
        e = eent_find(k->denc, k->ndenc, a, b);
        if (e) { *len = length; *kind = 'D'; *code = e->code; return 1; }
    }
    return 0;
}

/* on_error 0 エラー・1 代わりの文字（1 バイトの 3F）・2 読み飛ばす */
static void codec_encode(uf_ctx *c, const uf_enc_codec *k, const unsigned *s, size_t n, int on_error, uf_sb *sb)
{
    int shifted = 0;
    size_t i = 0;
    while (i < n) {
        size_t length;
        char kind;
        unsigned code;
        if (!codec_find(k, s, n, i, &length, &kind, &code)) {
            if (on_error == 0) where_pos(c, UF_ENCODING_E_CHAR_NOT_CONVERTIBLE, i);
            if (on_error == 1) {
                if (shifted) { sb_byte(c, sb, (unsigned)k->si); shifted = 0; }
                sb_byte(c, sb, SUBCHAR);
            }
            i++;
            continue;
        }
        if (kind == 'S') {
            if (shifted) { sb_byte(c, sb, (unsigned)k->si); shifted = 0; }
            sb_byte(c, sb, code);
        } else {
            if (k->stateful && !shifted) { sb_byte(c, sb, (unsigned)k->so); shifted = 1; }
            sb_byte(c, sb, code >> 8);
            sb_byte(c, sb, code);
        }
        i += length;
    }
    if (shifted) sb_byte(c, sb, (unsigned)k->si);
}

static void put_seq(uf_ctx *c, uf_sb *sb, const uf_enc_seq *q)
{
    uf_sb_put_cp(c, sb, q->a);
    if (q->b != UF_ENC_NONE) uf_sb_put_cp(c, sb, q->b);
}

/* on_error 0 エラー・1 U+FFFD・2 読み飛ばす。sb は NULL でもよい。on_error 0 で読めなければ 0 を返し *errpos に位置（投げない） */
static int codec_decode(uf_ctx *c, const uf_enc_codec *k, const unsigned char *d, size_t n, int on_error, uf_sb *sb, size_t *errpos)
{
    int shifted = 0;
    size_t i = 0;
    while (i < n) {
        unsigned b = d[i];
        size_t bad_len = 0;
        const uf_enc_seq *sq;
        if (k->stateful) {
            if (!shifted && (int)b == k->so) { shifted = 1; i++; continue; }
            if ((int)b == k->si) { shifted = 0; i++; continue; }
        }
        sq = k->sdec[b].a == UF_ENC_NONE ? NULL : &k->sdec[b];
        if (shifted || (!k->stateful && k->leads && k->leads[b] && !sq)) {
            const uf_enc_dent *e;
            if (i + 1 >= n) bad_len = 1;
            else {
                e = dent_find(k->ddec, k->nddec, b << 8 | d[i + 1]);
                if (!e) bad_len = 2;
                else {
                    if (sb) put_seq(c, sb, &e->seq);
                    i += 2;
                    continue;
                }
            }
        } else if (!sq) {
            bad_len = 1;
        } else {
            if (sb) put_seq(c, sb, sq);
            i++;
            continue;
        }
        if (on_error == 0) { *errpos = i; return 0; }
        if (on_error == 1 && sb) uf_sb_put_cp(c, sb, FFFD);
        i += bad_len;
    }
    if (shifted && on_error == 0) { *errpos = n; return 0; }
    return 1;
}

/* ======================================================================
 * EBCDIC
 * ====================================================================== */

static const uf_enc_codec *ebcdic_codec(uf_ctx *c, int ccsid)
{
    switch (ccsid) {
    case 37: return &uf_enc_ccsid[0];
    case 290: return &uf_enc_ccsid[1];
    case 930: return &uf_enc_ccsid[2];
    case 939: return &uf_enc_ccsid[3];
    case 1390: return &uf_enc_ccsid[4];
    case 1399: return &uf_enc_ccsid[5];
    default: uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "CCSID が不正です");
    }
}

static int uf_encoding_ebcdic_encode_body(uf_err *err, const char *s, int ccsid, int on_error, unsigned char **out, size_t *n)
{
    UF_BEGIN(c, err);
    const uf_enc_codec *k;
    unsigned *cps;
    size_t cn;
    uf_sb sb;
    *out = NULL;
    *n = 0;
    k = ebcdic_codec(&c, ccsid);
    check_on_error(&c, on_error, 2, "変換できない文字の扱いが不正です");
    cn = uf_utf8_decode(&c, s, &cps);
    uf_sb_init(&c, &sb);
    codec_encode(&c, k, cps, cn, on_error, &sb);
    bytes_out(&c, &sb, out, n);
    return UF_END(c, err);
}

int uf_encoding_ebcdic_encode(uf_err *err, const char *s, int ccsid, int on_error, unsigned char **out, size_t *n)
{
    int rc = uf_encoding_ebcdic_encode_body(err, s, ccsid, on_error, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_EBCDIC_ENCODE, "sii", s, (int)ccsid, (int)on_error);
    return rc;
}

static int uf_encoding_ebcdic_decode_body(uf_err *err, const unsigned char *d, size_t n, int ccsid, int on_error, char **out, size_t *outlen)
{
    UF_BEGIN(c, err);
    const uf_enc_codec *k;
    uf_sb sb;
    size_t pos = 0;
    *out = NULL;
    if (outlen) *outlen = 0;
    k = ebcdic_codec(&c, ccsid);
    check_on_error(&c, on_error, 2, "読めないバイトの扱いが不正です");
    uf_sb_init(&c, &sb);
    if (!codec_decode(&c, k, d, n, on_error, &sb, &pos)) where_pos(&c, UF_ENCODING_E_BAD_BYTES, pos);
    *out = out_str(&c, &sb, outlen);
    return UF_END(c, err);
}

int uf_encoding_ebcdic_decode(uf_err *err, const unsigned char *d, size_t n, int ccsid, int on_error, char **out,
                              size_t *outlen)
{
    int rc = uf_encoding_ebcdic_decode_body(err, d, n, ccsid, on_error, out, outlen);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_EBCDIC_DECODE, "bii", (size_t)n, (int)ccsid, (int)on_error);
    return rc;
}

static int uf_encoding_ebcdic_find_unconvertible_body(uf_err *err, const char *s, int ccsid, long long *out)
{
    UF_BEGIN(c, err);
    const uf_enc_codec *k;
    unsigned *cps, code;
    size_t cn, i = 0, length;
    char kind;
    *out = -1;
    k = ebcdic_codec(&c, ccsid);
    cn = uf_utf8_decode(&c, s, &cps);
    while (i < cn) {
        if (!codec_find(k, cps, cn, i, &length, &kind, &code)) { *out = (long long)i; break; }
        i += length;
    }
    return UF_END(c, err);
}

int uf_encoding_ebcdic_find_unconvertible(uf_err *err, const char *s, int ccsid, long long *out)
{
    int rc = uf_encoding_ebcdic_find_unconvertible_body(err, s, ccsid, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_EBCDIC_FIND_UNCONVERTIBLE, "si", s, (int)ccsid);
    return rc;
}

static int uf_encoding_ebcdic_is_valid_body(uf_err *err, const unsigned char *d, size_t n, int ccsid, int *out)
{
    UF_BEGIN(c, err);
    const uf_enc_codec *k;
    size_t pos = 0;
    *out = 0;
    k = ebcdic_codec(&c, ccsid);
    *out = codec_decode(&c, k, d, n, 0, NULL, &pos);
    return UF_END(c, err);
}

int uf_encoding_ebcdic_is_valid(uf_err *err, const unsigned char *d, size_t n, int ccsid, int *out)
{
    int rc = uf_encoding_ebcdic_is_valid_body(err, d, n, ccsid, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_EBCDIC_IS_VALID, "bi", (size_t)n, (int)ccsid);
    return rc;
}

/* ======================================================================
 * 利用者の変換表
 * ====================================================================== */

typedef struct { uint32_t code; uf_enc_seq seq; int flag; } cent;      /* 表の 1 行 */
typedef struct { uf_enc_eent e; int flag; } cent_e;

static int cmp_dent(const void *x, const void *y)
{
    const uf_enc_dent *a = (const uf_enc_dent *)x, *b = (const uf_enc_dent *)y;
    return a->code < b->code ? -1 : a->code > b->code ? 1 : 0;
}

/* key・印（0 が先）・コードの順 */
static int cmp_cent_e(const void *x, const void *y)
{
    const cent_e *a = (const cent_e *)x, *b = (const cent_e *)y;
    int r = eent_cmp_key(&a->e.key, &b->e.key);
    if (r) return r;
    if (a->flag != b->flag) return a->flag < b->flag ? -1 : 1;
    return a->e.code < b->e.code ? -1 : a->e.code > b->e.code ? 1 : 0;
}

static uf_enc_eent *build_enc(uf_ctx *c, const cent *ents, size_t n, size_t *outn)
{
    cent_e *tmp = (cent_e *)uf_alloc(c, (n + 1) * sizeof(cent_e));
    uf_enc_eent *res = (uf_enc_eent *)uf_alloc(c, (n + 1) * sizeof(uf_enc_eent));
    size_t m = 0, i, r = 0;
    for (i = 0; i < n; i++) {
        if (ents[i].flag != 0 && ents[i].flag != 1) continue;
        tmp[m].e.key = ents[i].seq;
        tmp[m].e.code = ents[i].code;
        tmp[m].flag = ents[i].flag;
        m++;
    }
    if (m) qsort(tmp, m, sizeof(cent_e), cmp_cent_e);
    for (i = 0; i < m; i++) {
        if (r > 0 && eent_cmp_key(&res[r - 1].key, &tmp[i].e.key) == 0) continue;
        res[r++] = tmp[i].e;
    }
    *outn = r;
    return res;
}

static void table_fail(uf_ctx *c, size_t k) { uf_invalidf_code(c, UF_ENCODING_E_BAD_CONVERSION_TABLE, "変換表が不正です", "table:%zu", k); }

/* 利用者の変換表を変換器にする。誤りは INVALID@table:何番目（1 始まり）・table:so・table:lead、項目が多すぎるのは RANGE。*nitems に変換の項目数 */
static uf_enc_codec *parse_custom(uf_ctx *c, const char *table, size_t *nitems)
{
    size_t count = 0, k, ns = 0, nd = 0, i;
    const char *p, *q;
    cent *sent, *dent;
    int so = -1, si = -1;
    unsigned char seen_s[32], *seen_d;
    unsigned char sbytes[256];
    uf_enc_codec *kc;
    uf_enc_seq *sdec;
    uf_enc_dent *ddec;
    size_t nddec = 0;
    unsigned char *leads;
    uf_enc_eent *senc, *denc;
    size_t nsenc, ndenc;
    if (table[0] != '\0') {
        count = 1;
        for (p = table; *p; p++) if (*p == ';') count++;
    }
    if (count > MAX_TABLE) uf_range_msg_code(c, UF_ENCODING_E_TABLE_TOO_LARGE, "変換表の項目が多すぎます");
    sent = (cent *)uf_alloc(c, (count + 1) * sizeof(cent));
    dent = (cent *)uf_alloc(c, (count + 1) * sizeof(cent));
    memset(seen_s, 0, sizeof seen_s);
    seen_d = (unsigned char *)uf_alloc(c, 8192);
    memset(sbytes, 0, sizeof sbytes);
    p = table;
    for (k = 1; k <= count; k++) {
        size_t len;
        q = strchr(p, ';');
        if (!q) q = p + strlen(p);
        len = (size_t)(q - p);
        if (len >= 3 && (memcmp(p, "so=", 3) == 0 || memcmp(p, "si=", 3) == 0)) {
            long v = hex_tok(p + 3, len - 3, 2, 2);
            if (v < 0) table_fail(c, k);
            if (p[1] == 'o') {
                if (so >= 0) table_fail(c, k);
                so = (int)v;
            } else {
                if (si >= 0) table_fail(c, k);
                si = (int)v;
            }
        } else {
            char kind;
            const char *eq, *right, *bar;
            size_t rlen;
            int flag = 0;
            long code;
            cent e;
            if (len < 3 || p[1] != ':' || (p[0] != 's' && p[0] != 'd')) table_fail(c, k);
            kind = p[0];
            eq = memchr(p + 2, '=', len - 2);
            if (!eq) table_fail(c, k);
            right = eq + 1;
            rlen = (size_t)(q - right);
            bar = memchr(right, '|', rlen);
            if (bar) {
                size_t fl = (size_t)(q - bar) - 1;
                if (fl != 1 || (bar[1] != '0' && bar[1] != '1' && bar[1] != '3')) table_fail(c, k);
                flag = bar[1] - '0';
                rlen = (size_t)(bar - right);
            }
            code = kind == 's' ? hex_tok(p + 2, (size_t)(eq - (p + 2)), 2, 2) : hex_tok(p + 2, (size_t)(eq - (p + 2)), 4, 4);
            if (code < 0 || rlen < 2 || right[0] != 'U' || right[1] != '+') table_fail(c, k);
            {
                const char *tok = right + 2, *end = right + rlen;
                size_t ncps = 0;
                unsigned cps[3];
                for (;;) {
                    const char *te = memchr(tok, '+', (size_t)(end - tok));
                    long v;
                    if (!te) te = end;
                    v = hex_tok(tok, (size_t)(te - tok), 4, 6);
                    if (v < 0 || v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF)) table_fail(c, k);
                    if (ncps >= 2) table_fail(c, k);
                    cps[ncps++] = (unsigned)v;
                    if (te >= end) break;
                    tok = te + 1;
                }
                e.seq.a = cps[0];
                e.seq.b = ncps == 2 ? cps[1] : UF_ENC_NONE;
            }
            e.code = (uint32_t)code;
            e.flag = flag;
            if (flag == 0 || flag == 3) {
                if (kind == 's') {
                    if (seen_s[code >> 3] & (1u << (code & 7))) table_fail(c, k);
                    seen_s[code >> 3] = (unsigned char)(seen_s[code >> 3] | (1u << (code & 7)));
                } else {
                    if (seen_d[code >> 3] & (1u << (code & 7))) table_fail(c, k);
                    seen_d[code >> 3] = (unsigned char)(seen_d[code >> 3] | (1u << (code & 7)));
                }
            }
            if (kind == 's') { sent[ns++] = e; sbytes[code] = 1; }
            else dent[nd++] = e;
        }
        p = q + 1;
    }
    if ((so < 0) != (si < 0) || (so >= 0 && so == si)) uf_invalid_code(c, UF_ENCODING_E_BAD_CONVERSION_TABLE, "table:so");
    if (so >= 0 && (sbytes[so] || sbytes[si])) uf_invalid_code(c, UF_ENCODING_E_BAD_CONVERSION_TABLE, "table:so");
    if (so < 0) {
        for (i = 0; i < nd; i++)
            if (sbytes[dent[i].code >> 8]) uf_invalid_code(c, UF_ENCODING_E_BAD_CONVERSION_TABLE, "table:lead");
    }
    /* 変換器を作る */
    kc = (uf_enc_codec *)uf_alloc(c, sizeof *kc);
    sdec = (uf_enc_seq *)uf_alloc(c, 256 * sizeof(uf_enc_seq));
    for (i = 0; i < 256; i++) { sdec[i].a = UF_ENC_NONE; sdec[i].b = UF_ENC_NONE; }
    for (i = 0; i < ns; i++)
        if ((sent[i].flag == 0 || sent[i].flag == 3) && sdec[sent[i].code].a == UF_ENC_NONE) sdec[sent[i].code] = sent[i].seq;
    ddec = (uf_enc_dent *)uf_alloc(c, (nd + 1) * sizeof(uf_enc_dent));
    leads = (unsigned char *)uf_alloc(c, 256);
    for (i = 0; i < nd; i++) {
        if (dent[i].flag != 0 && dent[i].flag != 3) continue;
        ddec[nddec].code = dent[i].code;
        ddec[nddec].seq = dent[i].seq;
        nddec++;
    }
    if (nddec) qsort(ddec, nddec, sizeof(uf_enc_dent), cmp_dent);
    for (i = 0; i < nddec; i++) leads[ddec[i].code >> 8] = 1;
    senc = build_enc(c, sent, ns, &nsenc);
    denc = build_enc(c, dent, nd, &ndenc);
    kc->so = so;
    kc->si = si;
    kc->stateful = so >= 0;
    kc->maxseq = 1;
    for (i = 0; i < nsenc; i++) if (senc[i].key.b != UF_ENC_NONE) kc->maxseq = 2;
    for (i = 0; i < ndenc; i++) if (denc[i].key.b != UF_ENC_NONE) kc->maxseq = 2;
    kc->sdec = sdec;
    kc->ddec = ddec; kc->nddec = nddec;
    kc->senc = senc; kc->nsenc = nsenc;
    kc->denc = denc; kc->ndenc = ndenc;
    kc->leads = leads;
    *nitems = ns + nd;
    return kc;
}

static int uf_encoding_custom_check_table_body(uf_err *err, const char *table, long long *out)
{
    UF_BEGIN(c, err);
    size_t n = 0;
    *out = 0;
    parse_custom(&c, table, &n);
    *out = (long long)n;
    return UF_END(c, err);
}

int uf_encoding_custom_check_table(uf_err *err, const char *table, long long *out)
{
    int rc = uf_encoding_custom_check_table_body(err, table, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_CUSTOM_CHECK_TABLE, "s", table);
    return rc;
}

static int uf_encoding_custom_encode_body(uf_err *err, const char *s, const char *table, int on_error, unsigned char **out, size_t *n)
{
    UF_BEGIN(c, err);
    uf_enc_codec *k;
    unsigned *cps;
    size_t cn, ni;
    uf_sb sb;
    *out = NULL;
    *n = 0;
    k = parse_custom(&c, table, &ni);
    check_on_error(&c, on_error, 2, "変換できない文字の扱いが不正です");
    cn = uf_utf8_decode(&c, s, &cps);
    uf_sb_init(&c, &sb);
    codec_encode(&c, k, cps, cn, on_error, &sb);
    bytes_out(&c, &sb, out, n);
    return UF_END(c, err);
}

int uf_encoding_custom_encode(uf_err *err, const char *s, const char *table, int on_error, unsigned char **out,
                              size_t *n)
{
    int rc = uf_encoding_custom_encode_body(err, s, table, on_error, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_CUSTOM_ENCODE, "ssi", s, table, (int)on_error);
    return rc;
}

static int uf_encoding_custom_decode_body(uf_err *err, const unsigned char *d, size_t n, const char *table, int on_error, char **out, size_t *outlen)
{
    UF_BEGIN(c, err);
    uf_enc_codec *k;
    uf_sb sb;
    size_t pos = 0, ni;
    *out = NULL;
    if (outlen) *outlen = 0;
    k = parse_custom(&c, table, &ni);
    check_on_error(&c, on_error, 2, "読めないバイトの扱いが不正です");
    uf_sb_init(&c, &sb);
    if (!codec_decode(&c, k, d, n, on_error, &sb, &pos)) where_pos(&c, UF_ENCODING_E_BAD_BYTES, pos);
    *out = out_str(&c, &sb, outlen);
    return UF_END(c, err);
}

int uf_encoding_custom_decode(uf_err *err, const unsigned char *d, size_t n, const char *table, int on_error,
                              char **out, size_t *outlen)
{
    int rc = uf_encoding_custom_decode_body(err, d, n, table, on_error, out, outlen);
    if (rc < 0) UF_LOOK_ERR(err, UF_ENCODING_LOOK_CUSTOM_DECODE, "bsi", (size_t)n, table, (int)on_error);
    return rc;
}
