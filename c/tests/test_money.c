/*
 * JP Hikari Kit 金額モジュール（C 版）のテスト
 *
 *   ./test_money <tests/vectors のパス>
 *
 * 全言語共通の正解表（tests/vectors の money_*.tsv）を読み、すべての行を照合する。
 * そのあと、NULL・バッファ不足・境目（桁あふれ）を確かめる。
 * 失敗した行は内容を表示し、終了コード 1 で終わる。
 */
#include "oom.h"
#include "uf_money.h"

#include <limits.h>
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

#define BUFSZ 512

/* 数値の結果を正解表の書き方（数字 or !INVALID）にする */
static void num_text(int rc, long long v, char *buf, size_t size)
{
    if (rc == UF_OK) snprintf(buf, size, "%lld", v);
    else snprintf(buf, size, "!INVALID");
}

#define EXPECT_STR(expect, got, label, input)                                        \
    CHECK(strcmp((expect), (got)) == 0, "%s [%s]\n    期待=[%s]\n    結果=[%s]", label, input, expect, got)

static const char *const MODE_NAME[4] = {"down", "half_up", "up", "half_even"};

/* ---- 正解表 ---------------------------------------------------------- */

static void test_round(void)
{
    tsv_reader r;
    int rows = 0, m;
    if (!tsv_open(&r, "money_round.tsv")) return;
    while (tsv_next(&r)) {
        long long n = atoll(r.cols[0]), d = atoll(r.cols[1]), v = 0;
        rows++;
        for (m = 0; m < 4; m++) {
            char got[64];
            int rc = uf_round_div(n, d, m, &v);
            num_text(rc, v, got, sizeof got);
            EXPECT_STR(r.cols[2 + m], got, MODE_NAME[m], r.cols[0]);
        }
    }
    tsv_close(&r);
    printf("  端数処理: %d 行\n", rows);
}

/* gross が 0 なら外税（tax_of_net / gross_of_net）、1 なら内税（tax_in_gross / net_of_gross） */
static void test_tax_file(const char *file, int inc, const char *title)
{
    tsv_reader r;
    int rows = 0, m;
    if (!tsv_open(&r, file)) return;
    while (tsv_next(&r)) {
        long long amount = atoll(r.cols[0]), v = 0, w = 0;
        int rate = atoi(r.cols[1]);
        rows++;
        for (m = 0; m < 4; m++) {
            char got[64], want[64];
            int rc = inc ? uf_tax_in_gross(amount, rate, m, &v) : uf_tax_of_net(amount, rate, m, &v);
            int rc2 = inc ? uf_net_of_gross(amount, rate, m, &w) : uf_gross_of_net(amount, rate, m, &w);
            num_text(rc, v, got, sizeof got);
            EXPECT_STR(r.cols[2 + m], got, MODE_NAME[m], r.cols[0]);
            /* 税込 = 税抜 + 税 の関係 */
            if (r.cols[2 + m][0] != '!') {
                long long tax = atoll(r.cols[2 + m]);
                snprintf(want, sizeof want, "%lld", inc ? amount - tax : amount + tax);
                num_text(rc2, w, got, sizeof got);
                EXPECT_STR(want, got, inc ? "net_of_gross" : "gross_of_net", r.cols[0]);
            } else {
                CHECK(rc2 != UF_OK, "%s がエラーにならない [%s]", inc ? "net_of_gross" : "gross_of_net", r.cols[0]);
            }
        }
    }
    tsv_close(&r);
    printf("  %s: %d 行\n", title, rows);
}

/* "10:1000;8:500" を明細に読む。戻り値は件数 */
static size_t parse_lines(const char *s, uf_invoice_line *lines, size_t cap)
{
    size_t n = 0;
    const char *p = s;
    while (*p && n < cap) {
        char *end;
        lines[n].rate = (int)strtol(p, &end, 10);
        p = *end == ':' ? end + 1 : end;
        lines[n].amount = strtoll(p, &end, 10);
        p = end;
        if (*p == ';') p++;
        n++;
    }
    return n;
}

static void test_invoice(void)
{
    tsv_reader r;
    int rows = 0;
    if (!tsv_open(&r, "money_invoice.tsv")) return;
    while (tsv_next(&r)) {
        uf_invoice_line lines[16];
        uf_rate_total tot[128];
        char got[BUFSZ] = "", part[128];
        size_t n = parse_lines(r.cols[0], lines, 16), cnt = 0, i;
        int rc;
        rows++;
        rc = uf_invoice(lines, n, r.cols[1][0] == '1', atoi(r.cols[2]), tot, 128, &cnt);
        if (rc != UF_OK) {
            strcpy(got, "!INVALID");
        } else {
            for (i = 0; i < cnt; i++) {
                snprintf(part, sizeof part, "%s%d:%lld:%lld:%lld", i ? ";" : "", tot[i].rate, tot[i].net,
                         tot[i].tax, tot[i].gross);
                strcat(got, part);
            }
        }
        EXPECT_STR(r.cols[3], got, "invoice", r.cols[0]);
    }
    tsv_close(&r);
    printf("  インボイス: %d 行\n", rows);
}

