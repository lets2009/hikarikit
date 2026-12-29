/* 実行役の共通部分: 値の読み書き・関数の表・1 行の処理・main */
#include <ctype.h>
#include <errno.h>
#include <limits.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "rn.h"
#include "uf_error.h"
#include "rn_com_errors.h"
#include "uf_com_errors.h"

#define VERSION "1.0.0"
#define MAX_ARGS 16

void rn_register_all(void); /* build/runner/modules.c（Makefile が作る） */

/* ---- 関数の表 --------------------------------------------------------- */

static rn_entry *g_funcs = NULL;
static size_t g_nfuncs = 0, g_capfuncs = 0;

static const char **g_exids = NULL;
static size_t g_nex = 0, g_capex = 0;

/* 拡充の新しいモジュールの関数: long の引数の −2^63 を !INVALID にする（docs/boundary-rules.md §3.1） */
void rn_register_ex(const rn_entry *tbl, size_t n)
{
    size_t i;
    rn_register(tbl, n);
    for (i = 0; i < n; i++) {
        if (g_nex == g_capex) {
            size_t nc = g_capex ? g_capex * 2 : 128;
            const char **ne = (const char **)realloc(g_exids, nc * sizeof *ne);
            if (!ne) { fputs("メモリが足りません\n", stderr); exit(1); }
            g_exids = ne;
            g_capex = nc;
        }
        g_exids[g_nex++] = tbl[i].id;
    }
}

static int is_ex(const char *id)
{
    size_t i;
    for (i = 0; i < g_nex; i++) if (strcmp(g_exids[i], id) == 0) return 1;
    return 0;
}

void rn_register(const rn_entry *tbl, size_t n)
{
    size_t i;
    for (i = 0; i < n; i++) {
        if (g_nfuncs == g_capfuncs) {
            size_t nc = g_capfuncs ? g_capfuncs * 2 : 128;
            rn_entry *nf = (rn_entry *)realloc(g_funcs, nc * sizeof *nf);
            if (!nf) { fputs("メモリが足りません\n", stderr); exit(1); }
            g_funcs = nf;
            g_capfuncs = nc;
        }
        g_funcs[g_nfuncs++] = tbl[i];
    }
}

static int cmp_entry(const void *a, const void *b)
{
    return strcmp(((const rn_entry *)a)->id, ((const rn_entry *)b)->id);
}

static const rn_entry *find_func(const char *id)
{
    rn_entry key;
    key.id = id; key.types = NULL; key.fn = NULL;
    return (const rn_entry *)bsearch(&key, g_funcs, g_nfuncs, sizeof *g_funcs, cmp_entry);
}

/* ---- 出力 ------------------------------------------------------------- */

static void *xmalloc(size_t n)
{
    void *p = malloc(n ? n : 1);
    if (!p) { fputs("メモリが足りません\n", stderr); exit(1); }
    return p;
}

static void buf_reserve(rn_buf *o, size_t extra)
{
    if (o->len + extra + 1 > o->cap) {
        size_t nc = o->cap ? o->cap : 256;
        char *np;
        while (nc < o->len + extra + 1) nc *= 2;
        np = (char *)realloc(o->p, nc);
        if (!np) { fputs("メモリが足りません\n", stderr); exit(1); }
        o->p = np;
        o->cap = nc;
    }
}

void rn_putn(rn_buf *o, const char *s, size_t n)
{
    buf_reserve(o, n);
    memcpy(o->p + o->len, s, n);
    o->len += n;
    o->p[o->len] = '\0';
}

void rn_put(rn_buf *o, const char *s) { rn_putn(o, s, strlen(s)); }
void rn_putc(rn_buf *o, char c) { rn_putn(o, &c, 1); }

void rn_put_ll(rn_buf *o, long long v)
{
    char t[32];
    snprintf(t, sizeof t, "%lld", v);
    rn_put(o, t);
}

void rn_put_bool(rn_buf *o, int v) { rn_put(o, v ? "true" : "false"); }

void rn_put_date(rn_buf *o, int y, int m, int d)
{
    char t[48];
    snprintf(t, sizeof t, "%04d-%02d-%02d", y, m, d);
    rn_put(o, t);
}

