/* JP Hikari Kit 階層コード hiercode（C 版）。手本は python/hikarikit/hiercode/code.py。 */
#include "uf_hiercode.h"

#include <stdlib.h>
#include <string.h>

#include "uf_tree.h"
#include "uf_tree_load.h"
#include "uf_com_errors.h"
#include "uf_hiercode_errors.h"
#include "uf_look.h"
#include "uf_hiercode_look.h"

#define LEVEL_MAX 8
#define WIDTH_MAX 6
#define TOTAL_MAX 24

static const char ALNUM[] = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ";

typedef struct { int w[LEVEL_MAX]; int K; const char *sep; int pad; int alnum; } cfg_t;
typedef struct { char **s; size_t n; } segs_t;

static cfg_t *cfg_of(uf_ctx *c, const char *spec)
{
    static const char *const known[] = {"widths", "sep", "pad", "chars", NULL};
    static const char *const req[] = {"widths", NULL};
    static const char *const seps[] = {"", "-", ".", "/", "_", ":", NULL};
    cfg_t *g = (cfg_t *)uf_alloc(c, sizeof *g);
    uf_spec *sp = uf_spec_parse(c, spec, known, req, NULL);
    const char *ws = uf_spec_get(sp, "widths"), *p, *sep, *ch;
    int i, mn = 99, mx = 0, tot = 0, ok = 1, n = 1, found = 0;
    for (p = ws; *p; p++) if (*p == ',') n++;
    /* widths は 1 桁の数字をカンマで並べたもの */
    for (i = 0, p = ws; ; i++) {
        if (!(p[0] >= '0' && p[0] <= '9') || !(p[1] == ',' || p[1] == '\0')) { ok = 0; break; }
        if (i < LEVEL_MAX) g->w[i] = p[0] - '0';
        p += 1;
        if (*p == '\0') break;
        p++;
    }
    if (!ok || n > LEVEL_MAX) uf_invalid_code(c, UF_HIERCODE_E_BAD_WIDTHS, "widths");
    g->K = n;
    for (i = 0; i < n; i++) {
        if (g->w[i] < mn) mn = g->w[i];
        if (g->w[i] > mx) mx = g->w[i];
        tot += g->w[i];
    }
    if (mn < 1 || mx > WIDTH_MAX || tot > TOTAL_MAX) uf_invalid_code(c, UF_HIERCODE_E_BAD_WIDTHS, "widths");
    sep = uf_spec_has(sp, "sep") ? uf_spec_get(sp, "sep") : "";
    for (i = 0; seps[i]; i++) if (strcmp(seps[i], sep) == 0) found = 1;
    if (!found) uf_invalid_code(c, UF_HIERCODE_E_BAD_SEP, "sep");
    g->sep = sep;
    g->pad = (int)uf_spec_int(c, sp, "pad", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_hi = 1, .hi = 1, .has_def = 1, .def = 0});
    ch = uf_spec_has(sp, "chars") ? uf_spec_get(sp, "chars") : "digit";
    if (strcmp(ch, "digit") != 0 && strcmp(ch, "alnum") != 0) uf_invalid_code(c, UF_HIERCODE_E_BAD_CHARS, "chars");
    g->alnum = strcmp(ch, "alnum") == 0;
    return g;
}

static int okseg(const char *s, int w, const cfg_t *g)
{
    size_t i;
    if (strlen(s) != (size_t)w) return 0;
    for (i = 0; s[i]; i++) {
        if (g->alnum) { if (!strchr(ALNUM, s[i])) return 0; }
        else if (!(s[i] >= '0' && s[i] <= '9')) return 0;
    }
    return 1;
}

static int is_zero_seg(const char *s, int w)
{
    int i;
    for (i = 0; i < w; i++) if (s[i] != '0') return 0;
    return 1;
}

