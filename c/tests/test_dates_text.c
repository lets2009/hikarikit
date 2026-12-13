/*
 * JP Hikari Kit 日付の読み書きモジュール（C 版）のテスト
 *
 *   ./test_dates_text <tests/vectors のパス>
 *
 * 全言語共通の正解表（tests/vectors の dates_ext_text_*.tsv）を、関数ごとに全行照合する。
 * どの関数にも 1 行以上あること、不一致が 0 件であることを見る。失敗した行は内容を表示し、終了コード 1 で終わる。
 */
#include "oom.h"
#include "uf_dates_text.h"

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

/* ---- 正解表（TSV） ---- */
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

/* 次の行。列は MAX_COLS 個まで（足りない列は空文字） */
static int tsv_next(tsv_reader *r)
{
    static char empty[1] = "";
    while (read_line(r)) {
        char *p = r->line;
        size_t n = strlen(p);
        int i;
        while (n > 0 && (p[n - 1] == '\n' || p[n - 1] == '\r')) p[--n] = '\0';
        if (p[0] == '#' || n == 0) continue;
        if (!r->header_skipped) { r->header_skipped = 1; continue; }
        r->ncols = 0;
        r->cols[r->ncols++] = p;
        for (; *p; p++) {
            if (*p == '\t' && r->ncols < MAX_COLS) { *p = '\0'; r->cols[r->ncols++] = p + 1; }
        }
        for (i = r->ncols; i < MAX_COLS; i++) r->cols[i] = empty;
        return 1;
    }
    return 0;
}

static void tsv_close(tsv_reader *r)
{
    if (r->fp) fclose(r->fp);
    free(r->line);
}

/* ---- 実行役の取り決めと同じ書き方の文字列にする ---- */
#define OUTSZ 400000
static char g_out[OUTSZ];

static void put(const char *s) { strncat(g_out, s, OUTSZ - strlen(g_out) - 1); }

static void put_err(int rc)
{
    g_out[0] = '\0';
    put(rc == UF_ERR_RANGE ? "!RANGE" : rc == UF_ERR_INVALID ? "!INVALID" : rc == UF_ERR_PARSE ? "!PARSE" : "!INTERNAL");
}

static void put_ymd(uf_ymd d)
{
    char t[32];
    sprintf(t, "%04d-%02d-%02d", d.y, d.m, d.d);
    put(t);
}

/* 形が YYYY-MM-DD なら 1。存在しない日でも値は入る（呼ぶ側が INVALID にする） */
static int arg_date(const char *s, uf_ymd *d)
{
    if (strlen(s) != 10 || s[4] != '-' || s[7] != '-') return 0;
    d->y = atoi(s);
    d->m = atoi(s + 5);
    d->d = atoi(s + 8);
    return 1;
}

static long long arg_int(const char *s) { return atoll(s); }

#define DATE_ARG(var, s) uf_ymd var; do { if (!arg_date((s), &var)) { put_err(UF_ERR_INVALID); return; } \
    { long o_; int rc_ = uf_calc_ord_of(var, &o_); if (rc_) { put_err(rc_); return; } } } while (0)
#define FAIL(rc) do { put_err(rc); return; } while (0)