static void put_escaped(rn_buf *o, const char *s, int cell)
{
    for (; *s; s++) {
        switch (*s) {
        case '\\': rn_put(o, "\\\\"); break;
        case '\t': rn_put(o, "\\t"); break;
        case '\n': rn_put(o, "\\n"); break;
        case '\r': rn_put(o, "\\r"); break;
        case ';':  if (cell) rn_put(o, "\\;"); else rn_putc(o, *s); break;
        case '|':  if (cell) rn_put(o, "\\|"); else rn_putc(o, *s); break;
        default:   rn_putc(o, *s); break;
        }
    }
}

void rn_put_str(rn_buf *o, const char *s) { put_escaped(o, s, 0); }
void rn_put_cell(rn_buf *o, const char *s) { put_escaped(o, s, 1); }

void rn_put_hex(rn_buf *o, const unsigned char *b, size_t n)
{
    static const char hx[] = "0123456789abcdef";
    size_t i;
    buf_reserve(o, n * 2);
    for (i = 0; i < n; i++) {
        o->p[o->len++] = hx[b[i] >> 4];
        o->p[o->len++] = hx[b[i] & 15];
    }
    o->p[o->len] = '\0';
}

void rn_put_null(rn_buf *o) { rn_put(o, "!NULL"); }

/* ---- エラー ----------------------------------------------------------- */

static void one_line(char *s)
{
    for (; *s; s++) if (*s == '\t' || *s == '\r' || *s == '\n') *s = ' ';
}

int rn_fail(rn_err *e, const char *code, const char *msg)
{
    snprintf(e->code, sizeof e->code, "%s", code);
    snprintf(e->msg, sizeof e->msg, "%s", msg);
    return 1;
}

int rn_failf(rn_err *e, const char *code, const char *fmt, ...)
{
    va_list ap;
    snprintf(e->code, sizeof e->code, "%s", code);
    va_start(ap, fmt);
    vsnprintf(e->msg, sizeof e->msg, fmt, ap);
    va_end(ap);
    return 1;
}

static const rn_ret **g_ret = NULL;
static size_t *g_retn = NULL, g_nret = 0;

void rn_register_returns(const rn_ret *tbl, size_t n)
{
    g_ret = (const rn_ret **)realloc((void *)g_ret, (g_nret + 1) * sizeof *g_ret);
    g_retn = (size_t *)realloc(g_retn, (g_nret + 1) * sizeof *g_retn);
    if (!g_ret || !g_retn) { fprintf(stderr, "メモリが足りません\n"); exit(2); }
    g_ret[g_nret] = tbl;
    g_retn[g_nret++] = n;
}

const char *rn_kind_of(int rc, const char *code)
{
    size_t i, j;
    if (code) {
        for (i = 0; i < g_nret; i++)
            for (j = 0; j < g_retn[i]; j++)
                if (g_ret[i][j].rc == rc && strcmp(g_ret[i][j].code, code) == 0) return g_ret[i][j].kind;
    }
    switch (rc) {
    case UF_ERR_RANGE:   return "!RANGE";
    case UF_ERR_INVALID: return "!INVALID";
    case UF_ERR_PARSE:   return "!PARSE";
    default:             return NULL;
    }
}

int rn_enum_fail(rn_err *e, const char *what)
{
    return rn_failf(e, "!INVALID", "[%s] %s", UF_COM_E_BAD_ENUM, what);
}

int rn_rc_code(rn_err *e, int rc)
{
    const char *code = uf_last_error_code();
    const char *kind = rn_kind_of(rc, code);
    if (!code) return rn_failf(e, "!INTERNAL", "エラー番号がありません（戻り値 %d）", rc);
    if (!kind) return rn_failf(e, "!INTERNAL", "[%s] 想定外の戻り値 %d", code, rc);
    return rn_failf(e, kind, "[%s] 戻り値 %d%s", code, rc, uf_last_error_detail());   /* 末尾の「（引数 …）」は製品が付けたものをそのまま出す */
}

int rn_int(const rn_val *v)
{
    if (v->n > INT_MAX) return INT_MAX;
    if (v->n < INT_MIN) return INT_MIN;
    return (int)v->n;
}

