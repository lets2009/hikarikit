/*
 * JP Hikari Kit 日付の読み書きモジュール（C 版） 実装
 * 仕様は uf_dates_text.h と docs/dates-ext.md を参照。手本は Python 版 python/hikarikit/dates_text/。
 */
#include "uf_dates_text.h"
#include "uf_error.h"
#include "uf_com_errors.h"
#include "uf_date_errors.h"
#include "uf_dates_calc_errors.h"
#include "uf_dates_text_errors.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "uf_look.h"
#include "uf_dates_text_look.h"

typedef long long ll;
typedef unsigned int cp;

#define WAREKI_MIN_ORD (uf_calc_wareki_min_ord())
#define WAREKI_MAX_ORD (uf_calc_wareki_max_ord())

/* ====================================================================== */
/* コードポイントの列                                                     */
/* ====================================================================== */

typedef struct { cp *v; size_t n; } ustr;

/* UTF-8 → コードポイントの列。不正（途中で切れる・過長・サロゲート・U+10FFFF 超え）は UF_ERR_PARSE */
static int u_decode(const char *s, ustr *u)
{
    size_t len = strlen(s), i = 0, n = 0;
    cp *v = (cp *)malloc((len + 1) * sizeof(cp));
    if (!v) return uf_fail(UF_ERR_INVALID, NULL);
    while (i < len) {
        unsigned char c = (unsigned char)s[i];
        cp x;
        size_t k;
        if (c < 0x80) { x = c; k = 1; }
        else if (c >= 0xC2 && c <= 0xDF) { x = c & 0x1Fu; k = 2; }
        else if (c >= 0xE0 && c <= 0xEF) { x = c & 0x0Fu; k = 3; }
        else if (c >= 0xF0 && c <= 0xF4) { x = c & 0x07u; k = 4; }
        else { free(v); return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8); }
        if (i + k > len) { free(v); return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8); }
        {
            size_t j;
            for (j = 1; j < k; j++) {
                unsigned char t = (unsigned char)s[i + j];
                if ((t & 0xC0) != 0x80) { free(v); return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8); }
                x = (x << 6) | (t & 0x3Fu);
            }
        }
        if ((k == 3 && x < 0x800) || (k == 4 && x < 0x10000) || x > 0x10FFFF || (x >= 0xD800 && x <= 0xDFFF)) {
            free(v);
            return uf_fail(UF_ERR_PARSE, UF_COM_E_INVALID_UTF8);
        }
        v[n++] = x;
        i += k;
    }
    u->v = v;
    u->n = n;
    return UF_OK;
}

/* 文字列定数（UTF-8）の先頭の 1 文字 */
static cp L(const char *lit)
{
    ustr u;
    cp c;
    if (u_decode(lit, &u) != 0 || u.n == 0) return 0;
    c = u.v[0];
    free(u.v);
    return c;
}

/* s の i 番目から文字列定数 lit が始まるか */
static int starts(const ustr *s, size_t i, const char *lit)
{
    ustr u;
    size_t k;
    int ok = 1;
    if (u_decode(lit, &u) != 0) return 0;
    if (i + u.n > s->n) ok = 0;
    for (k = 0; ok && k < u.n; k++) if (s->v[i + k] != u.v[k]) ok = 0;
    free(u.v);
    return ok;
}

/* 文字列定数 set（例: "月火水木金土日"）の中の位置。無ければ -1 */
static int idx_in(cp c, const char *set)
{
    ustr u;
    size_t k;
    int r = -1;
    if (u_decode(set, &u) != 0) return -1;
    for (k = 0; k < u.n; k++) if (u.v[k] == c) { r = (int)k; break; }
    free(u.v);
    return r;
}

typedef struct { char *p; size_t n, cap; int oom; } sb;

static void sb_put(sb *b, const char *s, size_t n)
{
    if (b->oom) return;
    if (b->n + n + 1 > b->cap) {
        size_t nc = b->cap ? b->cap : 64;
        char *np;
        while (nc < b->n + n + 1) nc *= 2;
        np = (char *)realloc(b->p, nc);
        if (!np) { b->oom = 1; return; }
        b->p = np;
        b->cap = nc;
    }
    memcpy(b->p + b->n, s, n);
    b->n += n;
    b->p[b->n] = '\0';
}