static void call(const char *fn, char **a)
{
    int rc = 0;
    uf_ymd d;
    char buf[1024];
    g_out[0] = '\0';
    if (strcmp(fn, "dates.text.parse_date") == 0) {
        if ((rc = uf_text_parse_date(a[0], &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.text.format_date") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_text_format_date(x, a[1], buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.text.format_range") == 0) {
        DATE_ARG(x, a[0]); DATE_ARG(y, a[1]);
        if ((rc = uf_text_format_range(x, y, (int)arg_int(a[2]), buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.text.parse_year_month") == 0) {
        if ((rc = uf_text_parse_year_month(a[0], buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.text.format_year_month") == 0) {
        if ((rc = uf_text_format_year_month(a[0], (int)arg_int(a[1]), buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else {
        strcpy(g_out, "!UNKNOWN");
    }
}

static const char *const FNS[] = {"dates.text.parse_date", "dates.text.format_date", "dates.text.format_range",
                                  "dates.text.parse_year_month", "dates.text.format_year_month"};
#define NFNS (sizeof FNS / sizeof FNS[0])
static const char *const TABLES[] = {"dates_ext_text_parse.tsv", "dates_ext_text_format.tsv"};

static void test_vectors(void)
{
    size_t t, f;
    int per_fn[NFNS];
    int total = 0;
    memset(per_fn, 0, sizeof per_fn);
    for (t = 0; t < sizeof TABLES / sizeof TABLES[0]; t++) {
        tsv_reader r;
        if (!tsv_open(&r, TABLES[t])) continue;
        while (tsv_next(&r)) {
            const char *fn = r.cols[0];
            for (f = 0; f < NFNS; f++) if (strcmp(FNS[f], fn) == 0) break;
            if (f == NFNS) { CHECK(0, "知らない関数 %s", fn); continue; }
            call(fn, r.cols + 1);
            CHECK(strcmp(g_out, r.cols[6]) == 0, "%s [%s|%s|%s] 期待=[%s] 結果=[%s]", fn, r.cols[1], r.cols[2], r.cols[3],
                  r.cols[6], g_out);
            per_fn[f]++;
            total++;
        }
        tsv_close(&r);
    }
    for (f = 0; f < NFNS; f++) CHECK(per_fn[f] > 0, "正解表に行がありません: %s", FNS[f]);
    CHECK(total > 800, "行数 %d", total);
    printf("dates_text 正解表: %d 行（%lu 関数）\n", total, (unsigned long)NFNS);
}

/* 正解表に書けないもの: 不正な UTF-8・バッファが小さいとき・NULL */
static void test_api(void)
{
    uf_ymd d;
    char small[4], buf[64];
    uf_ymd x = {2026, 12, 10};
    CHECK(uf_text_parse_date("\xE3\x81", &d) == UF_ERR_PARSE, "途中で切れた UTF-8 は PARSE");
    CHECK(uf_text_parse_date("\xC0\x80", &d) == UF_ERR_PARSE, "過長表現は PARSE");
    CHECK(uf_text_parse_date("\xE3\x41\x42", &d) == UF_ERR_PARSE, "続きのバイトが 10xxxxxx でない");
    CHECK(uf_text_parse_date("\xF0\x80\x80\x80", &d) == UF_ERR_PARSE, "4 バイトの過長表現");
    CHECK(uf_text_parse_date("\xE0\x80\x80", &d) == UF_ERR_PARSE, "3 バイトの過長表現");
    CHECK(uf_text_parse_date("\xF4\x90\x80\x80", &d) == UF_ERR_PARSE, "U+10FFFF より大きい");
    CHECK(uf_text_parse_date("\xED\xA0\x80", &d) == UF_ERR_PARSE, "サロゲート");
    CHECK(uf_text_parse_date("\t2026-12-10\r\n", &d) == UF_OK && d.y == 2026 && d.m == 12 && d.d == 10, "前後のタブ・復帰・改行");
    CHECK(uf_text_parse_date("20\n26-12-10", &d) == UF_ERR_PARSE, "数字の途中の改行は PARSE");
    CHECK(uf_text_parse_date("令和8年\t12月10日", &d) == UF_OK && d.y == 2026, "語の間のタブ");
    CHECK(uf_text_parse_date(NULL, &d) == UF_ERR_INVALID, "NULL");
    CHECK(uf_text_parse_date("令和8年12月10日(木)", &d) == UF_OK && d.y == 2026 && d.m == 12 && d.d == 10, "曜日つき");
    CHECK(uf_text_format_date(x, "yyyy/mm/dd", small, sizeof small) == UF_ERR_BUFFER && small[0] == '\0', "バッファが小さい");
    CHECK(uf_text_format_date(x, "ggge年", buf, sizeof buf) == UF_OK && strcmp(buf, "令和8年") == 0, "和暦");
    CHECK(uf_text_format_date(x, "\"abc", buf, sizeof buf) == UF_ERR_INVALID, "閉じていない引用符");
}

int main(int argc, char **argv)
{
    if (argc > 1) g_dir = argv[1];
    test_vectors();
    test_api();
    printf("dates_text: 合格 %d / 不合格 %d\n", g_pass, g_fail);
    return g_fail ? 1 : 0;
}
