/*
 * JP Hikari Kit データ移行の変換モジュール（C 版）  migrate  — 内部の部品と、項目の値の変換
 * 使い方は include/uf_migrate.h。手本は Python 版 python/hikarikit/migrate/（_core.py・value.py）。
 * 一括変換（convert）は uf_migrate_convert.c。
 */
#include "uf_migrate.h"

#include <stdlib.h>
#include <string.h>

#include "uf_text.h"
#include "uf_com_errors.h"
#include "uf_migrate_errors.h"
#include "uf_look.h"
#include "uf_migrate_look.h"

/* ======================================================================
 * エラーを受ける
 * ====================================================================== */

static const char *kind_name(int kind)
{
    switch (kind) {
    case UF_ERR_RANGE: return "RANGE";
    case UF_ERR_PARSE: return "PARSE";
    case UF_ERR_PROTOCOL: return "PROTOCOL";
    default: return "INVALID";
    }
}

int uf_mg_try(uf_ctx *c, uf_mg_fn fn, void *arg, uf_mg_caught *out)
{
    jmp_buf saved;
    uf_mark m = uf_ctx_mark(c);
    int kind;
    memcpy(&saved, &c->jb, sizeof saved);
    if (setjmp(c->jb) == 0) {
        fn(c, arg);
        memcpy(&c->jb, &saved, sizeof saved);
        if (out) { out->kind = 0; out->code = NULL; out->num = NULL; }
        return 0;
    }
    memcpy(&c->jb, &saved, sizeof saved);
    kind = c->pending.kind ? c->pending.kind : UF_ERR_INVALID;
    if (kind == UF_ERR_NOMEM) longjmp(c->jb, 1);
    uf_ctx_release(c, m);
    (void)uf_fail(kind, c->pending.code);   /* 場所つきで投げ直す uf_mg_at が番号を引き継ぐ */
    if (out) {
        out->kind = kind;
        out->num = c->pending.code;
        out->code = c->pending.where ? uf_sprintf(c, "!%s@%s", kind_name(kind), c->pending.where)
                                     : uf_sprintf(c, "!%s", kind_name(kind));
    }
    uf_err_free(&c->pending);
    c->pending.kind = 0;
    return kind;
}

void uf_mg_at(uf_ctx *c, int kind, const char *where)
{
    const char *code = uf_last_error_code();   /* 直前に uf_mg_try が受けたエラーの番号 */
    if (kind == UF_ERR_RANGE) uf_range_code(c, code);
    if (kind == UF_ERR_PARSE) code = UF_MIGRATE_E_CELL_UNREADABLE;     /* 場所つきで !INVALID になるので、自分の番号 */
    uf_invalid_code(c, code, where);
}

/* ======================================================================
 * 表・セル
 * ====================================================================== */

const char *uf_mg_cell(const uf_row *row, size_t col)
{
    return col >= 1 && col <= row->n ? row->cells[col - 1] : "";
}

size_t uf_mg_width(const uf_rows *t)
{
    size_t i, w = 0;
    for (i = 0; i < t->n; i++)
        if (t->rows[i].n > w) w = t->rows[i].n;
    return w;
}

void uf_mg_check_table(uf_ctx *c, const uf_rows *t)
{
    if (t->n > UF_MG_MAX_ROWS) uf_range_code(c, UF_MIGRATE_E_TOO_MANY_ROWS);
}

int uf_mg_need_col(uf_ctx *c, long long col)
{
    if (col < 1) uf_invalid_code(c, UF_MIGRATE_E_BAD_COLUMN_NUMBER, NULL);
    if (col > UF_MG_MAX_COLS) uf_range_code(c, UF_MIGRATE_E_COLUMN_TOO_LARGE);
    return (int)col;
}

uf_mg_drow *uf_mg_data_rows(uf_ctx *c, const uf_rows *t, int header, size_t *cnt)
{
    uf_mg_drow *out;
    size_t i, n = 0;
    uf_mg_check_table(c, t);
    out = (uf_mg_drow *)uf_alloc(c, (t->n + 1) * sizeof *out);
    for (i = 0; i < t->n; i++) {
        if (header && i == 0) continue;
        out[n].n = i + 1;
        out[n].row = &t->rows[i];
        n++;
    }
    *cnt = n;
    return out;
}