static void sb_s(sb *b, const char *s) { sb_put(b, s, strlen(s)); }

static void sb_cp(sb *b, cp c)
{
    char t[4];
    size_t k;
    if (c < 0x80) { t[0] = (char)c; k = 1; }
    else if (c < 0x800) { t[0] = (char)(0xC0 | (c >> 6)); t[1] = (char)(0x80 | (c & 0x3F)); k = 2; }
    else if (c < 0x10000) {
        t[0] = (char)(0xE0 | (c >> 12)); t[1] = (char)(0x80 | ((c >> 6) & 0x3F)); t[2] = (char)(0x80 | (c & 0x3F)); k = 3;
    } else {
        t[0] = (char)(0xF0 | (c >> 18)); t[1] = (char)(0x80 | ((c >> 12) & 0x3F));
        t[2] = (char)(0x80 | ((c >> 6) & 0x3F)); t[3] = (char)(0x80 | (c & 0x3F)); k = 4;
    }
    sb_put(b, t, k);
}

static void sb_f(sb *b, const char *fmt, ll v)
{
    char t[64];
    sprintf(t, fmt, (int)v);
    sb_s(b, t);
}

static int sb_finish(sb *b, char *buf, size_t size)
{
    int rc;
    if (b->oom) { free(b->p); return uf_fail(UF_ERR_INVALID, NULL); }
    rc = uf_calc_put(buf, size, b->p ? b->p : "");
    free(b->p);
    return rc;
}

/* ====================================================================== */
/* 読み取りの部品                                                         */
/* ====================================================================== */

static int is_ws(cp c) { return c == ' ' || c == '\t' || c == '\r' || c == '\n' || c == 0x3000; }

static void norm(ustr *u)
{
    size_t i;
    for (i = 0; i < u->n; i++) if (u->v[i] >= 0xFF01 && u->v[i] <= 0xFF5E) u->v[i] -= 0xFEE0;
}

static void trim(ustr *u)
{
    size_t i = 0, j = u->n;
    while (i < j && is_ws(u->v[i])) i++;
    while (j > i && is_ws(u->v[j - 1])) j--;
    if (i) memmove(u->v, u->v + i, (j - i) * sizeof(cp));
    u->n = j - i;
}

static cp lower_ascii(cp c) { return (c >= 'A' && c <= 'Z') ? c + 32 : c; }

/* 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日（1〜7）。違えば 0 */
static int weekday_token(const cp *t, size_t n)
{
    static const char *const KANJI = "月火水木金土日";
    int i, k;
    if (n == 1) { k = idx_in(t[0], KANJI); if (k >= 0) return k + 1; }
    if (n == 3 && t[1] == L("曜") && t[2] == L("日")) { k = idx_in(t[0], KANJI); if (k >= 0) return k + 1; }
    for (i = 0; i < 7; i++) {
        const char *names[2];
        int w;
        names[0] = uf_calc_wd_en3[i];
        names[1] = uf_calc_wd_en[i];
        for (w = 0; w < 2; w++) {
            size_t len = strlen(names[w]), q;
            int ok = len == n;
            for (q = 0; ok && q < len; q++) if (lower_ascii(t[q]) != lower_ascii((cp)(unsigned char)names[w][q])) ok = 0;
            if (ok) return i + 1;
        }
    }
    return 0;
}

/* 末尾の曜日を取り除く（かっこつき・かっこなしの「月曜日」）。見つかれば ISO の曜日、無ければ 0 */
static int strip_weekday(ustr *s)
{
    static const char *const KANJI = "月火水木金土日";
    size_t i;
    if (s->n > 0 && s->v[s->n - 1] == ')') {
        int found = 0;
        for (i = s->n; i-- > 0;) if (s->v[i] == '(') { found = 1; break; }
        if (found) {
            int w = weekday_token(s->v + i + 1, s->n - 1 - (i + 1));
            if (w) { s->n = i; trim(s); return w; }
        }
    }
    if (s->n >= 3 && s->v[s->n - 2] == L("曜") && s->v[s->n - 1] == L("日") && idx_in(s->v[s->n - 3], KANJI) >= 0) {
        int w = idx_in(s->v[s->n - 3], KANJI) + 1;
        s->n -= 3;
        trim(s);
        return w;
    }
    return 0;
}

