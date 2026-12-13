/*
 * JP Hikari Kit 文字モジュール（C 版）のテスト
 *
 *   ./test_text <tests/vectors のパス>
 *
 * 全言語共通の正解表（tests/vectors の text_*.tsv）を読み、すべての行を照合する。
 * そのあと、TSV に書けないもの（タブ・4 バイト文字・略語表・バッファ不足・不正な UTF-8）を確かめる。
 * 失敗した行は内容を表示し、終了コード 1 で終わる。
 */
#include "oom.h"
#include "uf_text.h"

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

#define BUFSZ 1024

static void hex_of(const unsigned char *b, size_t n, char *out)
{
    size_t i;
    for (i = 0; i < n; i++) snprintf(out + i * 2, 3, "%02X", b[i]);
    out[n * 2] = '\0';
}

/* 正解表と同じ書き方にする。成功ならその文字列、使えない文字なら "!INVALID@位置" */
static void show(int rc, size_t pos, const char *res, char *dst)
{
    if (rc == UF_ERR_INVALID) snprintf(dst, BUFSZ, "!INVALID@%lu", (unsigned long)pos);
    else if (rc == UF_OK) snprintf(dst, BUFSZ, "%s", res);
    else snprintf(dst, BUFSZ, "!ERR(%d)", rc);
}

#define EXPECT_STR(expect, got, label, input)                                        \
    CHECK(strcmp((expect), (got)) == 0, "%s [%s]\n    期待=[%s]\n    結果=[%s]", label, input, expect, got)

/* ---- 正解表 ---------------------------------------------------------- */

