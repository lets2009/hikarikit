/*
 * JP Hikari Kit 値の検査モジュール（C 版）  validate  — 検査の種類（規則）と表の検査
 * 使い方は include/uf_validate.h。手本は Python 版 python/hikarikit/validate/rules.py・table.py。
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "uf_dates_text.h"
#include "uf_number.h"
#include "uf_validate.h"
#include "uf_validate_errors.h"
#include "uf_look.h"
#include "uf_validate_look.h"

/* ======================================================================
 * 理由の番号
 * ====================================================================== */

typedef struct reason { int code; const char *text; } reason;

static const reason REASONS[] = {
    {101, "必須項目が空です"},
    {111, "整数ではありません"},
    {112, "小数の形（桁数・小数点以下の桁数）が違います"},
    {113, "日付として読めません"},
    {114, "時刻として読めません"},
    {115, "年月として読めません"},
    {116, "真偽の値として読めません"},
    {117, "郵便番号の形ではありません"},
    {118, "電話番号として読めません"},
    {119, "メールアドレスの形ではありません"},
    {120, "使えない文字が含まれています"},
    {121, "CP932 で表せない文字が含まれています"},
    {131, "個人番号として正しくありません"},
    {132, "法人番号として正しくありません"},
    {133, "適格請求書発行事業者の登録番号として正しくありません"},
    {134, "GTIN（JAN）として正しくありません"},
    {135, "検査数字（Luhn）が合いません"},
    {141, "長すぎます"},
    {142, "短すぎます"},
    {143, "長さが決まりと違います"},
    {151, "最小値より小さいです"},
    {152, "最大値より大きいです"},
    {153, "日付が早すぎます"},
    {154, "日付が遅すぎます"},
    {161, "形式（マスク）に合いません"},
    {162, "先頭が決まりと違います"},
    {163, "末尾が決まりと違います"},
    {171, "選べる値にありません"},
    {172, "使えない値です"},
    {181, "前の列が後の列より大きいです"},
    {182, "前の列が後の列以上です"},
    {183, "2 つの列が同じではありません"},
    {184, "2 つの列が同じです"},
    {185, "値を比べられません"},
    {186, "合計が各列の和と合いません"},
    {187, "合計が積と合いません"},
    {188, "条件の列が決まった値のとき、必須の列が空です"},
    {189, "どの列も空です（どれか 1 つは必要）"},
    {191, "参照先にありません"},
    {201, "合計が明細の和と合いません"},
    {202, "明細に対応する合計がありません"},
    {203, "金額として読めません"},
};
#define NREASONS (sizeof REASONS / sizeof REASONS[0])

const char *uf_vd_reason(int code)
{
    size_t i;
    for (i = 0; i < NREASONS; i++)
        if (REASONS[i].code == code) return REASONS[i].text;
    return "";
}

static char *u2s(uf_ctx *c, size_t n) { return uf_sprintf(c, "%lu", (unsigned long)n); }

/* ======================================================================
 * 検査の種類（規則）
 * ====================================================================== */

enum {
    R_REQUIRED, R_INT, R_DECIMAL, R_DATE, R_TIME, R_YEARMONTH, R_BOOL, R_POSTAL, R_PHONE, R_EMAIL, R_CHARSET, R_CP932,
    R_MYNUMBER, R_CORPNO, R_INVOICE, R_GTIN, R_LUHN, R_MAXLEN, R_MINLEN, R_LEN, R_MIN, R_MAX, R_DATEMIN, R_DATEMAX, R_MASK,
    R_PREFIX, R_SUFFIX, R_IN, R_NOTIN
};

/* 引数の仕様。'i' 整数（lo〜hi。has_def なら既定 def）・'d' 数のゆれ・'D' YYYY-MM-DD・'m' マスク・'N' 空でない文字列・'L' 1 個以上の一覧 */
typedef struct rspec { char t; int lo, hi, def, has_def; } rspec;

typedef struct rdef {
    const char *name;
    int id, code, nspec;
    rspec spec[2];
} rdef;

#define NS {0, 0, 0, 0, 0}
#define RI(lo, hi) {'i', lo, hi, 0, 0}
#define RID(lo, hi, d) {'i', lo, hi, d, 1}
#define ML UF_MG_MAX_LEN

static const rdef RULES[] = {
    {"required", R_REQUIRED, 101, 0, {NS, NS}},
    {"int", R_INT, 111, 0, {NS, NS}},
    {"decimal", R_DECIMAL, 112, 2, {RI(1, 38), RI(0, 38)}},
    {"date", R_DATE, 113, 1, {RID(0, 2, 0), NS}},
    {"time", R_TIME, 114, 1, {RID(0, 2, 0), NS}},
    {"yearmonth", R_YEARMONTH, 115, 0, {NS, NS}},
    {"bool", R_BOOL, 116, 0, {NS, NS}},
    {"postal", R_POSTAL, 117, 1, {RID(0, 1, 0), NS}},
    {"phone", R_PHONE, 118, 0, {NS, NS}},
    {"email", R_EMAIL, 119, 1, {RID(0, 1, 0), NS}},
    {"charset", R_CHARSET, 120, 1, {RI(1, 2047), NS}},
    {"cp932", R_CP932, 121, 0, {NS, NS}},
    {"mynumber", R_MYNUMBER, 131, 0, {NS, NS}},
    {"corpno", R_CORPNO, 132, 0, {NS, NS}},
    {"invoice", R_INVOICE, 133, 0, {NS, NS}},
    {"gtin", R_GTIN, 134, 0, {NS, NS}},
    {"luhn", R_LUHN, 135, 0, {NS, NS}},
    {"maxlen", R_MAXLEN, 141, 2, {RI(0, ML), RID(0, 2, 0)}},
    {"minlen", R_MINLEN, 142, 2, {RI(0, ML), RID(0, 2, 0)}},
    {"len", R_LEN, 143, 2, {RI(0, ML), RID(0, 2, 0)}},
    {"min", R_MIN, 151, 1, {{'d', 0, 0, 0, 0}, NS}},
    {"max", R_MAX, 152, 1, {{'d', 0, 0, 0, 0}, NS}},
    {"datemin", R_DATEMIN, 153, 1, {{'D', 0, 0, 0, 0}, NS}},
    {"datemax", R_DATEMAX, 154, 1, {{'D', 0, 0, 0, 0}, NS}},
    {"mask", R_MASK, 161, 1, {{'m', 0, 0, 0, 0}, NS}},
    {"prefix", R_PREFIX, 162, 1, {{'N', 0, 0, 0, 0}, NS}},
    {"suffix", R_SUFFIX, 163, 1, {{'N', 0, 0, 0, 0}, NS}},
    {"in", R_IN, 171, 1, {{'L', 0, 0, 0, 0}, NS}},
    {"notin", R_NOTIN, 172, 1, {{'L', 0, 0, 0, 0}, NS}},
};
#define NRULES (sizeof RULES / sizeof RULES[0])