static const char *const KPOS = "〇一二三四五六七八九";
static const char *const KALL = "〇一二三四五六七八九十百千";

static int is_digit_or_kanji(cp c) { return (c >= '0' && c <= '9') || idx_in(c, KALL) >= 0; }

/* 語と語の間の空白を取り除く。数字の途中に空白があれば UF_ERR_PARSE */
static int squeeze_ws(ustr *s)
{
    size_t i, w = 0;
    for (i = 0; i < s->n; i++) {
        cp c = s->v[i];
        if (is_ws(c)) {
            if (i > 0 && i + 1 < s->n) {
                size_t j = i + 1;
                cp a = s->v[i - 1], b;
                while (j < s->n && is_ws(s->v[j])) j++;
                if (j < s->n) {
                    b = s->v[j];
                    if (is_digit_or_kanji(a) && is_digit_or_kanji(b)) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
                }
            }
            continue;
        }
        s->v[w++] = c;
    }
    s->n = w;
    return UF_OK;
}

/* 漢数字の並びの値。形は pos（〇の並べ書き）か place（位取り）。読めなければ 0 */
typedef struct { int ok; ll v; int place; ll f2; } kval;

static kval kanji_value(const cp *t, size_t n)
{
    kval r = {0, 0, 0, 0};
    size_t i, pos = 0;
    ll total = 0;
    int all_pos = 1, has_sen = 0, u;
    static const char *const D1 = "一二三四五六七八九";
    for (i = 0; i < n; i++) if (idx_in(t[i], KPOS) < 0) { all_pos = 0; break; }
    if (all_pos) {
        ll v = 0;
        for (i = 0; i < n; i++) {
            v = v * 10 + idx_in(t[i], KPOS);
            if (v > 1000000000000LL) v = 1000000000000LL;
        }
        r.ok = 1; r.v = v; r.place = 0; r.f2 = (ll)n;
        return r;
    }
    for (u = 0; u < 3; u++) {
        cp unit = u == 0 ? L("千") : u == 1 ? L("百") : L("十");
        ll mult = u == 0 ? 1000 : u == 1 ? 100 : 10;
        if (pos + 1 < n && idx_in(t[pos], D1) >= 0 && t[pos + 1] == unit) {
            total += (idx_in(t[pos], D1) + 1) * mult;
            pos += 2;
            if (u == 0) has_sen = 1;
        } else if (pos < n && t[pos] == unit) {
            total += mult;
            pos += 1;
            if (u == 0) has_sen = 1;
        }
    }
    if (pos < n && idx_in(t[pos], D1) >= 0) { total += idx_in(t[pos], D1) + 1; pos++; }
    if (pos != n) return r;
    r.ok = 1; r.v = total; r.place = 1; r.f2 = has_sen;
    return r;
}

/* 数。kind 0=数でない / 'a'=半角 / 'k'=漢数字 */
typedef struct { int kind; ll v; int adigits; int place; ll f2; size_t next; } num_t;

static int read_num(const ustr *s, size_t i, num_t *t)
{
    cp c;
    size_t j;
    memset(t, 0, sizeof *t);
    if (i >= s->n) return UF_OK;
    c = s->v[i];
    if (c >= '0' && c <= '9') {
        ll v = 0;
        j = i;
        while (j < s->n && s->v[j] >= '0' && s->v[j] <= '9') {
            v = v * 10 + (ll)(s->v[j] - '0');
            if (v > 1000000000000LL) v = 1000000000000LL;
            j++;
        }
        t->kind = 'a'; t->v = v; t->adigits = (int)(j - i); t->next = j;
        return UF_OK;
    }
    if (idx_in(c, KALL) >= 0) {
        kval k;
        j = i;
        while (j < s->n && idx_in(s->v[j], KALL) >= 0) j++;
        k = kanji_value(s->v + i, j - i);
        if (!k.ok) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
        t->kind = 'k'; t->v = k.v; t->place = k.place; t->f2 = k.f2; t->next = j;
        return UF_OK;
    }
    return UF_OK;
}

