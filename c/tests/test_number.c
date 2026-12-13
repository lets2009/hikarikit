/*
 * JP Hikari Kit 番号モジュール（C 版）のテスト
 *
 *   ./test_number <tests/vectors のパス>
 *
 * 全言語共通の正解表（tests/vectors の number_*.tsv）を読み、すべての行を照合する。
 * そのあと、NULL・バッファ不足・不正な UTF-8 を確かめる。
 * 失敗した行は内容を表示し、終了コード 1 で終わる。
 */
#include "oom.h"
#include "uf_number.h"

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

#define BUFSZ 256

#define EXPECT_STR(expect, got, label, input)                                        \
    CHECK(strcmp((expect), (got)) == 0, "%s [%s]\n    期待=[%s]\n    結果=[%s]", label, input, expect, got)

/* 正解表の kind から検査 */
static int valid_of(const char *kind, const char *s, int *known)
{
    *known = 1;
    if (!strcmp(kind, "mynumber")) return uf_is_valid_mynumber(s);
    if (!strcmp(kind, "corporate")) return uf_is_valid_corporate_number(s);
    if (!strcmp(kind, "invoice")) return uf_is_valid_invoice_number(s);
    if (!strcmp(kind, "gtin")) return uf_is_valid_gtin(s);
    if (!strcmp(kind, "luhn")) return uf_is_valid_luhn(s);
    *known = 0;
    return 0;
}

static int check_of(const char *kind, const char *body, int *known)
{
    *known = 1;
    if (!strcmp(kind, "mynumber")) return uf_mynumber_check_digit(body);
    if (!strcmp(kind, "corporate")) return uf_corporate_number_check_digit(body);
    if (!strcmp(kind, "gtin")) return uf_gtin_check_digit(body);
    if (!strcmp(kind, "luhn")) return uf_luhn_check_digit(body);
    *known = 0;
    return 0;
}

/* ---- 正解表 ---------------------------------------------------------- */