/* ---- 値の読み取り ------------------------------------------------------ */

static char *dup_n(const char *s, size_t n)
{
    char *p = (char *)xmalloc(n + 1);
    memcpy(p, s, n);
    p[n] = '\0';
    return p;
}

/* string 型: \t \n \\ をもどす（ほかの「\」はそのまま） */
static char *unescape_str(const char *s)
{
    char *out = (char *)xmalloc(strlen(s) + 1), *w = out;
    while (*s) {
        if (*s == '\\' && (s[1] == 't' || s[1] == 'n' || s[1] == 'r' || s[1] == '\\')) {
            *w++ = s[1] == 't' ? '\t' : s[1] == 'n' ? '\n' : s[1] == 'r' ? '\r' : '\\';
            s += 2;
        } else {
            *w++ = *s++;
        }
    }
    *w = '\0';
    return out;
}

/* セル用: \; \| \\ \t \n をもどす */
static char *unescape_cell(const char *s, size_t n)
{
    char *out = (char *)xmalloc(n + 1), *w = out;
    size_t i = 0;
    while (i < n) {
        if (s[i] == '\\' && i + 1 < n && strchr(";|\\tnr", s[i + 1]) && s[i + 1] != '\0') {
            char c = s[i + 1];
            *w++ = c == 't' ? '\t' : c == 'n' ? '\n' : c == 'r' ? '\r' : c;
            i += 2;
        } else {
            *w++ = s[i++];
        }
    }
    *w = '\0';
    return out;
}

/* 「\」で始まる 2 文字を 1 つとして sep で区切る。各要素の [開始, 長さ] を返す */
typedef struct { const char *p; size_t n; } span;

static span *split_unescaped(const char *s, char sep, size_t *count)
{
    size_t cap = 8, n = 0, i = 0, start = 0, len = strlen(s);
    span *v = (span *)xmalloc(cap * sizeof *v);
    for (;;) {
        if (i >= len || s[i] == sep) {
            if (n == cap) {
                span *nv;
                cap *= 2;
                nv = (span *)xmalloc(cap * sizeof *nv);
                memcpy(nv, v, n * sizeof *v);
                free(v);
                v = nv;
            }
            v[n].p = s + start;
            v[n].n = i - start;
            n++;
            if (i >= len) break;
            i++;
            start = i;
        } else if (s[i] == '\\' && i + 1 < len) {
            i += 2;
        } else {
            i++;
        }
    }
    *count = n;
    return v;
}

static int is_digits(const char *s, size_t from, size_t to)
{
    size_t i;
    for (i = from; i < to; i++) if (s[i] < '0' || s[i] > '9') return 0;   /* ASCII の 0〜9 だけ（全角は受けない） */
    return 1;
}

static int days_in(int y, int m)
{
    static const int dm[12] = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31};
    if (m == 2 && ((y % 4 == 0 && y % 100 != 0) || y % 400 == 0)) return 29;
    return dm[m - 1];
}

/* 0: 形が違う（!PROTOCOL）、1: 読めた、2: 形は合うが存在しない日（!INVALID） */
static int parse_date(const char *s, rn_date *dt)
{
    size_t n = strlen(s);
    int y, m, d;
    if (n != 10 || s[4] != '-' || s[7] != '-' || !is_digits(s, 0, 4) || !is_digits(s, 5, 7) || !is_digits(s, 8, 10))
        return 0;
    y = atoi(s);
    m = atoi(s + 5);
    d = atoi(s + 8);
    if (y < 1 || m < 1 || m > 12 || d < 1 || d > days_in(y, m)) return 2;
    dt->y = y; dt->m = m; dt->d = d;
    return 1;
}