/* 元号の書き出し。見つかれば行と読んだ長さ */
static const uf_calc_era_row *read_era_prefix(const ustr *s, size_t *len)
{
    size_t n, i;
    const uf_calc_era_row *rows = uf_calc_era_rows(&n);
    for (i = 0; i < n; i++) if (starts(s, 0, rows[i].name)) { *len = 2; return &rows[i]; }
    for (i = 0; i < n; i++) if (starts(s, 0, rows[i].one)) { *len = 1; return &rows[i]; }
    if (s->n > 0 && ((s->v[0] >= 'a' && s->v[0] <= 'z') || (s->v[0] >= 'A' && s->v[0] <= 'Z'))) {
        cp u = s->v[0] >= 'a' ? s->v[0] - 32 : s->v[0];
        for (i = 0; i < n; i++) if (u == (cp)(unsigned char)rows[i].letter[0]) { *len = 1; return &rows[i]; }
    }
    *len = 0;
    return NULL;
}

typedef struct { const uf_calc_era_row *era; ll yv, mv, dv; } scanned;

/* 日付（年月日）か年月の書き方を読む。意味の検査はしない */
static int scan(const ustr *s, int with_day, scanned *out)
{
    const uf_calc_era_row *era;
    size_t k, i;
    int gan = 0, marker, rc;
    int ykind;
    ll yv, mv, dv = 0;
    num_t t;
    cp sep;

    memset(out, 0, sizeof *out);
    {   /* 数字だけの形 YYYYMMDD / YYYYMM */
        size_t q;
        int alld = s->n > 0;
        for (q = 0; q < s->n; q++) if (!(s->v[q] >= '0' && s->v[q] <= '9')) { alld = 0; break; }
        if (alld && with_day && s->n == 8) {
            out->era = NULL;
            out->yv = (ll)(s->v[0] - '0') * 1000 + (s->v[1] - '0') * 100 + (s->v[2] - '0') * 10 + (s->v[3] - '0');
            out->mv = (ll)(s->v[4] - '0') * 10 + (s->v[5] - '0');
            out->dv = (ll)(s->v[6] - '0') * 10 + (s->v[7] - '0');
            return UF_OK;
        }
        if (alld && !with_day && s->n == 6) {
            out->era = NULL;
            out->yv = (ll)(s->v[0] - '0') * 1000 + (s->v[1] - '0') * 100 + (s->v[2] - '0') * 10 + (s->v[3] - '0');
            out->mv = (ll)(s->v[4] - '0') * 10 + (s->v[5] - '0');
            return UF_OK;
        }
    }
    era = read_era_prefix(s, &k);
    i = k;
    if (era != NULL) {
        if (starts(s, i, "元")) {
            gan = 1;
            yv = 1;
            ykind = 'g';
            i += 1;
        } else {
            if ((rc = read_num(s, i, &t)) != 0) return rc;
            if (t.kind == 0) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
            if (t.kind == 'a' && t.adigits > 3) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
            ykind = t.kind; yv = t.v; i = t.next;
        }
    } else {
        if ((rc = read_num(s, i, &t)) != 0) return rc;
        if (t.kind == 0) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
        {   /* 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り */
            int ok;
            if (t.kind == 'a') ok = t.adigits == 4;
            else if (!t.place) ok = t.f2 == 4;
            else ok = t.f2 != 0;
            if (!ok) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
        }
        ykind = t.kind; yv = t.v; i = t.next;
    }
    if (i >= s->n) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
    sep = s->v[i];
    if (sep == L("年")) marker = 1;
    else if ((sep == '.' || sep == '/' || sep == '-') && !gan && ykind == 'a') marker = 0;
    else return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
    i++;
    if ((rc = read_num(s, i, &t)) != 0) return rc;
    if (t.kind == 0 || (t.kind == 'a' && t.adigits > 2) || (!marker && t.kind != 'a')) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
    mv = t.v;
    i = t.next;
    if (marker) {
        if (!starts(s, i, "月")) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
        i++;
        if (with_day) {
            if ((rc = read_num(s, i, &t)) != 0) return rc;
            if (t.kind == 0 || (t.kind == 'a' && t.adigits > 2)) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
            dv = t.v;
            i = t.next;
            if (!starts(s, i, "日")) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
            i++;
        }
    } else if (with_day) {
        if (i >= s->n || s->v[i] != sep) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
        if ((rc = read_num(s, i + 1, &t)) != 0) return rc;
        if (t.kind != 'a' || t.adigits > 2) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
        dv = t.v;
        i = t.next;
    }
    if (i != s->n) return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE);
    out->era = era;
    out->yv = yv;
    out->mv = mv;
    out->dv = dv;
    return UF_OK;
}