/* ======================================================================
 * 文字
 * ====================================================================== */

/* 前後の空白（半角空白・タブ・CR・LF・全角空白 U+3000）を取った範囲 */
static void strip_range(const char **ps, size_t *pn)
{
    const char *s = *ps;
    size_t n = *pn, a = 0, b = n;
    for (;;) {
        if (a < b && (s[a] == ' ' || s[a] == '\t' || s[a] == '\r' || s[a] == '\n')) a++;
        else if (b - a >= 3 && memcmp(s + a, "\xE3\x80\x80", 3) == 0) a += 3;
        else break;
    }
    for (;;) {
        if (b > a && (s[b - 1] == ' ' || s[b - 1] == '\t' || s[b - 1] == '\r' || s[b - 1] == '\n')) b--;
        else if (b - a >= 3 && memcmp(s + b - 3, "\xE3\x80\x80", 3) == 0) b -= 3;
        else break;
    }
    *ps = s + a;
    *pn = b - a;
}

const char *uf_mg_strip(uf_ctx *c, const char *s)
{
    const char *p = s;
    size_t n = strlen(s);
    strip_range(&p, &n);
    return uf_strndup(c, p, n);
}

int uf_mg_is_ws(const char *s)
{
    const char *p = s;
    size_t n = strlen(s);
    strip_range(&p, &n);
    return n == 0;
}

char *uf_mg_ascii_lower(uf_ctx *c, const char *s)
{
    char *r = uf_strdup(c, s);
    char *p;
    for (p = r; *p; p++)
        if (*p >= 'A' && *p <= 'Z') *p = (char)(*p + 32);
    return r;
}

const char *uf_mg_fold_key(uf_ctx *c, const char *s, int flags)
{
    if (flags & 2) s = uf_fullwidth_to_half(c, s);
    if (flags & 1) s = uf_mg_strip(c, s);
    if (flags & 4) s = uf_mg_ascii_lower(c, s);
    return s;
}

/* ======================================================================
 * オプション・列番号
 * ====================================================================== */

long long uf_mg_opt_int(uf_ctx *c, const uf_spec *sp, const char *name, long long lo, long long hi, long long def)
{
    uf_int_opt o;
    memset(&o, 0, sizeof o);
    o.has_lo = 1; o.lo = lo;
    o.has_hi = 1; o.hi = hi;
    o.has_def = 1; o.def = def;
    return uf_spec_int(c, sp, name, &o);
}

int *uf_mg_parse_cols(uf_ctx *c, const char *v, const char *where, size_t maxn, size_t *n)
{
    size_t parts = 1, i, k = 0;
    const char *p = v;
    int *out;
    for (; *p; p++)
        if (*p == ',') parts++;
    if (parts > maxn) uf_invalid_code(c, UF_MIGRATE_E_BAD_COLUMN_LIST, where);
    out = (int *)uf_alloc(c, (parts + 1) * sizeof *out);
    p = v;
    for (;;) {
        const char *e = strchr(p, ',');
        size_t len = e ? (size_t)(e - p) : strlen(p);
        int x = 0;
        size_t j;
        if (len == 0 || len > 4 || p[0] == '0') uf_invalid_code(c, UF_MIGRATE_E_BAD_COLUMN_LIST, where);
        for (j = 0; j < len; j++) {
            if (p[j] < '0' || p[j] > '9') uf_invalid_code(c, UF_MIGRATE_E_BAD_COLUMN_LIST, where);
            x = x * 10 + (p[j] - '0');
        }
        if (x < 1 || x > UF_MG_MAX_COLS) uf_invalid_code(c, UF_MIGRATE_E_BAD_COLUMN_LIST, where);
        for (i = 0; i < k; i++)
            if (out[i] == x) uf_invalid_code(c, UF_MIGRATE_E_BAD_COLUMN_LIST, where);
        out[k++] = x;
        if (!e) break;
        p = e + 1;
    }
    *n = k;
    return out;
}

