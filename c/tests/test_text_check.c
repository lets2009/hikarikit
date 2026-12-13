/*
 * JP Hikari Kit text_check モジュール（C 版）のテスト
 *   ./test_text_check <tests/vectors のパス>
 * 共通の正解表（text_check_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_text_check.c"
void rn_register_all(void) { rn_register_text_check(); }
#include "wire_vectors.h"

#define CHK(cond) do { if (!(cond)) { fprintf(stderr, "API 確認の失敗（%d 行目）: %s\n", __LINE__, #cond); bad++; } } while (0)

/* 公開 API を直接呼ぶ小さな確かめ（正常・エラーの種類と場所・解放） */
static int api_checks(void)
{
    int bad = 0, v = -1, rc;
    uf_err e;
    char *s = NULL;
    long long pos = 0;
    uf_err_init(&e);
    rc = uf_text_check_kind_jis_level(&e, "\xE9\xAB\x99", &v);               /* 髙（CP932 の FBFC）は JIS X 0208 の外 */
    CHK(rc == UF_OK && v == 4);
    rc = uf_text_check_kind_jis_level(&e, "ab", &v);
    CHK(rc == UF_ERR_INVALID && e.where == NULL);
    uf_err_free(&e);
    rc = uf_text_check_kind_is_alnum(&e, "abc", 3, &v);
    CHK(rc == UF_ERR_INVALID && e.where == NULL);
    uf_err_free(&e);
    rc = uf_text_check_kind_is_email(&e, "a.b@example.co.jp", 0, &v);
    CHK(rc == UF_OK && v == 1);
    rc = uf_text_check_kind_is_email(&e, ".a@example.com", 0, &v);
    CHK(rc == UF_OK && v == 0);
    rc = uf_text_check_kind_find_nonbmp(&e, "a\xF0\xA0\xAE\xB7", &pos);          /* 𠮷 は 1 文字 */
    CHK(rc == UF_OK && pos == 1);
    rc = uf_text_check_kind_format_postal_code(&e, "1234567", 1, &s);
    CHK(rc == UF_OK && s && strcmp(s, "123-4567") == 0);
    uf_free(s);
    s = NULL;
    rc = uf_text_check_kind_format_postal_code(&e, "12345", 1, &s);
    CHK(rc == UF_ERR_INVALID && s == NULL);
    uf_err_free(&e);
    rc = uf_text_check_clean_trim(&e, "\xE3\x80\x80 a \xE3\x80\x80", 0, 0, &s);
    CHK(rc == UF_OK && s && strcmp(s, "a") == 0);
    uf_free(s);
    s = NULL;
    rc = uf_text_check_clean_add_bom(&e, "x", &s);
    CHK(rc == UF_OK && s && strcmp(s, "\xEF\xBB\xBF" "x") == 0);
    uf_free(s);
    s = NULL;
    rc = uf_text_check_clean_remove_control(&e, "a", 16, &s);
    CHK(rc == UF_ERR_INVALID && s == NULL);
    uf_err_free(&e);
    return bad;
}

int main(int argc, char **argv)
{
    static const char *const files[] = {"text_check_clean.tsv", "text_check_kind.tsv", NULL};
    int rc = wire_main(argc, argv, files);
    int bad = api_checks();
    if (bad) fprintf(stderr, "API 確認 %d 件不合格\n", bad);
    return rc || bad;
}
