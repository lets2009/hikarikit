/*
 * JP Hikari Kit 突合モジュール（C 版）のテスト
 *
 *   ./test_tsugo <tests/vectors のパス>
 *
 * 全言語共通の正解表（tests/vectors の tsugo_*.tsv）を全行照合し、そのあと正解表に書けないものを確かめる。
 * 失敗した行は内容を表示し、終了コード 1 で終わる。
 */
#include "oom.h"
#include "uf_tsugo.h"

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
    uf_tsugo_row *rows;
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
    t->rows = (uf_tsugo_row *)calloc(nr, sizeof *t->rows);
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

static const char *STATUS_NAME[] = {"MATCH", "DIFF", "LEFT", "RIGHT", "BAD"};

/* 結果の表を正解表の書き方にする。成功なら 0。出力は呼び出し側が free */
static char *format_rows(const uf_tsugo_match_row *rows, size_t n)
{
    size_t i, cap = 64, len = 0;
    char *buf;
    for (i = 0; i < n; i++) cap += 64 + strlen(rows[i].columns);
    buf = (char *)malloc(cap);
    buf[0] = '\0';
    for (i = 0; i < n; i++) {
        len += (size_t)sprintf(buf + len, "%s%s|%lu|%lu|%s", i ? ";" : "", STATUS_NAME[rows[i].status],
                               (unsigned long)rows[i].left, (unsigned long)rows[i].right, rows[i].columns);
    }
    return buf;
}

static int g_rows = 0;

static void test_reconcile(void)
{
    tsv_reader r;
    int rows = 0;
    if (!tsv_open(&r, "tsugo_reconcile.tsv")) return;
    while (tsv_next(&r)) {
        tbl l, rt;
        uf_tsugo_table tl, tr;
        uf_tsugo_match_row *res = NULL;
        size_t n = 0;
        int rc;
        char *got;
        tbl_parse(r.cols[0], &l);
        tbl_parse(r.cols[1], &rt);
        tl.rows = l.rows; tl.nrows = l.n;
        tr.rows = rt.rows; tr.nrows = rt.n;
        rc = uf_tsugo_reconcile(&tl, &tr, r.cols[2], &res, &n);
        if (rc == UF_ERR_INVALID) {
            CHECK(strcmp(r.cols[3], "!INVALID") == 0, "reconcile spec=%s 期待=[%s] 結果=!INVALID", r.cols[2], r.cols[3]);
        } else if (rc == UF_OK) {
            got = format_rows(res, n);
            CHECK(strcmp(r.cols[3], got) == 0, "reconcile spec=%s\n    期待=[%s]\n    結果=[%s]", r.cols[2], r.cols[3], got);
            free(got);
        } else {
            CHECK(0, "reconcile spec=%s 想定外の戻り値 %d", r.cols[2], rc);
        }
        uf_tsugo_free_rows(res, n);
        tbl_free(&l);
        tbl_free(&rt);
        rows++;
    }
    tsv_close(&r);
    printf("  reconcile: %d 行\n", rows);
    g_rows += rows;
}

static int status_of(const char *s)
{
    int i;
    for (i = 0; i < 5; i++) if (strcmp(s, STATUS_NAME[i]) == 0) return i;
    return 99;
}

static void test_summary(void)
{
    tsv_reader r;
    int rows = 0;
    if (!tsv_open(&r, "tsugo_summary.tsv")) return;
    while (tsv_next(&r)) {
        tbl t;
        uf_tsugo_match_row *mr;
        char out[256], got[300];
        size_t i;
        int rc;
        tbl_parse(r.cols[0], &t);
        mr = (uf_tsugo_match_row *)calloc(t.n + 1, sizeof *mr);
        for (i = 0; i < t.n; i++) {
            mr[i].status = status_of(t.rows[i].ncells > 0 ? t.rows[i].cells[0] : "");
            mr[i].columns = (char *)"";
        }
        rc = uf_tsugo_summary(mr, t.n, out, sizeof out);
        if (rc == UF_OK) snprintf(got, sizeof got, "%s", out);
        else if (rc == UF_ERR_INVALID) snprintf(got, sizeof got, "!INVALID");
        else snprintf(got, sizeof got, "!ERR(%d)", rc);
        CHECK(strcmp(r.cols[1], got) == 0, "summary [%s]\n    期待=[%s]\n    結果=[%s]", r.cols[0], r.cols[1], got);
        free(mr);
        tbl_free(&t);
        rows++;
    }
    tsv_close(&r);
    printf("  summary: %d 行\n", rows);
    g_rows += rows;
}