int *uf_mg_opt_cols(uf_ctx *c, const uf_spec *sp, const char *name, size_t maxn, size_t *n)
{
    const char *v = uf_spec_get(sp, name);
    *n = 0;
    if (!v) return NULL;
    return uf_mg_parse_cols(c, v, name, maxn, n);
}

/* ======================================================================
 * 10 進数
 * ====================================================================== */

static int ends_with(const char *s, size_t n, const char *suf, size_t sn)
{
    return n >= sn && memcmp(s + n - sn, suf, sn) == 0;
}

static int starts_with(const char *s, size_t n, const char *pre, size_t pn)
{
    return n >= pn && memcmp(s, pre, pn) == 0;
}

/* 全角を半角にしたあと、− → -、￥ → ¥ にそろえる（一時メモリ） */
static char *prep_number(uf_ctx *c, const char *text)
{
    const char *f = uf_fullwidth_to_half(c, text);
    size_t n = strlen(f), i, o = 0;
    char *r = (char *)uf_alloc(c, n + 1);
    for (i = 0; i < n;) {
        if (n - i >= 3 && memcmp(f + i, "\xE2\x88\x92", 3) == 0) { r[o++] = '-'; i += 3; }      /* U+2212 − */
        else if (n - i >= 3 && memcmp(f + i, "\xEF\xBF\xA5", 3) == 0) { r[o++] = (char)0xC2; r[o++] = (char)0xA5; i += 3; }   /* U+FFE5 ￥ → U+00A5 ¥ */
        else r[o++] = f[i++];
    }
    r[o] = '\0';
    return r;
}

static int all_digits(const char *p, size_t n)
{
    size_t i;
    if (n == 0) return 0;
    for (i = 0; i < n; i++)
        if (p[i] < '0' || p[i] > '9') return 0;
    return 1;
}