/* 規則 1 つ（正規化した引数つき） */
typedef struct vrule {
    const rdef *def;
    long long i[2];
    const char *s;               /* 文字列の引数（日付・プレフィックスなど） */
    uf_mg_dec d;                 /* 数の引数 */
    uf_vd_mask *mask;
    char *const *list;
    size_t nlist;
} vrule;

static const rdef *find_rule(const char *name)
{
    size_t i;
    for (i = 0; i < NRULES; i++)
        if (strcmp(RULES[i].name, name) == 0) return &RULES[i];
    return NULL;
}

/* 引数を検査して既定値を補う。誤りは投げる（数のゆれの読み取りの誤りは種類のまま） */
static vrule *norm_rule(uf_ctx *c, const char *kind, char *const *params, size_t np)
{
    const rdef *rd = find_rule(kind);
    vrule *r;
    int i;
    if (!rd) uf_invalid_code(c, UF_VALIDATE_E_UNKNOWN_RULE, NULL);
    r = (vrule *)uf_alloc(c, sizeof *r);
    r->def = rd;
    if (rd->nspec == 1 && rd->spec[0].t == 'L') {
        if (np == 0) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_PARAM, NULL);
        r->list = params;
        r->nlist = np;
        return r;
    }
    if (np > (size_t)rd->nspec) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_PARAM, NULL);
    for (i = 0; i < rd->nspec; i++) {
        const rspec *sp = &rd->spec[i];
        const char *p;
        if ((size_t)i >= np) {
            if (sp->t == 'i' && sp->has_def) { r->i[i] = sp->def; continue; }
            uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_PARAM, NULL);
        }
        p = params[i];
        if (sp->t == 'd') {
            r->d = uf_mg_read_number(c, p, 0);
        } else if (sp->t == 'D') {
            if (!uf_vd_date_parts(p, '-')) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_PARAM, NULL);
            r->s = p;
        } else if (sp->t == 'm') {
            r->mask = uf_vd_mask_parse(c, p);
            if (p[0] == '\0') uf_invalid_code(c, UF_VALIDATE_E_BAD_MASK, NULL);
        } else if (sp->t == 'i') {
            size_t n = strlen(p), j;
            long long v = 0;
            if (n == 0 || n > 9) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_PARAM, NULL);
            for (j = 0; j < n; j++) {
                if (p[j] < '0' || p[j] > '9') uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_PARAM, NULL);
                v = v * 10 + (p[j] - '0');
            }
            if (v < sp->lo || v > sp->hi) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_PARAM, NULL);
            r->i[i] = v;
        } else {
            if (p[0] == '\0') uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_PARAM, NULL);
            r->s = p;
        }
    }
    if (rd->id == R_DECIMAL && r->i[1] > r->i[0]) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_PARAM, NULL);
    return r;
}

/* 文字列の長さ。unit 1 で CP932 に表せない文字があれば 0 を返す（Python の None） */
static int len_of(const char *v, int unit, size_t *out)
{
    size_t n = 0;
    const char *p = v;
    while (*p) {
        unsigned cp = uf_utf8_next(&p);
        if (unit == 0) n += 1;
        else if (unit == 2) n += cp < 0x80 ? 1 : cp < 0x800 ? 2 : cp < 0x10000 ? 3 : 4;
        else {
            if (!uf_cp932_is_char((int)cp)) return 0;
            n += (cp <= 0x7F || (cp >= 0xFF61 && cp <= 0xFF9F)) ? 1 : 2;
        }
    }
    *out = n;
    return 1;
}

/* 数の比べ（-1・0・1。読めなければ 2） */
static int num_cmp(uf_ctx *c, const char *v, uf_mg_dec bound)
{
    uf_mg_dec x;
    if (uf_mg_try_read_number(c, v, 0, &x, NULL) != 0) return 2;
    return uf_mg_dec_cmp(c, x, bound);
}

typedef struct { const char *v; int ok; } boolarg;

static void bool_fn(uf_ctx *c, void *a)
{
    boolarg *x = (boolarg *)a;
    x->ok = uf_mg_parse_bool(c, x->v) != -1;
}

static int date_iso(uf_ctx *c, const char *v, char *buf)
{
    uf_ymd d;
    if (uf_text_parse_date(uf_mg_strip(c, v), &d) != 0) return 0;
    snprintf(buf, 16, "%04d-%02d-%02d", d.y, d.m, d.d);
    return 1;
}

static int starts_with(const char *v, const char *p) { return strncmp(v, p, strlen(p)) == 0; }

static int ends_with(const char *v, const char *p)
{
    size_t n = strlen(v), m = strlen(p);
    return n >= m && strcmp(v + n - m, p) == 0;
}

