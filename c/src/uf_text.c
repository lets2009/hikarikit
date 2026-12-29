/*
 * JP Hikari Kit 文字モジュール（C 版） 実装
 * 仕様は uf_text.h を参照。Java 版（com.mileagetechno.hikarikit.text）と同じ結果になるよう移植している。
 */
#include "uf_text.h"

#include <string.h>
#include "uf_com_errors.h"
#include "uf_error.h"
#include "uf_text_errors.h"
#include "uf_look.h"
#include "uf_text_look.h"

/* CP932 の表（uf_cp932_table.c。tools/embed_cp932.py で生成） */
extern const unsigned char uf_cp932_bits[8192];

/* =================================================================== */
/* UTF-8                                                               */
/* =================================================================== */

/* *pp の先頭から 1 文字読む。正しければ 1（*pp を進める）、不正なら 0。
 * 過長表現・サロゲート・U+10FFFF 超え・途中で切れた列は不正。呼び出し側で '\0' でないことを確かめておく。 */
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
        if ((p[i] & 0xC0) != 0x80) return 0; /* '\0' もここで弾かれる */
        c = (c << 6) | (unsigned long)(p[i] & 0x3F);
    }
    if (c < min || c > 0x10FFFF || (c >= 0xD800 && c <= 0xDFFF)) return 0;
    *cp = c;
    *pp = p + n + 1;
    return 1;
}

/* 文字列全体が正しい UTF-8 なら 1 */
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
/* 出力先                                                              */
/* =================================================================== */

/* 書けなくなっても数え続ける（足りなかったかどうかは最後に判定する） */
typedef struct {
    unsigned char *buf;
    size_t cap;  /* 書ける最大バイト数（文字列なら終端の分を除く） */
    size_t len;  /* 書こうとしたバイト数 */
    int bytes;   /* 1 なら JIS X 0201 のバイト列（終端なし）、0 なら UTF-8 */
} sink;

static void sink_init(sink *o, void *buf, size_t size, int bytes)
{
    o->buf = (unsigned char *)buf;
    o->bytes = bytes;
    o->len = 0;
    o->cap = bytes ? size : (size > 0 ? size - 1 : 0);
}

static void put_byte(sink *o, unsigned b)
{
    if (o->len < o->cap) o->buf[o->len] = (unsigned char)b;
    o->len++;
}