uf_mg_dec uf_mg_read_number(uf_ctx *c, const char *text, int mode)
{
    const char *p = prep_number(c, text);
    size_t n = strlen(p);
    int neg = 0;
    const char *ip, *fp = "";
    size_t ipn, fpn = 0, nd;
    char *digits;
    uf_mg_dec d;
    strip_range(&p, &n);
    if (n >= 2 && p[0] == '(' && p[n - 1] == ')') {
        neg++;
        p++;
        n -= 2;
        strip_range(&p, &n);
    }
    if (starts_with(p, n, "\xE2\x96\xB3", 3) || starts_with(p, n, "\xE2\x96\xB2", 3)) {   /* △ ▲ */
        neg++;
        p += 3;
        n -= 3;
        strip_range(&p, &n);
    }
    if (n > 0 && (p[0] == '+' || p[0] == '-')) {
        if (p[0] == '-') neg++;
        p++;
        n--;
        strip_range(&p, &n);
    }
    if (starts_with(p, n, "\xC2\xA5", 2)) {   /* ¥ */
        p += 2;
        n -= 2;
        strip_range(&p, &n);
        if (n > 0 && (p[0] == '+' || p[0] == '-')) {
            if (p[0] == '-') neg++;
            p++;
            n--;
            strip_range(&p, &n);
        }
    }
    if (ends_with(p, n, "\xE5\x86\x86", 3)) {   /* 円 */
        n -= 3;
        strip_range(&p, &n);
    }
    if (n > 0 && p[n - 1] == '-') {
        neg++;
        n--;
        strip_range(&p, &n);
    }
    if (neg > 1 || n == 0) uf_parse_code(c, UF_MIGRATE_E_NUMBER_UNREADABLE, "数として読み取れません");
    {
        const char *dot = (const char *)memchr(p, '.', n);
        if (dot) {
            ipn = (size_t)(dot - p);
            fp = dot + 1;
            fpn = n - ipn - 1;
            if (!all_digits(fp, fpn)) uf_parse_code(c, UF_MIGRATE_E_NUMBER_UNREADABLE, "数として読み取れません");
        } else {
            ipn = n;
        }
        ip = p;
    }
    /* 3 桁区切り */
    {
        size_t i, groups = 0, gstart = 0;
        int has_comma = 0;
        for (i = 0; i < ipn; i++)
            if (ip[i] == ',') { has_comma = 1; break; }
        if (has_comma) {
            char *joined = (char *)uf_alloc(c, ipn + 1);
            size_t o = 0;
            for (i = 0; i <= ipn; i++) {
                if (i == ipn || ip[i] == ',') {
                    size_t glen = i - gstart;
                    if (groups == 0) {
                        if (glen < 1 || glen > 3) uf_parse_code(c, UF_MIGRATE_E_NUMBER_UNREADABLE, "数として読み取れません");
                    } else if (glen != 3) {
                        uf_parse_code(c, UF_MIGRATE_E_NUMBER_UNREADABLE, "数として読み取れません");
                    }
                    if (!all_digits(ip + gstart, glen)) uf_parse_code(c, UF_MIGRATE_E_NUMBER_UNREADABLE, "数として読み取れません");
                    memcpy(joined + o, ip + gstart, glen);
                    o += glen;
                    groups++;
                    gstart = i + 1;
                }
            }
            joined[o] = '\0';
            ip = joined;
            ipn = o;
        }
    }
    if (!all_digits(ip, ipn)) uf_parse_code(c, UF_MIGRATE_E_NUMBER_UNREADABLE, "数として読み取れません");
    while (ipn > 1 && ip[0] == '0') { ip++; ipn--; }   /* 先頭の 0 を落とす（全部 0 なら "0" が残る） */
    if (mode == 2) {
        while (fpn > 0 && fp[fpn - 1] == '0') fpn--;
    } else if (mode == 1) {
        size_t i;
        for (i = 0; i < fpn; i++)
            if (fp[i] != '0') uf_invalid_code(c, UF_MIGRATE_E_NOT_WHOLE_NUMBER, NULL);
        fpn = 0;
    }
    nd = (ipn == 1 && ip[0] == '0') ? 0 : ipn;
    if (nd + fpn > UF_MG_MAX_DIGITS) uf_range_code(c, UF_MIGRATE_E_NUMBER_TOO_LONG);
    digits = (char *)uf_alloc(c, ipn + fpn + 1);
    memcpy(digits, ip, ipn);
    memcpy(digits + ipn, fp, fpn);
    d.v = uf_big_from_digits(c, digits, ipn + fpn);
    if (neg && uf_big_sign(d.v) != 0) d.v = uf_big_neg(c, d.v);
    d.s = (int)fpn;
    return d;
}

typedef struct { const char *text; int mode; uf_mg_dec *out; } rd_arg;

static void try_read_number_fn(uf_ctx *c, void *arg)
{
    rd_arg *a = (rd_arg *)arg;
    *a->out = uf_mg_read_number(c, a->text, a->mode);
}

int uf_mg_try_read_number(uf_ctx *c, const char *text, int mode, uf_mg_dec *out, uf_mg_caught *caught)
{
    rd_arg a;
    a.text = text;
    a.mode = mode;
    a.out = out;
    return uf_mg_try(c, try_read_number_fn, &a, caught);
}

char *uf_mg_fmt_dec(uf_ctx *c, const uf_big *v, int scale)
{
    return uf_format_decimal_big(c, v, scale, 0);
}

uf_big *uf_mg_rescale(uf_ctx *c, const uf_big *v, int s, int to, int mode)
{
    if (to >= s) return uf_big_mul(c, v, uf_big_pow10(c, (unsigned)(to - s)));
    return uf_big_round_div(c, v, uf_big_pow10(c, (unsigned)(s - to)), mode);
}

size_t uf_mg_ndigits(uf_ctx *c, const uf_big *v)
{
    return strlen(uf_big_to_str(c, uf_big_abs(c, v)));
}