static void test_hankaku_zenkaku(void)
{
    tsv_reader r;
    char out[BUFSZ];
    int rows = 0;
    if (tsv_open(&r, "text_hankaku.tsv")) {
        while (tsv_next(&r)) {
            int rc = uf_to_hankaku(r.cols[0], atoi(r.cols[1]), out, sizeof out);
            CHECK(rc == UF_OK, "hankaku rc=%d [%s]", rc, r.cols[0]);
            EXPECT_STR(r.cols[2], out, "hankaku", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    if (tsv_open(&r, "text_zenkaku.tsv")) {
        while (tsv_next(&r)) {
            int rc = uf_to_zenkaku(r.cols[0], atoi(r.cols[1]), out, sizeof out);
            CHECK(rc == UF_OK, "zenkaku rc=%d [%s]", rc, r.cols[0]);
            EXPECT_STR(r.cols[2], out, "zenkaku", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  全角・半角: %d 行\n", rows);
}

static void test_kana(void)
{
    tsv_reader r;
    char out[BUFSZ];
    int rows = 0;
    if (tsv_open(&r, "text_kana.tsv")) {
        while (tsv_next(&r)) {
            CHECK(uf_hiragana_to_katakana(r.cols[0], out, sizeof out) == UF_OK, "hira→kata rc");
            EXPECT_STR(r.cols[1], out, "hira→kata", r.cols[0]);
            CHECK(uf_katakana_to_hiragana(r.cols[0], out, sizeof out) == UF_OK, "kata→hira rc");
            EXPECT_STR(r.cols[2], out, "kata→hira", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  ひらがな・カタカナ: %d 行\n", rows);
}

static void test_zengin(void)
{
    tsv_reader r;
    char out[BUFSZ], got[BUFSZ], hex[BUFSZ];
    unsigned char bytes[BUFSZ];
    int rows = 0;
    if (tsv_open(&r, "text_zengin.tsv")) {
        while (tsv_next(&r)) {
            int ext = strcmp(r.cols[1], "1") == 0;
            size_t pos = 0, len = 0;
            int rc = uf_zengin(r.cols[0], ext, out, sizeof out, &pos);
            show(rc, pos, out, got);
            EXPECT_STR(r.cols[2], got, "zengin", r.cols[0]);
            pos = 0;
            rc = uf_zengin_bytes(r.cols[0], ext, bytes, sizeof bytes, &len, &pos);
            if (rc == UF_OK) hex_of(bytes, len, hex);
            show(rc, pos, hex, got);
            EXPECT_STR(r.cols[3], got, "zenginBytes", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    if (tsv_open(&r, "text_zengin_name.tsv")) {
        while (tsv_next(&r)) {
            int ext = strcmp(r.cols[1], "1") == 0;
            size_t pos = 0;
            int rc = uf_zengin_account_name(r.cols[0], ext, out, sizeof out, &pos);
            show(rc, pos, out, got);
            EXPECT_STR(r.cols[2], got, "accountName", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  全銀・口座名義: %d 行\n", rows);
}

static void test_cp932(void)
{
    tsv_reader r;
    char out[BUFSZ], num[32];
    int rows = 0;
    if (tsv_open(&r, "text_cp932.tsv")) {
        while (tsv_next(&r)) {
            long f = uf_cp932_find(r.cols[0]);
            int rc;
            snprintf(num, sizeof num, "%ld", f);
            EXPECT_STR(r.cols[1], num, "cp932 find", r.cols[0]);
            rc = uf_cp932_safe(r.cols[0], out, sizeof out);
            CHECK(rc == UF_OK, "cp932 safe rc=%d", rc);
            EXPECT_STR(r.cols[2], out, "cp932 safe", r.cols[0]);
            snprintf(num, sizeof num, "%ld", uf_cp932_find(out));
            EXPECT_STR(r.cols[3], num, "cp932 safe→find", r.cols[0]);
            rows++;
        }
        tsv_close(&r);
    }
    printf("  CP932: %d 行\n", rows);
}

/* ---- 正解表に書けないもの --------------------------------------------- */

static void test_other(void)
{
    char out[BUFSZ];
    unsigned char bytes[BUFSZ];
    size_t pos, len, count, i;
    const uf_abbreviation *a, *tab;

    /* タブは TSV に書けない */
    pos = 99;
    CHECK(uf_zengin("ﾔﾏﾀﾞ \tﾀﾛｳ", 0, out, sizeof out, &pos) == UF_ERR_INVALID && pos == 5, "タブの位置 pos=%lu", (unsigned long)pos);

    /* 4 バイト文字を壊さない・位置はコードポイントで数える */
    CHECK(uf_to_hankaku("𠮷ＡＢＣ", UF_KANA_ALL, out, sizeof out) == UF_OK && strcmp(out, "𠮷ABC") == 0, "4 バイト文字を残す");
    CHECK(uf_to_zenkaku("𠮷ABC", UF_KANA_ALL, out, sizeof out) == UF_OK && strcmp(out, "𠮷ＡＢＣ") == 0, "4 バイト文字を残す(全角)");
    CHECK(uf_hiragana_to_katakana("𠮷あ", out, sizeof out) == UF_OK && strcmp(out, "𠮷ア") == 0, "4 バイト文字を残す(かな)");
    pos = 99;
    CHECK(uf_zengin("ヤマ𠮷", 0, out, sizeof out, &pos) == UF_ERR_INVALID && pos == 2, "4 バイト文字の位置 pos=%lu", (unsigned long)pos);
    CHECK(uf_cp932_find("あい𠮷う") == 2, "CP932 4 バイト文字の位置");

    /* 略語表 */
    tab = uf_zengin_abbreviations(&count);
    CHECK(count == 64 && tab != NULL, "略語表の件数 %lu", (unsigned long)count);
    for (i = 0; i < count; i++) {
        /* 名称で引くと同じ行（名称は重複しない）。かなは全銀で使える文字だけ */
        char z[64];
        size_t p2 = 0;
        CHECK(uf_zengin_find_abbreviation(tab[i].name) == &tab[i], "略語の引き直し %s", tab[i].name);
        CHECK(uf_zengin(tab[i].kana, 0, z, sizeof z, &p2) == UF_OK && strcmp(z, tab[i].kana) == 0, "略語のかな %s", tab[i].name);
    }
    a = uf_zengin_find_abbreviation("株式会社");
    CHECK(a && strcmp(a->kana, "ｶ") == 0 && a->category == UF_ABBR_CORP, "株式会社");
    a = uf_zengin_find_abbreviation("生命保険");
    CHECK(a && a->category == UF_ABBR_BUSINESS, "生命保険");
    a = uf_zengin_find_abbreviation("営業所");
    CHECK(a && a->category == UF_ABBR_OFFICE, "営業所");
    CHECK(uf_zengin_find_abbreviation("株式") == NULL, "部分一致しない");
    CHECK(uf_zengin_find_abbreviation("") == NULL, "空は無い");

    /* 全銀の結果は JIS X 0201 の 1 バイト文字（￥ は 5C） */
    CHECK(uf_zengin_bytes("ヤマダ￥タロウ", 1, bytes, sizeof bytes, &len, &pos) == UF_OK && len == 8
          && bytes[4] == 0x5C && bytes[0] == 0xD4 && bytes[len] == 0, "JIS X 0201 のバイト列");
    CHECK(uf_zengin_bytes("ヤマダ￥タロウ", 0, bytes, sizeof bytes, &len, &pos) == UF_ERR_INVALID && pos == 3, "ext なしの ￥");

    /* バッファ不足 */
    CHECK(uf_to_hankaku("ＡＢＣ", UF_KANA_ALL, out, 4) == UF_OK && strcmp(out, "ABC") == 0, "ちょうど入る");
    memset(out, 'x', sizeof out);
    CHECK(uf_to_hankaku("ＡＢＣ", UF_KANA_ALL, out, 3) == UF_ERR_BUFFER && strcmp(out, "AB") == 0, "1 バイト足りない（終端される）");
    CHECK(uf_to_hankaku("ＡＢＣ", UF_KANA_ALL, out, 0) == UF_ERR_BUFFER, "サイズ 0");
    CHECK(uf_to_hankaku("", UF_KANA_ALL, out, 1) == UF_OK && out[0] == '\0', "空文字は 1 バイトで足りる");
    CHECK(uf_to_hankaku("", UF_KANA_ALL, out, 0) == UF_ERR_BUFFER, "空文字でもサイズ 0 は不可");
    CHECK(uf_to_zenkaku("ABC", UF_KANA_ALL, out, 9) == UF_ERR_BUFFER, "全角は 3 バイト/字（終端込み 10 必要）");
    CHECK(uf_to_zenkaku("ABC", UF_KANA_ALL, out, 10) == UF_OK, "全角ちょうど");
    CHECK(uf_zengin("ﾔﾏﾀﾞ", 0, out, 5, &pos) == UF_ERR_BUFFER, "全銀のバッファ不足");
    CHECK(uf_zengin("ヤマダ", 0, out, 13, &pos) == UF_OK && strcmp(out, "ﾔﾏﾀﾞ") == 0, "全銀 ちょうど(半角カナは 3 バイト・終端込み 13)");
    CHECK(uf_zengin_bytes("ヤマダ", 0, bytes, 3, &len, &pos) == UF_ERR_BUFFER, "バイト列のバッファ不足");
    CHECK(uf_zengin_bytes("ヤマダ", 0, bytes, 4, &len, &pos) == UF_OK && len == 4, "バイト列 ちょうど（終端なし）");
    CHECK(uf_zengin_account_name("株式会社ユウチヨ", 0, out, 5, &pos) == UF_ERR_BUFFER, "口座名義のバッファ不足");
    CHECK(uf_cp932_safe("〜〜", out, 4) == UF_ERR_BUFFER, "safe のバッファ不足");
    /* 使えない文字があるときは、バッファが足りなくても INVALID が優先 */
    CHECK(uf_zengin("漢字", 0, out, 1, &pos) == UF_ERR_INVALID && pos == 0, "INVALID 優先");

    /* 不正な UTF-8 */
    {
        const char *bad[] = {"\xE3\x81", "\xFF", "\xC0\x80", "\xED\xA0\x80", "\xF4\x90\x80\x80", "あ\x80", "\xE3\x81\x41"};
        for (i = 0; i < sizeof bad / sizeof bad[0]; i++) {
            pos = 77;
            CHECK(uf_to_hankaku(bad[i], UF_KANA_ALL, out, sizeof out) == UF_ERR_PARSE, "hankaku 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_to_zenkaku(bad[i], UF_KANA_ALL, out, sizeof out) == UF_ERR_PARSE, "zenkaku 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_hiragana_to_katakana(bad[i], out, sizeof out) == UF_ERR_PARSE, "hira 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_katakana_to_hiragana(bad[i], out, sizeof out) == UF_ERR_PARSE, "kata 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_zengin(bad[i], 0, out, sizeof out, &pos) == UF_ERR_PARSE && pos == 77, "zengin 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_zengin_bytes(bad[i], 0, bytes, sizeof bytes, &len, &pos) == UF_ERR_PARSE, "bytes 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_zengin_account_name(bad[i], 0, out, sizeof out, &pos) == UF_ERR_PARSE, "name 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_cp932_safe(bad[i], out, sizeof out) == UF_ERR_PARSE, "safe 不正 UTF-8 #%lu", (unsigned long)i);
            CHECK(uf_cp932_find(bad[i]) == UF_ERR_PARSE, "find 不正 UTF-8 #%lu", (unsigned long)i);
        }
    }

    /* 出力の大きさが 0 のまま不正な UTF-8 を渡す（出力に何も書かない）・err_pos は NULL でもよい */
    {
        const char *bad0 = "\xE3\x81";
        CHECK(uf_to_hankaku(bad0, UF_KANA_ALL, out, 0) == UF_ERR_PARSE, "hankaku: 大きさ 0 の不正 UTF-8");
        CHECK(uf_to_zenkaku(bad0, UF_KANA_ALL, out, 0) == UF_ERR_PARSE, "zenkaku: 大きさ 0 の不正 UTF-8");
        CHECK(uf_hiragana_to_katakana(bad0, out, 0) == UF_ERR_PARSE, "hira: 大きさ 0 の不正 UTF-8");
        CHECK(uf_katakana_to_hiragana(bad0, out, 0) == UF_ERR_PARSE, "kata: 大きさ 0 の不正 UTF-8");
        CHECK(uf_zengin_account_name(bad0, 0, out, 0, &pos) == UF_ERR_PARSE, "name: 大きさ 0 の不正 UTF-8");
        CHECK(uf_cp932_safe(bad0, out, 0) == UF_ERR_PARSE, "safe: 大きさ 0 の不正 UTF-8");
        CHECK(uf_zengin(bad0, 0, out, 0, &pos) == UF_ERR_PARSE, "zengin: 大きさ 0 の不正 UTF-8");
        CHECK(uf_zengin_bytes(bad0, 0, bytes, 0, &len, &pos) == UF_ERR_PARSE, "bytes: 大きさ 0 の不正 UTF-8");
        CHECK(uf_zengin("漢字", 0, out, sizeof out, NULL) == UF_ERR_INVALID, "zengin: err_pos が NULL");
        CHECK(uf_zengin_bytes("漢字", 0, bytes, sizeof bytes, &len, NULL) == UF_ERR_INVALID, "bytes: err_pos が NULL");
        CHECK(uf_zengin_account_name("漢字", 0, out, sizeof out, NULL) == UF_ERR_INVALID, "name: err_pos が NULL");
    }

    /* 末尾が半角空白の入力（COBOL の試験の変換が扱えないので、正解表には書かない。期待値は正解表の手本 tools/gen_text_vectors.py で計算したもの） */
    CHECK(uf_zengin("ヤマダ ", 0, out, sizeof out, &pos) == UF_OK && strcmp(out, "ﾔﾏﾀﾞ ") == 0, "全銀: 末尾の半角空白");
    CHECK(uf_zengin("ヤマダ  ", 0, out, sizeof out, &pos) == UF_OK && strcmp(out, "ﾔﾏﾀﾞ  ") == 0, "全銀: 末尾の半角空白 2 個");
    CHECK(uf_zengin("ヤマダ　 ", 0, out, sizeof out, &pos) == UF_OK && strcmp(out, "ﾔﾏﾀﾞ  ") == 0, "全銀: 全角空白と半角空白");
    CHECK(uf_zengin_account_name("ヤマダ 株式会社 ", 0, out, sizeof out, &pos) == UF_OK && strcmp(out, "ﾔﾏﾀﾞ(ｶ") == 0, "口座名義: 末尾の半角空白");
    CHECK(uf_zengin_account_name("株式会社ヤマダ ", 0, out, sizeof out, &pos) == UF_OK && strcmp(out, "ｶ)ﾔﾏﾀﾞ") == 0, "口座名義: 後ろの半角空白");
    CHECK(uf_zengin_account_name("ヤマダ  ", 0, out, sizeof out, &pos) == UF_OK && strcmp(out, "ﾔﾏﾀﾞ") == 0, "口座名義: 末尾の半角空白 2 個");
    CHECK(uf_zengin_account_name("　ヤマダ ", 0, out, sizeof out, &pos) == UF_OK && strcmp(out, "ﾔﾏﾀﾞ") == 0, "口座名義: 前が全角・後ろが半角");
    CHECK(uf_zengin_account_name(" ", 0, out, sizeof out, &pos) == UF_OK && strcmp(out, "") == 0, "口座名義: 半角空白だけ");

    /* NULL */
    CHECK(uf_to_hankaku(NULL, 1, out, sizeof out) == UF_ERR_INVALID, "in が NULL");
    CHECK(uf_to_hankaku("a", 1, NULL, 10) == UF_ERR_INVALID, "out が NULL");

    /* CP932 の個別 */
    CHECK(uf_cp932_is_char('A') && uf_cp932_is_char(0x3042) && !uf_cp932_is_char(0x301C)
          && !uf_cp932_is_char(0x2212) && !uf_cp932_is_char(-1) && !uf_cp932_is_char(0x20BB7)
          && !uf_cp932_is_char(0xD800), "uf_cp932_is_char");
    CHECK(uf_cp932_find("") == -1, "空文字は全部表せる");
}

int main(int argc, char **argv)
{
    if (argc > 1) g_dir = argv[1];
    printf("文字モジュール（C 版）\n");
    test_hankaku_zenkaku();
    test_kana();
    test_zengin();
    test_cp932();
    test_other();
    printf("\n結果: 成功 %d / 失敗 %d\n", g_pass, g_fail);
    return g_fail == 0 ? 0 : 1;
}