static void put_cp(sink *o, unsigned long c)
{
    if (o->bytes) {
        /* 全銀の結果は ASCII か U+FF61〜U+FF9F だけ */
        put_byte(o, c < 0x80 ? (unsigned)c : (unsigned)(c - 0xFF61 + 0xA1));
    } else if (c < 0x80) {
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

/* 終端を付けて、足りなかったかを返す（UF_OK / UF_ERR_BUFFER） */
static int sink_finish(sink *o, size_t outsize)
{
    if (o->bytes) {
        if (o->len < outsize) o->buf[o->len] = 0;
        return o->len <= o->cap ? UF_OK : uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
    }
    if (outsize == 0) return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
    o->buf[o->len < o->cap ? o->len : o->cap] = 0;
    return o->len <= o->cap ? UF_OK : uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
}

/* =================================================================== */
/* 全角⇔半角・ひらがな⇔カタカナ                                         */
/* =================================================================== */

#define HALF_DAKUTEN    0xFF9EUL
#define HALF_HANDAKUTEN 0xFF9FUL

/* U+FF61〜U+FF9D の半角カナに対応する全角の文字 */
static const unsigned short FULL_OF_HALF[61] = {
    0x3002, 0x300C, 0x300D, 0x3001, 0x30FB, 0x30F2, 0x30A1, 0x30A3, 0x30A5, 0x30A7,
    0x30A9, 0x30E3, 0x30E5, 0x30E7, 0x30C3, 0x30FC, 0x30A2, 0x30A4, 0x30A6, 0x30A8,
    0x30AA, 0x30AB, 0x30AD, 0x30AF, 0x30B1, 0x30B3, 0x30B5, 0x30B7, 0x30B9, 0x30BB,
    0x30BD, 0x30BF, 0x30C1, 0x30C4, 0x30C6, 0x30C8, 0x30CA, 0x30CB, 0x30CC, 0x30CD,
    0x30CE, 0x30CF, 0x30D2, 0x30D5, 0x30D8, 0x30DB, 0x30DE, 0x30DF, 0x30E0, 0x30E1,
    0x30E2, 0x30E4, 0x30E6, 0x30E8, 0x30E9, 0x30EA, 0x30EB, 0x30EC, 0x30ED, 0x30EF,
    0x30F3
};

/* 全角の文字に対応する半角カナ。無ければ 0 */
static unsigned long half_of(unsigned long full)
{
    unsigned i;
    for (i = 0; i < 61; i++) {
        if (FULL_OF_HALF[i] == full) return 0xFF61UL + i;
    }
    return 0;
}

/* 濁音のカ行〜タ行か（ガ ギ グ ゲ ゴ ザ … ド） */
static int is_voiced_ka(unsigned long c)
{
    if (c <= 0x30C2) return (c - 0x30AB) % 2 == 1;
    return c == 0x30C5 || c == 0x30C7 || c == 0x30C9;
}

/* 全角カナを半角にする。濁点つきは 2 文字。戻り値は文字数（変換できなければ 0） */
static int half_kana(unsigned long c, unsigned long out[2])
{
    unsigned long h = half_of(c);
    if (h) { out[0] = h; return 1; }
    switch (c) {
    case 0x30F4: out[0] = 0xFF73; out[1] = HALF_DAKUTEN; return 2; /* ヴ */
    case 0x30F7: out[0] = 0xFF9C; out[1] = HALF_DAKUTEN; return 2; /* ヷ */
    case 0x30FA: out[0] = 0xFF66; out[1] = HALF_DAKUTEN; return 2; /* ヺ */
    case 0x309B: case 0x3099: out[0] = HALF_DAKUTEN; return 1;
    case 0x309C: case 0x309A: out[0] = HALF_HANDAKUTEN; return 1;
    default: break;
    }
    if (c >= 0x30AC && c <= 0x30C9 && is_voiced_ka(c)) {
        out[0] = half_of(c - 1); out[1] = HALF_DAKUTEN; return 2;
    }
    if (c >= 0x30CF && c <= 0x30DD) {
        unsigned long k = (c - 0x30CF) % 3;
        unsigned long base = c - k;
        if (k == 1) { out[0] = half_of(base); out[1] = HALF_DAKUTEN; return 2; }
        if (k == 2) { out[0] = half_of(base); out[1] = HALF_HANDAKUTEN; return 2; }
    }
    return 0;
}

/* 半角カナ＋濁点・半濁点を 1 文字の全角にできればその文字、できなければ 0 */
static unsigned long combine(unsigned long half, unsigned long mark)
{
    unsigned long full;
    if (half < 0xFF61 || half > 0xFF9D) return 0;
    full = FULL_OF_HALF[half - 0xFF61];
    if (mark == HALF_DAKUTEN) {
        if (full == 0x30A6) return 0x30F4; /* ウ → ヴ */
        if (full == 0x30EF) return 0x30F7; /* ワ → ヷ */
        if (full == 0x30F2) return 0x30FA; /* ヲ → ヺ */
        if ((full >= 0x30AB && full <= 0x30C1 && (full - 0x30AB) % 2 == 0)
            || full == 0x30C4 || full == 0x30C6 || full == 0x30C8) {
            return full + 1;
        }
        if (full >= 0x30CF && full <= 0x30DB && (full - 0x30CF) % 3 == 0) return full + 1;
    } else if (mark == HALF_HANDAKUTEN) {
        if (full >= 0x30CF && full <= 0x30DB && (full - 0x30CF) % 3 == 0) return full + 2;
    }
    return 0;
}

static int is_ascii_alnum(unsigned long a)
{
    return (a >= '0' && a <= '9') || (a >= 'A' && a <= 'Z') || (a >= 'a' && a <= 'z');
}

/* 入出力の共通の前処理。問題があれば UF_ERR_*、なければ UF_OK */
static int check_args(const char *in, const void *out)
{
    if (!in || !out) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!utf8_valid(in)) return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8);
    return UF_OK;
}