/* 規則を値 v に当てる（合格なら 1）。検査済みの引数なので投げない */
static int run_rule(uf_ctx *c, const vrule *r, const char *v)
{
    size_t n;
    char buf[16];
    switch (r->def->id) {
    case R_INT: return uf_vd_is_integer(v);
    case R_DECIMAL: return uf_vd_is_decimal(v, (int)r->i[0], (int)r->i[1]);
    case R_DATE: return uf_vd_is_date(c, v, (int)r->i[0]);
    case R_TIME: return uf_vd_is_time(v, (int)r->i[0]);
    case R_YEARMONTH: return uf_vd_is_year_month(v);
    case R_BOOL: {
        boolarg a;
        a.v = v;
        a.ok = 0;
        if (uf_mg_try(c, bool_fn, &a, NULL) != 0) return 0;
        return a.ok;
    }
    case R_POSTAL: return uf_vd_is_postal(v, (int)r->i[0]);
    case R_PHONE: return uf_is_valid_phone(v);
    case R_EMAIL: return uf_vd_is_email(v, (int)r->i[0]);
    case R_CHARSET: return uf_vd_is_charset(v, (int)r->i[0]);
    case R_CP932: return len_of(v, 1, &n);
    case R_MYNUMBER: return uf_is_valid_mynumber(v);
    case R_CORPNO: return uf_is_valid_corporate_number(v);
    case R_INVOICE: return uf_is_valid_invoice_number(v);
    case R_GTIN: return uf_is_valid_gtin(v);
    case R_LUHN: return uf_is_valid_luhn(v);
    case R_MAXLEN: return len_of(v, (int)r->i[1], &n) && (long long)n <= r->i[0];
    case R_MINLEN: return len_of(v, (int)r->i[1], &n) && (long long)n >= r->i[0];
    case R_LEN: return len_of(v, (int)r->i[1], &n) && (long long)n == r->i[0];
    case R_MIN: { int k = num_cmp(c, v, r->d); return k == 0 || k == 1; }
    case R_MAX: { int k = num_cmp(c, v, r->d); return k == 0 || k == -1; }
    case R_DATEMIN: return date_iso(c, v, buf) && strcmp(buf, r->s) >= 0;
    case R_DATEMAX: return date_iso(c, v, buf) && strcmp(buf, r->s) <= 0;
    case R_MASK: return uf_vd_mask_match(c, r->mask, v);
    case R_PREFIX: return starts_with(v, r->s);
    case R_SUFFIX: return ends_with(v, r->s);
    default: {   /* R_IN・R_NOTIN（R_REQUIRED は呼び出し側が先に扱い、ここへは来ない） */
        size_t i;
        int found = 0;
        for (i = 0; i < r->nlist; i++)
            if (strcmp(r->list[i], v) == 0) { found = 1; break; }
        return r->def->id == R_IN ? found : !found;
    }
    }
}

/* 規則 1 つを一時メモリを使い回して当てる */
static int run_rule_free(uf_ctx *c, const vrule *r, const char *v)
{
    uf_mark m = uf_ctx_mark(c);
    int ok = run_rule(c, r, v);
    uf_ctx_release(c, m);
    return ok;
}

/* ---------------------------------------------------------------- 検査の定義 */

typedef struct crule { int col; vrule *r; } crule;

typedef struct norm_arg { const char *kind; char *const *params; size_t np; vrule *out; } norm_arg;

static void norm_fn(uf_ctx *c, void *a)
{
    norm_arg *x = (norm_arg *)a;
    x->out = norm_rule(c, x->kind, x->params, x->np);
}

/* 規則の表を読む。列の昇順（同じ列は書いた順）に並べて返す */
static crule *prep_rules(uf_ctx *c, const uf_rows *rules, size_t *n)
{
    crule *out;
    size_t i;
    if (rules->n > 10000) uf_range_code(c, UF_VALIDATE_E_TOO_MANY_RULES);
    out = (crule *)uf_alloc(c, (rules->n + 1) * sizeof *out);
    for (i = 0; i < rules->n; i++) {
        const uf_row *r = &rules->rows[i];
        const char *w = uf_sprintf(c, "rules:%lu", (unsigned long)(i + 1));
        size_t len, j;
        int x = 0;
        norm_arg a;
        if (r->n < 2) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
        len = strlen(r->cells[0]);
        if (len == 0 || len > 4 || r->cells[0][0] == '0') uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
        for (j = 0; j < len; j++) {
            if (r->cells[0][j] < '0' || r->cells[0][j] > '9') uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
            x = x * 10 + (r->cells[0][j] - '0');
        }
        if (x > UF_MG_MAX_COLS) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
        a.kind = r->cells[1];
        a.params = r->cells + 2;
        a.np = r->n - 2;
        a.out = NULL;
        {
            uf_mg_caught cg;
            if (uf_mg_try(c, norm_fn, &a, &cg) != 0)
                uf_invalid_code(c, cg.kind == UF_ERR_INVALID && cg.num ? cg.num : UF_VALIDATE_E_BAD_RULE_ROW, w);
        }
        out[i].col = x;
        out[i].r = a.out;
    }
    /* 列の昇順の安定な並べ替え（挿入ソート。同じ列の順は保つ） */
    for (i = 1; i < rules->n; i++) {
        crule key = out[i];
        size_t j = i;
        while (j > 0 && out[j - 1].col > key.col) {
            out[j] = out[j - 1];
            j--;
        }
        out[j] = key;
    }
    *n = rules->n;
    return out;
}