int uf_mg_dec_cmp(uf_ctx *c, uf_mg_dec a, uf_mg_dec b)
{
    int s = a.s > b.s ? a.s : b.s;
    uf_big *x = uf_big_mul(c, a.v, uf_big_pow10(c, (unsigned)(s - a.s)));
    uf_big *y = uf_big_mul(c, b.v, uf_big_pow10(c, (unsigned)(s - b.s)));
    return uf_big_cmp(x, y);
}

uf_big *uf_mg_sum_scaled(uf_ctx *c, const uf_mg_dec *vals, size_t n, int check, int *scale)
{
    int sc = 0;
    size_t i;
    uf_big *total;
    for (i = 0; i < n; i++)
        if (vals[i].s > sc) sc = vals[i].s;
    if (sc > UF_MG_MAX_SCALE_SUM) uf_range_code(c, UF_MIGRATE_E_SCALE_TOO_LARGE);
    total = uf_big_from_ll(c, 0);
    for (i = 0; i < n; i++)
        total = uf_big_add(c, total, uf_big_mul(c, vals[i].v, uf_big_pow10(c, (unsigned)(sc - vals[i].s))));
    if (check && !uf_big_fits_ll(total)) uf_range_code(c, UF_MIGRATE_E_SUM_OUT_OF_RANGE);
    *scale = sc;
    return total;
}

/* ======================================================================
 * 空・真偽のゆれ
 * ====================================================================== */

static const char *const BLANK_TOKENS[] = {"", "null", "nil", "n/a", "-", "--", "\\n", NULL};
static const char *const TRUE_TOKENS[] = {"1", "y", "yes", "true", "t", "on", "有", "有り", "あり", "○", "〇", "◯", "◎", "はい", "要", "真", NULL};
static const char *const FALSE_TOKENS[] = {"0", "n", "no", "false", "f", "off", "無", "無し", "なし", "×", "✕", "いいえ", "不要", "偽", NULL};

static int in_tokens(const char *const *list, const char *t)
{
    for (; *list; list++)
        if (strcmp(*list, t) == 0) return 1;
    return 0;
}

static const char *tok(uf_ctx *c, const char *s)
{
    return uf_mg_ascii_lower(c, uf_mg_strip(c, uf_fullwidth_to_half(c, s)));
}

int uf_mg_is_blank(uf_ctx *c, const char *text)
{
    uf_mark m = uf_ctx_mark(c);
    int r = in_tokens(BLANK_TOKENS, tok(c, text));
    uf_ctx_release(c, m);
    return r;
}

int uf_mg_parse_bool(uf_ctx *c, const char *text)
{
    uf_mark m = uf_ctx_mark(c);
    const char *t = tok(c, text);
    int r;
    if (in_tokens(BLANK_TOKENS, t)) r = -1;
    else if (in_tokens(TRUE_TOKENS, t)) r = 1;
    else if (in_tokens(FALSE_TOKENS, t)) r = 0;
    else uf_invalid_code(c, UF_MIGRATE_E_BAD_BOOL, NULL);
    uf_ctx_release(c, m);
    return r;
}

/* ======================================================================
 * 長さ・文字
 * ====================================================================== */

int uf_mg_char_len(uf_ctx *c, unsigned cp, int unit)
{
    if (unit == 0) return 1;
    if (unit == 2) return cp < 0x80 ? 1 : cp < 0x800 ? 2 : cp < 0x10000 ? 3 : 4;
    if (!uf_cp932_is_char((int)cp)) uf_invalid_code(c, UF_MIGRATE_E_CHAR_NOT_CP932, NULL);
    return (cp <= 0x7F || (cp >= 0xFF61 && cp <= 0xFF9F)) ? 1 : 2;
}

size_t uf_mg_text_length(uf_ctx *c, const char *s, int unit)
{
    size_t n = 0;
    const char *p = s;
    while (*p) n += (size_t)uf_mg_char_len(c, uf_utf8_next(&p), unit);
    return n;
}

/* ======================================================================
 * 項目の値の変換（migrate.value.*）。throwing 形式の部品は convert からも使う
 * ====================================================================== */

void uf_mgv_need_mode4(uf_ctx *c, long long m)
{
    if (m < 0 || m > 3) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
}

