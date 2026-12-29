/*
 * JP Hikari Kit データ移行の変換モジュール（C 版）  migrate  — 変換の種類・定義の表による一括変換・桁あふれの検出
 * 使い方は include/uf_migrate.h。手本は Python 版 python/hikarikit/migrate/convert.py。
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "uf_dates_text.h"
#include "uf_date.h"
#include "uf_lists.h"
#include "uf_migrate.h"
#include "uf_nayose.h"
#include "uf_number.h"
#include "uf_text.h"
#include "uf_migrate_errors.h"
#include "uf_look.h"
#include "uf_migrate_look.h"

/* 既存のモジュール（text・nayose・number）の失敗は、すべて !INVALID にする（Python 版の lib()） */
#define LIB(c, rc) do { if ((rc) < 0) uf_invalid_code((c), uf_last_error_code(), NULL); } while (0)

/* ======================================================================
 * 変換の種類
 * ====================================================================== */

enum {
    K_COPY, K_TRIM, K_CONST, K_DEFAULT, K_BLANK, K_UPPER, K_LOWER, K_SUBSTR, K_SPLIT, K_PAD, K_REPLACE, K_DIGITS, K_FIT,
    K_BOOL, K_NUMBER, K_SCALE, K_DECIMAL, K_INT, K_DATE, K_WAREKI, K_DATE_FORMAT, K_YEAR_MONTH, K_WAREKI_FORMAT,
    K_HANKAKU, K_ZENKAKU, K_HIRA2KATA, K_KATA2HIRA, K_NAYOSE_TEXT, K_NAYOSE_COMPANY, K_NAYOSE_PERSON, K_NAYOSE_KANA,
    K_NAYOSE_ADDRESS, K_KANJI, K_PHONE, K_POSTAL, K_CP932_SAFE, K_CODE_NORMALIZE, K_CONCAT
};

/* 引数の仕様。t: 'i' 整数（lo〜hi。has_def なら既定 def）・'S' 文字列（空を許す）・'N' 文字列（空は不可）・'e' 候補から選ぶ */
typedef struct pspec {
    char t;
    int lo, hi, def, has_def;
    const char *defs;
    const char *const *cands;
} pspec;

typedef struct pv { long long i; const char *s; } pv;

typedef struct kind_def {
    const char *name;
    int id;
    int nspec;
    pspec spec[3];
    int blank;        /* 読み取りの種類か（空のゆれなら "" を返す） */
} kind_def;

static const char *const C_SIDE[] = {"L", "R", NULL};
static const char *const C_UNIT[] = {"chars", "cp932", "utf8", NULL};
static const char *const C_FITMODE[] = {"cut", "error", NULL};
static const char *const C_BITS[] = {"8", "16", "32", "64", NULL};
static const char *const C_SIGNED[] = {"0", "1", NULL};

#define PI(lo, hi) {'i', lo, hi, 0, 0, NULL, NULL}
#define PID(lo, hi, d) {'i', lo, hi, d, 1, NULL, NULL}
#define PS_REQ {'S', 0, 0, 0, 0, NULL, NULL}
#define PS_DEF(d) {'S', 0, 0, 0, 1, d, NULL}
#define PSN_REQ {'N', 0, 0, 0, 0, NULL, NULL}
#define PE(cands, d) {'e', 0, 0, 0, 1, d, cands}
#define NOSPEC {0, 0, 0, 0, 0, NULL, NULL}

#define ML UF_MG_MAX_LEN