static void result_text(int rc, const char *s, char *buf, size_t size)
{
    snprintf(buf, size, "%s", rc == UF_OK ? s : "!INVALID");
}

static void test_kanji(void)
{
    tsv_reader r;
    int rows = 0;
    if (!tsv_open(&r, "money_kanji.tsv")) return;
    while (tsv_next(&r)) {
        long long n = atoll(r.cols[0]);
        char out[BUFSZ], got[BUFSZ];
        rows++;
        result_text(uf_to_kanji(n, out, sizeof out), out, got, sizeof got);
        EXPECT_STR(r.cols[1], got, "kanji", r.cols[0]);
        result_text(uf_to_daiji(n, out, sizeof out), out, got, sizeof got);
        EXPECT_STR(r.cols[2], got, "daiji", r.cols[0]);
        result_text(uf_receipt_amount(n, out, sizeof out), out, got, sizeof got);
        EXPECT_STR(r.cols[3], got, "receipt", r.cols[0]);
    }
    tsv_close(&r);
    printf("  漢数字・大字・領収書: %d 行\n", rows);
}

static void test_commas(void)
{
    tsv_reader r;
    int rows = 0;
    if (!tsv_open(&r, "money_commas.tsv")) return;
    while (tsv_next(&r)) {
        char out[64];
        int rc = uf_with_commas(atoll(r.cols[0]), out, sizeof out);
        rows++;
        if (strcmp(r.cols[1], "!INVALID") == 0) {   /* −2^63 は受けない（docs/boundary-rules.md の 3.1） */
            CHECK(rc < 0, "commas rc=%d [%s]", rc, r.cols[0]);
        } else {
            CHECK(rc == UF_OK, "commas rc=%d [%s]", rc, r.cols[0]);
            EXPECT_STR(r.cols[1], out, "commas", r.cols[0]);
        }
    }
    tsv_close(&r);
    printf("  3 桁区切り: %d 行\n", rows);
}

/* ---- NULL・バッファ不足・境目 ---------------------------------------- */