char *uf_mgv_parse_number(uf_ctx *c, const char *t, int mode)
{
    uf_mg_dec d;
    if (mode < 0 || mode > 2) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
    d = uf_mg_read_number(c, t, mode);
    return uf_mg_fmt_dec(c, d.v, d.s);
}

char *uf_mgv_set_scale(uf_ctx *c, const char *t, int scale, int mode)
{
    uf_mg_dec d;
    uf_big *r;
    if (scale < 0 || scale > 18) uf_invalid_code(c, UF_MIGRATE_E_BAD_ARGUMENT, NULL);
    uf_mgv_need_mode4(c, mode);
    d = uf_mg_read_number(c, t, 0);
    r = uf_mg_rescale(c, d.v, d.s, scale, mode);
    if (uf_mg_ndigits(c, r) > UF_MG_MAX_DIGITS) uf_range_code(c, UF_MIGRATE_E_NUMBER_TOO_LONG);
    return uf_mg_fmt_dec(c, r, scale);
}

char *uf_mgv_fit_decimal(uf_ctx *c, const char *t, int prec, int scale, int mode)
{
    uf_mg_dec d;
    uf_big *r, *ip;
    size_t n;
    if (prec < 1 || prec > UF_MG_MAX_DIGITS || scale < 0 || scale > prec) uf_invalid_code(c, UF_MIGRATE_E_BAD_ARGUMENT, NULL);
    uf_mgv_need_mode4(c, mode);
    d = uf_mg_read_number(c, t, 0);
    r = uf_mg_rescale(c, d.v, d.s, scale, mode);
    ip = uf_big_div_trunc(c, uf_big_abs(c, r), uf_big_pow10(c, (unsigned)scale));
    n = uf_big_sign(ip) != 0 ? strlen(uf_big_to_str(c, ip)) : 0;
    if (n > (size_t)(prec - scale)) uf_range_code(c, UF_MIGRATE_E_DECIMAL_OVERFLOW);
    return uf_mg_fmt_dec(c, r, scale);
}

char *uf_mgv_fit_int(uf_ctx *c, const char *t, int bits, int is_signed)
{
    uf_mg_dec d;
    uf_big *lo, *hi, *p;
    if (bits != 8 && bits != 16 && bits != 32 && bits != 64) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
    d = uf_mg_read_number(c, t, 1);
    if (is_signed) {
        p = uf_big_from_ull(c, 1ULL << (bits - 1));
        hi = uf_big_sub(c, p, uf_big_from_ll(c, 1));
        lo = uf_big_neg(c, p);
    } else {
        p = uf_big_from_ull(c, 1ULL << (bits - 1));
        p = uf_big_add(c, p, p);
        hi = uf_big_sub(c, p, uf_big_from_ll(c, 1));
        lo = uf_big_from_ll(c, 0);
    }
    if (uf_big_cmp(d.v, lo) < 0 || uf_big_cmp(d.v, hi) > 0) uf_range_code(c, UF_MIGRATE_E_INT_OVERFLOW);
    return uf_big_to_str(c, d.v);
}

int uf_mgv_length(uf_ctx *c, const char *t, int unit)
{
    size_t n;
    if (unit < 0 || unit > 2) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
    n = uf_mg_text_length(c, t, unit);
    return (int)n;
}

char *uf_mgv_fit_text(uf_ctx *c, const char *t, int mx, int unit, int mode)
{
    unsigned *cps;
    size_t n, i, k = 0;
    long long total = 0;
    int *lens;
    if (mx < 1) uf_invalid_code(c, UF_MIGRATE_E_BAD_ARGUMENT, NULL);
    if (mx > UF_MG_MAX_LEN) uf_range_code(c, UF_MIGRATE_E_VALUE_TOO_LARGE);
    if (unit < 0 || unit > 2 || (mode != 0 && mode != 1)) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
    n = uf_utf8_decode(c, t, &cps);
    lens = (int *)uf_alloc(c, (n + 1) * sizeof *lens);
    for (i = 0; i < n; i++) lens[i] = uf_mg_char_len(c, cps[i], unit);   /* 表せない文字は、長さの判定より先に !INVALID */
    while (k < n && total + lens[k] <= mx) {
        total += lens[k];
        k++;
    }
    if (k < n && mode == 1) uf_range_code(c, UF_MIGRATE_E_TEXT_TOO_LONG);
    return uf_utf8_encode(c, cps, k);
}