/* コード → 段ごとの文字列。誤りは !INVALID（場所なし） */
static segs_t parse_code(uf_ctx *c, const char *code, const cfg_t *g)
{
    segs_t parts, segs;
    size_t i;
    if (code[0] == '\0') uf_invalid_code(c, UF_HIERCODE_E_CODE_EMPTY, NULL);
    parts.s = (char **)uf_alloc(c, (strlen(code) + 2) * sizeof(char *));
    parts.n = 0;
    if (g->sep[0] != '\0') {
        const char *p = code, *q;
        for (;;) {
            q = strchr(p, g->sep[0]);
            parts.s[parts.n++] = uf_strndup(c, p, q ? (size_t)(q - p) : strlen(p));
            if (!q) break;
            p = q + 1;
        }
    } else {
        size_t n = uf_utf8_len(code), tot = 0;   /* 長さ・切り出しはコードポイントで数える（手本と同じ） */
        const char *cur = code;
        int cuts[LEVEL_MAX], L = 0, k;
        for (k = 0; k < g->K; k++) { tot += (size_t)g->w[k]; cuts[k] = (int)tot; }
        if (g->pad == 1) {
            if (n != tot) uf_invalid_code(c, UF_HIERCODE_E_BAD_CODE_LENGTH, NULL);
            L = g->K;
        } else {
            int found = 0;
            for (k = 0; k < g->K; k++) if ((size_t)cuts[k] == n) { L = k + 1; found = 1; break; }
            if (!found) uf_invalid_code(c, UF_HIERCODE_E_BAD_CODE_LENGTH, NULL);
        }
        for (k = 0; k < L; k++) {
            const char *nx = uf_utf8_skip(cur, (size_t)g->w[k]);
            parts.s[parts.n++] = uf_strndup(c, cur, (size_t)(nx - cur));
            cur = nx;
        }
    }
    if (g->pad == 1) { if (parts.n != (size_t)g->K) uf_invalid_code(c, UF_HIERCODE_E_BAD_LEVEL_COUNT, NULL); }
    else if (parts.n > (size_t)g->K) uf_invalid_code(c, UF_HIERCODE_E_BAD_LEVEL_COUNT, NULL);
    for (i = 0; i < parts.n; i++) if (!okseg(parts.s[i], g->w[i], g)) uf_invalid_code(c, UF_HIERCODE_E_BAD_SEGMENT, NULL);
    segs = parts;
    if (g->pad == 1) while (segs.n > 0 && is_zero_seg(segs.s[segs.n - 1], g->w[segs.n - 1])) segs.n--;
    if (segs.n == 0) uf_invalid_code(c, UF_HIERCODE_E_ZERO_SEGMENT, NULL);
    for (i = 0; i < segs.n; i++) if (is_zero_seg(segs.s[i], g->w[i])) uf_invalid_code(c, UF_HIERCODE_E_ZERO_SEGMENT, NULL);
    return segs;
}

/* 先頭 n 段をコードの文字列に */
static char *fmt_code(uf_ctx *c, char *const *segs, size_t n, const cfg_t *g)
{
    uf_sb sb;
    size_t i;
    int k;
    uf_sb_init(c, &sb);
    for (i = 0; i < n; i++) {
        if (i) uf_sb_put(c, &sb, g->sep);
        uf_sb_put(c, &sb, segs[i]);
    }
    if (g->pad == 1) {
        for (k = (int)n; k < g->K; k++) {
            int j;
            if (k > 0) uf_sb_put(c, &sb, g->sep);
            for (j = 0; j < g->w[k]; j++) uf_sb_putc(c, &sb, '0');
        }
    }
    return (char *)uf_sb_str(c, &sb);
}

static long long segval(const char *s, const cfg_t *g)
{
    long long v = 0;
    for (; *s; s++) v = v * (g->alnum ? 36 : 10) + (g->alnum ? (long long)(strchr(ALNUM, *s) - ALNUM) : *s - '0');
    return v;
}

static char *segstr(uf_ctx *c, long long v, int w, const cfg_t *g)
{
    char tmp[40], *out;
    size_t n = 0, i;
    long long x = v;
    if (v < 1) uf_invalid_code(c, UF_HIERCODE_E_BAD_SEGMENT, NULL);
    if (g->alnum) {
        while (x) { tmp[n++] = ALNUM[x % 36]; x /= 36; }
    } else {
        while (x) { tmp[n++] = (char)('0' + x % 10); x /= 10; }
    }
    if (n > (size_t)w) uf_range_code(c, UF_HIERCODE_E_SEGMENT_OVERFLOW);
    out = (char *)uf_alloc(c, (size_t)w + 1);
    for (i = 0; i < (size_t)w; i++) out[i] = i < (size_t)w - n ? '0' : tmp[n - 1 - (i - ((size_t)w - n))];
    return out;
}