int uf_to_hankaku(const char *in, int flags, char *out, size_t outsize)
{
    const unsigned char *p = (const unsigned char *)in;
    unsigned long c;
    sink o;
    int rc = check_args(in, out);
    if (rc != UF_OK) { if (out && outsize) out[0] = '\0'; return rc; }
    sink_init(&o, out, outsize, 0);
    while (*p) {
        utf8_next(&p, &c);
        if (c >= 0xFF01 && c <= 0xFF5E) {
            unsigned long a = c - 0xFEE0;
            int alnum = is_ascii_alnum(a);
            if ((alnum && (flags & UF_KANA_ALNUM)) || (!alnum && (flags & UF_KANA_SYMBOL))) {
                put_cp(&o, a);
                continue;
            }
        } else if (c == 0x3000) {
            if (flags & UF_KANA_SPACE) { put_cp(&o, ' '); continue; }
        } else if (flags & UF_KANA_KANA) {
            unsigned long h[2];
            int n = half_kana(c, h);
            if (n > 0) {
                put_cp(&o, h[0]);
                if (n > 1) put_cp(&o, h[1]);
                continue;
            }
        }
        put_cp(&o, c);
    }
    return sink_finish(&o, outsize);
}

int uf_to_zenkaku(const char *in, int flags, char *out, size_t outsize)
{
    const unsigned char *p = (const unsigned char *)in;
    unsigned long c;
    sink o;
    int rc = check_args(in, out);
    if (rc != UF_OK) { if (out && outsize) out[0] = '\0'; return rc; }
    sink_init(&o, out, outsize, 0);
    while (*p) {
        utf8_next(&p, &c);
        if (c >= 0x21 && c <= 0x7E) {
            int alnum = is_ascii_alnum(c);
            if ((alnum && (flags & UF_KANA_ALNUM)) || (!alnum && (flags & UF_KANA_SYMBOL))) {
                put_cp(&o, c + 0xFEE0);
                continue;
            }
        } else if (c == ' ') {
            if (flags & UF_KANA_SPACE) { put_cp(&o, 0x3000); continue; }
        } else if ((flags & UF_KANA_KANA) && c >= 0xFF61 && c <= 0xFF9D) {
            if (*p) {
                /* 次の 1 文字が濁点・半濁点なら 1 文字にまとめる */
                const unsigned char *q = p;
                unsigned long m;
                if (utf8_next(&q, &m) && (m == HALF_DAKUTEN || m == HALF_HANDAKUTEN)) {
                    unsigned long comb = combine(c, m);
                    if (comb) { put_cp(&o, comb); p = q; continue; }
                }
            }
            put_cp(&o, FULL_OF_HALF[c - 0xFF61]);
            continue;
        } else if ((flags & UF_KANA_KANA) && c == HALF_DAKUTEN) {
            put_cp(&o, 0x309B);
            continue;
        } else if ((flags & UF_KANA_KANA) && c == HALF_HANDAKUTEN) {
            put_cp(&o, 0x309C);
            continue;
        }
        put_cp(&o, c);
    }
    return sink_finish(&o, outsize);
}