static const kind_def KINDS[] = {
    {"copy", K_COPY, 0, {NOSPEC, NOSPEC, NOSPEC}, 0},
    {"trim", K_TRIM, 0, {NOSPEC, NOSPEC, NOSPEC}, 0},
    {"const", K_CONST, 1, {PS_REQ, NOSPEC, NOSPEC}, 0},
    {"default", K_DEFAULT, 1, {PS_REQ, NOSPEC, NOSPEC}, 0},
    {"blank", K_BLANK, 0, {NOSPEC, NOSPEC, NOSPEC}, 0},
    {"upper", K_UPPER, 0, {NOSPEC, NOSPEC, NOSPEC}, 0},
    {"lower", K_LOWER, 0, {NOSPEC, NOSPEC, NOSPEC}, 0},
    {"substr", K_SUBSTR, 2, {PI(1, ML), PI(0, ML), NOSPEC}, 0},
    {"split", K_SPLIT, 2, {PSN_REQ, PI(1, ML), NOSPEC}, 0},
    {"pad", K_PAD, 3, {PI(0, ML), PS_DEF("0"), PE(C_SIDE, "L")}, 0},
    {"replace", K_REPLACE, 2, {PSN_REQ, PS_REQ, NOSPEC}, 0},
    {"digits", K_DIGITS, 0, {NOSPEC, NOSPEC, NOSPEC}, 0},
    {"fit", K_FIT, 3, {PI(1, ML), PE(C_UNIT, "chars"), PE(C_FITMODE, "cut")}, 0},
    {"bool", K_BOOL, 2, {PS_DEF("true"), PS_DEF("false"), NOSPEC}, 1},
    {"number", K_NUMBER, 1, {PID(0, 2, 0), NOSPEC, NOSPEC}, 1},
    {"scale", K_SCALE, 2, {PI(0, 18), PID(0, 3, 1), NOSPEC}, 1},
    {"decimal", K_DECIMAL, 3, {PI(1, 38), PI(0, 38), PID(0, 3, 1)}, 1},
    {"int", K_INT, 2, {PE(C_BITS, "64"), PE(C_SIGNED, "1"), NOSPEC}, 1},
    {"date", K_DATE, 0, {NOSPEC, NOSPEC, NOSPEC}, 1},
    {"wareki", K_WAREKI, 0, {NOSPEC, NOSPEC, NOSPEC}, 1},
    {"date_format", K_DATE_FORMAT, 1, {PSN_REQ, NOSPEC, NOSPEC}, 1},
    {"year_month", K_YEAR_MONTH, 0, {NOSPEC, NOSPEC, NOSPEC}, 1},
    {"wareki_format", K_WAREKI_FORMAT, 1, {PID(0, 3, 0), NOSPEC, NOSPEC}, 1},
    {"hankaku", K_HANKAKU, 1, {PID(0, 15, 15), NOSPEC, NOSPEC}, 0},
    {"zenkaku", K_ZENKAKU, 1, {PID(0, 15, 15), NOSPEC, NOSPEC}, 0},
    {"hira2kata", K_HIRA2KATA, 0, {NOSPEC, NOSPEC, NOSPEC}, 0},
    {"kata2hira", K_KATA2HIRA, 0, {NOSPEC, NOSPEC, NOSPEC}, 0},
    {"nayose_text", K_NAYOSE_TEXT, 1, {PID(0, 255, 63), NOSPEC, NOSPEC}, 0},
    {"nayose_company", K_NAYOSE_COMPANY, 2, {PID(0, 255, 63), PID(0, 2, 0), NOSPEC}, 0},
    {"nayose_person", K_NAYOSE_PERSON, 1, {PID(0, 255, 63), NOSPEC, NOSPEC}, 0},
    {"nayose_kana", K_NAYOSE_KANA, 1, {PID(0, 255, 63), NOSPEC, NOSPEC}, 0},
    {"nayose_address", K_NAYOSE_ADDRESS, 1, {PID(0, 255, 63), NOSPEC, NOSPEC}, 0},
    {"kanji", K_KANJI, 0, {NOSPEC, NOSPEC, NOSPEC}, 0},
    {"phone", K_PHONE, 0, {NOSPEC, NOSPEC, NOSPEC}, 1},
    {"postal", K_POSTAL, 0, {NOSPEC, NOSPEC, NOSPEC}, 1},
    {"cp932_safe", K_CP932_SAFE, 0, {NOSPEC, NOSPEC, NOSPEC}, 0},
    {"code_normalize", K_CODE_NORMALIZE, 0, {NOSPEC, NOSPEC, NOSPEC}, 0},
    {"concat", K_CONCAT, 1, {PS_DEF(""), NOSPEC, NOSPEC}, 0},
};
#define NKINDS (sizeof KINDS / sizeof KINDS[0])

static const kind_def *find_kind(const char *name)
{
    size_t i;
    for (i = 0; i < NKINDS; i++)
        if (strcmp(KINDS[i].name, name) == 0) return &KINDS[i];
    return NULL;
}

/* 引数の並びを検査して、既定値を補う。誤りなら 0（呼ぶ側が !INVALID にする）。out は nspec 個以上 */
static int norm_params_rc(const kind_def *kd, char *const *params, size_t np, pv *out)
{
    int i;
    if (np > (size_t)kd->nspec) return 0;
    for (i = 0; i < kd->nspec; i++) {
        const pspec *sp = &kd->spec[i];
        if ((size_t)i < np) {
            const char *p = params[i];
            if (sp->t == 'i') {
                size_t n = strlen(p), j;
                long long v = 0;
                if (n == 0 || n > 9) return 0;
                for (j = 0; j < n; j++) {
                    if (p[j] < '0' || p[j] > '9') return 0;
                    v = v * 10 + (p[j] - '0');
                }
                if (v < sp->lo || v > sp->hi) return 0;
                out[i].i = v;
                out[i].s = NULL;
            } else if (sp->t == 'e') {
                const char *const *cd;
                int ok = 0;
                for (cd = sp->cands; *cd; cd++)
                    if (strcmp(*cd, p) == 0) { ok = 1; break; }
                if (!ok) return 0;
                out[i].i = 0;
                out[i].s = p;
            } else {
                if (p[0] == '\0' && sp->t == 'N') return 0;
                out[i].i = 0;
                out[i].s = p;
            }
        } else {
            if (!sp->has_def) return 0;
            if (sp->t == 'i') { out[i].i = sp->def; out[i].s = NULL; }
            else { out[i].i = 0; out[i].s = sp->defs; }
        }
    }
    if (kd->id == K_DECIMAL && out[1].i > out[0].i) return 0;
    return 1;
}