static int resolve_date(const scanned *sc, long *ord)
{
    const uf_calc_era_row *era = sc->era;
    ll yv = sc->yv, m = sc->mv, d = sc->dv, gy, fy;
    int fm, fd;
    long n;
    if (era == NULL) {
        if (m < 1 || m > 12 || d < 1 || d > uf_calc_dim(yv, (int)m)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
        if (yv < 1 || yv > 9999) return uf_fail(UF_ERR_RANGE, UF_DATE_E_YEAR_OUT_OF_RANGE);
        *ord = uf_calc_to_ord(yv, (int)m, (int)d);
        return UF_OK;
    }
    if (yv < 1) return uf_fail(UF_ERR_INVALID, UF_DATE_E_BAD_ERA_YEAR);
    uf_calc_from_ord(era->first, &fy, &fm, &fd);
    gy = fy + yv - 1;
    if (m < 1 || m > 12 || d < 1 || d > uf_calc_dim(gy, (int)m)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    n = uf_calc_to_ord(gy, (int)m, (int)d);
    if (n < WAREKI_MIN_ORD) return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE);
    if (n < era->first || (era->last && n > era->last)) return uf_fail(UF_ERR_INVALID, UF_DATE_E_OUTSIDE_ERA);
    if (n > WAREKI_MAX_ORD) return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE);
    *ord = n;
    return UF_OK;
}

static int uf_text_parse_date_body(const char *text, uf_ymd *out)
{
    ustr s;
    int rc, wd;
    scanned sc;
    long n;
    if (!text || !out) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if ((rc = u_decode(text, &s)) != 0) return rc;
    norm(&s);
    trim(&s);
    wd = strip_weekday(&s);
    if (s.n == 0) { free(s.v); return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE); }
    if ((rc = squeeze_ws(&s)) != 0) { free(s.v); return rc; }
    rc = scan(&s, 1, &sc);
    free(s.v);
    if (rc) return rc;
    if ((rc = resolve_date(&sc, &n)) != 0) return rc;
    if (wd && uf_calc_iso_wd(n) != wd) return uf_fail(UF_ERR_INVALID, UF_DATES_TEXT_E_WEEKDAY_MISMATCH);
    return uf_calc_date_of(n, out);
}

int uf_text_parse_date(const char *text, uf_ymd *out)
{
    int rc = uf_text_parse_date_body(text, out);
    if (rc < 0) UF_LOOK(UF_DATES_TEXT_LOOK_TEXT_PARSE_DATE, "s", text);
    return rc;
}

/* ====================================================================== */
/* 書く                                                                   */
/* ====================================================================== */

static void put_era_year(sb *b, ll ey, int gan)
{
    if (gan && ey == 1) sb_s(b, "元");
    else sb_f(b, "%d", ey);
}

