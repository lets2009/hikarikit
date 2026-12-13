/*
 * JP Hikari Kit codemap モジュール（C 版）のテスト
 *   ./test_codemap <tests/vectors のパス>
 * 共通の正解表（codemap_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_codemap.c"
void rn_register_all(void) { rn_register_codemap(); }
#include "wire_vectors.h"


/* ---- 公開 API を直接呼ぶ小さな確かめ（正常・エラーの種類と場所・解放） ---- */
#define CK(cond) do { if (!(cond)) { printf("  NG: %s（%d 行目）\n", #cond, __LINE__); ng++; } } while (0)

static int direct_checks(void)
{
    int ng = 0, rc;
    uf_err e;
    char *s = NULL;
    uf_rows t, mp;
    static char *a1[] = {"A01", "N01"}, *a2[] = {"A02", "N02"}, *a3[] = {"x"};
    uf_row rows[3];
    uf_rows out;

    rows[0].cells = a1; rows[0].n = 2;
    rows[1].cells = a2; rows[1].n = 2;
    mp.rows = rows;
    mp.n = 2;
    uf_err_init(&e);
    rc = uf_codemap_map_apply(&e, "A02", &mp, "", &s);
    CK(rc == 0 && s && strcmp(s, "N02") == 0);
    uf_free(s);
    s = NULL;
    rc = uf_codemap_map_apply(&e, "A99", &mp, "", &s);
    CK(rc == UF_ERR_INVALID && s == NULL && e.where == NULL);
    uf_err_free(&e);
    rc = uf_codemap_map_apply(&e, "A99", &mp, "missing=1", &s);
    CK(rc == 0 && s && strcmp(s, "A99") == 0);
    uf_free(s);
    rows[2].cells = a3; rows[2].n = 1;
    mp.n = 3;
    rc = uf_codemap_map_check(&e, &mp, "", &t);
    CK(rc == UF_ERR_INVALID && e.where && strcmp(e.where, "map:3") == 0);
    uf_err_free(&e);
    mp.n = 2;
    rc = uf_codemap_map_check(&e, &mp, "", &out);
    CK(rc == 0 && out.n == 0);
    uf_rows_free(&out);
    return ng;
}

int main(int argc, char **argv)
{
    static const char *const files[] = {"codemap_apply.tsv", "codemap_check.tsv", NULL};
    int rc = wire_main(argc, argv, files);
    int ng = direct_checks();
    if (ng) printf("公開 API の直接の確かめ: %d 件不合格\n", ng);
    else printf("公開 API の直接の確かめ: 合格\n");
    return rc || ng ? 1 : 0;
}