static void list_out(uf_ctx *c, char **items, size_t n, uf_row *out)
{
    size_t i;
    char **cells = (char **)uf_xalloc(c, (n ? n : 1) * sizeof *cells);
    for (i = 0; i < n; i++) cells[i] = uf_xstrdup(c, items[i]);
    out->cells = cells;
    out->n = n;
}

static int uf_hiercode_validate_body(uf_err *err, const char *code, const char *spec, int *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cfg_t *g = cfg_of(c, spec);
    uf_ctx probe;
    uf_ctx_init(&probe);
    if (setjmp(probe.jb) != 0) {
        /* INVALID（場所なし）だけ false。それ以外は投げ直す */
        uf_err e2;
        int rc;
        uf_err_init(&e2);
        rc = uf_ctx_fail(&probe, &e2);
        if (rc == UF_ERR_INVALID && e2.where == NULL) {
            uf_err_free(&e2);
            *out = 0;
            return UF_END(cx, err);
        }
        if (e2.where) (void)uf_adopt(c, e2.where);   /* 場所の文字列は文脈に預ける（投げたあとで解放される） */
        uf_throw_code(c, e2.code, rc, e2.where, e2.msg);
    }
    (void)parse_code(&probe, code, g);
    uf_ctx_done(&probe, NULL);
    *out = 1;
    return UF_END(cx, err);
}

int uf_hiercode_validate(uf_err *err, const char *code, const char *spec, int *out)
{
    int rc = uf_hiercode_validate_body(err, code, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_HIERCODE_LOOK_CODE_VALIDATE, "ss", code, spec);
    return rc;
}

static int uf_hiercode_level_body(uf_err *err, const char *code, const char *spec, long long *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cfg_t *g = cfg_of(c, spec);
    *out = (long long)parse_code(c, code, g).n;
    return UF_END(cx, err);
}

int uf_hiercode_level(uf_err *err, const char *code, const char *spec, long long *out)
{
    int rc = uf_hiercode_level_body(err, code, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_HIERCODE_LOOK_CODE_LEVEL, "ss", code, spec);
    return rc;
}

static int uf_hiercode_segments_body(uf_err *err, const char *code, const char *spec, uf_row *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cfg_t *g = cfg_of(c, spec);
    segs_t s;
    out->cells = NULL;
    out->n = 0;
    s = parse_code(c, code, g);
    list_out(c, s.s, s.n, out);
    return UF_END(cx, err);
}

int uf_hiercode_segments(uf_err *err, const char *code, const char *spec, uf_row *out)
{
    int rc = uf_hiercode_segments_body(err, code, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_HIERCODE_LOOK_CODE_SEGMENTS, "ss", code, spec);
    return rc;
}

static int uf_hiercode_join_body(uf_err *err, char *const *segments, size_t n, const char *spec, char **out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cfg_t *g = cfg_of(c, spec);
    size_t i;
    *out = NULL;
    uf_sc_need_list(c, n, 0);
    if (n == 0 || n > (size_t)g->K) uf_invalid_code(c, UF_HIERCODE_E_BAD_LEVEL_COUNT, NULL);
    for (i = 0; i < n; i++)
        if (!okseg(segments[i], g->w[i], g) || is_zero_seg(segments[i], g->w[i])) uf_invalid_code(c, UF_HIERCODE_E_BAD_SEGMENT, NULL);
    *out = uf_xstrdup(c, fmt_code(c, segments, n, g));
    return UF_END(cx, err);
}

int uf_hiercode_join(uf_err *err, char *const *segments, size_t n, const char *spec, char **out)
{
    int rc = uf_hiercode_join_body(err, segments, n, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_HIERCODE_LOOK_CODE_JOIN, "ns", (size_t)n, spec);
    return rc;
}

static int uf_hiercode_parent_body(uf_err *err, const char *code, const char *spec, char **out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cfg_t *g = cfg_of(c, spec);
    segs_t s = parse_code(c, code, g);
    *out = NULL;
    if (s.n > 1) *out = uf_xstrdup(c, fmt_code(c, s.s, s.n - 1, g));
    return UF_END(cx, err);
}

int uf_hiercode_parent(uf_err *err, const char *code, const char *spec, char **out)
{
    int rc = uf_hiercode_parent_body(err, code, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_HIERCODE_LOOK_CODE_PARENT, "ss", code, spec);
    return rc;
}