static void norm_params(uf_ctx *c, const kind_def *kd, char *const *params, size_t np, pv *out)
{
    if (!norm_params_rc(kd, params, np, out)) uf_invalid_code(c, UF_MIGRATE_E_BAD_PARAM, NULL);
}

static int cand_index(const char *const *cands, const char *s)
{
    int i;
    for (i = 0; cands[i] && strcmp(cands[i], s) != 0; i++) {}   /* s は norm_params で候補と照合済み */
    return i;
}

static uf_ymd parse_date(uf_ctx *c, const char *t)
{
    uf_ymd d;
    uf_chk(c, uf_text_parse_date(uf_mg_strip(c, t), &d));
    return d;
}

static char *replace_all(uf_ctx *c, const char *t, const char *a, const char *b)
{
    uf_sb sb;
    size_t al = strlen(a);
    const char *p = t, *q;
    uf_sb_init(c, &sb);
    while ((q = strstr(p, a)) != NULL) {
        uf_sb_putn(c, &sb, p, (size_t)(q - p));
        uf_sb_put(c, &sb, b);
        p = q + al;
    }
    uf_sb_put(c, &sb, p);
    return (char *)uf_sb_str(c, &sb);
}

static char *lib_buf(uf_ctx *c, size_t n)
{
    return (char *)uf_alloc(c, n);
}

/* 種類 id の変換を行う（答えは一時メモリ） */
static const char *run_kind(uf_ctx *c, int id, const char *t, const pv *p)
{
    size_t tl = strlen(t);
    switch (id) {
    case K_COPY: return t;
    case K_TRIM: return uf_mg_strip(c, t);
    case K_CONST: return p[0].s;
    case K_DEFAULT: return uf_mg_is_blank(c, t) ? p[0].s : t;
    case K_BLANK: return uf_mg_is_blank(c, t) ? "" : t;
    case K_UPPER: {
        char *r = uf_strdup(c, t), *q;
        for (q = r; *q; q++)
            if (*q >= 'a' && *q <= 'z') *q = (char)(*q - 32);
        return r; }
    case K_LOWER: return uf_mg_ascii_lower(c, t);
    case K_SUBSTR: return uf_mgv_substr(c, t, (int)p[0].i, (int)p[1].i);
    case K_SPLIT: return uf_mgv_split_part(c, t, p[0].s, (int)p[1].i);
    case K_PAD: return uf_mgv_pad(c, t, (int)p[0].i, p[1].s, p[2].s[0] == 'L' ? 0 : 1);
    case K_REPLACE: return replace_all(c, t, p[0].s, p[1].s);
    case K_DIGITS: {
        const char *f = uf_fullwidth_to_half(c, t);
        char *r = lib_buf(c, strlen(f) + 1), *o = r;
        for (; *f; f++)
            if (*f >= '0' && *f <= '9') *o++ = *f;
        *o = '\0';
        return r; }
    case K_FIT: return uf_mgv_fit_text(c, t, (int)p[0].i, cand_index(C_UNIT, p[1].s), cand_index(C_FITMODE, p[2].s));
    case K_BOOL: return uf_mg_parse_bool(c, t) == 1 ? p[0].s : p[1].s;
    case K_NUMBER: return uf_mgv_parse_number(c, t, (int)p[0].i);
    case K_SCALE: return uf_mgv_set_scale(c, t, (int)p[0].i, (int)p[1].i);
    case K_DECIMAL: return uf_mgv_fit_decimal(c, t, (int)p[0].i, (int)p[1].i, (int)p[2].i);
    case K_INT: return uf_mgv_fit_int(c, t, atoi(p[0].s), p[1].s[0] == '1');
    case K_DATE: {
        uf_ymd d = parse_date(c, t);
        return uf_sprintf(c, "%04d-%02d-%02d", d.y, d.m, d.d); }
    case K_WAREKI: {
        int y, m, d;
        uf_chk(c, uf_wareki_parse(uf_mg_strip(c, t), &y, &m, &d));
        return uf_sprintf(c, "%04d-%02d-%02d", y, m, d); }
    case K_DATE_FORMAT: {
        uf_ymd d = parse_date(c, t);
        size_t cap = strlen(p[0].s) * 16 + 64;
        char *buf = lib_buf(c, cap);
        uf_chk(c, uf_text_format_date(d, p[0].s, buf, cap));
        return buf; }
    case K_YEAR_MONTH: {
        char *buf = lib_buf(c, 16);
        uf_chk(c, uf_text_parse_year_month(uf_mg_strip(c, t), buf, 16));
        return buf; }
    case K_WAREKI_FORMAT: {
        uf_ymd d = parse_date(c, t);
        char *buf = lib_buf(c, 64);
        uf_chk(c, uf_wareki_format(d.y, d.m, d.d, (int)p[0].i, buf, 64));
        return buf; }
    case K_HANKAKU: {
        size_t cap = tl * 3 + 16;
        char *buf = lib_buf(c, cap);
        LIB(c, uf_to_hankaku(t, (int)p[0].i, buf, cap));
        return buf; }
    case K_ZENKAKU: {
        size_t cap = tl * 3 + 16;
        char *buf = lib_buf(c, cap);
        LIB(c, uf_to_zenkaku(t, (int)p[0].i, buf, cap));
        return buf; }
    case K_HIRA2KATA: {
        size_t cap = tl * 3 + 16;
        char *buf = lib_buf(c, cap);
        LIB(c, uf_hiragana_to_katakana(t, buf, cap));
        return buf; }
    case K_KATA2HIRA: {
        size_t cap = tl * 3 + 16;
        char *buf = lib_buf(c, cap);
        LIB(c, uf_katakana_to_hiragana(t, buf, cap));
        return buf; }
    case K_NAYOSE_TEXT: {
        size_t cap = tl * 8 + 16;
        char *buf = lib_buf(c, cap);
        LIB(c, uf_nayose_normalize_text(t, (int)p[0].i, buf, cap));
        return buf; }
    case K_NAYOSE_COMPANY: {
        size_t cap = tl * 8 + 16;
        char *buf = lib_buf(c, cap);
        LIB(c, uf_nayose_normalize_company(t, (int)p[0].i, (int)p[1].i, buf, cap));
        return buf; }
    case K_NAYOSE_PERSON: {
        size_t cap = tl * 8 + 16;
        char *buf = lib_buf(c, cap);
        LIB(c, uf_nayose_normalize_person(t, (int)p[0].i, buf, cap));
        return buf; }
    case K_NAYOSE_KANA: {
        size_t cap = tl * 8 + 16;
        char *buf = lib_buf(c, cap);
        LIB(c, uf_nayose_normalize_kana(t, (int)p[0].i, buf, cap));
        return buf; }
    case K_NAYOSE_ADDRESS: {
        size_t cap = tl * 8 + 16;
        char *buf = lib_buf(c, cap);
        LIB(c, uf_nayose_normalize_address(t, (int)p[0].i, buf, cap));
        return buf; }
    case K_KANJI: {
        size_t cap = tl * 8 + 16;
        char *buf = lib_buf(c, cap);
        LIB(c, uf_nayose_standard_kanji(t, buf, cap));
        return buf; }
    case K_PHONE: {
        char *buf = lib_buf(c, 64);
        LIB(c, uf_format_phone(uf_mg_strip(c, t), buf, 64));
        return buf; }
    case K_POSTAL: {
        char *buf = lib_buf(c, 64);
        LIB(c, uf_format_postal_code(uf_mg_strip(c, t), buf, 64));
        return buf; }
    case K_CP932_SAFE: {
        size_t cap = tl * 4 + 16;
        char *buf = lib_buf(c, cap);
        LIB(c, uf_cp932_safe(t, buf, cap));
        return buf; }
    default: {   /* K_CODE_NORMALIZE（K_CONCAT は呼び出し側 convert_value が先に弾く） */
        size_t cap = tl * 2 + 16;
        char *buf = lib_buf(c, cap);
        LIB(c, uf_number_normalize(t, buf, cap));
        return buf; }
    }
}