char *uf_mgv_pad(uf_ctx *c, const char *t, int w, const char *fill, int side)
{
    size_t n, i, fl, tl;
    char *r, *p;
    if (w < 0) uf_invalid_code(c, UF_MIGRATE_E_BAD_ARGUMENT, NULL);
    if (w > UF_MG_MAX_LEN) uf_range_code(c, UF_MIGRATE_E_VALUE_TOO_LARGE);
    if (uf_utf8_len(fill) != 1 || (side != 0 && side != 1)) uf_invalid_code(c, UF_MIGRATE_E_BAD_ARGUMENT, NULL);
    n = uf_utf8_len(t);
    if (n >= (size_t)w) return uf_strdup(c, t);
    fl = strlen(fill);
    tl = strlen(t);
    r = (char *)uf_alloc(c, tl + fl * ((size_t)w - n) + 1);
    p = r;
    if (side == 1) { memcpy(p, t, tl); p += tl; }
    for (i = 0; i < (size_t)w - n; i++) { memcpy(p, fill, fl); p += fl; }
    if (side == 0) { memcpy(p, t, tl); p += tl; }
    *p = '\0';
    return r;
}

char *uf_mgv_substr(uf_ctx *c, const char *t, int start, int len)
{
    const char *p = t, *q;
    long long i;
    if (start < 1 || len < 0) uf_invalid_code(c, UF_MIGRATE_E_BAD_ARGUMENT, NULL);
    if (start > UF_MG_MAX_LEN || len > UF_MG_MAX_LEN) uf_range_code(c, UF_MIGRATE_E_VALUE_TOO_LARGE);
    for (i = 0; i < start - 1 && *p; i++) (void)uf_utf8_next(&p);
    q = p;
    for (i = 0; i < len && *q; i++) (void)uf_utf8_next(&q);
    return uf_strndup(c, p, (size_t)(q - p));
}

char *uf_mgv_split_part(uf_ctx *c, const char *t, const char *delim, int idx)
{
    const char *start = t, *e;
    size_t dl;
    int k;
    if (delim[0] == '\0' || idx < 1) uf_invalid_code(c, UF_MIGRATE_E_BAD_ARGUMENT, NULL);
    if (idx > UF_MG_MAX_LEN) uf_range_code(c, UF_MIGRATE_E_VALUE_TOO_LARGE);
    dl = strlen(delim);
    for (k = 1; k < idx; k++) {
        const char *q = strstr(start, delim);
        if (!q) return uf_strdup(c, "");
        start = q + dl;
    }
    e = strstr(start, delim);
    return e ? uf_strndup(c, start, (size_t)(e - start)) : uf_strdup(c, start);
}

/* ---- 公開関数 ---- */

int uf_migrate_value_is_blank(uf_err *err, const char *t, int *out)
{
    UF_BEGIN(c, err);
    *out = uf_mg_is_blank(&c, t);
    return UF_END(c, err);
}

static int uf_migrate_value_parse_bool_body(uf_err *err, const char *t, int *out)
{
    UF_BEGIN(c, err);
    *out = uf_mg_parse_bool(&c, t);
    return UF_END(c, err);
}

int uf_migrate_value_parse_bool(uf_err *err, const char *t, int *out)
{
    int rc = uf_migrate_value_parse_bool_body(err, t, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_VALUE_PARSE_BOOL, "s", t);
    return rc;
}

static int uf_migrate_value_parse_number_body(uf_err *err, const char *t, int mode, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, uf_mgv_parse_number(&c, t, mode));
    return UF_END(c, err);
}

int uf_migrate_value_parse_number(uf_err *err, const char *t, int mode, char **out)
{
    int rc = uf_migrate_value_parse_number_body(err, t, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_VALUE_PARSE_NUMBER, "si", t, (int)mode);
    return rc;
}