/* -?[0-9]+ で、bits（32 か 64）ビットの符号付き整数に入るものだけ。外は 0（!PROTOCOL） */
static int parse_int(const char *s, int bits, long long *out)
{
    size_t i = 0, n = strlen(s);
    int neg = 0;
    unsigned long long acc = 0, limit;
    if (n == 0) return 0;
    if (s[0] == '-') { neg = 1; i = 1; }
    if (i >= n || !is_digits(s, i, n)) return 0;
    limit = bits == 32 ? 2147483647ULL : 9223372036854775807ULL;
    if (neg) limit++;
    for (; i < n; i++) {
        unsigned d = (unsigned)(s[i] - '0');
        if (acc > (limit - d) / 10) return 0;
        acc = acc * 10 + d;
    }
    if (neg) *out = acc == 9223372036854775808ULL ? LLONG_MIN : -(long long)acc;
    else *out = (long long)acc;
    return 1;
}

static int hexval(int c)
{
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    return -1;
}

static void val_free(rn_val *v)
{
    size_t i, j;
    free(v->s);
    free(v->b);
    free(v->dl);
    free(v->ll);
    for (i = 0; i < v->tab.n; i++) {
        for (j = 0; j < v->tab.rows[i].n; j++) free(v->tab.rows[i].cells[j]);
        free(v->tab.rows[i].cells);
    }
    free(v->tab.rows);
    memset(v, 0, sizeof *v);
}

/* 型 t の文字列 s を v に読む。失敗で 0（e に !PROTOCOL） */
static int parse_value(char t, const char *s, rn_val *v, rn_err *e)
{
    switch (t) {
    case 'i': case 'l': case 'e':
        if (!parse_int(s, t == 'l' ? 64 : 32, &v->n)) {
            rn_failf(e, "!PROTOCOL", "整数ではない、または範囲を超えています: %s", s);
            return 0;
        }
        return 1;
    case 's':
        v->s = unescape_str(s);
        return 1;
    case 'b':
        if (strcmp(s, "true") == 0) v->n = 1;
        else if (strcmp(s, "false") == 0) v->n = 0;
        else { rn_failf(e, "!PROTOCOL", "true / false ではありません: %s", s); return 0; }
        return 1;
    case 'd': {
        int r = parse_date(s, &v->dt);
        if (r == 0) { rn_failf(e, "!PROTOCOL", "日付（YYYY-MM-DD）ではありません: %s", s); return 0; }
        if (r == 2) { rn_fail(e, "!INVALID", "[HK-COM-0002] 存在しない日付です"); return 0; }
        return 1;
    }
    case 'x': {
        size_t n = strlen(s), i;
        if (n % 2) { rn_fail(e, "!PROTOCOL", "16 進ではありません"); return 0; }
        v->b = (unsigned char *)xmalloc(n / 2 + 1);
        v->blen = n / 2;
        for (i = 0; i < n / 2; i++) {
            int h = hexval((unsigned char)s[2 * i]), l = hexval((unsigned char)s[2 * i + 1]);
            if (h < 0 || l < 0) { rn_fail(e, "!PROTOCOL", "16 進ではありません"); return 0; }
            v->b[i] = (unsigned char)(h * 16 + l);
        }
        return 1;
    }
    case 't': {
        size_t nr, i, j;
        span *rows;
        if (s[0] == '\0') return 1;
        rows = split_unescaped(s, ';', &nr);
        v->tab.rows = (rn_row *)xmalloc(nr * sizeof *v->tab.rows);
        v->tab.n = 0;
        for (i = 0; i < nr; i++) {
            size_t nc;
            char *rowtext = dup_n(rows[i].p, rows[i].n);
            span *cells = split_unescaped(rowtext, '|', &nc);
            rn_row *r = &v->tab.rows[v->tab.n++];
            r->cells = (char **)xmalloc(nc * sizeof *r->cells);
            r->n = nc;
            for (j = 0; j < nc; j++) r->cells[j] = unescape_cell(cells[j].p, cells[j].n);
            free(cells);
            free(rowtext);
        }
        free(rows);
        return 1;
    }
    case 'S': {     /* list:string（1 行だけの表として持つ） */
        size_t nc, j;
        span *cells;
        rn_row *r;
        v->tab.rows = (rn_row *)xmalloc(sizeof *v->tab.rows);
        v->tab.n = 1;
        r = &v->tab.rows[0];
        cells = split_unescaped(s, '|', &nc);
        r->cells = (char **)xmalloc(nc * sizeof *r->cells);
        r->n = nc;
        for (j = 0; j < nc; j++) { char *cell = unescape_cell(cells[j].p, cells[j].n); r->cells[j] = unescape_str(cell); free(cell); }
        free(cells);
        return 1;
    }
    case 'D': {
        size_t nc, j;
        span *cells;
        if (s[0] == '\0') return 1;
        cells = split_unescaped(s, '|', &nc);
        v->dl = (rn_date *)xmalloc(nc * sizeof *v->dl);
        for (j = 0; j < nc; j++) {
            char *c = unescape_cell(cells[j].p, cells[j].n);
            int ok = parse_date(c, &v->dl[v->ndl]);
            if (ok == 0) rn_failf(e, "!PROTOCOL", "日付（YYYY-MM-DD）ではありません: %s", c);
            else if (ok == 2) rn_fail(e, "!INVALID", "[HK-COM-0002] 存在しない日付です");
            ok = ok == 1;
            free(c);
            if (!ok) { free(cells); return 0; }
            v->ndl++;
        }
        free(cells);
        return 1;
    }
    case 'L': {
        size_t nc, j;
        span *cells;
        if (s[0] == '\0') return 1;
        cells = split_unescaped(s, '|', &nc);
        v->ll = (long long *)xmalloc(nc * sizeof *v->ll);
        for (j = 0; j < nc; j++) {
            char *c = unescape_cell(cells[j].p, cells[j].n);
            int ok = parse_int(c, 64, &v->ll[v->nll]);
            if (!ok) rn_failf(e, "!PROTOCOL", "整数ではありません: %s", c);
            free(c);
            if (!ok) { free(cells); return 0; }
            v->nll++;
        }
        free(cells);
        return 1;
    }
    default:
        rn_failf(e, "!PROTOCOL", "知らない型: %c", t);
        return 0;
    }
}

