/*
 * JP Hikari Kit 同一判定モジュール（C 版）のテスト
 *
 *   ./test_doitsu <tests/vectors のパス>
 *
 * 全言語共通の正解表（tests/vectors の doitsu_*.tsv）を全行照合し、そのあと正解表に書けないものを確かめる。
 * 失敗した行は内容を表示し、終了コード 1 で終わる。
 */
#include "oom.h"
#include "uf_doitsu.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int g_pass = 0, g_fail = 0;
static const char *g_dir = "../tests/vectors";

#define CHECK(cond, ...)                                   \
    do {                                                   \
        if (cond) { g_pass++; }                            \
        else {                                             \
            g_fail++;                                      \
            fprintf(stderr, "  NG %s:%d: ", __FILE__, __LINE__); \
            fprintf(stderr, __VA_ARGS__);                  \
            fprintf(stderr, "\n");                         \
        }                                                  \
    } while (0)

#define MAX_COLS 8

/* ---- 正解表（TSV）。1 行が長い（数万バイト）ので行の長さは可変 ---- */
typedef struct {
    FILE *fp;
    char *line;
    size_t cap;
    char *cols[MAX_COLS];
    int ncols;
    int header_skipped;
} tsv_reader;

static int tsv_open(tsv_reader *r, const char *name)
{
    char path[1024];
    snprintf(path, sizeof path, "%s/%s", g_dir, name);
    memset(r, 0, sizeof *r);
    r->fp = fopen(path, "rb");
    if (!r->fp) {
        fprintf(stderr, "ファイルを開けません: %s\n", path);
        g_fail++;
        return 0;
    }
    r->cap = 4096;
    r->line = (char *)malloc(r->cap);
    return r->line != NULL;
}

static int read_line(tsv_reader *r)
{
    size_t len = 0;
    for (;;) {
        if (!fgets(r->line + len, (int)(r->cap - len), r->fp)) return len > 0;
        len += strlen(r->line + len);
        if (len > 0 && r->line[len - 1] == '\n') return 1;
        if (len + 1 >= r->cap) {
            char *nb = (char *)realloc(r->line, r->cap * 2);
            if (!nb) return 0;
            r->line = nb;
            r->cap *= 2;
        }
    }
}

static int tsv_next(tsv_reader *r)
{
    while (read_line(r)) {
        char *p = r->line;
        size_t n = strlen(p);
        while (n > 0 && (p[n - 1] == '\n' || p[n - 1] == '\r')) p[--n] = '\0';
        if (p[0] == '#' || n == 0) continue;
        if (!r->header_skipped) { r->header_skipped = 1; continue; }
        r->ncols = 0;
        r->cols[r->ncols++] = p;
        for (; *p; p++) {
            if (*p == '\t' && r->ncols < MAX_COLS) { *p = '\0'; r->cols[r->ncols++] = p + 1; }
        }
        return 1;
    }
    return 0;
}

static void tsv_close(tsv_reader *r)
{
    if (r->fp) fclose(r->fp);
    free(r->line);
}

/* ---- 表の書き方（行 ; 列 |。セルの中の ; | \ は \ で逃がす）の読み書き ---- */
typedef struct {
    uf_doitsu_row *rows;
    char ***cells;
    size_t n;
} tbl;

static void tbl_free(tbl *t)
{
    size_t i, j;
    for (i = 0; i < t->n; i++) {
        for (j = 0; j < t->rows[i].ncells; j++) free(t->cells[i][j]);
        free(t->cells[i]);
    }
    free(t->rows);
    free(t->cells);
    memset(t, 0, sizeof *t);
}

/* s[0..n) を sep で区切る（「\」で始まる 2 文字は 1 つとして扱う）。各要素の開始位置と長さを返す */
static size_t split_esc(const char *s, size_t n, char sep, size_t *st, size_t *ln, size_t maxn)
{
    size_t i = 0, start = 0, k = 0;
    for (;;) {
        if (i >= n || s[i] == sep) {
            if (k < maxn) { st[k] = start; ln[k] = i - start; }
            k++;
            if (i >= n) break;
            i++;
            start = i;
        } else if (s[i] == '\\' && i + 1 < n) {
            i += 2;
        } else {
            i++;
        }
    }
    return k;
}