static int is_hira(unsigned long c)
{
    return (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E;
}

static int is_kata(unsigned long c)
{
    return (c >= 0x30A1 && c <= 0x30F6) || c == 0x30FD || c == 0x30FE;
}

static int convert_kana(const char *in, char *out, size_t outsize, int to_kata)
{
    const unsigned char *p = (const unsigned char *)in;
    unsigned long c;
    sink o;
    int rc = check_args(in, out);
    if (rc != UF_OK) { if (out && outsize) out[0] = '\0'; return rc; }
    sink_init(&o, out, outsize, 0);
    while (*p) {
        utf8_next(&p, &c);
        if (to_kata) { if (is_hira(c)) c += 0x60; }
        else if (is_kata(c)) c -= 0x60;
        put_cp(&o, c);
    }
    return sink_finish(&o, outsize);
}

int uf_hiragana_to_katakana(const char *in, char *out, size_t outsize)
{
    return convert_kana(in, out, outsize, 1);
}

int uf_katakana_to_hiragana(const char *in, char *out, size_t outsize)
{
    return convert_kana(in, out, outsize, 0);
}

/* =================================================================== */
/* 全銀フォーマット                                                      */
/* =================================================================== */

/* 小さい字 → 大きい字（全角） */
static const unsigned short SMALL_FULL[14] = {
    0x30A1, 0x30A3, 0x30A5, 0x30A7, 0x30A9, 0x30C3, 0x30E3, 0x30E5, 0x30E7, 0x30EE, 0x30F5, 0x30F6, 0x30F0, 0x30F1
};
static const unsigned short LARGE_FULL[14] = {
    0x30A2, 0x30A4, 0x30A6, 0x30A8, 0x30AA, 0x30C4, 0x30E4, 0x30E6, 0x30E8, 0x30EF, 0x30AB, 0x30B1, 0x30A4, 0x30A8
};

static int is_dash(unsigned long c)
{
    return c == 0x30FC || c == 0xFF70 || c == '-' || c == 0x2010 || c == 0x2011 || c == 0x2013 || c == 0x2014 || c == 0x2015 || c == 0x2212;
}

static int zg_allowed(unsigned long x, int ext)
{
    if ((x >= '0' && x <= '9') || (x >= 'A' && x <= 'Z')) return 1;
    if (x == ' ' || x == '(' || x == ')' || x == '-' || x == '.') return 1;
    if (x >= 0xFF66 && x <= 0xFF9F && x != 0xFF70) return 1; /* ｦ〜ﾝ ﾞ ﾟ */
    return ext && (x == '\\' || x == '/' || x == 0xFF62 || x == 0xFF63);
}

/* [p, end) を全銀カナにして o に足す。offset は p の入力全体でのコードポイント位置。
 * 使えない文字があれば 1 を返し、*err_pos にその位置を入れる。入力は検証済みであること */
static int zg_convert(const unsigned char *p, const unsigned char *end, size_t offset, int ext,
                      sink *o, size_t *err_pos)
{
    size_t idx = 0;
    unsigned long c;
    for (; p < end; idx++) {
        unsigned long seq[2];
        int n, k, j;
        utf8_next(&p, &c);
        if (c >= 0xFF01 && c <= 0xFF5E) c -= 0xFEE0;
        else if (c == 0x3000) c = ' ';
        if (c >= 'a' && c <= 'z') c -= 0x20;
        if (is_hira(c)) c += 0x60;
        if (is_dash(c)) { put_cp(o, '-'); continue; }
        if (c == 0x30FB || c == 0xFF65) { put_cp(o, '.'); continue; }
        if (c == '\\' || c == 0xA5 || c == 0xFFE5) {
            if (!ext) { *err_pos = offset + idx; return 1; }
            put_cp(o, '\\');
            continue;
        }
        if (c == 0x300C) c = 0xFF62;
        else if (c == 0x300D) c = 0xFF63;
        /* 全角カナ: 大きい字にしてから半角へ */
        if (c == 0x30F8) { seq[0] = 0xFF72; seq[1] = HALF_DAKUTEN; n = 2; }      /* ヸ → ｲﾞ */
        else if (c == 0x30F9) { seq[0] = 0xFF74; seq[1] = HALF_DAKUTEN; n = 2; } /* ヹ → ｴﾞ */
        else {
            for (k = 0; k < 14; k++) {
                if (SMALL_FULL[k] == c) { c = LARGE_FULL[k]; break; }
            }
            n = half_kana(c, seq);
            if (n == 0) { seq[0] = c; n = 1; }
        }
        for (j = 0; j < n; j++) {
            unsigned long x = seq[j];
            if (x >= 0xFF67 && x <= 0xFF6F) { /* ｧｨｩｪｫｬｭｮｯ → ｱｲｳｴｵﾔﾕﾖﾂ */
                static const unsigned short LARGE_HALF[9] = {
                    0xFF71, 0xFF72, 0xFF73, 0xFF74, 0xFF75, 0xFF94, 0xFF95, 0xFF96, 0xFF82
                };
                x = LARGE_HALF[x - 0xFF67];
            }
            if (!zg_allowed(x, ext)) { *err_pos = offset + idx; return 1; }
            put_cp(o, x);
        }
    }
    return 0;
}

/* 全銀カナの本体。bytes=1 ならバイト列で出す */
static int zengin_common(const char *in, int ext, void *out, size_t outsize, int bytes,
                         size_t *len, size_t *err_pos)
{
    sink o;
    size_t pos = 0;
    int rc = check_args(in, out);
    if (len) *len = 0;
    if (rc != UF_OK) { if (out && outsize && !bytes) ((char *)out)[0] = '\0'; return rc; }
    sink_init(&o, out, outsize, bytes);
    if (zg_convert((const unsigned char *)in, (const unsigned char *)in + strlen(in), 0, ext, &o, &pos)) {
        sink_finish(&o, outsize);
        if (err_pos) *err_pos = pos;
        return uf_fail(UF_ERR_INVALID, UF_TEXT_E_CHAR_NOT_ZENGIN);
    }
    rc = sink_finish(&o, outsize);
    if (rc == UF_OK && len) *len = o.len;
    return rc;
}

static int uf_zengin_body(const char *in, int ext, char *out, size_t outsize, size_t *err_pos)
{
    return zengin_common(in, ext, out, outsize, 0, NULL, err_pos);
}

int uf_zengin(const char *in, int ext, char *out, size_t outsize, size_t *err_pos)
{
    int rc = uf_zengin_body(in, ext, out, outsize, err_pos);
    if (rc < 0) UF_LOOK(UF_TEXT_LOOK_ZENGIN_TO_ZENGIN, "sB", in, (int)ext);
    return rc;
}

static int uf_zengin_bytes_body(const char *in, int ext, unsigned char *out, size_t outsize,
                    size_t *len, size_t *err_pos)
{
    return zengin_common(in, ext, out, outsize, 1, len, err_pos);
}

int uf_zengin_bytes(const char *in, int ext, unsigned char *out, size_t outsize, size_t *len, size_t *err_pos)
{
    int rc = uf_zengin_bytes_body(in, ext, out, outsize, len, err_pos);
    if (rc < 0) UF_LOOK(UF_TEXT_LOOK_ZENGIN_TO_ZENGIN_BYTES, "sB", in, (int)ext);
    return rc;
}

/* ---- 口座名義の略語 ---------------------------------------------------- */

static const uf_abbreviation ABBREVIATIONS[UF_ZENGIN_ABBREVIATION_COUNT] = {
    {UF_ABBR_CORP, "株式会社", "ｶ"},
    {UF_ABBR_CORP, "有限会社", "ﾕ"},
    {UF_ABBR_CORP, "合名会社", "ﾒ"},
    {UF_ABBR_CORP, "合資会社", "ｼ"},
    {UF_ABBR_CORP, "合同会社", "ﾄﾞ"},
    {UF_ABBR_CORP, "医療法人", "ｲ"},
    {UF_ABBR_CORP, "医療法人社団", "ｲ"},
    {UF_ABBR_CORP, "医療法人財団", "ｲ"},
    {UF_ABBR_CORP, "社会医療法人", "ｲ"},
    {UF_ABBR_CORP, "財団法人", "ｻﾞｲ"},
    {UF_ABBR_CORP, "一般財団法人", "ｻﾞｲ"},
    {UF_ABBR_CORP, "公益財団法人", "ｻﾞｲ"},
    {UF_ABBR_CORP, "社団法人", "ｼﾔ"},
    {UF_ABBR_CORP, "一般社団法人", "ｼﾔ"},
    {UF_ABBR_CORP, "公益社団法人", "ｼﾔ"},
    {UF_ABBR_CORP, "宗教法人", "ｼﾕｳ"},
    {UF_ABBR_CORP, "学校法人", "ｶﾞｸ"},
    {UF_ABBR_CORP, "社会福祉法人", "ﾌｸ"},
    {UF_ABBR_CORP, "更生保護法人", "ﾎｺﾞ"},
    {UF_ABBR_CORP, "相互会社", "ｿ"},
    {UF_ABBR_CORP, "特定非営利活動法人", "ﾄｸﾋ"},
    {UF_ABBR_CORP, "独立行政法人", "ﾄﾞｸ"},
    {UF_ABBR_CORP, "地方独立行政法人", "ﾁﾄﾞｸ"},
    {UF_ABBR_CORP, "中期目標管理法人", "ﾓｸ"},
    {UF_ABBR_CORP, "国立研究開発法人", "ｹﾝ"},
    {UF_ABBR_CORP, "行政執行法人", "ｼﾂ"},
    {UF_ABBR_CORP, "弁護士法人", "ﾍﾞﾝ"},
    {UF_ABBR_CORP, "有限責任中間法人", "ﾁﾕｳ"},
    {UF_ABBR_CORP, "無限責任中間法人", "ﾁﾕｳ"},
    {UF_ABBR_CORP, "行政書士法人", "ｷﾞﾖ"},
    {UF_ABBR_CORP, "司法書士法人", "ｼﾎｳ"},
    {UF_ABBR_CORP, "税理士法人", "ｾﾞｲ"},
    {UF_ABBR_CORP, "国立大学法人", "ﾀﾞｲ"},
    {UF_ABBR_CORP, "公立大学法人", "ﾀﾞｲ"},
    {UF_ABBR_CORP, "農事組合法人", "ﾉｳ"},
    {UF_ABBR_CORP, "管理組合法人", "ｶﾝﾘ"},
    {UF_ABBR_CORP, "社会保険労務士法人", "ﾛｳﾑ"},
    {UF_ABBR_OFFICE, "営業所", "ｴｲ"},
    {UF_ABBR_OFFICE, "出張所", "ｼﾕﾂ"},
    {UF_ABBR_BUSINESS, "連合会", "ﾚﾝ"},
    {UF_ABBR_BUSINESS, "共済組合", "ｷﾖｳｻｲ"},
    {UF_ABBR_BUSINESS, "協同組合", "ｷﾖｳｸﾐ"},
    {UF_ABBR_BUSINESS, "生命保険", "ｾｲﾒｲ"},
    {UF_ABBR_BUSINESS, "海上火災保険", "ｶｲｼﾞﾖｳ"},
    {UF_ABBR_BUSINESS, "火災海上保険", "ｶｻｲ"},
    {UF_ABBR_BUSINESS, "健康保険組合", "ｹﾝﾎﾟ"},
    {UF_ABBR_BUSINESS, "国民健康保険組合", "ｺｸﾎ"},
    {UF_ABBR_BUSINESS, "国民健康保険団体連合会", "ｺｸﾎﾚﾝ"},
    {UF_ABBR_BUSINESS, "社会保険診療報酬支払基金", "ｼﾔﾎ"},
    {UF_ABBR_BUSINESS, "厚生年金基金", "ｺｳﾈﾝ"},
    {UF_ABBR_BUSINESS, "従業員組合", "ｼﾞﾕｳｸﾐ"},
    {UF_ABBR_BUSINESS, "労働組合", "ﾛｳｸﾐ"},
    {UF_ABBR_BUSINESS, "生活協同組合", "ｾｲｷﾖｳ"},
    {UF_ABBR_BUSINESS, "食糧販売協同組合", "ｼﾖｸﾊﾝｷﾖｳ"},
    {UF_ABBR_BUSINESS, "国家公務員共済組合連合会", "ｺｸｷﾖｳﾚﾝ"},
    {UF_ABBR_BUSINESS, "農業協同組合連合会", "ﾉｳｷﾖｳﾚﾝ"},
    {UF_ABBR_BUSINESS, "経済農業協同組合連合会", "ｹｲｻﾞｲﾚﾝ"},
    {UF_ABBR_BUSINESS, "共済農業協同組合連合会", "ｷﾖｳｻｲﾚﾝ"},
    {UF_ABBR_BUSINESS, "漁業協同組合", "ｷﾞﾖｷﾖｳ"},
    {UF_ABBR_BUSINESS, "漁業協同組合連合会", "ｷﾞﾖﾚﾝ"},
    {UF_ABBR_BUSINESS, "公共職業安定所", "ｼﾖｸｱﾝ"},
    {UF_ABBR_BUSINESS, "社会福祉協議会", "ｼﾔｷﾖｳ"},
    {UF_ABBR_BUSINESS, "特別養護老人ホーム", "ﾄｸﾖｳ"},
    {UF_ABBR_BUSINESS, "有限責任事業組合", "ﾕｳｸﾐ"},
};

const uf_abbreviation *uf_zengin_abbreviations(size_t *count)
{
    if (count) *count = UF_ZENGIN_ABBREVIATION_COUNT;
    return ABBREVIATIONS;
}

const uf_abbreviation *uf_zengin_find_abbreviation(const char *name)
{
    size_t i;
    if (!name) return NULL;
    for (i = 0; i < UF_ZENGIN_ABBREVIATION_COUNT; i++) {
        if (strcmp(ABBREVIATIONS[i].name, name) == 0) return &ABBREVIATIONS[i];
    }
    return NULL;
}

/* p の位置の空白（半角 1 バイト・全角 3 バイト）のバイト数。空白でなければ 0 */
static size_t space_len(const unsigned char *p, const unsigned char *end)
{
    if (p < end && *p == ' ') return 1;
    if (end - p >= 3 && p[0] == 0xE3 && p[1] == 0x80 && p[2] == 0x80) return 3;
    return 0;
}

/* [from, to) を全銀カナにして足す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす。
 * from_idx は from のコードポイント位置 */
static int append_text(sink *o, const unsigned char *from, const unsigned char *to, size_t from_idx,
                       int after_abbrev, int before_abbrev, int ext, size_t *err_pos)
{
    size_t n;
    if (after_abbrev) {
        while ((n = space_len(from, to)) != 0) { from += n; from_idx++; }
    }
    if (before_abbrev) {
        while (to > from) {
            if (to[-1] == ' ') to -= 1;
            else if (to - from >= 3 && to[-3] == 0xE3 && to[-2] == 0x80 && to[-1] == 0x80) to -= 3;
            else break;
        }
    }
    return zg_convert(from, to, from_idx, ext, o, err_pos);
}

static int uf_zengin_account_name_body(const char *in, int ext, char *out, size_t outsize, size_t *err_pos)
{
    const unsigned char *start, *end, *i, *buf_start;
    size_t start_idx = 0, i_idx, buf_idx, n, pos = 0;
    unsigned used = 0;
    int after_abbrev = 0, invalid = 0;
    const char *icode = UF_TEXT_E_CHAR_NOT_ZENGIN;
    sink o;
    int rc = check_args(in, out);
    if (rc != UF_OK) { if (out && outsize) out[0] = '\0'; return rc; }
    sink_init(&o, out, outsize, 0);

    /* 前後の空白を取り除く */
    start = (const unsigned char *)in;
    end = start + strlen(in);
    while ((n = space_len(start, end)) != 0) { start += n; start_idx++; }
    while (end > start) {
        if (end[-1] == ' ') end -= 1;
        else if (end - start >= 3 && end[-3] == 0xE3 && end[-2] == 0x80 && end[-1] == 0x80) end -= 3;
        else break;
    }

    buf_start = start;
    buf_idx = start_idx;
    i = start;
    i_idx = start_idx;
    while (i < end) {
        const uf_abbreviation *hit = NULL;
        size_t hit_bytes = 0, k;
        for (k = 0; k < UF_ZENGIN_ABBREVIATION_COUNT; k++) {
            size_t nb = strlen(ABBREVIATIONS[k].name);
            if (nb > hit_bytes && (size_t)(end - i) >= nb && memcmp(i, ABBREVIATIONS[k].name, nb) == 0) {
                hit = &ABBREVIATIONS[k];
                hit_bytes = nb;
            }
        }
        if (!hit) {
            unsigned long c;
            utf8_next(&i, &c);
            i_idx++;
            continue;
        }
        if (used & (1u << hit->category)) {
            pos = i_idx;
            invalid = 1;
            icode = UF_TEXT_E_DUPLICATE_ABBREVIATION;
            break;
        }
        used |= 1u << hit->category;
        if (append_text(&o, buf_start, i, buf_idx, after_abbrev, 1, ext, &pos)) { invalid = 1; break; }
        {
            int head = i == start;
            int tail = i + hit_bytes == end;
            const unsigned char *q = (const unsigned char *)hit->kana;
            int open_paren = hit->category != UF_ABBR_BUSINESS && !head;  /* 先頭以外は ( から */
            int close_paren = hit->category != UF_ABBR_BUSINESS && !tail; /* 末尾以外は ) で閉じる */
            if (head) close_paren = hit->category != UF_ABBR_BUSINESS;    /* 先頭なら「ｶ)」 */
            if (open_paren) put_cp(&o, '(');
            for (; *q; ) { unsigned long c; utf8_next(&q, &c); put_cp(&o, c); }
            if (close_paren) put_cp(&o, ')');
        }
        {
            /* 名称の文字数ぶん進める */
            const unsigned char *e = i + hit_bytes;
            while (i < e) { unsigned long c; utf8_next(&i, &c); i_idx++; }
        }
        buf_start = i;
        buf_idx = i_idx;
        after_abbrev = 1;
    }
    if (!invalid && append_text(&o, buf_start, end, buf_idx, after_abbrev, 0, ext, &pos)) invalid = 1;
    rc = sink_finish(&o, outsize);
    if (invalid) {
        if (err_pos) *err_pos = pos;
        return uf_fail(UF_ERR_INVALID, icode);
    }
    return rc;
}

int uf_zengin_account_name(const char *in, int ext, char *out, size_t outsize, size_t *err_pos)
{
    int rc = uf_zengin_account_name_body(in, ext, out, outsize, err_pos);
    if (rc < 0) UF_LOOK(UF_TEXT_LOOK_ZENGIN_ACCOUNT_NAME, "sB", in, (int)ext);
    return rc;
}

/* =================================================================== */
/* CP932                                                               */
/* =================================================================== */

int uf_cp932_is_char(int codepoint)
{
    if (codepoint < 0 || codepoint > 0xFFFF) return 0;
    return (uf_cp932_bits[codepoint >> 3] & (1 << (codepoint & 7))) != 0;
}

long uf_cp932_find(const char *in)
{
    const unsigned char *p = (const unsigned char *)in;
    unsigned long c;
    long idx = 0;
    if (!in) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!utf8_valid(in)) return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8);
    while (*p) {
        utf8_next(&p, &c);
        if (!uf_cp932_is_char((int)c)) return idx;
        idx++;
    }
    return -1;
}

int uf_cp932_safe(const char *in, char *out, size_t outsize)
{
    /* 化けやすい 7 文字 → 置き換え先 */
    static const unsigned short UNSAFE[7] = {0x301C, 0x2212, 0x2016, 0xA2, 0xA3, 0xAC, 0x2014};
    static const unsigned short SAFE[7]   = {0xFF5E, 0xFF0D, 0x2225, 0xFFE0, 0xFFE1, 0xFFE2, 0x2015};
    const unsigned char *p = (const unsigned char *)in;
    unsigned long c;
    sink o;
    int rc = check_args(in, out);
    if (rc != UF_OK) { if (out && outsize) out[0] = '\0'; return rc; }
    sink_init(&o, out, outsize, 0);
    while (*p) {
        int k;
        utf8_next(&p, &c);
        for (k = 0; k < 7; k++) {
            if (UNSAFE[k] == c) { c = SAFE[k]; break; }
        }
        put_cp(&o, c);
    }
    return sink_finish(&o, outsize);
}