static int uf_text_format_date_body(uf_ymd d, const char *pattern, char *buf, size_t size)
{
    static const char *const TOK[] = {"yyyy", "dddd", "aaaa", "ddd", "ggg", "aaa", "yy", "mm", "dd", "gg", "ee",
                                      "m", "d", "g", "e", "E"};
    ustr p;
    sb b;
    size_t i;
    long n;
    int rc, wd;
    if (!pattern) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if ((rc = uf_calc_ord_of(d, &n)) != 0) return rc;
    if ((rc = u_decode(pattern, &p)) != 0) return rc;
    wd = uf_calc_iso_wd(n) - 1;
    memset(&b, 0, sizeof b);
    i = 0;
    while (i < p.n) {
        cp c = p.v[i];
        size_t t;
        int found = -1;
        if (c == '"') {
            size_t j;
            int closed = 0;
            for (j = i + 1; j < p.n; j++) if (p.v[j] == '"') { closed = 1; break; }
            if (!closed) { free(p.v); free(b.p); return uf_fail(UF_ERR_INVALID, UF_DATES_TEXT_E_UNCLOSED_QUOTE); }
            for (t = i + 1; t < j; t++) sb_cp(&b, p.v[t]);
            i = j + 1;
            continue;
        }
        for (t = 0; t < sizeof TOK / sizeof TOK[0]; t++) {
            size_t k, len = strlen(TOK[t]);
            int ok = i + len <= p.n;
            for (k = 0; ok && k < len; k++) if (p.v[i + k] != (cp)(unsigned char)TOK[t][k]) ok = 0;
            if (ok) { found = (int)t; break; }
        }
        if (found < 0) { sb_cp(&b, c); i++; continue; }
        i += strlen(TOK[found]);
        {
            const char *tk = TOK[found];
            if (strcmp(tk, "yyyy") == 0) sb_f(&b, "%04d", d.y);
            else if (strcmp(tk, "yy") == 0) sb_f(&b, "%02d", d.y % 100);
            else if (strcmp(tk, "m") == 0) sb_f(&b, "%d", d.m);
            else if (strcmp(tk, "mm") == 0) sb_f(&b, "%02d", d.m);
            else if (strcmp(tk, "d") == 0) sb_f(&b, "%d", d.d);
            else if (strcmp(tk, "dd") == 0) sb_f(&b, "%02d", d.d);
            else if (strcmp(tk, "dddd") == 0) sb_s(&b, uf_calc_wd_en[wd]);
            else if (strcmp(tk, "ddd") == 0) sb_s(&b, uf_calc_wd_en3[wd]);
            else if (strcmp(tk, "aaaa") == 0) { sb_s(&b, uf_calc_wd_kanji[wd]); sb_s(&b, "曜日"); }
            else if (strcmp(tk, "aaa") == 0) sb_s(&b, uf_calc_wd_kanji[wd]);
            else {
                const uf_calc_era_row *e;
                ll ey;
                if ((rc = uf_calc_era_row_of(n, &e, &ey)) != 0) { free(p.v); free(b.p); return rc; }
                if (strcmp(tk, "ggg") == 0) sb_s(&b, e->name);
                else if (strcmp(tk, "gg") == 0) sb_s(&b, e->one);
                else if (strcmp(tk, "g") == 0) sb_s(&b, e->letter);
                else if (strcmp(tk, "e") == 0) sb_f(&b, "%d", ey);
                else if (strcmp(tk, "ee") == 0) sb_f(&b, "%02d", ey);
                else put_era_year(&b, ey, 1);
            }
        }
    }
    free(p.v);
    return sb_finish(&b, buf, size);
}

int uf_text_format_date(uf_ymd d, const char *pattern, char *buf, size_t size)
{
    int rc = uf_text_format_date_body(d, pattern, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_TEXT_LOOK_TEXT_FORMAT_DATE, "ds", pattern);
    return rc;
}

static int uf_text_format_range_body(uf_ymd from, uf_ymd to, int style, char *buf, size_t size)
{
    long a, b;
    int rc;
    char left[128], right[128], t[300];
    if ((rc = uf_calc_ord_of(from, &a)) != 0) return rc;
    if ((rc = uf_calc_ord_of(to, &b)) != 0) return rc;
    if (style < 0 || style > 3) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    if (a > b) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_END_BEFORE_START);
    if (style == 0 || style == 1) {
        sprintf(left, "%d年%d月%d日", from.y, from.m, from.d);
        if (style == 1 && a == b) return uf_calc_put(buf, size, left);
        if (style == 0 || from.y != to.y) sprintf(right, "%d年%d月%d日", to.y, to.m, to.d);
        else if (from.m != to.m) sprintf(right, "%d月%d日", to.m, to.d);
        else sprintf(right, "%d日", to.d);
    } else {
        const uf_calc_era_row *ea, *eb;
        ll eya, eyb;
        char t1[32], t2[32];
        if ((rc = uf_calc_era_row_of(a, &ea, &eya)) != 0) return rc;
        if ((rc = uf_calc_era_row_of(b, &eb, &eyb)) != 0) return rc;
        if (eya == 1) strcpy(t1, "元"); else sprintf(t1, "%d", (int)eya);
        if (eyb == 1) strcpy(t2, "元"); else sprintf(t2, "%d", (int)eyb);
        sprintf(left, "%s%s年%d月%d日", ea->name, t1, from.m, from.d);
        if (style == 3 && a == b) return uf_calc_put(buf, size, left);
        if (style == 2 || ea != eb || eya != eyb) sprintf(right, "%s%s年%d月%d日", eb->name, t2, to.m, to.d);
        else if (from.m != to.m) sprintf(right, "%d月%d日", to.m, to.d);
        else sprintf(right, "%d日", to.d);
    }
    sprintf(t, "%s〜%s", left, right);
    return uf_calc_put(buf, size, t);
}

