/*
 * JP Hikari Kit 公的なコードの検査（C 版）のテスト
 *
 *   ./test_public_codes <tests/vectors のパス>
 *
 * 全言語共通の正解表（tests/vectors の code_*.tsv）を読み、すべての行を照合する。
 * 失敗した行は内容を表示し、終了コード 1 で終わる。
 */
#include "oom.h"
#include "uf_public_codes.h"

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

/* ---- TSV 読み込み（# 行はコメント、最初の非コメント行は見出し） ------- */

#define MAX_COLS 8
#define MAX_LINE 4096

typedef struct {
    FILE *fp;
    char line[MAX_LINE];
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
    return 1;
}

static int tsv_next(tsv_reader *r)
{
    while (fgets(r->line, sizeof r->line, r->fp)) {
        char *p = r->line;
        size_t n = strlen(p);
        while (n > 0 && (p[n - 1] == '\n' || p[n - 1] == '\r')) p[--n] = '\0';
        if (p[0] == '#') continue;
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

static void tsv_close(tsv_reader *r) { if (r->fp) fclose(r->fp); }

/* ---- 補助 ------------------------------------------------------------ */

static const char *b2s(int v) { return v ? "1" : "0"; }

/* 検査数字の戻り値を正解表の表記（数字 or !INVALID）にする */
static void cd_str(int v, char *buf)
{
    if (v < 0) strcpy(buf, "!INVALID");
    else { buf[0] = (char)('0' + v); buf[1] = '\0'; }
}

#define EXPECT_STR(expect, got, label, input)                                        \
    CHECK(strcmp((expect), (got)) == 0, "%s [%s]\n    期待=[%s]\n    結果=[%s]", label, input, expect, got)

/* ---- 正解表 ---------------------------------------------------------- */

static void test_lg(void)
{
    tsv_reader r;
    int rows = 0;
    char buf[16];
    if (tsv_open(&r, "code_lg.tsv")) {
        while (tsv_next(&r)) {
            EXPECT_STR(r.cols[1], b2s(uf_is_valid_local_government_code(r.cols[0])), "lg", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    CHECK(rows > 1900, "地方公共団体コードの行数が少なすぎる: %d", rows);
    printf("  地方公共団体コード: %d 行\n", rows);
    rows = 0;
    if (tsv_open(&r, "code_lg_check.tsv")) {
        while (tsv_next(&r)) {
            cd_str(uf_local_government_code_check_digit(r.cols[0]), buf);
            EXPECT_STR(r.cols[1], buf, "lg cd", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  地方公共団体コードの検査数字: %d 行\n", rows);
}

static void test_school(void)
{
    tsv_reader r;
    int rows = 0;
    char buf[16];
    if (tsv_open(&r, "code_school.tsv")) {
        while (tsv_next(&r)) {
            EXPECT_STR(r.cols[1], b2s(uf_is_valid_school_code(r.cols[0], 0)), "school strict", r.cols[0]);
            EXPECT_STR(r.cols[2], b2s(uf_is_valid_school_code(r.cols[0], 1)), "school lenient", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  学校コード: %d 行（strict・lenient の 2 通り）\n", rows);
    rows = 0;
    if (tsv_open(&r, "code_school_check.tsv")) {
        while (tsv_next(&r)) {
            cd_str(uf_school_code_check_digit(r.cols[0]), buf);
            EXPECT_STR(r.cols[1], buf, "school cd", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  学校コードの検査数字: %d 行\n", rows);
}

static void test_insurer_pref(void)
{
    tsv_reader r;
    int rows = 0;
    char buf[16];
    if (tsv_open(&r, "code_insurer.tsv")) {
        while (tsv_next(&r)) {
            EXPECT_STR(r.cols[1], b2s(uf_is_valid_insurer_number(r.cols[0])), "insurer", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  保険者番号: %d 行\n", rows);
    rows = 0;
    if (tsv_open(&r, "code_prefecture.tsv")) {
        while (tsv_next(&r)) {
            const char *got = uf_prefecture_name(r.cols[0]);
            EXPECT_STR(r.cols[1], got ? got : "!INVALID", "pref", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  都道府県コード: %d 行\n", rows);
    cd_str(uf_insurer_number_check_digit("011300"), buf);
    EXPECT_STR("!INVALID", buf, "insurer cd 6", "011300");
    cd_str(uf_insurer_number_check_digit("0113001"), buf);
    EXPECT_STR("2", buf, "insurer cd", "0113001");
}

/* ---- 正解表に書けないもの --------------------------------------------- */

static void test_null(void)
{
    CHECK(uf_prefecture_name(NULL) == NULL, "pref NULL");
    CHECK(uf_is_valid_local_government_code(NULL) == 0, "lg NULL");
    CHECK(uf_is_valid_school_code(NULL, 1) == 0, "school NULL");
    CHECK(uf_is_valid_insurer_number(NULL) == 0, "insurer NULL");
    CHECK(uf_local_government_code_check_digit(NULL) == UF_ERR_INVALID, "lg cd NULL");
    CHECK(uf_school_code_check_digit(NULL) == UF_ERR_INVALID, "school cd NULL");
    CHECK(uf_insurer_number_check_digit(NULL) == UF_ERR_INVALID, "insurer cd NULL");
    /* 検査数字の計算は形だけを見る（都道府県番号 48 の資料の例も計算できる） */
    CHECK(uf_school_code_check_digit("B14821234567") >= 0, "school cd 都道府県 48");
    CHECK(uf_prefecture_name("\xe3\x81") == NULL, "pref 不正な UTF-8");
}

int main(int argc, char **argv)
{
    if (argc > 1) g_dir = argv[1];
    printf("公的なコード（C 版）\n");
    test_lg();
    test_school();
    test_insurer_pref();
    test_null();
    printf("\n結果: 成功 %d / 失敗 %d\n", g_pass, g_fail);
    return g_fail == 0 ? 0 : 1;
}