static void test_find(void)
{
    tsv_reader r;
    int rows = 0;
    if (!tsv_open(&r, "tsugo_find.tsv")) return;
    while (tsv_next(&r)) {
        long long *am = (long long *)malloc((strlen(r.cols[0]) + 2) * sizeof *am);
        size_t n = 0, outv[UF_TSUGO_MAX_ITEMS], outn = 0, i;
        char got[1024] = "", *p = r.cols[0];
        int rc, bad = 0;
        if (*p) {
            for (;;) {
                char *end;
                am[n++] = strtoll(p, &end, 10);
                if (*end == '|') p = end + 1; else { if (*end) bad = 1; break; }
            }
        }
        CHECK(!bad, "find 金額の読み取り [%s]", r.cols[0]);
        rc = uf_tsugo_find(am, n, strtoll(r.cols[1], NULL, 10), r.cols[2], outv, UF_TSUGO_MAX_ITEMS, &outn);
        if (rc == UF_ERR_INVALID) snprintf(got, sizeof got, "!INVALID");
        else if (rc == UF_OK) {
            size_t w = 0;
            for (i = 0; i < outn; i++) w += (size_t)snprintf(got + w, sizeof got - w, i ? "|%lu" : "%lu", (unsigned long)outv[i]);
        } else snprintf(got, sizeof got, "!ERR(%d)", rc);
        CHECK(strcmp(r.cols[3], got) == 0, "find [%s] -> %s spec=%s\n    期待=[%s]\n    結果=[%s]", r.cols[0], r.cols[1], r.cols[2], r.cols[3], got);
        free(am);
        rows++;
    }
    tsv_close(&r);
    printf("  find: %d 行\n", rows);
    g_rows += rows;
}