static const char *convert_value(uf_ctx *c, const char *text, const char *kind, char *const *params, size_t np)
{
    const kind_def *kd = find_kind(kind);
    pv p[3];
    if (!kd) uf_invalid_code(c, UF_MIGRATE_E_BAD_PARAM, NULL);
    norm_params(c, kd, params, np, p);
    if (kd->id == K_CONCAT) uf_invalid_code(c, UF_MIGRATE_E_CONCAT_NEEDS_TABLE, NULL);
    if (kd->blank && uf_mg_is_blank(c, text)) return "";
    return run_kind(c, kd->id, text, p);
}

/* ======================================================================
 * 定義の表
 * ====================================================================== */

typedef struct rule {
    const char *name;
    int *srcs;
    size_t nsrcs;
    const kind_def *kd;
    pv p[3];
} rule;

static int parse_src_num(const char *p, size_t len, int *out)
{
    size_t j;
    int x = 0;
    if (len == 0 || len > 4 || p[0] == '0') return 0;
    for (j = 0; j < len; j++) {
        if (p[j] < '0' || p[j] > '9') return 0;
        x = x * 10 + (p[j] - '0');
    }
    if (x > UF_MG_MAX_COLS) return 0;
    *out = x;
    return 1;
}

static rule *prep_defs(uf_ctx *c, const uf_rows *defs, int ncols, size_t *nrules)
{
    rule *rules;
    size_t i;
    if (defs->n > UF_MG_MAX_COLS) uf_range_code(c, UF_MIGRATE_E_TOO_MANY_RULES);
    if (defs->n == 0) uf_invalid_code(c, UF_MIGRATE_E_EMPTY_DEFS, "defs:0");
    rules = (rule *)uf_alloc(c, defs->n * sizeof *rules);
    for (i = 0; i < defs->n; i++) {
        const uf_row *r = &defs->rows[i];
        const char *w = uf_sprintf(c, "defs:%lu", (unsigned long)(i + 1));
        const char *name, *src, *kind;
        const kind_def *kd;
        rule *ru = &rules[i];
        if (r->n < 3) uf_invalid_code(c, UF_MIGRATE_E_BAD_DEF_ROW, w);
        name = r->cells[0];
        src = r->cells[1];
        kind = r->cells[2];
        kd = find_kind(kind);
        if (!kd) uf_invalid_code(c, UF_MIGRATE_E_BAD_DEF_ROW, w);
        ru->srcs = NULL;
        ru->nsrcs = 0;
        if (strcmp(src, "0") == 0) {
            if (kd->id != K_CONST) uf_invalid_code(c, UF_MIGRATE_E_BAD_DEF_ROW, w);
        } else {
            size_t parts = 1, k = 0;
            const char *p = src;
            for (; *p; p++)
                if (*p == '+') parts++;
            if (parts > 1 && kd->id != K_CONCAT) uf_invalid_code(c, UF_MIGRATE_E_BAD_DEF_ROW, w);
            ru->srcs = (int *)uf_alloc(c, parts * sizeof(int));
            p = src;
            for (;;) {
                const char *e = strchr(p, '+');
                size_t len = e ? (size_t)(e - p) : strlen(p);
                int x;
                if (!parse_src_num(p, len, &x)) uf_invalid_code(c, UF_MIGRATE_E_BAD_DEF_SOURCE, w);
                if (ncols > 0 && x > ncols) uf_invalid_code(c, UF_MIGRATE_E_BAD_DEF_SOURCE, w);
                ru->srcs[k++] = x;
                if (!e) break;
                p = e + 1;
            }
            ru->nsrcs = k;
            if (parts > UF_MG_MAX_LEN) uf_invalid_code(c, UF_MIGRATE_E_BAD_DEF_SOURCE, w);
        }
        if (kd->id == K_CONST && strcmp(src, "0") != 0 && ru->nsrcs != 1) uf_invalid_code(c, UF_MIGRATE_E_BAD_DEF_ROW, w);
        if (!norm_params_rc(kd, r->cells + 3, r->n - 3, ru->p)) uf_invalid_code(c, UF_MIGRATE_E_BAD_PARAM, w);
        ru->name = name;
        ru->kd = kd;
    }
    *nrules = defs->n;
    return rules;
}