int uf_validate_rule_reasons(uf_err *err, uf_rows *out)
{
    UF_BEGIN(c, err);
    uf_tb tb;
    size_t i;
    out->rows = NULL;
    out->n = 0;
    uf_tb_init(&tb);
    for (i = 0; i < NREASONS; i++) uf_tb_addv(&c, &tb, uf_sprintf(&c, "%d", REASONS[i].code), REASONS[i].text, (const char *)NULL);
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

static int uf_validate_rule_check_value_body(uf_err *err, const char *text, const char *kind, char *const *params, size_t np, int *out)
{
    UF_BEGIN(c, err);
    vrule *r;
    *out = 0;
    r = norm_rule(&c, kind, params, np);
    if (r->def->id == R_REQUIRED) {
        *out = uf_mg_is_ws(text) ? 101 : 0;
    } else if (uf_mg_is_ws(text)) {
        *out = 0;
    } else {
        *out = run_rule_free(&c, r, text) ? 0 : r->def->code;
    }
    return UF_END(c, err);
}

int uf_validate_rule_check_value(uf_err *err, const char *text, const char *kind, char *const *params, size_t np,
                                 int *out)
{
    int rc = uf_validate_rule_check_value_body(err, text, kind, params, np, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_RULE_CHECK_VALUE, "ssn", text, kind, (size_t)np);
    return rc;
}

static int uf_validate_rule_check_rules_body(uf_err *err, const uf_rows *rules, int *out)
{
    UF_BEGIN(c, err);
    size_t n;
    *out = 0;
    (void)prep_rules(&c, rules, &n);
    *out = (int)n;
    return UF_END(c, err);
}

int uf_validate_rule_check_rules(uf_err *err, const uf_rows *rules, int *out)
{
    int rc = uf_validate_rule_check_rules_body(err, rules, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_RULE_CHECK_RULES, "n", (rules ? rules->n : (size_t)0));
    return rc;
}

/* ======================================================================
 * 表の検査
 * ====================================================================== */

static void add5(uf_ctx *c, uf_tb *tb, const char *a, const char *b, const char *c3, const char *d, const char *e)
{
    uf_tb_addv(c, tb, a, b, c3, d, e, (const char *)NULL);
}

static int uf_validate_table_check_body(uf_err *err, const uf_rows *table, const uf_rows *rules, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    static const char *const allowed[] = {"header", "trim", "nulls", "all", "max_errors", NULL};
    uf_spec *sp;
    int header, trim, nulls, allf;
    long long maxe;
    crule *cr;
    size_t nr, ri, a, b;
    uf_tb tb;
    size_t nerr = 0;
    out->rows = NULL;
    out->n = 0;
    sp = uf_spec_parse(&c, options, allowed, NULL, NULL);
    header = (int)uf_mg_opt_int(&c, sp, "header", 0, 1, 0);
    trim = (int)uf_mg_opt_int(&c, sp, "trim", 0, 1, 0);
    nulls = (int)uf_mg_opt_int(&c, sp, "nulls", 0, 1, 0);
    allf = (int)uf_mg_opt_int(&c, sp, "all", 0, 1, 0);
    maxe = uf_mg_opt_int(&c, sp, "max_errors", 1, 10000000, 1000000);
    cr = prep_rules(&c, rules, &nr);
    uf_mg_check_table(&c, table);
    uf_tb_init(&tb);
    for (ri = 1; ri <= table->n; ri++) {
        const uf_row *row = &table->rows[ri - 1];
        if (header && ri == 1) continue;
        for (a = 0; a < nr; a = b) {
            int col = cr[a].col;
            const char *raw = uf_mg_cell(row, (size_t)col), *v;
            int blank;
            for (b = a; b < nr && cr[b].col == col; b++) {}
            v = trim ? uf_mg_strip(&c, raw) : raw;
            blank = nulls ? uf_mg_is_blank(&c, v) : uf_mg_is_ws(v);
            for (size_t k = a; k < b; k++) {
                const vrule *r = cr[k].r;
                int bad;
                if (r->def->id == R_REQUIRED) bad = blank;
                else if (blank) continue;
                else bad = !run_rule_free(&c, r, v);
                if (bad) {
                    add5(&c, &tb, u2s(&c, ri), uf_sprintf(&c, "%d", col), uf_sprintf(&c, "%d", r->def->code), uf_vd_reason(r->def->code), raw);
                    nerr++;
                    if ((long long)nerr >= maxe) goto done;
                    if (!allf) break;
                    if (r->def->id == R_REQUIRED) break;
                }
            }
        }
    }
done:
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_validate_table_check(uf_err *err, const uf_rows *table, const uf_rows *rules, const char *options,
                            uf_rows *out)
{
    int rc = uf_validate_table_check_body(err, table, rules, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_TABLE_CHECK, "nns", (table ? table->n : (size_t)0), (rules ? rules->n : (size_t)0), options);
    return rc;
}

/* 数字列 s の先頭の 0 を落とす（全部 0 なら "0"） */
static const char *norm_num(const char *s)
{
    while (s[0] == '0' && s[1]) s++;
    return s;
}

typedef struct sumrow { const char *num; size_t count; } sumrow;

static int cmp_sumrow(const void *a, const void *b)
{
    const sumrow *x = (const sumrow *)a, *y = (const sumrow *)b;
    size_t lx = strlen(x->num), ly = strlen(y->num);
    if (lx != ly) return lx < ly ? -1 : 1;
    return strcmp(x->num, y->num);
}

static int uf_validate_table_summary_body(uf_err *err, const uf_rows *errors, uf_rows *out)
{
    UF_BEGIN(c, err);
    size_t i, n = 0;
    sumrow *rows;
    uf_map *m;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    for (i = 0; i < errors->n; i++)
        if (errors->rows[i].n != 5) uf_shape(&c, "誤りの一覧は 5 列です");
    for (i = 0; i < errors->n; i++)
        if (!uf_is_ascii_digits(errors->rows[i].cells[2])) uf_invalid_code(&c, UF_VALIDATE_E_BAD_ERROR_LIST, NULL);
    rows = (sumrow *)uf_alloc(&c, (errors->n + 1) * sizeof *rows);
    m = uf_map_new(&c);
    for (i = 0; i < errors->n; i++) {
        const char *k = norm_num(errors->rows[i].cells[2]);
        sumrow *s = (sumrow *)uf_map_get(m, k);
        if (!s) {
            s = &rows[n++];
            s->num = k;
            uf_map_put(&c, m, k, s, NULL);
        }
        s->count++;
    }
    if (n) qsort(rows, n, sizeof rows[0], cmp_sumrow);
    uf_tb_init(&tb);
    for (i = 0; i < n; i++) {
        const char *reason = strlen(rows[i].num) <= 4 ? uf_vd_reason(atoi(rows[i].num)) : "";
        uf_tb_addv(&c, &tb, rows[i].num, reason, u2s(&c, rows[i].count), (const char *)NULL);
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_validate_table_summary(uf_err *err, const uf_rows *errors, uf_rows *out)
{
    int rc = uf_validate_table_summary_body(err, errors, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_TABLE_SUMMARY, "n", (errors ? errors->n : (size_t)0));
    return rc;
}

/* キー列の並び（1〜20 個・1〜1000・重なりなし。誤りは !INVALID） */
static int *key_cols(uf_ctx *c, char *const *cols, size_t n)
{
    int *out;
    size_t i, j, k;
    if (n == 0 || n > 20) uf_invalid_code(c, UF_VALIDATE_E_BAD_KEY_COLUMNS, NULL);
    out = (int *)uf_alloc(c, n * sizeof(int));
    for (i = 0; i < n; i++) {
        const char *p = cols[i];
        size_t len = strlen(p);
        int x = 0;
        if (len == 0 || len > 4 || p[0] == '0') uf_invalid_code(c, UF_VALIDATE_E_BAD_KEY_COLUMNS, NULL);
        for (k = 0; k < len; k++) {
            if (p[k] < '0' || p[k] > '9') uf_invalid_code(c, UF_VALIDATE_E_BAD_KEY_COLUMNS, NULL);
            x = x * 10 + (p[k] - '0');
        }
        if (x > UF_MG_MAX_COLS) uf_invalid_code(c, UF_VALIDATE_E_BAD_KEY_COLUMNS, NULL);
        for (j = 0; j < i; j++)
            if (out[j] == x) uf_invalid_code(c, UF_VALIDATE_E_BAD_KEY_COLUMNS, NULL);
        out[i] = x;
    }
    return out;
}

/* キーの組を 1 つの文字列にする（長さつき） */
static const char *tuple_key(uf_ctx *c, const uf_row *row, const int *kc, size_t nk, int fold)
{
    uf_sb sb;
    size_t i;
    uf_sb_init(c, &sb);
    for (i = 0; i < nk; i++) {
        const char *k = uf_mg_fold_key(c, uf_mg_cell(row, (size_t)kc[i]), fold);
        uf_sb_printf(c, &sb, "%lu:", (unsigned long)strlen(k));
        uf_sb_put(c, &sb, k);
    }
    return uf_sb_str(c, &sb);
}

static int all_blank(const uf_row *row, const int *kc, size_t nk)
{
    size_t i;
    for (i = 0; i < nk; i++)
        if (!uf_mg_is_ws(uf_mg_cell(row, (size_t)kc[i]))) return 0;
    return 1;
}

static int uf_validate_table_find_duplicates_body(uf_err *err, const uf_rows *table, char *const *keys, size_t nkeys, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    static const char *const allowed[] = {"header", "fold", "skip_blank", NULL};
    uf_spec *sp;
    int header, fold, skip;
    int *kc;
    size_t cnt, i, j;
    uf_mg_drow *rows;
    uf_map *seen;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    sp = uf_spec_parse(&c, options, allowed, NULL, NULL);
    header = (int)uf_mg_opt_int(&c, sp, "header", 0, 1, 0);
    fold = (int)uf_mg_opt_int(&c, sp, "fold", 0, 7, 0);
    skip = (int)uf_mg_opt_int(&c, sp, "skip_blank", 0, 1, 0);
    kc = key_cols(&c, keys, nkeys);
    rows = uf_mg_data_rows(&c, table, header, &cnt);
    seen = uf_map_new(&c);
    uf_tb_init(&tb);
    for (i = 0; i < cnt; i++) {
        const char *k;
        size_t *first;
        if (skip && all_blank(rows[i].row, kc, nkeys)) continue;
        k = tuple_key(&c, rows[i].row, kc, nkeys, fold);
        first = (size_t *)uf_map_get(seen, k);
        if (first) {
            char **cells = (char **)uf_alloc(&c, (2 + nkeys) * sizeof(char *));
            cells[0] = u2s(&c, rows[i].n);
            cells[1] = u2s(&c, *first);
            for (j = 0; j < nkeys; j++) cells[2 + j] = (char *)uf_mg_cell(rows[i].row, (size_t)kc[j]);
            uf_tb_add(&c, &tb, cells, 2 + nkeys);
        } else {
            first = (size_t *)uf_alloc(&c, sizeof *first);
            *first = rows[i].n;
            uf_map_put(&c, seen, k, first, NULL);
        }
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_validate_table_find_duplicates(uf_err *err, const uf_rows *table, char *const *keys, size_t nkeys,
                                      const char *options, uf_rows *out)
{
    int rc = uf_validate_table_find_duplicates_body(err, table, keys, nkeys, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_TABLE_FIND_DUPLICATES, "nns", (table ? table->n : (size_t)0), (size_t)nkeys, options);
    return rc;
}

/* "1+2" のように列番号をつなぐ */
static char *join_cols(uf_ctx *c, const int *kc, size_t n, const char *sep)
{
    uf_sb sb;
    size_t i;
    uf_sb_init(c, &sb);
    for (i = 0; i < n; i++) {
        if (i) uf_sb_put(c, &sb, sep);
        uf_sb_printf(c, &sb, "%d", kc[i]);
    }
    return (char *)uf_sb_str(c, &sb);
}

static int uf_validate_table_check_ref_body(uf_err *err, const uf_rows *table, char *const *cols, size_t ncols, const uf_rows *ref,
                                char *const *refcols, size_t nrefcols, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    static const char *const allowed[] = {"header", "ref_header", "fold", "skip_blank", NULL};
    uf_spec *sp;
    int header, rheader, fold, skip;
    int *kc, *rc;
    size_t cnt, rcnt, i, j;
    uf_mg_drow *rows, *rrows;
    uf_map *keys;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    sp = uf_spec_parse(&c, options, allowed, NULL, NULL);
    header = (int)uf_mg_opt_int(&c, sp, "header", 0, 1, 0);
    rheader = (int)uf_mg_opt_int(&c, sp, "ref_header", 0, 1, 0);
    fold = (int)uf_mg_opt_int(&c, sp, "fold", 0, 7, 0);
    skip = (int)uf_mg_opt_int(&c, sp, "skip_blank", 0, 1, 1);
    kc = key_cols(&c, cols, ncols);
    rc = key_cols(&c, refcols, nrefcols);
    if (ncols != nrefcols) uf_invalid_code(&c, UF_VALIDATE_E_KEY_COLUMN_COUNT_MISMATCH, NULL);
    rrows = uf_mg_data_rows(&c, ref, rheader, &rcnt);
    keys = uf_map_new(&c);
    for (i = 0; i < rcnt; i++) {
        const char *k = tuple_key(&c, rrows[i].row, rc, nrefcols, fold);
        if (!uf_map_has(keys, k)) uf_map_put(&c, keys, k, (void *)k, NULL);
    }
    rows = uf_mg_data_rows(&c, table, header, &cnt);
    uf_tb_init(&tb);
    for (i = 0; i < cnt; i++) {
        if (skip && all_blank(rows[i].row, kc, ncols)) continue;
        if (!uf_map_has(keys, tuple_key(&c, rows[i].row, kc, ncols, fold))) {
            uf_sb sb;
            uf_sb_init(&c, &sb);
            for (j = 0; j < ncols; j++) {
                if (j) uf_sb_putc(&c, &sb, ',');
                uf_sb_put(&c, &sb, uf_mg_cell(rows[i].row, (size_t)kc[j]));
            }
            add5(&c, &tb, u2s(&c, rows[i].n), join_cols(&c, kc, ncols, "+"), "191", uf_vd_reason(191), uf_sb_str(&c, &sb));
        }
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_validate_table_check_ref(uf_err *err, const uf_rows *table, char *const *cols, size_t ncols,
                                const uf_rows *ref, char *const *refcols, size_t nrefcols, const char *options,
                                uf_rows *out)
{
    int rc = uf_validate_table_check_ref_body(err, table, cols, ncols, ref, refcols, nrefcols, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_TABLE_CHECK_REF, "nnnns", (table ? table->n : (size_t)0), (size_t)ncols, (ref ? ref->n : (size_t)0), (size_t)nrefcols, options);
    return rc;
}

/* ---------------------------------------------------------------- 行の間の検査 */

enum { RK_LE, RK_LT, RK_EQ, RK_NE, RK_SUMEQ, RK_PRODEQ, RK_REQIF, RK_REQANY };

typedef struct rowrule {
    int kind;
    int *cols;
    size_t ncols;
    char type;           /* le・lt・eq・ne: n・d・s */
    const char *extra;   /* reqif: 値 */
} rowrule;

static int col_of(uf_ctx *c, const char *x, const char *w)
{
    size_t len = strlen(x), j;
    int v = 0;
    if (len == 0 || len > 4 || x[0] == '0') uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
    for (j = 0; j < len; j++) {
        if (x[j] < '0' || x[j] > '9') uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
        v = v * 10 + (x[j] - '0');
    }
    if (v > UF_MG_MAX_COLS) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
    return v;
}

static rowrule *prep_row_rules(uf_ctx *c, const uf_rows *rr, size_t *n)
{
    static const char *const KN[] = {"le", "lt", "eq", "ne", "sumeq", "prodeq", "reqif", "reqany", NULL};
    rowrule *out;
    size_t i, j;
    if (rr->n > 10000) uf_range_code(c, UF_VALIDATE_E_TOO_MANY_RULES);
    out = (rowrule *)uf_alloc(c, (rr->n + 1) * sizeof *out);
    for (i = 0; i < rr->n; i++) {
        const uf_row *r = &rr->rows[i];
        const char *w = uf_sprintf(c, "rules:%lu", (unsigned long)(i + 1));
        int k = -1, q;
        rowrule *o = &out[i];
        if (r->n == 0) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
        for (q = 0; KN[q]; q++)
            if (strcmp(KN[q], r->cells[0]) == 0) k = q;
        if (k < 0) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
        o->kind = k;
        o->type = 'n';
        o->extra = NULL;
        if (k <= RK_NE) {
            if (r->n != 3 && r->n != 4) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
            if (r->n == 4 && strcmp(r->cells[3], "n") != 0 && strcmp(r->cells[3], "d") != 0 && strcmp(r->cells[3], "s") != 0) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
            o->cols = (int *)uf_alloc(c, 2 * sizeof(int));
            o->cols[0] = col_of(c, r->cells[1], w);
            o->cols[1] = col_of(c, r->cells[2], w);
            o->ncols = 2;
            if (r->n == 4) o->type = r->cells[3][0];
        } else if (k == RK_SUMEQ || k == RK_REQANY) {
            if (r->n < 3) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
            o->cols = (int *)uf_alloc(c, r->n * sizeof(int));
            for (j = 1; j < r->n; j++) o->cols[j - 1] = col_of(c, r->cells[j], w);
            o->ncols = r->n - 1;
        } else if (k == RK_PRODEQ) {
            if (r->n != 4) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
            o->cols = (int *)uf_alloc(c, 3 * sizeof(int));
            for (j = 1; j < 4; j++) o->cols[j - 1] = col_of(c, r->cells[j], w);
            o->ncols = 3;
        } else {
            if (r->n != 4) uf_invalid_code(c, UF_VALIDATE_E_BAD_RULE_ROW, w);
            o->cols = (int *)uf_alloc(c, 2 * sizeof(int));
            o->cols[0] = col_of(c, r->cells[1], w);
            o->cols[1] = col_of(c, r->cells[3], w);
            o->ncols = 2;
            o->extra = r->cells[2];
        }
    }
    *n = rr->n;
    return out;
}

static int uf_validate_table_check_rows_body(uf_err *err, const uf_rows *table, const uf_rows *rr, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    static const char *const allowed[] = {"header", "trim", NULL};
    uf_spec *sp;
    int header, trim;
    rowrule *rules;
    size_t nrules, cnt, i, k, j;
    uf_mg_drow *rows;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    sp = uf_spec_parse(&c, options, allowed, NULL, NULL);
    header = (int)uf_mg_opt_int(&c, sp, "header", 0, 1, 0);
    trim = (int)uf_mg_opt_int(&c, sp, "trim", 0, 1, 0);
    rules = prep_row_rules(&c, rr, &nrules);
    rows = uf_mg_data_rows(&c, table, header, &cnt);
    uf_tb_init(&tb);
    for (i = 0; i < cnt; i++) {
        for (k = 0; k < nrules; k++) {
            const rowrule *ru = &rules[k];
            const char **vals = (const char **)uf_alloc(&c, (ru->ncols + 1) * sizeof(char *));
            int code = 0;
            for (j = 0; j < ru->ncols; j++) {
                const char *v = uf_mg_cell(rows[i].row, (size_t)ru->cols[j]);
                vals[j] = trim ? uf_mg_strip(&c, v) : v;
            }
            switch (ru->kind) {
            case RK_LE: case RK_LT: case RK_EQ: case RK_NE: {
                const char *a = vals[0], *b = vals[1];
                int cmp = 0, ok = 1;
                if (uf_mg_is_ws(a) || uf_mg_is_ws(b)) break;
                if (ru->type == 'n') {
                    uf_mg_dec x, y;
                    if (uf_mg_try_read_number(&c, a, 0, &x, NULL) != 0 || uf_mg_try_read_number(&c, b, 0, &y, NULL) != 0) ok = 0;
                    else cmp = uf_mg_dec_cmp(&c, x, y);
                } else if (ru->type == 'd') {
                    uf_ymd d1, d2;
                    if (uf_text_parse_date(uf_mg_strip(&c, a), &d1) != 0 || uf_text_parse_date(uf_mg_strip(&c, b), &d2) != 0) ok = 0;
                    else {
                        long long x = (long long)d1.y * 10000 + d1.m * 100 + d1.d, y = (long long)d2.y * 10000 + d2.m * 100 + d2.d;
                        cmp = x < y ? -1 : x > y;
                    }
                } else {
                    int r = strcmp(a, b);
                    cmp = r < 0 ? -1 : r > 0;
                }
                if (!ok) { code = 185; break; }
                if (ru->kind == RK_LE && cmp > 0) code = 181;
                else if (ru->kind == RK_LT && cmp >= 0) code = 182;
                else if (ru->kind == RK_EQ && cmp != 0) code = 183;
                else if (ru->kind == RK_NE && cmp == 0) code = 184;
                break;
            }
            case RK_SUMEQ: {
                uf_mg_dec tot, *parts;
                size_t np = 0;
                int ok = 1, sc;
                uf_big *s;
                if (uf_mg_is_ws(vals[0])) break;
                parts = (uf_mg_dec *)uf_alloc(&c, (ru->ncols + 1) * sizeof *parts);
                if (uf_mg_try_read_number(&c, vals[0], 0, &tot, NULL) != 0) ok = 0;
                for (j = 1; ok && j < ru->ncols; j++) {
                    if (uf_mg_is_ws(vals[j])) continue;
                    if (uf_mg_try_read_number(&c, vals[j], 0, &parts[np], NULL) != 0) ok = 0;
                    else np++;
                }
                if (!ok) { code = 185; break; }
                parts[np].v = uf_big_from_ll(&c, 0);
                parts[np].s = 0;
                s = uf_mg_sum_scaled(&c, parts, np + 1, 0, &sc);
                {
                    uf_mg_dec sd;
                    sd.v = s;
                    sd.s = sc;
                    if (uf_mg_dec_cmp(&c, tot, sd) != 0) code = 186;
                }
                break;
            }
            case RK_PRODEQ: {
                uf_mg_dec t3[3];
                int ok = 1;
                uf_mg_dec prod;
                for (j = 0; j < 3; j++)
                    if (uf_mg_is_ws(vals[j])) break;
                if (j < 3) break;
                for (j = 0; ok && j < 3; j++)
                    if (uf_mg_try_read_number(&c, vals[j], 0, &t3[j], NULL) != 0) ok = 0;
                if (!ok) { code = 185; break; }
                prod.v = uf_big_mul(&c, t3[1].v, t3[2].v);
                prod.s = t3[1].s + t3[2].s;
                if (uf_mg_dec_cmp(&c, t3[0], prod) != 0) code = 187;
                break;
            }
            case RK_REQIF:
                if (strcmp(vals[0], ru->extra) == 0 && uf_mg_is_ws(vals[1])) code = 188;
                break;
            default: {
                int all = 1;
                for (j = 0; j < ru->ncols; j++)
                    if (!uf_mg_is_ws(vals[j])) all = 0;
                if (all) code = 189;
                break;
            }
            }
            if (code) {
                uf_sb sb;
                uf_sb_init(&c, &sb);
                for (j = 0; j < ru->ncols; j++) {
                    if (j) uf_sb_putc(&c, &sb, ',');
                    uf_sb_put(&c, &sb, vals[j]);
                }
                add5(&c, &tb, u2s(&c, rows[i].n), join_cols(&c, ru->cols, ru->ncols, "+"), uf_sprintf(&c, "%d", code),
                     uf_vd_reason(code), uf_sb_str(&c, &sb));
            }
        }
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_validate_table_check_rows(uf_err *err, const uf_rows *table, const uf_rows *rr, const char *options,
                                 uf_rows *out)
{
    int rc = uf_validate_table_check_rows_body(err, table, rr, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_TABLE_CHECK_ROWS, "nns", (table ? table->n : (size_t)0), (rr ? rr->n : (size_t)0), options);
    return rc;
}

/* ---------------------------------------------------------------- 合計と明細 */

typedef struct dsum { const char *key; uf_mg_dec *v; size_t n, cap; } dsum;

static int uf_validate_table_check_sum_body(uf_err *err, const uf_rows *detail, const uf_rows *totals, const char *spec, uf_rows *out)
{
    UF_BEGIN(c, err);
    static const char *const allowed[] = {"key", "value", "tkey", "tvalue", "header", "total_header", "trim", NULL};
    static const char *const required[] = {"key", "value", "tkey", "tvalue", NULL};
    static const char *const names[] = {"key", "value", "tkey", "tvalue"};
    uf_spec *sp;
    int cs[4], h, th, trim, i;
    size_t cnt, tcnt, k;
    uf_mg_drow *drows, *trows;
    uf_map *sums, *tkeys;
    size_t *bad_rows;
    size_t nbad = 0;
    uf_tb t201, t202, t203a, t203b;
    out->rows = NULL;
    out->n = 0;
    sp = uf_spec_parse(&c, spec, allowed, required, NULL);
    for (i = 0; i < 4; i++) {
        const char *v = uf_spec_get(sp, names[i]);
        size_t len = strlen(v), j;
        int x = 0;
        if (len == 0 || len > 4 || v[0] == '0') uf_invalid_code(&c, UF_VALIDATE_E_BAD_SUM_COLUMN, names[i]);
        for (j = 0; j < len; j++) {
            if (v[j] < '0' || v[j] > '9') uf_invalid_code(&c, UF_VALIDATE_E_BAD_SUM_COLUMN, names[i]);
            x = x * 10 + (v[j] - '0');
        }
        if (x > UF_MG_MAX_COLS) uf_invalid_code(&c, UF_VALIDATE_E_BAD_SUM_COLUMN, names[i]);
        cs[i] = x;
    }
    h = (int)uf_mg_opt_int(&c, sp, "header", 0, 1, 0);
    th = (int)uf_mg_opt_int(&c, sp, "total_header", 0, 1, 0);
    trim = (int)uf_mg_opt_int(&c, sp, "trim", 0, 1, 0);
    drows = uf_mg_data_rows(&c, detail, h, &cnt);
    sums = uf_map_new(&c);
    bad_rows = (size_t *)uf_alloc(&c, (cnt + 1) * sizeof(size_t));
    for (k = 0; k < cnt; k++) {
        const char *key = uf_mg_cell(drows[k].row, (size_t)cs[0]), *v;
        dsum *s;
        if (trim) key = uf_mg_strip(&c, key);
        s = (dsum *)uf_map_get(sums, key);
        if (!s) {
            s = (dsum *)uf_alloc(&c, sizeof *s);
            s->key = key;
            uf_map_put(&c, sums, key, s, NULL);
        }
        v = uf_mg_cell(drows[k].row, (size_t)cs[1]);
        if (uf_mg_is_ws(v)) continue;
        {
            uf_mg_dec d;
            if (uf_mg_try_read_number(&c, v, 0, &d, NULL) != 0) {
                bad_rows[nbad++] = k;
            } else {
                if (s->n == s->cap) s->v = (uf_mg_dec *)uf_grow(&c, s->v, &s->cap, s->n + 1, sizeof(uf_mg_dec));
                s->v[s->n++] = d;
            }
        }
    }
    uf_tb_init(&t201);
    uf_tb_init(&t202);
    uf_tb_init(&t203a);
    uf_tb_init(&t203b);
    for (k = 0; k < nbad; k++)
        add5(&c, &t203a, u2s(&c, drows[bad_rows[k]].n), uf_sprintf(&c, "%d", cs[1]), "203", uf_vd_reason(203),
             uf_mg_cell(drows[bad_rows[k]].row, (size_t)cs[1]));
    trows = uf_mg_data_rows(&c, totals, th, &tcnt);
    tkeys = uf_map_new(&c);
    for (k = 0; k < tcnt; k++) {
        const char *key = uf_mg_cell(trows[k].row, (size_t)cs[2]), *tv = uf_mg_cell(trows[k].row, (size_t)cs[3]);
        dsum *s;
        uf_mg_dec t, sd, *parts;
        size_t np, q;
        int sc;
        uf_big *tot;
        if (trim) key = uf_mg_strip(&c, key);
        if (!uf_map_has(tkeys, key)) uf_map_put(&c, tkeys, key, (void *)key, NULL);
        if (uf_mg_is_ws(tv)) continue;
        if (uf_mg_try_read_number(&c, tv, 0, &t, NULL) != 0) {
            add5(&c, &t203b, u2s(&c, trows[k].n), uf_sprintf(&c, "%d", cs[3]), "203", uf_vd_reason(203), tv);
            continue;
        }
        s = (dsum *)uf_map_get(sums, key);
        np = s ? s->n : 0;
        parts = (uf_mg_dec *)uf_alloc(&c, (np + 1) * sizeof *parts);
        for (q = 0; q < np; q++) parts[q] = s->v[q];
        parts[np].v = uf_big_from_ll(&c, 0);
        parts[np].s = 0;
        tot = uf_mg_sum_scaled(&c, parts, np + 1, 0, &sc);
        sd.v = tot;
        sd.s = sc;
        if (uf_mg_dec_cmp(&c, t, sd) != 0)
            add5(&c, &t201, u2s(&c, trows[k].n), uf_sprintf(&c, "%d", cs[3]), "201", uf_vd_reason(201),
                 uf_sprintf(&c, "%s/%s", tv, uf_mg_fmt_dec(&c, tot, sc)));
    }
    for (k = 0; k < cnt; k++) {
        const char *key = uf_mg_cell(drows[k].row, (size_t)cs[0]);
        if (trim) key = uf_mg_strip(&c, key);
        if (!uf_map_has(tkeys, key))
            add5(&c, &t202, u2s(&c, drows[k].n), uf_sprintf(&c, "%d", cs[0]), "202", uf_vd_reason(202), uf_mg_cell(drows[k].row, (size_t)cs[0]));
    }
    /* e201 + e202 + out203 + t203 の順に 1 つの表にする */
    {
        uf_tb all;
        uf_tb *parts4[4];
        size_t p, q;
        parts4[0] = &t201;
        parts4[1] = &t202;
        parts4[2] = &t203a;
        parts4[3] = &t203b;
        uf_tb_init(&all);
        for (p = 0; p < 4; p++)
            for (q = 0; q < parts4[p]->n; q++) uf_tb_add(&c, &all, parts4[p]->rows[q].cells, parts4[p]->rows[q].n);
        uf_rows_out(&c, &all, out);
    }
    return UF_END(c, err);
}

int uf_validate_table_check_sum(uf_err *err, const uf_rows *detail, const uf_rows *totals, const char *spec,
                                uf_rows *out)
{
    int rc = uf_validate_table_check_sum_body(err, detail, totals, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_VALIDATE_LOOK_TABLE_CHECK_SUM, "nns", (detail ? detail->n : (size_t)0), (totals ? totals->n : (size_t)0), spec);
    return rc;
}