static void test_other(void)
{
    /* 結果の行・NULL・バッファ不足 */
    static const char *const l1[] = {"A", "1"};
    static const char *const r1[] = {"A", "2"};
    static const char *const r2[] = {"B", "1"};
    uf_tsugo_row lr[1], rr[2];
    uf_tsugo_table lt, rt, empty = {NULL, 0};
    uf_tsugo_match_row *res = NULL;
    size_t n = 0, out[UF_TSUGO_MAX_ITEMS], on = 9;
    char small[8], big[200];
    long long am[3] = {5, 5, 5};

    lr[0].cells = l1; lr[0].ncells = 2;
    rr[0].cells = r1; rr[0].ncells = 2;
    rr[1].cells = r2; rr[1].ncells = 2;
    lt.rows = lr; lt.nrows = 1;
    rt.rows = rr; rt.nrows = 2;
    CHECK(uf_tsugo_reconcile(&lt, &rt, "key=1:1;cmp=2:2:amount:0", &res, &n) == UF_OK && n == 2, "結果の行数");
    CHECK(res && res[0].status == UF_TSUGO_DIFF && res[0].left == 1 && res[0].right == 1 && strcmp(res[0].columns, "1") == 0, "1 行目");
    CHECK(res && res[1].status == UF_TSUGO_RIGHT && res[1].left == 0 && res[1].right == 2 && res[1].columns[0] == '\0', "2 行目");
    CHECK(uf_tsugo_summary(res, n, small, sizeof small) == UF_ERR_BUFFER, "summary のバッファ不足");
    CHECK(uf_tsugo_summary(res, n, big, sizeof big) == UF_OK && strcmp(big, "MATCH 0|DIFF 1|LEFT 0|RIGHT 1|BAD 0") == 0, "summary");
    uf_tsugo_free_rows(res, n);
    res = NULL;
    /* 空の表・NULL */
    CHECK(uf_tsugo_reconcile(&empty, &empty, "key=5:5", &res, &n) == UF_OK && n == 0, "空の表は列の範囲を調べない");
    uf_tsugo_free_rows(res, n);
    CHECK(uf_tsugo_reconcile(NULL, &rt, "key=1:1", &res, &n) == UF_ERR_INVALID, "NULL の表");
    CHECK(uf_tsugo_reconcile(&lt, &rt, NULL, &res, &n) == UF_ERR_INVALID, "NULL の spec");
    CHECK(uf_tsugo_reconcile(&lt, &rt, "key=3:1", &res, &n) == UF_ERR_INVALID, "列の番号が幅を超える");
    CHECK(uf_tsugo_find(am, 3, 10, NULL, out, 1, &on) == UF_ERR_BUFFER, "find の出力の領域不足");
    CHECK(uf_tsugo_find(am, 3, 10, NULL, out, UF_TSUGO_MAX_ITEMS, &on) == UF_OK && on == 2 && out[0] == 1 && out[1] == 2, "find 既定");
    CHECK(uf_tsugo_find(am, 3, 99, "", out, UF_TSUGO_MAX_ITEMS, &on) == UF_OK && on == 0, "find 見つからない");
    CHECK(uf_tsugo_find(NULL, 0, 0, "", out, UF_TSUGO_MAX_ITEMS, &on) == UF_OK && on == 0, "find 金額なし");
    CHECK(uf_tsugo_find(am, 3, 10, "max=2;max=3", out, UF_TSUGO_MAX_ITEMS, &on) == UF_ERR_INVALID, "find 重複");
    CHECK(uf_tsugo_find(am, 3, 10, "max=101", out, UF_TSUGO_MAX_ITEMS, &on) == UF_ERR_INVALID, "find max 範囲外");

    /* 引数の NULL（右の表・出力先・件数の出力先・件の並びが NULL で件数が 1 以上） */
    CHECK(uf_tsugo_reconcile(&lt, NULL, "key=1:1", &res, &n) == UF_ERR_INVALID, "右の表が NULL");
    CHECK(uf_tsugo_reconcile(&lt, &rt, "key=1:1", NULL, &n) == UF_ERR_INVALID, "出力先が NULL");
    CHECK(uf_tsugo_reconcile(&lt, &rt, "key=1:1", &res, NULL) == UF_ERR_INVALID, "件数の出力先が NULL");
    {
        uf_tsugo_table nl = {NULL, 1}, nr = {NULL, 2};
        CHECK(uf_tsugo_reconcile(&nl, &rt, "key=1:1", &res, &n) == UF_ERR_INVALID, "左の件の並びが NULL");
        CHECK(uf_tsugo_reconcile(&lt, &nr, "key=1:1", &res, &n) == UF_ERR_INVALID, "右の件の並びが NULL");
    }
    /* セルが NULL のポインタなら空の文字列と同じ（キーが空なら比べず BAD） */
    {
        static const char *const nc[] = {NULL, "5"};
        static const char *const ec[] = {"", "5"};
        uf_tsugo_row a1 = {nc, 2}, b1 = {ec, 2};
        uf_tsugo_table ta = {&a1, 1}, tb = {&b1, 1};
        CHECK(uf_tsugo_reconcile(&ta, &tb, "key=1:1;cmp=2:2:amount:0", &res, &n) == UF_OK && n == 2 && res[0].status == UF_TSUGO_BAD && res[1].status == UF_TSUGO_BAD, "NULL のセルのキーは空（両側が BAD）");
        uf_tsugo_free_rows(res, n);
        res = NULL;
        CHECK(uf_tsugo_reconcile(&ta, &tb, "key=2:2;cmp=1:1:text:0", &res, &n) == UF_OK && n == 1 && res[0].status == UF_TSUGO_MATCH, "NULL のセルは空と同じ");
        uf_tsugo_free_rows(res, n);
        res = NULL;
    }
    /* summary の引数の誤り・状態の範囲外・ちょうどの大きさ */
    {
        uf_tsugo_match_row rows2[2];
        char exact[64];
        const char *want = "MATCH 1|DIFF 0|LEFT 0|RIGHT 0|BAD 0";
        memset(rows2, 0, sizeof rows2);
        rows2[0].status = UF_TSUGO_MATCH;
        rows2[1].status = 5;
        CHECK(uf_tsugo_summary(rows2, 1, NULL, 10) == UF_ERR_INVALID, "summary: 出力先が NULL");
        CHECK(uf_tsugo_summary(rows2, 1, big, 0) == UF_ERR_INVALID, "summary: 大きさが 0");
        CHECK(uf_tsugo_summary(NULL, 1, big, sizeof big) == UF_ERR_INVALID && big[0] == '\0', "summary: 結果が NULL で件数が 1");
        CHECK(uf_tsugo_summary(NULL, 0, big, sizeof big) == UF_OK && strcmp(big, "MATCH 0|DIFF 0|LEFT 0|RIGHT 0|BAD 0") == 0, "summary: 0 件");
        CHECK(uf_tsugo_summary(rows2, 2, big, sizeof big) == UF_ERR_INVALID, "summary: 状態が 5");
        rows2[1].status = -1;
        CHECK(uf_tsugo_summary(rows2, 2, big, sizeof big) == UF_ERR_INVALID, "summary: 状態が -1");
        CHECK(uf_tsugo_summary(rows2, 1, exact, strlen(want) + 1) == UF_OK && strcmp(exact, want) == 0, "summary: ちょうどの大きさ");
        CHECK(uf_tsugo_summary(rows2, 1, exact, strlen(want)) == UF_ERR_BUFFER, "summary: 1 バイト足りない");
    }
}

int main(int argc, char **argv)
{
    if (argc > 1) g_dir = argv[1];
    printf("突合モジュール（C 版）\n");
    test_reconcile();
    test_summary();
    test_find();
    test_other();
    printf("\n正解表の行数: %d\n結果: 成功 %d / 失敗 %d\n", g_rows, g_pass, g_fail);
    return g_fail == 0 ? 0 : 1;
}