static const char *apply_rule(uf_ctx *c, const uf_row *row, const rule *ru)
{
    const char *text;
    if (ru->kd->id == K_CONCAT) {
        uf_sb sb;
        size_t i;
        uf_sb_init(c, &sb);
        for (i = 0; i < ru->nsrcs; i++) {
            if (i) uf_sb_put(c, &sb, ru->p[0].s);
            uf_sb_put(c, &sb, uf_mg_cell(row, (size_t)ru->srcs[i]));
        }
        return uf_sb_str(c, &sb);
    }
    text = ru->nsrcs ? uf_mg_cell(row, (size_t)ru->srcs[0]) : "";
    if (ru->kd->blank && uf_mg_is_blank(c, text)) return "";
    return run_kind(c, ru->kd->id, text, ru->p);
}

typedef struct { const uf_row *row; const rule *ru; const char *out; } ar_arg;

static void ar_fn(uf_ctx *c, void *a)
{
    ar_arg *x = (ar_arg *)a;
    x->out = apply_rule(c, x->row, x->ru);
}

static char *u2s(uf_ctx *c, size_t n) { return uf_sprintf(c, "%lu", (unsigned long)n); }

static void conv_opts(uf_ctx *c, const char *options, int *header, int *on_error)
{
    static const char *const allowed[] = {"header", "on_error", NULL};
    uf_spec *sp = uf_spec_parse(c, options, allowed, NULL, NULL);
    *header = (int)uf_mg_opt_int(c, sp, "header", 0, 1, 0);
    *on_error = (int)uf_mg_opt_int(c, sp, "on_error", 0, 2, 0);
}

/* 表を一括変換する。errs が NULL でなければ、誤りになったセルをそこへ足す */
static void convert_table(uf_ctx *c, const uf_rows *table, const rule *rules, size_t nr, int header, int on_error,
                          uf_tb *out, uf_tb *errs)
{
    size_t ri, k;
    uf_mg_check_table(c, table);
    uf_tb_init(out);
    if (header && table->n > 0) {
        char **h = (char **)uf_alloc(c, nr * sizeof(char *));
        for (k = 0; k < nr; k++) h[k] = (char *)rules[k].name;
        uf_tb_add(c, out, h, nr);
    }
    for (ri = 1; ri <= table->n; ri++) {
        const uf_row *row = &table->rows[ri - 1];
        char **nw;
        if (header && ri == 1) continue;
        nw = (char **)uf_alloc(c, (nr ? nr : 1) * sizeof(char *));
        for (k = 0; k < nr; k++) {
            ar_arg a;
            uf_mg_caught e;
            int rc;
            a.row = row;
            a.ru = &rules[k];
            a.out = NULL;
            rc = uf_mg_try(c, ar_fn, &a, &e);
            if (rc != 0) {
                const char *src = rules[k].nsrcs ? uf_mg_cell(row, (size_t)rules[k].srcs[0]) : "";
                if (errs) {
                    char **cells = (char **)uf_alloc(c, 5 * sizeof(char *));
                    cells[0] = u2s(c, ri);
                    cells[1] = u2s(c, k + 1);
                    cells[2] = (char *)rules[k].name;
                    cells[3] = (char *)e.code;
                    cells[4] = (char *)src;
                    uf_tb_add(c, errs, cells, 5);
                }
                if (!errs && on_error == 0) uf_mg_at(c, rc, uf_sprintf(c, "%lu:%lu", (unsigned long)ri, (unsigned long)(k + 1)));
                nw[k] = (char *)((on_error == 2 && rules[k].nsrcs) ? src : "");
            } else {
                nw[k] = (char *)a.out;
            }
        }
        uf_tb_add(c, out, nw, nr);
    }
}

