/*
 * JP Hikari Kit 名寄せモジュール（C 版）のテスト
 *
 *   ./test_nayose <tests/vectors のパス>
 *
 * 全言語共通の正解表（tests/vectors の nayose_*.tsv）を全行照合し、そのあと TSV に書けないもの
 * （4 バイト文字・バッファ不足・不正な UTF-8・NULL）を確かめる。失敗した行は内容を表示し、終了コード 1 で終わる。
 */
#include "oom.h"
#include "uf_nayose.h"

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
#define MAX_LINE 4096
#define BUFSZ 4096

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

static void tsv_close(tsv_reader *r) { if (r->fp) fclose(r->fp); }

/* 正解表と同じ書き方にする。成功ならその文字列、flags などの誤りなら "!INVALID" */
static void show(int rc, const char *res, char *dst)
{
    if (rc == UF_ERR_INVALID) snprintf(dst, BUFSZ, "!INVALID");
    else if (rc == UF_OK) snprintf(dst, BUFSZ, "%s", res);
    else snprintf(dst, BUFSZ, "!ERR(%d)", rc);
}

#define EXPECT_STR(expect, got, label, input)                                        \
    CHECK(strcmp((expect), (got)) == 0, "%s [%s]\n    期待=[%s]\n    結果=[%s]", label, input, expect, got)

static int g_rows = 0;