int uf_text_format_range(uf_ymd from, uf_ymd to, int style, char *buf, size_t size)
{
    int rc = uf_text_format_range_body(from, to, style, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_TEXT_LOOK_TEXT_FORMAT_RANGE, "ddi", (int)style);
    return rc;
}

/* ====================================================================== */
/* 年月                                                                   */
/* ====================================================================== */

static int uf_text_parse_year_month_body(const char *text, char *buf, size_t size)
{
    ustr s;
    scanned sc;
    int rc;
    char t[16];
    ll yv, m;
    if (!text) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if ((rc = u_decode(text, &s)) != 0) return rc;
    norm(&s);
    trim(&s);
    if ((rc = squeeze_ws(&s)) != 0) { free(s.v); return rc; }
    if (s.n > 1 && (s.v[s.n - 1] == L("分") || s.v[s.n - 1] == L("度"))) s.n--;
    if (s.n == 0) { free(s.v); return uf_fail(UF_ERR_PARSE, UF_DATES_TEXT_E_UNREADABLE); }
    rc = scan(&s, 0, &sc);
    free(s.v);
    if (rc) return rc;
    yv = sc.yv;
    m = sc.mv;
    if (m < 1 || m > 12) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_BAD_MONTH);
    if (sc.era == NULL) {
        if (yv < 1 || yv > 9999) return uf_fail(UF_ERR_RANGE, UF_DATE_E_YEAR_OUT_OF_RANGE);
        uf_calc_fmt_ym(yv, (int)m, t);
        return uf_calc_put(buf, size, t);
    }
    {
        ll fy, gy;
        int fm, fd;
        long first, last;
        if (yv < 1) return uf_fail(UF_ERR_INVALID, UF_DATE_E_BAD_ERA_YEAR);
        uf_calc_from_ord(sc.era->first, &fy, &fm, &fd);
        gy = fy + yv - 1;
        first = uf_calc_to_ord(gy, (int)m, 1);
        last = uf_calc_to_ord(gy, (int)m, uf_calc_dim(gy, (int)m));
        if (last < WAREKI_MIN_ORD) return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE);
        if (last < sc.era->first || (sc.era->last && first > sc.era->last)) return uf_fail(UF_ERR_INVALID, UF_DATE_E_OUTSIDE_ERA);
        if (first > WAREKI_MAX_ORD) return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE);
        uf_calc_fmt_ym(gy, (int)m, t);
        return uf_calc_put(buf, size, t);
    }
}

int uf_text_parse_year_month(const char *text, char *buf, size_t size)
{
    int rc = uf_text_parse_year_month_body(text, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_TEXT_LOOK_TEXT_PARSE_YEAR_MONTH, "s", text);
    return rc;
}

static int uf_text_format_year_month_body(const char *ym, int style, char *buf, size_t size)
{
    ll y, ey;
    int m, rc;
    long last;
    const uf_calc_era_row *e;
    char t[96], ys[16];
    if (!ym) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if ((rc = uf_calc_parse_ym(ym, &y, &m)) != 0) return rc;
    if (style == 0) {
        sprintf(t, "%d年%d月", (int)y, m);
        return uf_calc_put(buf, size, t);
    }
    if (style < 1 || style > 3) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    last = uf_calc_to_ord(y, m, uf_calc_dim(y, m));
    if ((rc = uf_calc_era_row_of(last, &e, &ey)) != 0) return rc;
    if (style == 1) {
        if (ey == 1) strcpy(ys, "元"); else sprintf(ys, "%d", (int)ey);
        sprintf(t, "%s%s年%d月", e->name, ys, m);
    } else if (style == 2) {
        sprintf(t, "%s%d.%d", e->letter, (int)ey, m);
    } else {
        sprintf(t, "%s%02d.%02d", e->letter, (int)ey, m);
    }
    return uf_calc_put(buf, size, t);
}

int uf_text_format_year_month(const char *ym, int style, char *buf, size_t size)
{
    int rc = uf_text_format_year_month_body(ym, style, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_TEXT_LOOK_TEXT_FORMAT_YEAR_MONTH, "si", ym, (int)style);
    return rc;
}