/* ======================================================================
 * 公開関数
 * ====================================================================== */

static int uf_migrate_convert_value_body(uf_err *err, const char *text, const char *kind, char *const *params, size_t np, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, convert_value(&c, text, kind, params, np));
    return UF_END(c, err);
}

int uf_migrate_convert_value(uf_err *err, const char *text, const char *kind, char *const *params, size_t np,
                             char **out)
{
    int rc = uf_migrate_convert_value_body(err, text, kind, params, np, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_CONVERT_VALUE, "ssn", text, kind, (size_t)np);
    return rc;
}

static int cmp_str(const void *a, const void *b)
{
    return strcmp(*(const char *const *)a, *(const char *const *)b);
}

int uf_migrate_convert_kinds(uf_err *err, uf_row *out)
{
    UF_BEGIN(c, err);
    const char *names[NKINDS];
    char **cells;
    size_t i;
    out->cells = NULL;
    out->n = 0;
    for (i = 0; i < NKINDS; i++) names[i] = KINDS[i].name;
    qsort(names, NKINDS, sizeof names[0], cmp_str);
    cells = (char **)uf_xalloc(&c, NKINDS * sizeof(char *));
    for (i = 0; i < NKINDS; i++) cells[i] = uf_xstrdup(&c, names[i]);
    out->cells = cells;
    out->n = NKINDS;
    return UF_END(c, err);
}