static void test_text(void)
{
    static const char *files[] = {"nayose_text.tsv", "nayose_text_table.tsv"};
    tsv_reader r;
    char out[BUFSZ], got[BUFSZ];
    size_t i;
    int rows = 0;
    for (i = 0; i < 2; i++) {
        if (!tsv_open(&r, files[i])) continue;
        while (tsv_next(&r)) {
            show(uf_nayose_normalize_text(r.cols[0], atoi(r.cols[1]), out, sizeof out), out, got);
            EXPECT_STR(r.cols[2], got, files[i], r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  normalize_text: %d 行\n", rows);
    g_rows += rows;
}

static void test_kanji(void)
{
    tsv_reader r;
    char out[BUFSZ], got[BUFSZ];
    int rows = 0;
    if (tsv_open(&r, "nayose_kanji.tsv")) {
        while (tsv_next(&r)) {
            show(uf_nayose_standard_kanji(r.cols[0], out, sizeof out), out, got);
            EXPECT_STR(r.cols[1], got, "standard_kanji", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  standard_kanji: %d 行\n", rows);
    g_rows += rows;
}

static void test_company(void)
{
    tsv_reader r;
    char out[BUFSZ], got[BUFSZ], body[BUFSZ], exp[BUFSZ];
    int rows = 0, type, pos;
    if (tsv_open(&r, "nayose_company.tsv")) {
        while (tsv_next(&r)) {
            show(uf_nayose_normalize_company(r.cols[0], atoi(r.cols[1]), atoi(r.cols[2]), out, sizeof out), out, got);
            EXPECT_STR(r.cols[3], got, "company", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  normalize_company: %d 行\n", rows);
    g_rows += rows;
    rows = 0;
    if (tsv_open(&r, "nayose_company_parts.tsv")) {
        while (tsv_next(&r)) {
            int rc = uf_nayose_company_parts(r.cols[0], &type, &pos, body, sizeof body);
            CHECK(rc == UF_OK, "parts rc=%d [%s]", rc, r.cols[0]);
            snprintf(exp, sizeof exp, "%s\t%s\t%s", r.cols[1], r.cols[2], r.cols[3]);
            snprintf(got, sizeof got, "%d\t%d\t%s", type, pos, body);
            EXPECT_STR(exp, got, "parts", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  company_parts: %d 行\n", rows);
    g_rows += rows;
}

static void test_person_kana_address(void)
{
    static const char *files[] = {"nayose_person.tsv", "nayose_kana.tsv", "nayose_address.tsv"};
    tsv_reader r;
    char out[BUFSZ], got[BUFSZ];
    size_t i;
    for (i = 0; i < 3; i++) {
        int rows = 0;
        if (!tsv_open(&r, files[i])) continue;
        while (tsv_next(&r)) {
            int flags = atoi(r.cols[1]), rc;
            if (i == 0) rc = uf_nayose_normalize_person(r.cols[0], flags, out, sizeof out);
            else if (i == 1) rc = uf_nayose_normalize_kana(r.cols[0], flags, out, sizeof out);
            else rc = uf_nayose_normalize_address(r.cols[0], flags, out, sizeof out);
            show(rc, out, got);
            EXPECT_STR(r.cols[2], got, files[i], r.cols[0]);
            rows++;
        }
        tsv_close(&r);
        printf("  %s: %d 行\n", files[i], rows);
        g_rows += rows;
    }
}

static void test_other(void)
{
    char out[BUFSZ], small[4];
    size_t i;
    int type = -1, pos = -1;

    /* 4 バイト文字（𠮷 U+20BB7 = F0 A0 AE B7）が壊れない・標準の字になる */
    CHECK(uf_nayose_normalize_text("\xF0\xA0\xAE\xB7", 0, out, sizeof out) == UF_OK
          && strcmp(out, "\xF0\xA0\xAE\xB7") == 0, "𠮷 はそのまま");
    CHECK(uf_nayose_standard_kanji("\xF0\xA0\xAE\xB7野家", out, sizeof out) == UF_OK
          && strcmp(out, "吉野家") == 0, "𠮷野家 → 吉野家");
    CHECK(uf_nayose_normalize_person("  \xF0\xA0\xAE\xB7田 太郎 ", UF_NAYOSE_STANDARD, out, sizeof out) == UF_OK
          && strcmp(out, "吉田太郎") == 0, "氏名の 𠮷");
    CHECK(uf_nayose_normalize_text("𠮷a\xF0\x9F\x98\x80", UF_NAYOSE_CASE, out, sizeof out) == UF_OK
          && strcmp(out, "𠮷A\xF0\x9F\x98\x80") == 0, "非 BMP の字を含む大文字化");

    /* 空文字 */
    CHECK(uf_nayose_normalize_text("", UF_NAYOSE_LOOSE, out, sizeof out) == UF_OK && out[0] == '\0', "空文字");
    CHECK(uf_nayose_normalize_company("", 63, 2, out, sizeof out) == UF_OK && out[0] == '\0', "空の会社名");
    CHECK(uf_nayose_company_parts("", &type, &pos, out, sizeof out) == UF_OK && type == 0 && pos == 0 && out[0] == '\0', "空の parts");

    /* 範囲外 */
    CHECK(uf_nayose_normalize_text("a", -1, out, sizeof out) == UF_ERR_INVALID, "flags -1");
    CHECK(uf_nayose_normalize_text("a", 256, out, sizeof out) == UF_ERR_INVALID, "flags 256");
    CHECK(uf_nayose_normalize_company("a", 0, 3, out, sizeof out) == UF_ERR_INVALID, "corp_mode 3");
    CHECK(uf_nayose_normalize_company("a", 0, -1, out, sizeof out) == UF_ERR_INVALID, "corp_mode -1");
    CHECK(uf_nayose_normalize_text(NULL, 0, out, sizeof out) == UF_ERR_INVALID, "in が NULL");
    CHECK(uf_nayose_normalize_text("a", 0, NULL, 10) == UF_ERR_INVALID, "out が NULL");

    /* バッファ不足（失敗しても out は '\0' で終わる） */
    memset(small, 'x', sizeof small);
    CHECK(uf_nayose_normalize_text("abcd", 0, small, 4) == UF_ERR_BUFFER && small[0] == '\0', "ちょうど足りない");
    CHECK(uf_nayose_normalize_text("abc", 0, small, 4) == UF_OK && strcmp(small, "abc") == 0, "ちょうど入る");
    CHECK(uf_nayose_normalize_text("あ", 0, small, 3) == UF_ERR_BUFFER, "3 バイトの字に 3 バイト");
    CHECK(uf_nayose_company_parts("株式会社あいう", NULL, NULL, small, 4) == UF_ERR_BUFFER, "parts のバッファ不足");

    /* 不正な UTF-8 */
    {
        const char *bad[] = {"\xE3\x81", "\xFF", "\xC0\x80", "\xED\xA0\x80", "\xF4\x90\x80\x80", "あ\x80", "\xE3\x81\x41"};
        for (i = 0; i < sizeof bad / sizeof bad[0]; i++) {
            CHECK(uf_nayose_normalize_text(bad[i], 63, out, sizeof out) == UF_ERR_PARSE, "text 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_nayose_standard_kanji(bad[i], out, sizeof out) == UF_ERR_PARSE, "kanji 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_nayose_normalize_company(bad[i], 63, 1, out, sizeof out) == UF_ERR_PARSE, "company 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_nayose_company_parts(bad[i], &type, &pos, out, sizeof out) == UF_ERR_PARSE, "parts 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_nayose_normalize_person(bad[i], 63, out, sizeof out) == UF_ERR_PARSE, "person 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_nayose_normalize_kana(bad[i], 63, out, sizeof out) == UF_ERR_PARSE, "kana 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_nayose_normalize_address(bad[i], 63, out, sizeof out) == UF_ERR_PARSE, "address 不正 UTF-8 #%lu", (unsigned long)i);
        }
    }

    /* 定数 */
    CHECK(UF_NAYOSE_STANDARD == (UF_NAYOSE_WIDTH | UF_NAYOSE_COMPAT | UF_NAYOSE_KANJI | UF_NAYOSE_SPACE | UF_NAYOSE_CASE | UF_NAYOSE_HYPHEN), "STANDARD");
    CHECK(UF_NAYOSE_LOOSE == (UF_NAYOSE_STANDARD | UF_NAYOSE_SYMBOL | UF_NAYOSE_KANA_LOOSE), "LOOSE");
}

int main(int argc, char **argv)
{
    if (argc > 1) g_dir = argv[1];
    printf("名寄せモジュール（C 版）\n");
    test_text();
    test_kanji();
    test_company();
    test_person_kana_address();
    test_other();
    printf("\n正解表の行数: %d\n結果: 成功 %d / 失敗 %d\n", g_rows, g_pass, g_fail);
    return g_fail == 0 ? 0 : 1;
}
