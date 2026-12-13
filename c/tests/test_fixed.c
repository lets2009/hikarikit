/*
 * JP Hikari Kit fixed モジュール（C 版）のテスト
 *   ./test_fixed <tests/vectors のパス>
 * 共通の正解表（fixed_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_fixed.c"
void rn_register_all(void) { rn_register_fixed(); }
#include "wire_vectors.h"

#define CHK(cond) do { if (!(cond)) { fprintf(stderr, "API 確認の失敗（%d 行目）: %s\n", __LINE__, #cond); bad++; } } while (0)

/* 公開 API を直接呼ぶ小さな確かめ（正常・エラーの種類と場所・解放） */
static int api_checks(void)
{
    int bad = 0, v = -1, rc;
    uf_err e;
    char *s = NULL;
    unsigned char *b = NULL;
    size_t n = 0;
    long long len = 0;
    uf_rows t = {NULL, 0}, in;
    uf_row rows[2];
    char *r0[2], *r1[2];
    uf_err_init(&e);
    rc = uf_fixed_width_byte_length(&e, "a\xE3\x81\x82\xEF\xBD\xB1", 0, &len);       /* a=1・あ=2・ｱ=1 */
    CHK(rc == UF_OK && len == 4);
    rc = uf_fixed_width_byte_length(&e, "a\xF0\x9F\x98\x80", 0, &len);                 /* 😀 は CP932 に無い → INVALID@1 */
    CHK(rc == UF_ERR_INVALID && e.where && strcmp(e.where, "1") == 0);
    uf_err_free(&e);
    rc = uf_fixed_width_fits(&e, "abc", 100001, 0, &v);
    CHK(rc == UF_ERR_RANGE && e.where == NULL);
    uf_err_free(&e);
    rc = uf_fixed_pad_ljust(&e, "\xE3\x81\x82", 5, "*", 0, 0, &s);
    CHK(rc == UF_OK && s && strcmp(s, "\xE3\x81\x82***") == 0);
    uf_free(s);
    s = NULL;
    rc = uf_fixed_pad_zero_pad(&e, -42, 6, 1, &s);
    CHK(rc == UF_OK && s && strcmp(s, "-00042") == 0);
    uf_free(s);
    s = NULL;
    rc = uf_fixed_pad_zero_pad(&e, -42, 6, 0, &s);
    CHK(rc == UF_ERR_INVALID && s == NULL);
    uf_err_free(&e);
    rc = uf_fixed_record_record_length(&e, "a:1:3:X,b:4:2:9", &len);
    CHK(rc == UF_OK && len == 5);
    rc = uf_fixed_record_record_length(&e, "a:1:3:X,b:3:2:9", &len);                   /* 重なり → INVALID@2 */
    CHK(rc == UF_ERR_INVALID && e.where && strcmp(e.where, "2") == 0);
    uf_err_free(&e);
    rc = uf_fixed_record_split(&e, "ab 12", "a:1:3:X,b:4:2:9", &t);
    CHK(rc == UF_OK && t.n == 2 && strcmp(t.rows[0].cells[0], "a") == 0 && strcmp(t.rows[0].cells[1], "ab") == 0 &&
        strcmp(t.rows[1].cells[1], "12") == 0);
    uf_rows_free(&t);
    rc = uf_fixed_record_split(&e, "ab 1", "a:1:3:X,b:4:2:9", &t);
    CHK(rc == UF_ERR_PARSE && t.rows == NULL);
    uf_err_free(&e);
    /* 組み立て */
    r0[0] = "a"; r0[1] = "xy";
    r1[0] = "b"; r1[1] = "7";
    rows[0].cells = r0; rows[0].n = 2;
    rows[1].cells = r1; rows[1].n = 2;
    in.rows = rows; in.n = 2;
    rc = uf_fixed_record_join(&e, "a:1:3:X,b:4:2:9", &in, &s);
    CHK(rc == UF_OK && s && strcmp(s, "xy 07") == 0);
    uf_free(s);
    s = NULL;
    rc = uf_fixed_record_split_hex(&e, (const unsigned char *)"ab 12", 5, "a:1:3:X,b:4:2:9", &t);   /* 文字列版と同じ答え */
    CHK(rc == UF_OK && t.n == 2 && strcmp(t.rows[0].cells[1], "ab") == 0 && strcmp(t.rows[1].cells[1], "12") == 0);
    uf_rows_free(&t);
    rc = uf_fixed_record_join_hex(&e, "a:1:3:X,b:4:2:9", &in, &b, &n);
    CHK(rc == UF_OK && n == 5 && b[2] == ' ' && b[3] == '0');
    uf_free(b);
    b = NULL;
    r1[0] = "zz";
    rc = uf_fixed_record_join(&e, "a:1:3:X,b:4:2:9", &in, &s);                          /* 知らない名前 → INVALID@zz */
    CHK(rc == UF_ERR_INVALID && s == NULL && e.where && strcmp(e.where, "zz") == 0);
    uf_err_free(&e);
    r1[0] = "b";
    r1[1] = NULL;
    rows[1].n = 1;
    rc = uf_fixed_record_join(&e, "a:1:3:X,b:4:2:9", &in, &s);                          /* 列の数が違う → PROTOCOL */
    CHK(rc == UF_ERR_PROTOCOL);
    uf_err_free(&e);
    return bad;
}

int main(int argc, char **argv)
{
    static const char *const files[] = {"fixed_pad.tsv", "fixed_record.tsv", "fixed_width.tsv", NULL};
    int rc = wire_main(argc, argv, files);
    int bad = api_checks();
    if (bad) fprintf(stderr, "API 確認 %d 件不合格\n", bad);
    return rc || bad;
}