static int uf_migrate_convert_apply_body(uf_err *err, const uf_rows *table, const uf_rows *defs, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    int header, on_error;
    rule *rules;
    size_t nr;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    conv_opts(&c, options, &header, &on_error);
    rules = prep_defs(&c, defs, (int)uf_mg_width(table), &nr);
    convert_table(&c, table, rules, nr, header, on_error, &tb, NULL);
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_migrate_convert_apply(uf_err *err, const uf_rows *table, const uf_rows *defs, const char *options,
                             uf_rows *out)
{
    int rc = uf_migrate_convert_apply_body(err, table, defs, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_CONVERT_APPLY, "nns", (table ? table->n : (size_t)0), (defs ? defs->n : (size_t)0), options);
    return rc;
}

static int uf_migrate_convert_check_defs_body(uf_err *err, const uf_rows *defs, int ncols, int *out)
{
    UF_BEGIN(c, err);
    size_t nr;
    *out = 0;
    if (ncols < 0) uf_invalid_code(&c, UF_MIGRATE_E_BAD_ARGUMENT, NULL);
    (void)prep_defs(&c, defs, ncols, &nr);
    *out = (int)nr;
    return UF_END(c, err);
}

int uf_migrate_convert_check_defs(uf_err *err, const uf_rows *defs, int ncols, int *out)
{
    int rc = uf_migrate_convert_check_defs_body(err, defs, ncols, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_CONVERT_CHECK_DEFS, "ni", (defs ? defs->n : (size_t)0), (int)ncols);
    return rc;
}

static int uf_migrate_convert_errors_body(uf_err *err, const uf_rows *table, const uf_rows *defs, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    int header, on_error;
    rule *rules;
    size_t nr;
    uf_tb tb, errs;
    out->rows = NULL;
    out->n = 0;
    conv_opts(&c, options, &header, &on_error);
    rules = prep_defs(&c, defs, (int)uf_mg_width(table), &nr);
    uf_tb_init(&errs);
    convert_table(&c, table, rules, nr, header, 1, &tb, &errs);
    uf_rows_out(&c, &errs, out);
    return UF_END(c, err);
}

int uf_migrate_convert_errors(uf_err *err, const uf_rows *table, const uf_rows *defs, const char *options,
                              uf_rows *out)
{
    int rc = uf_migrate_convert_errors_body(err, table, defs, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_CONVERT_ERRORS, "nns", (table ? table->n : (size_t)0), (defs ? defs->n : (size_t)0), options);
    return rc;
}

typedef struct { const char *text; const kind_def *kd; const pv *p; const char *out; } cv_arg;

static void cv_fn(uf_ctx *c, void *a)
{
    cv_arg *x = (cv_arg *)a;
    x->out = (x->kd->blank && uf_mg_is_blank(c, x->text)) ? "" : run_kind(c, x->kd->id, x->text, x->p);
}

static int uf_migrate_convert_apply_column_body(uf_err *err, const uf_rows *table, int col, const char *kind, char *const *params, size_t np,
                                    const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    int header, on_error;
    const kind_def *kd;
    pv p[3];
    uf_tb tb;
    size_t ri;
    out->rows = NULL;
    out->n = 0;
    conv_opts(&c, options, &header, &on_error);
    uf_mg_need_col(&c, col);
    kd = find_kind(kind);
    if (!kd) uf_invalid_code(&c, UF_MIGRATE_E_BAD_PARAM, NULL);
    norm_params(&c, kd, params, np, p);
    if (kd->id == K_CONCAT) uf_invalid_code(&c, UF_MIGRATE_E_CONCAT_NEEDS_TABLE, NULL);
    uf_mg_check_table(&c, table);
    uf_tb_init(&tb);
    for (ri = 1; ri <= table->n; ri++) {
        const uf_row *src = &table->rows[ri - 1];
        size_t w = (header && ri == 1) ? src->n : (src->n > (size_t)col ? src->n : (size_t)col);
        char **cells = (char **)uf_alloc(&c, (w ? w : 1) * sizeof(char *));
        size_t j;
        for (j = 0; j < w; j++) cells[j] = (char *)(j < src->n ? src->cells[j] : "");
        if (!(header && ri == 1)) {
            cv_arg a;
            uf_mg_caught e;
            int rc;
            a.text = uf_mg_cell(src, (size_t)col);
            a.kd = kd;
            a.p = p;
            a.out = NULL;
            rc = uf_mg_try(&c, cv_fn, &a, &e);
            if (rc != 0) {
                if (on_error == 0) uf_mg_at(&c, rc, uf_sprintf(&c, "%lu:%d", (unsigned long)ri, col));
                cells[col - 1] = (char *)(on_error == 2 ? a.text : "");
            } else {
                cells[col - 1] = (char *)a.out;
            }
        }
        uf_tb_add(&c, &tb, cells, w);
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_migrate_convert_apply_column(uf_err *err, const uf_rows *table, int col, const char *kind, char *const *params,
                                    size_t np, const char *options, uf_rows *out)
{
    int rc = uf_migrate_convert_apply_column_body(err, table, col, kind, params, np, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_CONVERT_APPLY_COLUMN, "nisns", (table ? table->n : (size_t)0), (int)col, kind, (size_t)np, options);
    return rc;
}

/* ======================================================================
 * 桁あふれ・文字数あふれの検出
 * ====================================================================== */

typedef struct limit { int col; int kind; long long a[2]; const char *kname; } limit;
enum { L_CHARS, L_CP932, L_UTF8, L_DECIMAL, L_INT };

static limit *prep_limits(uf_ctx *c, const uf_rows *limits, size_t *nl)
{
    limit *out;
    size_t i, j;
    if (limits->n > UF_MG_MAX_COLS) uf_range_code(c, UF_MIGRATE_E_TOO_MANY_RULES);
    out = (limit *)uf_alloc(c, (limits->n + 1) * sizeof *out);
    for (i = 0; i < limits->n; i++) {
        const uf_row *r = &limits->rows[i];
        const char *w = uf_sprintf(c, "limits:%lu", (unsigned long)(i + 1));
        const char *k;
        int x, nargs, kind;
        limit *l = &out[i];
        if (r->n < 3 || !parse_src_num(r->cells[0], strlen(r->cells[0]), &x)) uf_invalid_code(c, UF_MIGRATE_E_BAD_LIMIT_ROW, w);
        k = r->cells[1];
        if (strcmp(k, "chars") == 0) { kind = L_CHARS; nargs = 1; }
        else if (strcmp(k, "cp932") == 0) { kind = L_CP932; nargs = 1; }
        else if (strcmp(k, "utf8") == 0) { kind = L_UTF8; nargs = 1; }
        else if (strcmp(k, "decimal") == 0) { kind = L_DECIMAL; nargs = 2; }
        else if (strcmp(k, "int") == 0) { kind = L_INT; nargs = 2; }
        else uf_invalid_code(c, UF_MIGRATE_E_BAD_LIMIT_ROW, w);
        if (r->n != (size_t)(2 + nargs)) uf_invalid_code(c, UF_MIGRATE_E_BAD_LIMIT_ROW, w);
        l->a[0] = l->a[1] = 0;
        for (j = 0; j < (size_t)nargs; j++) {
            const char *s = r->cells[2 + j];
            size_t n = strlen(s), q;
            long long v = 0;
            if (n == 0 || n > 9) uf_invalid_code(c, UF_MIGRATE_E_BAD_LIMIT_ROW, w);
            for (q = 0; q < n; q++) {
                if (s[q] < '0' || s[q] > '9') uf_invalid_code(c, UF_MIGRATE_E_BAD_LIMIT_ROW, w);
                v = v * 10 + (s[q] - '0');
            }
            l->a[j] = v;
        }
        if (kind <= L_UTF8 && !(l->a[0] >= 1 && l->a[0] <= UF_MG_MAX_LEN)) uf_invalid_code(c, UF_MIGRATE_E_BAD_LIMIT_ROW, w);
        if (kind == L_DECIMAL && !(l->a[0] >= 1 && l->a[0] <= 38 && l->a[1] >= 0 && l->a[1] <= l->a[0])) uf_invalid_code(c, UF_MIGRATE_E_BAD_LIMIT_ROW, w);
        if (kind == L_INT && !((l->a[0] == 8 || l->a[0] == 16 || l->a[0] == 32 || l->a[0] == 64) && (l->a[1] == 0 || l->a[1] == 1)))
            uf_invalid_code(c, UF_MIGRATE_E_BAD_LIMIT_ROW, w);
        l->col = x;
        l->kind = kind;
        l->kname = k;
    }
    *nl = limits->n;
    return out;
}

typedef struct { const char *t; const limit *l; size_t n; } ov_arg;

static void ov_len_fn(uf_ctx *c, void *a)
{
    ov_arg *x = (ov_arg *)a;
    x->n = uf_mg_text_length(c, x->t, x->l->kind == L_CHARS ? 0 : x->l->kind == L_CP932 ? 1 : 2);
}

static void ov_dec_fn(uf_ctx *c, void *a)
{
    ov_arg *x = (ov_arg *)a;
    (void)uf_mgv_fit_decimal(c, x->t, (int)x->l->a[0], (int)x->l->a[1], 0);
}

static void ov_int_fn(uf_ctx *c, void *a)
{
    ov_arg *x = (ov_arg *)a;
    (void)uf_mgv_fit_int(c, x->t, (int)x->l->a[0], x->l->a[1] == 1);
}

static int uf_migrate_convert_find_overflow_body(uf_err *err, const uf_rows *table, const uf_rows *limits, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    static const char *const allowed[] = {"header", NULL};
    uf_spec *sp;
    int header;
    limit *lim;
    size_t nl, ri, li;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    sp = uf_spec_parse(&c, options, allowed, NULL, NULL);
    header = (int)uf_mg_opt_int(&c, sp, "header", 0, 1, 0);
    lim = prep_limits(&c, limits, &nl);
    uf_mg_check_table(&c, table);
    uf_tb_init(&tb);
    for (ri = 1; ri <= table->n; ri++) {
        const uf_row *row = &table->rows[ri - 1];
        if (header && ri == 1) continue;
        for (li = 0; li < nl; li++) {
            const limit *l = &lim[li];
            const char *t = uf_mg_cell(row, (size_t)l->col);
            ov_arg a;
            char **cells;
            a.t = t;
            a.l = l;
            a.n = 0;
            if ((l->kind == L_DECIMAL || l->kind == L_INT) && uf_mg_is_blank(&c, t)) continue;
            if (l->kind <= L_UTF8 && t[0] == '\0') continue;
            if (l->kind <= L_UTF8) {
                int rc = uf_mg_try(&c, ov_len_fn, &a, NULL);
                if (rc != 0) {
                    cells = (char **)uf_alloc(&c, 5 * sizeof(char *));
                    cells[0] = u2s(&c, ri);
                    cells[1] = uf_sprintf(&c, "%d", l->col);
                    cells[2] = (char *)l->kname;
                    cells[3] = (char *)"-";
                    cells[4] = uf_sprintf(&c, "%lld", l->a[0]);
                    uf_tb_add(&c, &tb, cells, 5);
                    continue;
                }
                if (a.n > (size_t)l->a[0]) {
                    cells = (char **)uf_alloc(&c, 5 * sizeof(char *));
                    cells[0] = u2s(&c, ri);
                    cells[1] = uf_sprintf(&c, "%d", l->col);
                    cells[2] = (char *)l->kname;
                    cells[3] = u2s(&c, a.n);
                    cells[4] = uf_sprintf(&c, "%lld", l->a[0]);
                    uf_tb_add(&c, &tb, cells, 5);
                }
            } else {
                int rc = uf_mg_try(&c, l->kind == L_DECIMAL ? ov_dec_fn : ov_int_fn, &a, NULL);
                if (rc != 0) {
                    cells = (char **)uf_alloc(&c, 5 * sizeof(char *));
                    cells[0] = u2s(&c, ri);
                    cells[1] = uf_sprintf(&c, "%d", l->col);
                    cells[2] = (char *)l->kname;
                    cells[3] = (char *)t;
                    cells[4] = l->kind == L_DECIMAL ? uf_sprintf(&c, "%lld,%lld", l->a[0], l->a[1])
                                                    : uf_sprintf(&c, "%c%lld", l->a[1] ? 's' : 'u', l->a[0]);
                    uf_tb_add(&c, &tb, cells, 5);
                }
            }
        }
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_migrate_convert_find_overflow(uf_err *err, const uf_rows *table, const uf_rows *limits, const char *options,
                                     uf_rows *out)
{
    int rc = uf_migrate_convert_find_overflow_body(err, table, limits, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_MIGRATE_LOOK_CONVERT_FIND_OVERFLOW, "nns", (table ? table->n : (size_t)0), (limits ? limits->n : (size_t)0), options);
    return rc;
}