static int uf_hiercode_ancestors_body(uf_err *err, const char *code, const char *spec, uf_row *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cfg_t *g = cfg_of(c, spec);
    segs_t s;
    char **res;
    size_t k, m = 0;
    out->cells = NULL;
    out->n = 0;
    s = parse_code(c, code, g);
    res = (char **)uf_alloc(c, (s.n + 1) * sizeof *res);
    for (k = s.n - 1; k >= 1; k--) res[m++] = fmt_code(c, s.s, k, g);
    list_out(c, res, m, out);
    return UF_END(cx, err);
}

int uf_hiercode_ancestors(uf_err *err, const char *code, const char *spec, uf_row *out)
{
    int rc = uf_hiercode_ancestors_body(err, code, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_HIERCODE_LOOK_CODE_ANCESTORS, "ss", code, spec);
    return rc;
}

static int uf_hiercode_is_ancestor_body(uf_err *err, const char *a, const char *b, const char *spec, int *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cfg_t *g = cfg_of(c, spec);
    segs_t sa = parse_code(c, a, g), sb = parse_code(c, b, g);
    size_t i;
    int ok = sa.n < sb.n;
    for (i = 0; ok && i < sa.n; i++) if (strcmp(sa.s[i], sb.s[i]) != 0) ok = 0;
    *out = ok;
    return UF_END(cx, err);
}

int uf_hiercode_is_ancestor(uf_err *err, const char *a, const char *b, const char *spec, int *out)
{
    int rc = uf_hiercode_is_ancestor_body(err, a, b, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_HIERCODE_LOOK_CODE_IS_ANCESTOR, "sss", a, b, spec);
    return rc;
}

typedef struct { segs_t segs; size_t i; const char *orig; } keyed;

static int cmp_keyed(const void *a, const void *b)
{
    const keyed *p = (const keyed *)a, *q = (const keyed *)b;
    size_t i, m = p->segs.n < q->segs.n ? p->segs.n : q->segs.n;
    for (i = 0; i < m; i++) {
        int k = strcmp(p->segs.s[i], q->segs.s[i]);
        if (k) return k;
    }
    if (p->segs.n != q->segs.n) return p->segs.n < q->segs.n ? -1 : 1;
    return p->i < q->i ? -1 : p->i > q->i ? 1 : 0;
}

static int uf_hiercode_sort_body(uf_err *err, char *const *codes, size_t n, const char *spec, uf_row *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cfg_t *g = cfg_of(c, spec);
    keyed *ks;
    char **res;
    size_t i;
    out->cells = NULL;
    out->n = 0;
    uf_sc_need_list(c, n, 0);
    ks = (keyed *)uf_alloc(c, (n ? n : 1) * sizeof *ks);
    for (i = 0; i < n; i++) { ks[i].segs = parse_code(c, codes[i], g); ks[i].i = i; ks[i].orig = codes[i]; }
    qsort(ks, n, sizeof *ks, cmp_keyed);
    res = (char **)uf_alloc(c, (n ? n : 1) * sizeof *res);
    for (i = 0; i < n; i++) res[i] = (char *)ks[i].orig;
    list_out(c, res, n, out);
    return UF_END(cx, err);
}

int uf_hiercode_sort(uf_err *err, char *const *codes, size_t n, const char *spec, uf_row *out)
{
    int rc = uf_hiercode_sort_body(err, codes, n, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_HIERCODE_LOOK_CODE_SORT, "ns", (size_t)n, spec);
    return rc;
}