static void test_valid(void)
{
    tsv_reader r;
    int rows = 0, known;
    if (tsv_open(&r, "number_valid.tsv")) {
        while (tsv_next(&r)) {
            int got = valid_of(r.cols[0], r.cols[1], &known);
            CHECK(known, "不明な kind: %s", r.cols[0]);
            CHECK(got == atoi(r.cols[2]), "valid %s [%s] 期待=%s 結果=%d", r.cols[0], r.cols[1], r.cols[2], got);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  番号の検査: %d 行\n", rows);
}

static void test_check(void)
{
    tsv_reader r;
    int rows = 0, known;
    if (tsv_open(&r, "number_check.tsv")) {
        while (tsv_next(&r)) {
            int got = check_of(r.cols[0], r.cols[1], &known);
            CHECK(known, "不明な kind: %s", r.cols[0]);
            if (strcmp(r.cols[2], "!INVALID") == 0) {
                CHECK(got == UF_ERR_INVALID, "check %s [%s] 期待=!INVALID 結果=%d", r.cols[0], r.cols[1], got);
            } else {
                CHECK(got == atoi(r.cols[2]), "check %s [%s] 期待=%s 結果=%d", r.cols[0], r.cols[1], r.cols[2], got);
            }
            rows++;
        }
        tsv_close(&r);
    }
    printf("  検査用数字の計算: %d 行\n", rows);
}

static void test_normalize(void)
{
    tsv_reader r;
    char out[BUFSZ];
    int rows = 0;
    if (tsv_open(&r, "number_normalize.tsv")) {
        while (tsv_next(&r)) {
            int rc = uf_number_normalize(r.cols[0], out, sizeof out);
            CHECK(rc == UF_OK, "normalize rc=%d [%s]", rc, r.cols[0]);
            EXPECT_STR(r.cols[1], out, "normalize", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  正規化: %d 行\n", rows);
}

/* 期待が !INVALID なら UF_ERR_INVALID、それ以外なら UF_OK でその文字列 */
static void expect_format(int rc, const char *out, const char *expect, const char *label, const char *input)
{
    if (strcmp(expect, "!INVALID") == 0) {
        CHECK(rc == UF_ERR_INVALID, "%s [%s] 期待=!INVALID 結果rc=%d", label, input, rc);
        CHECK(out[0] == '\0', "%s [%s] 失敗時は out が空", label, input);
    } else {
        CHECK(rc == UF_OK, "%s [%s] rc=%d", label, input, rc);
        EXPECT_STR(expect, out, label, input);
    }
}

static void test_phone(void)
{
    tsv_reader r;
    char out[BUFSZ];
    int rows = 0;
    if (tsv_open(&r, "number_phone.tsv")) {
        while (tsv_next(&r)) {
            int rc = uf_format_phone(r.cols[0], out, sizeof out);
            int valid = uf_is_valid_phone(r.cols[0]);
            expect_format(rc, out, r.cols[1], "phone", r.cols[0]);
            CHECK(valid == (r.cols[1][0] != '!'), "is_valid_phone [%s] 結果=%d", r.cols[0], valid);
            rows++;
        }
        tsv_close(&r);
    }
    CHECK(rows > 400, "電話番号の行数が少なすぎる: %d", rows);
    printf("  電話番号: %d 行\n", rows);
}

static void test_postal(void)
{
    tsv_reader r;
    char out[BUFSZ];
    int rows = 0;
    if (tsv_open(&r, "number_postal.tsv")) {
        while (tsv_next(&r)) {
            int rc = uf_format_postal_code(r.cols[0], out, sizeof out);
            expect_format(rc, out, r.cols[1], "postal", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  郵便番号: %d 行\n", rows);
}

/* ---- 正解表に書けないもの --------------------------------------------- */

static void test_other(void)
{
    char out[BUFSZ];
    char small[4];
    size_t i;

    /* NULL */
    CHECK(!uf_is_valid_mynumber(NULL) && !uf_is_valid_corporate_number(NULL)
          && !uf_is_valid_invoice_number(NULL) && !uf_is_valid_gtin(NULL) && !uf_is_valid_luhn(NULL)
          && !uf_is_valid_phone(NULL), "NULL は 0");
    CHECK(uf_mynumber_check_digit(NULL) == UF_ERR_INVALID && uf_corporate_number_check_digit(NULL) == UF_ERR_INVALID
          && uf_gtin_check_digit(NULL) == UF_ERR_INVALID && uf_luhn_check_digit(NULL) == UF_ERR_INVALID,
          "検査用数字の NULL は UF_ERR_INVALID");
    CHECK(uf_number_normalize(NULL, out, sizeof out) == UF_ERR_INVALID, "normalize in が NULL");
    CHECK(uf_number_normalize("1", NULL, 10) == UF_ERR_INVALID, "normalize out が NULL");
    CHECK(uf_number_normalize("\xE3\x81", out, 0) == UF_ERR_PARSE, "normalize: 不正な UTF-8 で出力の大きさが 0");
    CHECK(uf_format_postal_code("\xE3\x81", out, 0) == UF_ERR_PARSE, "postal: 不正な UTF-8 で出力の大きさが 0");
    CHECK(uf_format_phone(NULL, out, sizeof out) == UF_ERR_INVALID, "phone in が NULL");
    CHECK(uf_format_phone("0312345678", NULL, 20) == UF_ERR_INVALID, "phone out が NULL");
    CHECK(uf_format_postal_code(NULL, out, sizeof out) == UF_ERR_INVALID, "postal in が NULL");
    CHECK(uf_format_postal_code("1000001", NULL, 20) == UF_ERR_INVALID, "postal out が NULL");

    /* 空文字 */
    CHECK(!uf_is_valid_luhn("") && uf_luhn_check_digit("") == UF_ERR_INVALID && !uf_is_valid_phone(""), "空文字");
    CHECK(uf_number_normalize("", out, sizeof out) == UF_OK && out[0] == '\0', "normalize 空文字");

    /* 検査用数字の細部（Java 版のテストと同じ前提の値） */
    CHECK(uf_mynumber_check_digit("12345678901") == 8, "mynumber 12345678901 → 8");
    CHECK(uf_is_valid_invoice_number("T7000012050002"), "インボイス T7000012050002");
    CHECK(!uf_is_valid_invoice_number("t7000012050002") && !uf_is_valid_invoice_number("7000012050002"),
          "インボイス T の大小・欠落");
    uf_number_normalize("Ｔ７０００－０１２０－５０００２", out, sizeof out);
    CHECK(uf_is_valid_invoice_number(out), "正規化してからインボイス検査");
    CHECK(uf_gtin_check_digit("123456789012") >= 0 && uf_gtin_check_digit("123456") == UF_ERR_INVALID,
          "GTIN の桁数");

    /* バッファ不足: 終端を含めてちょうどなら OK、1 バイト足りなければ UF_ERR_BUFFER で空 */
    CHECK(uf_number_normalize("１２３", small, 4) == UF_OK && strcmp(small, "123") == 0, "normalize ちょうど");
    memset(small, 'x', sizeof small);
    CHECK(uf_number_normalize("１２３", small, 3) == UF_ERR_BUFFER && small[2] == '\0', "normalize 1 足りない");
    memset(small, 'x', sizeof small);
    CHECK(uf_number_normalize("１２３", small, 1) == UF_ERR_BUFFER && small[0] == '\0', "normalize outsize=1");
    CHECK(uf_number_normalize("１２３", small, 0) == UF_ERR_BUFFER, "normalize outsize=0");
    CHECK(uf_format_phone("0312345678", out, 12) == UF_ERR_BUFFER && out[0] == '\0', "phone 12（13 必要）");
    CHECK(uf_format_phone("0312345678", out, 1) == UF_ERR_BUFFER && out[0] == '\0', "phone outsize=1");
    CHECK(uf_format_phone("0312345678", out, 0) == UF_ERR_BUFFER, "phone outsize=0");
    CHECK(uf_format_phone("0312345678", out, 13) == UF_OK && strcmp(out, "03-1234-5678") == 0, "phone ちょうど");
    CHECK(uf_format_postal_code("1000001", out, 9) == UF_OK && strcmp(out, "100-0001") == 0, "postal ちょうど");
    memset(out, 'x', 9);
    CHECK(uf_format_postal_code("1000001", out, 8) == UF_ERR_BUFFER && out[0] == '\0', "postal 1 足りない");
    CHECK(uf_format_postal_code("1000001", out, 0) == UF_ERR_BUFFER, "postal outsize=0");

    /* 不正な UTF-8 */
    {
        const char *bad[] = {"\xE3\x81", "\xFF", "\xC0\x80", "\xED\xA0\x80", "\xF4\x90\x80\x80", "1\x80", "\xE3\x81\x41"};
        for (i = 0; i < sizeof bad / sizeof bad[0]; i++) {
            memset(out, 'x', 8);
            CHECK(uf_number_normalize(bad[i], out, sizeof out) == UF_ERR_PARSE && out[0] == '\0', "normalize 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_format_phone(bad[i], out, sizeof out) == UF_ERR_PARSE && out[0] == '\0', "phone 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_format_postal_code(bad[i], out, sizeof out) == UF_ERR_PARSE && out[0] == '\0', "postal 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_mynumber_check_digit(bad[i]) == UF_ERR_PARSE && uf_luhn_check_digit(bad[i]) == UF_ERR_PARSE
                  && uf_gtin_check_digit(bad[i]) == UF_ERR_PARSE && uf_corporate_number_check_digit(bad[i]) == UF_ERR_PARSE,
                  "check_digit 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(!uf_is_valid_phone(bad[i]) && !uf_is_valid_mynumber(bad[i]) && !uf_is_valid_gtin(bad[i])
                  && !uf_is_valid_luhn(bad[i]) && !uf_is_valid_corporate_number(bad[i]) && !uf_is_valid_invoice_number(bad[i]),
                  "is_valid 不正 UTF-8 #%lu", (unsigned long)i);
        }
    }

    /* 4 バイト文字は壊さない（正規化） */
    CHECK(uf_number_normalize("１𠮷２", out, sizeof out) == UF_OK && strcmp(out, "1𠮷2") == 0, "normalize 4 バイト文字");
    /* 電話: 長すぎる入力・+ の位置 */
    CHECK(!uf_is_valid_phone("0312345678901234567890123456789012345678") && !uf_is_valid_phone("03+12345678")
          && !uf_is_valid_phone("+8103-1234-5678+"), "電話の異常入力");
}

int main(int argc, char **argv)
{
    if (argc > 1) g_dir = argv[1];
    printf("番号モジュール（C 版）\n");
    test_valid();
    test_check();
    test_normalize();
    test_phone();
    test_postal();
    test_other();
    printf("\n結果: 成功 %d / 失敗 %d\n", g_pass, g_fail);
    return g_fail == 0 ? 0 : 1;
}