static void test_other(void)
{
    long long v = 77;
    char out[BUFSZ];
    char small[8];
    uf_invoice_line ln[3];
    uf_rate_total tot[2];
    size_t n = 99;

    /* 端数処理の境目 */
    CHECK(uf_round_div(LLONG_MAX, 2, UF_ROUND_HALF_UP, &v) == UF_OK && v == LLONG_MAX / 2 + 1, "LLONG_MAX/2 四捨五入");
    CHECK(uf_round_div(LLONG_MAX, 2, UF_ROUND_DOWN, &v) == UF_OK && v == LLONG_MAX / 2, "LLONG_MAX/2 切り捨て");
    CHECK(uf_round_div(LLONG_MAX, 2, UF_ROUND_UP, &v) == UF_OK && v == LLONG_MAX / 2 + 1, "LLONG_MAX/2 切り上げ");
    CHECK(uf_round_div(LLONG_MAX, 2, UF_ROUND_HALF_EVEN, &v) == UF_OK && v == LLONG_MAX / 2 + 1, "LLONG_MAX/2 銀行型（商が奇数なら上へ）");
    CHECK(uf_round_div(LLONG_MAX, 1, UF_ROUND_UP, &v) == UF_OK && v == LLONG_MAX, "LLONG_MAX/1");
    CHECK(uf_round_div(-LLONG_MAX, 2, UF_ROUND_HALF_UP, &v) == UF_OK && v == -(LLONG_MAX / 2 + 1), "-LLONG_MAX/2 四捨五入");
    CHECK(uf_round_div(LLONG_MAX, LLONG_MAX, UF_ROUND_HALF_UP, &v) == UF_OK && v == 1, "LLONG_MAX/LLONG_MAX");
    CHECK(uf_round_div(LLONG_MAX - 1, LLONG_MAX, UF_ROUND_HALF_UP, &v) == UF_OK && v == 1, "ほぼ 1");
    CHECK(uf_round_div(LLONG_MAX / 2, LLONG_MAX, UF_ROUND_HALF_EVEN, &v) == UF_OK && v == 0, "半分に届かない");
    CHECK(uf_round_div(-3, 2, UF_ROUND_HALF_UP, &v) == UF_OK && v == -2, "-3/2 四捨五入");
    CHECK(uf_round_div(-3, 2, UF_ROUND_HALF_EVEN, &v) == UF_OK && v == -2, "-3/2 銀行型");
    CHECK(uf_round_div(-5, 2, UF_ROUND_HALF_EVEN, &v) == UF_OK && v == -2, "-5/2 銀行型");

    /* 不正な引数。失敗のとき *out は変わらない */
    v = 77;
    CHECK(uf_round_div(1, 0, 0, &v) == UF_ERR_INVALID && v == 77, "den=0");
    CHECK(uf_round_div(1, -1, 0, &v) == UF_ERR_INVALID && v == 77, "den<0");
    CHECK(uf_round_div(1, 2, 4, &v) == UF_ERR_INVALID && v == 77, "mode=4");
    CHECK(uf_round_div(1, 2, -1, &v) == UF_ERR_INVALID && v == 77, "mode=-1");
    CHECK(uf_round_div(LLONG_MIN, 2, 0, &v) == UF_ERR_RANGE && v == 77, "LLONG_MIN");
    CHECK(uf_round_div(1, 2, 0, NULL) == UF_ERR_INVALID, "out=NULL");
    CHECK(uf_tax_of_net(1000, 10, 0, NULL) == UF_ERR_INVALID, "tax_of_net out=NULL");
    CHECK(uf_tax_in_gross(1000, 10, 0, NULL) == UF_ERR_INVALID, "tax_in_gross out=NULL");
    CHECK(uf_tax_of_net(1000, 10, 9, &v) == UF_ERR_INVALID && v == 77, "tax mode 不正");
    CHECK(uf_tax_of_net(1000, 101, 0, &v) == UF_ERR_RANGE && v == 77, "税率 101");
    CHECK(uf_tax_of_net(1000, -1, 0, &v) == UF_ERR_RANGE, "税率 -1");
    CHECK(uf_tax_of_net(UF_MONEY_LIMIT, 10, 0, &v) == UF_ERR_RANGE, "金額上限");
    CHECK(uf_tax_of_net(-UF_MONEY_LIMIT, 10, 0, &v) == UF_ERR_RANGE, "金額下限");
    CHECK(uf_tax_of_net(UF_MONEY_LIMIT - 1, 100, 1, &v) == UF_OK && v == UF_MONEY_LIMIT - 1, "上限の 1 つ内側・税率 100");
    CHECK(uf_gross_of_net(LLONG_MAX, 10, 0, &v) == UF_ERR_RANGE, "gross_of_net 範囲外");
    CHECK(uf_net_of_gross(LLONG_MIN, 10, 0, &v) == UF_ERR_RANGE, "net_of_gross 範囲外");

    /* インボイス */
    ln[0].rate = 10; ln[0].amount = 1000;
    ln[1].rate = 8;  ln[1].amount = 500;
    ln[2].rate = 10; ln[2].amount = 200;
    CHECK(uf_invoice(ln, 3, 0, 0, tot, 2, &n) == UF_OK && n == 2 && tot[0].rate == 10 && tot[0].net == 1200
          && tot[0].tax == 120 && tot[0].gross == 1320 && tot[1].rate == 8 && tot[1].tax == 40, "invoice 基本");
    CHECK(uf_invoice(ln, 3, 0, 0, tot, 1, &n) == UF_ERR_BUFFER && n == 0, "invoice 出力不足");
    CHECK(uf_invoice(ln, 3, 0, 0, NULL, 0, &n) == UF_ERR_BUFFER && n == 0, "invoice 出力 0 件分");
    CHECK(uf_invoice(NULL, 0, 0, 0, NULL, 0, &n) == UF_OK && n == 0, "invoice 明細なし");
    CHECK(uf_invoice(NULL, 1, 0, 0, tot, 2, &n) == UF_ERR_INVALID, "invoice lines=NULL");
    CHECK(uf_invoice(ln, 3, 0, 0, NULL, 2, &n) == UF_ERR_INVALID, "invoice out=NULL");
    CHECK(uf_invoice(ln, 3, 0, 0, tot, 2, NULL) == UF_ERR_INVALID, "invoice outn=NULL");
    CHECK(uf_invoice(ln, 3, 0, 4, tot, 2, &n) == UF_ERR_INVALID, "invoice mode 不正");
    CHECK(uf_invoice(ln, 3, 0, -1, tot, 2, &n) == UF_ERR_INVALID, "invoice mode 負");
    ln[1].rate = 101;
    CHECK(uf_invoice(ln, 3, 0, 0, tot, 2, &n) == UF_ERR_RANGE, "invoice 税率不正");
    ln[1].rate = 8;
    ln[0].amount = UF_MONEY_LIMIT - 1; ln[2].amount = UF_MONEY_LIMIT - 1;
    CHECK(uf_invoice(ln, 3, 0, 0, tot, 2, &n) == UF_ERR_RANGE, "invoice 合計が上限超え");

    /* 同じ税率の明細が 10,000 行（1 行は 10^15 未満）なら合計が 64 ビットを超える。足す前に範囲外にする */
    {
        size_t k;
        uf_invoice_line *many = (uf_invoice_line *)malloc(10000 * sizeof *many);
        CHECK(many != NULL, "明細の領域");
        for (k = 0; many && k < 10000; k++) { many[k].rate = 10; many[k].amount = UF_MONEY_LIMIT - 1; }
        CHECK(many && uf_invoice(many, 10000, 0, 0, tot, 2, &n) == UF_ERR_RANGE, "invoice 合計が 64 ビットを超える（正）");
        for (k = 0; many && k < 10000; k++) many[k].amount = -(UF_MONEY_LIMIT - 1);
        CHECK(many && uf_invoice(many, 10000, 0, 0, tot, 2, &n) == UF_ERR_RANGE, "invoice 合計が 64 ビットを超える（負）");
        free(many);
    }

    /* 漢数字・大字・領収書・区切り */
    CHECK(uf_to_kanji(12345, small, sizeof small) == UF_ERR_BUFFER && small[0] == '\0', "kanji バッファ不足");
    CHECK(uf_to_kanji(12345, out, 0) == UF_ERR_BUFFER, "kanji size=0");
    CHECK(uf_to_kanji(0, small, 3) == UF_ERR_BUFFER && small[0] == '\0', "零は 3 バイト＋終端なので 3 では入らない");
    CHECK(uf_to_kanji(0, small, 4) == UF_OK && strcmp(small, "零") == 0, "零");
    CHECK(uf_to_kanji(1, small, 4) == UF_OK && strcmp(small, "一") == 0, "ちょうど入る");
    CHECK(uf_to_kanji(1, small, 3) == UF_ERR_BUFFER, "終端が入らない");
    CHECK(uf_to_kanji(1, NULL, 10) == UF_ERR_INVALID, "kanji out=NULL");
    CHECK(uf_to_daiji(1, NULL, 10) == UF_ERR_INVALID, "daiji out=NULL");
    CHECK(uf_receipt_amount(1, NULL, 10) == UF_ERR_INVALID, "receipt out=NULL");
    CHECK(uf_with_commas(1, NULL, 10) == UF_ERR_INVALID, "commas out=NULL");
    CHECK(uf_to_kanji(-1, out, sizeof out) == UF_ERR_RANGE && out[0] == '\0', "kanji 負");
    CHECK(uf_to_daiji(10000000000000000LL, out, sizeof out) == UF_ERR_RANGE, "daiji 1 京");
    CHECK(uf_receipt_amount(0, out, sizeof out) == UF_ERR_RANGE, "receipt 0");
    CHECK(uf_receipt_amount(12345, small, sizeof small) == UF_ERR_BUFFER && small[0] == '\0', "receipt バッファ不足");
    CHECK(uf_to_daiji(9999999999999999LL, out, 94) == UF_OK && strlen(out) == 93, "最長の大字は終端込み 94 バイト");
    CHECK(uf_to_daiji(9999999999999999LL, out, 93) == UF_ERR_BUFFER, "最長の大字・1 足りない");
    CHECK(uf_with_commas(LLONG_MIN, out, sizeof out) == UF_ERR_RANGE, "commas LLONG_MIN");
    CHECK(uf_with_commas(LLONG_MAX, out, sizeof out) == UF_OK && strcmp(out, "9,223,372,036,854,775,807") == 0, "commas LLONG_MAX");
    CHECK(uf_with_commas(-LLONG_MAX, out, sizeof out) == UF_OK && strcmp(out, "-9,223,372,036,854,775,807") == 0, "commas -LLONG_MAX");
    CHECK(uf_with_commas(1234, small, 5) == UF_ERR_BUFFER && small[0] == '\0', "commas バッファ不足");
    CHECK(uf_with_commas(1234, small, 6) == UF_OK && strcmp(small, "1,234") == 0, "commas ちょうど");
    CHECK(uf_with_commas(100, small, 4) == UF_OK && strcmp(small, "100") == 0, "commas 3 桁");
}

int main(int argc, char **argv)
{
    if (argc > 1) g_dir = argv[1];
    printf("金額モジュール（C 版）\n");
    test_round();
    test_tax_file("money_tax.tsv", 0, "外税");
    test_tax_file("money_tax_included.tsv", 1, "内税");
    test_invoice();
    test_kanji();
    test_commas();
    test_other();
    printf("\n結果: 成功 %d / 失敗 %d\n", g_pass, g_fail);
    return g_fail == 0 ? 0 : 1;
}