static char *unesc(const char *s, size_t n)
{
    char *out = (char *)malloc(n + 1), *w = out;
    size_t i = 0;
    while (i < n) {
        if (s[i] == '\\' && i + 1 < n) { *w++ = s[i + 1]; i += 2; }
        else *w++ = s[i++];
    }
    *w = '\0';
    return out;
}

static void tbl_parse(const char *s, tbl *t)
{
    size_t len = strlen(s), nr, i, j;
    size_t *rst, *rln;
    memset(t, 0, sizeof *t);
    if (len == 0) return;
    rst = (size_t *)malloc((len + 2) * sizeof *rst);
    rln = (size_t *)malloc((len + 2) * sizeof *rln);
    nr = split_esc(s, len, ';', rst, rln, len + 2);
    t->n = nr;
    t->rows = (uf_doitsu_row *)calloc(nr, sizeof *t->rows);
    t->cells = (char ***)calloc(nr, sizeof *t->cells);
    for (i = 0; i < nr; i++) {
        size_t nc, *cst, *cln;
        cst = (size_t *)malloc((rln[i] + 2) * sizeof *cst);
        cln = (size_t *)malloc((rln[i] + 2) * sizeof *cln);
        nc = split_esc(s + rst[i], rln[i], '|', cst, cln, rln[i] + 2);
        t->cells[i] = (char **)calloc(nc, sizeof(char *));
        for (j = 0; j < nc; j++) t->cells[i][j] = unesc(s + rst[i] + cst[j], cln[j]);
        t->rows[i].cells = (const char *const *)t->cells[i];
        t->rows[i].ncells = nc;
        free(cst);
        free(cln);
    }
    free(rst);
    free(rln);
}


/* 1 件（list の書き方。| 区切り）を表の 1 件として読む */
static void row_parse(const char *s, tbl *t)
{
    tbl_parse(s, t);
    if (t->n == 0) { /* 空の文字列は列が 1 つ（空） */
        t->n = 1;
        t->rows = (uf_doitsu_row *)calloc(1, sizeof *t->rows);
        t->cells = (char ***)calloc(1, sizeof *t->cells);
        t->cells[0] = (char **)calloc(1, sizeof(char *));
        t->cells[0][0] = unesc("", 0);
        t->rows[0].cells = (const char *const *)t->cells[0];
        t->rows[0].ncells = 1;
    }
}

static int g_rows = 0;

static void test_pair(void)
{
    tsv_reader r;
    int rows = 0;
    if (!tsv_open(&r, "doitsu_score_pair.tsv")) return;
    while (tsv_next(&r)) {
        /* a・b は list（| 区切り）。表の書き方の「行」と同じ形なので ; は区切りにならないよう 1 行として読む */
        tbl a, b;
        int score = 0, rc;
        char detail[UF_DOITSU_DETAIL_MAX], got[UF_DOITSU_DETAIL_MAX + 16];
        row_parse(r.cols[0], &a);
        row_parse(r.cols[1], &b);
        rc = uf_doitsu_score_pair(&a.rows[0], &b.rows[0], r.cols[2], &score, detail, sizeof detail);
        if (rc == UF_OK) snprintf(got, sizeof got, "%d|%s", score, detail);
        else if (rc == UF_ERR_INVALID) snprintf(got, sizeof got, "!INVALID");
        else snprintf(got, sizeof got, "!ERR(%d)", rc);
        CHECK(strcmp(r.cols[3], got) == 0, "pair spec=%s\n    期待=[%s]\n    結果=[%s]", r.cols[2], r.cols[3], got);
        tbl_free(&a);
        tbl_free(&b);
        rows++;
    }
    tsv_close(&r);
    printf("  score.pair: %d 行\n", rows);
    g_rows += rows;
}

