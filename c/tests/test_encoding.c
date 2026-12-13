/*
 * JP Hikari Kit encoding モジュール（C 版）のテスト
 *   ./test_encoding <tests/vectors のパス>
 * 共通の正解表（encoding_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_encoding.c"
void rn_register_all(void) { rn_register_encoding(); }
#include "wire_vectors.h"

#define CHK(cond) do { if (!(cond)) { fprintf(stderr, "API 確認の失敗（%d 行目）: %s\n", __LINE__, #cond); bad++; } } while (0)

/* 公開 API を直接呼ぶ小さな確かめ（正常・エラーの種類と場所・解放） */
static int api_checks(void)
{
    int bad = 0, v = -1, rc;
    uf_err e;
    unsigned char *b = NULL;
    char *s = NULL;
    size_t n = 0, sl = 0;
    long long pos = 0;
    uf_err_init(&e);
    /* 正常: CP932（髙 = FBFC・半角カナは 1 バイト）の往復 */
    rc = uf_encoding_cp932_encode(&e, "\xE9\xAB\x99\xEF\xBD\xB1", 0, "", &b, &n);
    CHK(rc == UF_OK && n == 3 && b[0] == 0xFB && b[1] == 0xFC && b[2] == 0xB1);
    uf_free(b);
    b = NULL;
    rc = uf_encoding_cp932_decode(&e, (const unsigned char *)"\xFB\xFC\xB1", 3, 0, &s, &sl);
    CHK(rc == UF_OK && sl == 6 && strcmp(s, "\xE9\xAB\x99\xEF\xBD\xB1") == 0);
    uf_free(s);
    s = NULL;
    /* エラーの種類と場所: 変換できない文字は INVALID@位置・失敗したときは何も確保されない */
    rc = uf_encoding_cp932_encode(&e, "a\xF0\x9F\x98\x80", 0, "", &b, &n);
    CHK(rc == UF_ERR_INVALID && b == NULL && n == 0 && e.where && strcmp(e.where, "1") == 0);
    uf_err_free(&e);
    rc = uf_encoding_convert_apply_replace_table(&e, "a", "U+0041=U+0042;zz", &s, &sl);
    CHK(rc == UF_ERR_INVALID && s == NULL && e.where && strcmp(e.where, "map:2") == 0);
    uf_err_free(&e);
    rc = uf_encoding_utf8_decode(&e, (const unsigned char *)"a\xC0\x80", 3, &s, &sl);
    CHK(rc == UF_ERR_INVALID && e.where && strcmp(e.where, "1") == 0);
    uf_err_free(&e);
    rc = uf_encoding_ebcdic_encode(&e, "a", 99, 0, &b, &n);
    CHK(rc == UF_ERR_INVALID && e.where == NULL);
    uf_err_free(&e);
    rc = uf_encoding_custom_check_table(&e, "so=0E;s:41=U+0041", &pos);
    CHK(rc == UF_ERR_INVALID && e.where && strcmp(e.where, "table:so") == 0);
    uf_err_free(&e);
    /* 正常: EBCDIC 930 の漢字はシフトで囲む・空のバイト列の答えも NULL にならない */
    rc = uf_encoding_ebcdic_encode(&e, "a\xE3\x81\x82", 930, 0, &b, &n);
    CHK(rc == UF_OK && n == 5 && b[0] == 0x62 && b[1] == 0x0E && b[2] == 0x44 && b[3] == 0x81 && b[4] == 0x0F);
    uf_free(b);
    b = NULL;
    rc = uf_encoding_bom_strip(&e, (const unsigned char *)"\xEF\xBB\xBF", 3, &b, &n);
    CHK(rc == UF_OK && b != NULL && n == 0);
    uf_free(b);
    b = NULL;
    rc = uf_encoding_ebcdic_is_valid(&e, (const unsigned char *)"\x0E\x44\x44", 3, 930, &v);
    CHK(rc == UF_OK && v == 0);
    rc = uf_encoding_utf16_decode(&e, (const unsigned char *)"\xFF\xFE" "a\x00", 4, 2, &s, &sl);
    CHK(rc == UF_OK && sl == 1 && s[0] == 'a');
    uf_free(s);
    s = NULL;
    uf_err_free(&e);
    return bad;
}

int main(int argc, char **argv)
{
    static const char *const files[] = {"encoding_cp932.tsv", "encoding_custom.tsv", "encoding_ebcdic.tsv", "encoding_utf.tsv", NULL};
    int rc = wire_main(argc, argv, files);
    int bad = api_checks();
    if (bad) fprintf(stderr, "API 確認 %d 件不合格\n", bad);
    return rc || bad;
}