static int uf_migrate_value_set_scale_body(uf_err *err, const char *t, int scale, int mode, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, uf_mgv_set_scale(&c, t, scale, mode));
    return UF_END(c, err);
}

int uf_migrate_value_set_scale(uf_err *err, const char *t, int scale, int mode, char **out)
{
    int rc = uf_migrate_value_set_scale_body(err, t, scale, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_VALUE_SET_SCALE, "sii", t, (int)scale, (int)mode);
    return rc;
}

static int uf_migrate_value_fit_decimal_body(uf_err *err, const char *t, int prec, int scale, int mode, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, uf_mgv_fit_decimal(&c, t, prec, scale, mode));
    return UF_END(c, err);
}

int uf_migrate_value_fit_decimal(uf_err *err, const char *t, int prec, int scale, int mode, char **out)
{
    int rc = uf_migrate_value_fit_decimal_body(err, t, prec, scale, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_VALUE_FIT_DECIMAL, "siii", t, (int)prec, (int)scale, (int)mode);
    return rc;
}

static int uf_migrate_value_fit_int_body(uf_err *err, const char *t, int bits, int is_signed, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, uf_mgv_fit_int(&c, t, bits, is_signed));
    return UF_END(c, err);
}

int uf_migrate_value_fit_int(uf_err *err, const char *t, int bits, int is_signed, char **out)
{
    int rc = uf_migrate_value_fit_int_body(err, t, bits, is_signed, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_VALUE_FIT_INT, "siB", t, (int)bits, (int)is_signed);
    return rc;
}

static int uf_migrate_value_length_body(uf_err *err, const char *t, int unit, int *out)
{
    UF_BEGIN(c, err);
    *out = 0;
    *out = uf_mgv_length(&c, t, unit);
    return UF_END(c, err);
}

int uf_migrate_value_length(uf_err *err, const char *t, int unit, int *out)
{
    int rc = uf_migrate_value_length_body(err, t, unit, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_VALUE_LENGTH, "si", t, (int)unit);
    return rc;
}

static int uf_migrate_value_fit_text_body(uf_err *err, const char *t, int mx, int unit, int mode, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, uf_mgv_fit_text(&c, t, mx, unit, mode));
    return UF_END(c, err);
}

int uf_migrate_value_fit_text(uf_err *err, const char *t, int mx, int unit, int mode, char **out)
{
    int rc = uf_migrate_value_fit_text_body(err, t, mx, unit, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_VALUE_FIT_TEXT, "siii", t, (int)mx, (int)unit, (int)mode);
    return rc;
}

static int uf_migrate_value_pad_body(uf_err *err, const char *t, int w, const char *fill, int side, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, uf_mgv_pad(&c, t, w, fill, side));
    return UF_END(c, err);
}

int uf_migrate_value_pad(uf_err *err, const char *t, int w, const char *fill, int side, char **out)
{
    int rc = uf_migrate_value_pad_body(err, t, w, fill, side, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_VALUE_PAD, "sisi", t, (int)w, fill, (int)side);
    return rc;
}

static int uf_migrate_value_substr_body(uf_err *err, const char *t, int start, int len, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, uf_mgv_substr(&c, t, start, len));
    return UF_END(c, err);
}

int uf_migrate_value_substr(uf_err *err, const char *t, int start, int len, char **out)
{
    int rc = uf_migrate_value_substr_body(err, t, start, len, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_VALUE_SUBSTR, "sii", t, (int)start, (int)len);
    return rc;
}

static int uf_migrate_value_split_part_body(uf_err *err, const char *t, const char *delim, int idx, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, uf_mgv_split_part(&c, t, delim, idx));
    return UF_END(c, err);
}

int uf_migrate_value_split_part(uf_err *err, const char *t, const char *delim, int idx, char **out)
{
    int rc = uf_migrate_value_split_part_body(err, t, delim, idx, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_VALUE_SPLIT_PART, "ssi", t, delim, (int)idx);
    return rc;
}