/* ---- 1 行の処理 ------------------------------------------------------- */

static void reply_err(rn_buf *r, const char *code, const char *msg)
{
    char *m = dup_n(msg, strlen(msg));
    char *c = dup_n(code, strlen(code));
    one_line(m);
    one_line(c);   /* !INVALID@名前 の名前に改行（\n）が入っても 1 行に保つ */
    rn_put(r, "ERR\t");
    rn_put(r, c);
    free(c);
    rn_putc(r, '\t');
    rn_put(r, m);
    free(m);
}

/* 返す 1 行を r に作る。終了なら 1 を返す */
static int handle(char *line, rn_buf *r)
{
    char *fields[MAX_ARGS + 2];
    size_t nf = 0, i, required = 0, ntypes;
    const rn_entry *fe;
    rn_val args[MAX_ARGS];
    rn_buf out = {NULL, 0, 0};
    rn_err e;
    char *p;
    const char *ty;
    int rc;

    if (strcmp(line, "!quit") == 0) return 1;
    if (strcmp(line, "!hello") == 0) {
        char t[64];
        snprintf(t, sizeof t, "OK\thikarikit-runner\tc\t%s\t%lu", VERSION, (unsigned long)g_nfuncs);
        rn_put(r, t);
        return 0;
    }
    if (strcmp(line, "!list") == 0) {
        rn_put(r, "OK\t");
        for (i = 0; i < g_nfuncs; i++) {
            if (i) rn_putc(r, '|');
            rn_put(r, g_funcs[i].id);
        }
        return 0;
    }
    /* タブで区切る（多すぎる引数は数だけ数える） */
    p = line;
    for (;;) {
        char *tab = strchr(p, '\t');
        if (nf < MAX_ARGS + 2) fields[nf] = p;
        nf++;
        if (!tab) break;
        *tab = '\0';
        p = tab + 1;
    }
    fe = find_func(fields[0]);
    if (!fe) {
        char m[600];
        snprintf(m, sizeof m, "この実行役にない関数です: %.400s", fields[0]);
        reply_err(r, "!PROTOCOL", m);
        return 0;
    }
    ty = fe->types;
    ntypes = strlen(ty);
    {   /* 型の並びから引数の数を数える（? は直前の型の印） */
        size_t k, cnt = 0, req = 0;
        for (k = 0; k < ntypes; k++) {
            if (ty[k] == '?') continue;
            cnt++;
            if (ty[k + 1] != '?') req = cnt;
        }
        ntypes = cnt;
        required = req;
    }
    if (nf - 1 < required || nf - 1 > ntypes) {
        char m[200];
        snprintf(m, sizeof m, "引数の数が違います（%lu〜%lu 個。受け取ったのは %lu 個）", (unsigned long)required,
                (unsigned long)ntypes, (unsigned long)(nf - 1));
        reply_err(r, "!PROTOCOL", m);
        return 0;
    }
    memset(args, 0, sizeof args);
    {
        size_t k = 0, idx = 0;
        while (idx < ntypes) {
            char t = ty[k];
            int optional = ty[k + 1] == '?';
            k += optional ? 2 : 1;
            if (idx + 1 >= nf || strcmp(fields[idx + 1], "!NULL") == 0) {
                if (!optional) {
                    char m[100];
                    snprintf(m, sizeof m, "%lu 番目の引数は省略できません", (unsigned long)(idx + 1));
                    reply_err(r, "!PROTOCOL", m);
                    goto done;
                }
                args[idx].isnull = 1;
            } else if (!parse_value(t, fields[idx + 1], &args[idx], &e)) {
                reply_err(r, e.code, e.msg);
                goto done;
            }
            idx++;
        }
    }
    if (is_ex(fe->id)) {
        size_t k = 0, idx = 0;
        while (idx < ntypes) {
            char t = ty[k];
            k += ty[k + 1] == '?' ? 2 : 1;
            if (t == 'l' && !args[idx].isnull && args[idx].n == LLONG_MIN) {
                reply_err(r, "!INVALID", "[HK-COM-0005] 64 ビットの最小値は受けません");
                goto done;
            }
            idx++;
        }
    }
    uf_clear_error();   /* 前の行の番号が残らないように */
    rc = fe->fn(args, &out, &e);
    if (rc == 0) {
        rn_put(r, "OK\t");
        rn_putn(r, out.p ? out.p : "", out.len);
    } else {
        reply_err(r, e.code, e.msg);
    }
done:
    for (i = 0; i < ntypes; i++) val_free(&args[i]);
    free(out.p);
    return 0;
}