static int uf_hiercode_to_table_body(uf_err *err, char *const *codes, size_t n, const char *spec, uf_rows *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cfg_t *g = cfg_of(c, spec);
    uf_tb tb;
    size_t i;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_list(c, n, 0);
    uf_tb_init(&tb);
    for (i = 0; i < n; i++) {
        segs_t s = parse_code(c, codes[i], g);
        uf_tb_addv(c, &tb, codes[i], s.n > 1 ? fmt_code(c, s.s, s.n - 1, g) : "", (const char *)NULL);
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_hiercode_to_table(uf_err *err, char *const *codes, size_t n, const char *spec, uf_rows *out)
{
    int rc = uf_hiercode_to_table_body(err, codes, n, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_HIERCODE_LOOK_CODE_TO_TABLE, "ns", (size_t)n, spec);
    return rc;
}

typedef struct { size_t k; size_t no; segs_t psegs; } frame;

static int uf_hiercode_from_table_body(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cfg_t *g = cfg_of(c, spec);
    uf_tree_t *t;
    uf_tb tb;
    frame *st;
    size_t sp = 0, i;
    out->rows = NULL;
    out->n = 0;
    uf_sc_need_rows(c, table->n, 0);
    t = uf_tree_load(c, table, 0);
    uf_tb_init(&tb);
    st = (frame *)uf_alloc(c, (t->n + 1) * sizeof *st);
    for (i = t->nroots; i > 0; i--) {
        st[sp].k = t->roots[i - 1];
        st[sp].no = i;
        st[sp].psegs.s = NULL;
        st[sp].psegs.n = 0;
        sp++;
    }
    while (sp > 0) {
        frame f = st[--sp];
        size_t L = f.psegs.n + 1, b, e;
        segs_t segs;
        if (L > (size_t)g->K) uf_range_code(c, UF_HIERCODE_E_TOO_MANY_LEVELS);
        segs.s = (char **)uf_alloc(c, L * sizeof(char *));
        if (f.psegs.n) memcpy(segs.s, f.psegs.s, f.psegs.n * sizeof(char *));
        segs.s[L - 1] = segstr(c, (long long)f.no, g->w[L - 1], g);
        segs.n = L;
        uf_tb_addv(c, &tb, t->row[f.k]->cells[0], fmt_code(c, segs.s, segs.n, g), (const char *)NULL);
        b = t->kstart[f.k];
        e = t->kstart[f.k + 1];
        for (i = e - b; i > 0; i--) {
            st[sp].k = t->klist[b + i - 1];
            st[sp].no = i;
            st[sp].psegs = segs;
            sp++;
        }
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_hiercode_from_table(uf_err *err, const uf_rows *table, const char *spec, uf_rows *out)
{
    int rc = uf_hiercode_from_table_body(err, table, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_HIERCODE_LOOK_CODE_FROM_TABLE, "ns", (table ? table->n : (size_t)0), spec);
    return rc;
}

static int cmp_ll(const void *a, const void *b)
{
    long long x = *(const long long *)a, y = *(const long long *)b;
    return x < y ? -1 : x > y ? 1 : 0;
}

static int uf_hiercode_next_sibling_body(uf_err *err, char *const *codes, size_t n, const char *parent, const char *spec, long long fill,
                             char **out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    cfg_t *g = cfg_of(c, spec);
    segs_t *cs, ps;
    size_t i, L, nu = 0, j;
    long long *used, v;
    *out = NULL;
    if (fill < 0 || fill > 1) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
    uf_sc_need_list(c, n, 0);
    cs = (segs_t *)uf_alloc(c, (n ? n : 1) * sizeof *cs);
    for (i = 0; i < n; i++) cs[i] = parse_code(c, codes[i], g);
    ps.s = NULL;
    ps.n = 0;
    if (parent[0] != '\0') ps = parse_code(c, parent, g);
    L = ps.n + 1;
    if (L > (size_t)g->K) uf_range_code(c, UF_HIERCODE_E_TOO_MANY_LEVELS);
    used = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *used);
    for (i = 0; i < n; i++) {
        int same = cs[i].n == L;
        for (j = 0; same && j + 1 < L; j++) if (strcmp(cs[i].s[j], ps.s[j]) != 0) same = 0;
        if (same) used[nu++] = segval(cs[i].s[L - 1], g);
    }
    qsort(used, nu, sizeof *used, cmp_ll);
    if (fill == 0) {
        v = (nu ? used[nu - 1] : 0) + 1;
    } else {
        v = 1;
        for (i = 0; i < nu; i++) if (used[i] == v) v++;
    }
    {
        char **segs = (char **)uf_alloc(c, L * sizeof *segs);
        if (ps.n) memcpy(segs, ps.s, ps.n * sizeof *segs);
        segs[L - 1] = segstr(c, v, g->w[L - 1], g);
        *out = uf_xstrdup(c, fmt_code(c, segs, L, g));
    }
    return UF_END(cx, err);
}

int uf_hiercode_next_sibling(uf_err *err, char *const *codes, size_t n, const char *parent, const char *spec,
                             long long fill, char **out)
{
    int rc = uf_hiercode_next_sibling_body(err, codes, n, parent, spec, fill, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_HIERCODE_LOOK_CODE_NEXT_SIBLING, "nssl", (size_t)n, parent, spec, (long long)fill);
    return rc;
}