static void test_group(void)
{
    tsv_reader r;
    int rows = 0;
    if (!tsv_open(&r, "doitsu_cluster_group.tsv")) return;
    while (tsv_next(&r)) {
        tbl t;
        uf_doitsu_table tt;
        uf_doitsu_group_row *res = NULL;
        size_t n = 0, i, w = 0, cap;
        int rc;
        char *got;
        tbl_parse(r.cols[0], &t);
        tt.rows = t.rows; tt.nrows = t.n;
        rc = uf_doitsu_cluster_group(&tt, r.cols[1], &res, &n);
        cap = 64 + n * 96;
        got = (char *)malloc(cap);
        got[0] = '\0';
        if (rc == UF_OK) {
            for (i = 0; i < n; i++)
                w += (size_t)sprintf(got + w, "%s%lu|%lu|%lu|%d|%lu|%d", i ? ";" : "", (unsigned long)res[i].index,
                                     (unsigned long)res[i].cluster, (unsigned long)res[i].representative,
                                     res[i].representative_score, (unsigned long)res[i].partner, res[i].partner_score);
        } else if (rc == UF_ERR_INVALID) {
            strcpy(got, "!INVALID");
        } else {
            sprintf(got, "!ERR(%d)", rc);
        }
        CHECK(strcmp(r.cols[2], got) == 0, "group spec=%s\n    期待=[%.300s]\n    結果=[%.300s]", r.cols[1], r.cols[2], got);
        free(got);
        uf_doitsu_free_group(res, n);
        tbl_free(&t);
        rows++;
    }
    tsv_close(&r);
    printf("  cluster.group: %d 行\n", rows);
    g_rows += rows;
}

static void test_pairs(void)
{
    tsv_reader r;
    int rows = 0;
    if (!tsv_open(&r, "doitsu_cluster_pairs.tsv")) return;
    while (tsv_next(&r)) {
        tbl t;
        uf_doitsu_table tt;
        uf_doitsu_pair_row *res = NULL;
        size_t n = 0, i, w = 0, cap = 64;
        int rc;
        char *got;
        tbl_parse(r.cols[0], &t);
        tt.rows = t.rows; tt.nrows = t.n;
        rc = uf_doitsu_cluster_pairs(&tt, r.cols[1], &res, &n);
        for (i = 0; i < n; i++) cap += 64 + strlen(res[i].detail);
        got = (char *)malloc(cap);
        got[0] = '\0';
        if (rc == UF_OK) {
            for (i = 0; i < n; i++)
                w += (size_t)sprintf(got + w, "%s%lu|%lu|%d|%s", i ? ";" : "", (unsigned long)res[i].a,
                                     (unsigned long)res[i].b, res[i].score, res[i].detail);
        } else if (rc == UF_ERR_INVALID) {
            strcpy(got, "!INVALID");
        } else {
            sprintf(got, "!ERR(%d)", rc);
        }
        CHECK(strcmp(r.cols[2], got) == 0, "pairs spec=%s\n    期待=[%.300s]\n    結果=[%.300s]", r.cols[1], r.cols[2], got);
        free(got);
        uf_doitsu_free_pairs(res, n);
        tbl_free(&t);
        rows++;
    }
    tsv_close(&r);
    printf("  cluster.pairs: %d 行\n", rows);
    g_rows += rows;
}