/* 1 行を読む（長さ不定）。終わりなら NULL。末尾の改行（LF）だけを取る。
   行に NUL（U+0000）があると、C の文字列では途中で切れて次の行とつながってしまう（応答の行数がずれて止まる）ので、
   NUL は読み捨てて *has_nul に印を付け、呼び出し側が !PROTOCOL で断る */
static char *read_line_nul(FILE *fp, int *has_nul)
{
    size_t cap = 4096, len = 0;
    char *buf = (char *)xmalloc(cap);
    int c;
    *has_nul = 0;
    for (;;) {
        c = getc(fp);
        if (c == EOF) {
            if (len == 0 && !*has_nul) { free(buf); return NULL; }
            break;
        }
        if (c == '\n') break;
        if (c == 0) { *has_nul = 1; continue; }
        if (len + 2 >= cap) {
            char *nb;
            cap *= 2;
            nb = (char *)xmalloc(cap);
            memcpy(nb, buf, len);
            free(buf);
            buf = nb;
        }
        buf[len++] = (char)c;
    }
    buf[len] = '\0';
    return buf;
}

int main(void)
{
    char *line;
    int has_nul;
    rn_register_returns(RN_COM_RETURNS, sizeof RN_COM_RETURNS / sizeof RN_COM_RETURNS[0]);
    rn_register_all();
    qsort(g_funcs, g_nfuncs, sizeof *g_funcs, cmp_entry);
    while ((line = read_line_nul(stdin, &has_nul)) != NULL) {
        rn_buf r = {NULL, 0, 0};
        int quit;
        if (has_nul) {
            rn_put(&r, "ERR\t!PROTOCOL\tNUL（U+0000）を含む行は受けません");
            quit = 0;
        } else {
            quit = handle(line, &r);
        }
        free(line);
        if (quit) { free(r.p); break; }
        fwrite(r.p ? r.p : "", 1, r.len, stdout);
        fputc('\n', stdout);
        fflush(stdout);
        free(r.p);
    }
    return 0;
}