static void test_other(void)
{
    static const char *const c1[] = {"サンプル商事株式会社", "03-0000-1234"};
    static const char *const c2[] = {"株式会社サンプル商事", "0300001234"};
    uf_doitsu_row a, b;
    uf_doitsu_table t, empty = {NULL, 0};
    uf_doitsu_row rs[2];
    uf_doitsu_group_row *g = NULL;
    uf_doitsu_pair_row *p = NULL;
    size_t n = 0;
    int score = 0;
    char d[UF_DOITSU_DETAIL_MAX], small[4];
    a.cells = c1; a.ncells = 2;
    b.cells = c2; b.ncells = 2;
    rs[0] = a; rs[1] = b;
    t.rows = rs; t.nrows = 2;
    CHECK(uf_doitsu_score_pair(&a, &b, "fields=1:company:60,2:phone:40", &score, d, sizeof d) == UF_OK && score == 100 &&
              strcmp(d, "1:100,2:100") == 0, "score.pair 例");
    CHECK(uf_doitsu_score_pair(&a, &b, "fields=1:company:60,2:phone:40", &score, small, sizeof small) == UF_ERR_BUFFER, "バッファ不足");
    CHECK(uf_doitsu_score_pair(NULL, &b, "fields=1:exact:1", &score, d, sizeof d) == UF_ERR_INVALID, "NULL の件");
    CHECK(uf_doitsu_score_pair(&a, &b, NULL, &score, d, sizeof d) == UF_ERR_INVALID, "NULL の spec");
    CHECK(uf_doitsu_score_pair(&a, &b, "fields=1:exact:1;threshold=80", &score, d, sizeof d) == UF_ERR_INVALID, "score.pair は fields だけ");
    CHECK(uf_doitsu_cluster_group(&t, "fields=1:company:60,2:phone:40", &g, &n) == UF_OK && n == 2 &&
              g[0].cluster == 1 && g[1].cluster == 1 && g[1].partner == 1 && g[1].representative_score == 100, "group");
    uf_doitsu_free_group(g, n);
    CHECK(uf_doitsu_cluster_pairs(&t, "fields=1:company:60,2:phone:40", &p, &n) == UF_OK && n == 1 &&
              p[0].a == 1 && p[0].b == 2 && strcmp(p[0].detail, "1:100,2:100") == 0, "pairs");
    uf_doitsu_free_pairs(p, n);
    CHECK(uf_doitsu_cluster_group(&empty, "fields=5:exact:1", &g, &n) == UF_OK && n == 0, "空の表は列の範囲を調べない");
    uf_doitsu_free_group(g, n);
    CHECK(uf_doitsu_cluster_group(&t, "fields=3:exact:1", &g, &n) == UF_ERR_INVALID, "列の番号が幅を超える");
    CHECK(uf_doitsu_cluster_group(NULL, "fields=1:exact:1", &g, &n) == UF_ERR_INVALID, "NULL の表");
    CHECK(uf_doitsu_cluster_pairs(&t, "fields=1:exact:1;max_pairs=1;max_pairs=2", &p, &n) == UF_ERR_INVALID, "重複");

    /* 引数の NULL（score.pair の b・score・detail、cluster の spec・出力先・件の並びの NULL） */
    CHECK(uf_doitsu_score_pair(&a, NULL, "fields=1:exact:1", &score, d, sizeof d) == UF_ERR_INVALID, "b が NULL");
    CHECK(uf_doitsu_score_pair(&a, &b, "fields=1:exact:1", NULL, d, sizeof d) == UF_ERR_INVALID, "score が NULL");
    CHECK(uf_doitsu_score_pair(&a, &b, "fields=1:exact:1", &score, NULL, 0) == UF_ERR_INVALID, "detail が NULL");
    CHECK(uf_doitsu_cluster_group(&t, NULL, &g, &n) == UF_ERR_INVALID, "group: spec が NULL");
    CHECK(uf_doitsu_cluster_group(&t, "fields=1:exact:1", NULL, &n) == UF_ERR_INVALID, "group: 出力先が NULL");
    CHECK(uf_doitsu_cluster_group(&t, "fields=1:exact:1", &g, NULL) == UF_ERR_INVALID, "group: 件数の出力先が NULL");
    CHECK(uf_doitsu_cluster_pairs(&t, NULL, &p, &n) == UF_ERR_INVALID, "pairs: spec が NULL");
    CHECK(uf_doitsu_cluster_pairs(&t, "fields=1:exact:1", NULL, &n) == UF_ERR_INVALID, "pairs: 出力先が NULL");
    CHECK(uf_doitsu_cluster_pairs(&t, "fields=1:exact:1", &p, NULL) == UF_ERR_INVALID, "pairs: 件数の出力先が NULL");
    {
        uf_doitsu_table bad = {NULL, 2};
        CHECK(uf_doitsu_cluster_pairs(&bad, "fields=1:exact:1", &p, &n) == UF_ERR_INVALID, "件の並びが NULL（件数 2）");
    }

    /* 出力の大きさ 0（検査のあとで書き込まない）と、ちょうどの大きさ */
    CHECK(uf_doitsu_score_pair(&a, &b, "fields=1:company:60,2:phone:40", &score, d, 0) == UF_ERR_BUFFER, "detail の大きさ 0");
    {
        char exact[12];
        CHECK(uf_doitsu_score_pair(&a, &b, "fields=1:company:60,2:phone:40", &score, exact, sizeof exact) == UF_OK &&
                  strcmp(exact, "1:100,2:100") == 0, "ちょうどの大きさ");
        CHECK(uf_doitsu_score_pair(&a, &b, "fields=1:company:60,2:phone:40", &score, exact, 11) == UF_ERR_BUFFER && exact[0] == '\0', "1 バイト足りない");
    }

    /* セルが NULL のポインタなら空の文字列と同じ */
    {
        static const char *const n1[] = {NULL, "03-0000-1234"};
        static const char *const e1[] = {"", "03-0000-1234"};
        uf_doitsu_row rn = {n1, 2}, re = {e1, 2};
        int s1 = -1, s2 = -2;
        char d1[UF_DOITSU_DETAIL_MAX], d2[UF_DOITSU_DETAIL_MAX];
        CHECK(uf_doitsu_score_pair(&rn, &rn, "fields=1:exact:1,2:phone:1", &s1, d1, sizeof d1) == UF_OK &&
                  uf_doitsu_score_pair(&re, &re, "fields=1:exact:1,2:phone:1", &s2, d2, sizeof d2) == UF_OK && s1 == s2 && strcmp(d1, d2) == 0,
              "NULL のセルは空と同じ [%s] [%s]", d1, d2);
    }

    /* 不正な UTF-8（電話番号・郵便番号の数字の取り出しで見つかる）は UF_ERR_PARSE。正しい UTF-8 の境目は読める */
    {
        static const char *const bad[] = {
            "\x80", "\xC1\x80", "\xC2", "\xC2\x20", "\xDF", "\xE0\x80\x80", "\xE0\xA0", "\xE0\xA0\x20", "\xE1\x80", "\xED\xA0\x80", "\xEF\xBF",
            "\xF0\x80\x80\x80", "\xF0\x90\x80", "\xF0\x90\x80\x20", "\xF0\x90\x20\x80", "\xF0\x20\x80\x80", "\xF1\x41\x80\x80", "\xF4\x90\x80\x80", "\xF5\x80\x80\x80", "\xF8\x88\x80\x80\x80", "\xFF", NULL};
        static const char *const good[] = {
            "\xC2\x80", "\xDF\xBF", "\xE0\xA0\x80", "\xED\x9F\xBF", "\xEE\x80\x80", "\xEF\xBF\xBF", "\xF0\x90\x80\x80", "\xF4\x8F\xBF\xBF", NULL};
        static const char *const kinds[] = {"fields=1:phone:1", "fields=1:postal:1", NULL};
        size_t i, k;
        for (k = 0; kinds[k]; k++) {
            for (i = 0; bad[i]; i++) {
                const char *cx[1];
                uf_doitsu_row rx;
                cx[0] = bad[i];
                rx.cells = cx; rx.ncells = 1;
                CHECK(uf_doitsu_score_pair(&rx, &rx, kinds[k], &score, d, sizeof d) == UF_ERR_PARSE, "不正な UTF-8 %lu（%s）", (unsigned long)i, kinds[k]);
            }
            for (i = 0; good[i]; i++) {
                const char *cx[1];
                uf_doitsu_row rx;
                cx[0] = good[i];
                rx.cells = cx; rx.ncells = 1;
                CHECK(uf_doitsu_score_pair(&rx, &rx, kinds[k], &score, d, sizeof d) == UF_OK, "正しい UTF-8 %lu（%s）", (unsigned long)i, kinds[k]);
            }
        }
        /* 表の中の不正な UTF-8 は、束ねでも同じ */
        {
            const char *cx[1];
            uf_doitsu_row rx[2];
            uf_doitsu_table tx;
            cx[0] = "\xF0\x90\x80";
            rx[0].cells = cx; rx[0].ncells = 1;
            rx[1] = rx[0];
            tx.rows = rx; tx.nrows = 2;
            CHECK(uf_doitsu_cluster_pairs(&tx, "fields=1:phone:1", &p, &n) == UF_ERR_PARSE, "pairs: 不正な UTF-8");
            CHECK(uf_doitsu_cluster_group(&tx, "fields=1:phone:1", &g, &n) == UF_ERR_PARSE, "group: 不正な UTF-8");
        }
    }
}

int main(int argc, char **argv)
{
    if (argc > 1) g_dir = argv[1];
    printf("同一判定モジュール（C 版）\n");
    test_pair();
    test_group();
    test_pairs();
    test_other();
    printf("\n正解表の行数: %d\n結果: 成功 %d / 失敗 %d\n", g_rows, g_pass, g_fail);
    return g_fail == 0 ? 0 : 1;
}
