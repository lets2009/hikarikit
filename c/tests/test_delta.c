/*
 * JP Hikari Kit delta モジュール（C 版）のテスト
 *   ./test_delta <tests/vectors のパス>
 * 共通の正解表（delta_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_delta.c"
void rn_register_all(void) { rn_register_delta(); }
#include "wire_vectors.h"


/* ---- 公開 API を直接呼ぶ小さな確かめ（正常・エラーの種類と場所・解放） ---- */
#define CK(cond) do { if (!(cond)) { printf("  NG: %s（%d 行目）\n", #cond, __LINE__); ng++; } } while (0)

static int direct_checks(void)
{
    int ng = 0, rc, same = 0;
    uf_err e;
    uf_rows out, a, b;
    long long sm[4];
    static char *a1[] = {"1", "a", "100"}, *a2[] = {"2", "b", "200"}, *a3[] = {"3", "c", "300"};
    static char *b1[] = {"1", "a", "100"}, *b2[] = {"2", "b", "250"}, *b3[] = {"4", "d", "400"};
    static char *d1[] = {"1", "a", "1"};
    uf_row ra[4], rb[4];

    ra[0].cells = a1; ra[0].n = 3; ra[1].cells = a2; ra[1].n = 3; ra[2].cells = a3; ra[2].n = 3;
    rb[0].cells = b1; rb[0].n = 3; rb[1].cells = b2; rb[1].n = 3; rb[2].cells = b3; rb[2].n = 3;
    a.rows = ra; a.n = 3;
    b.rows = rb; b.n = 3;
    uf_err_init(&e);
    rc = uf_delta_diff_diff(&e, &a, &b, "key=1", &out);
    CK(rc == 0 && out.n == 3 && strcmp(out.rows[0].cells[0], "C") == 0 && strcmp(out.rows[0].cells[1], "3") == 0);
    uf_rows_free(&out);
    rc = uf_delta_diff_summary(&e, &a, &b, "key=1", sm);
    CK(rc == 0 && sm[0] == 1 && sm[1] == 1 && sm[2] == 1 && sm[3] == 1);
    rc = uf_delta_diff_is_same(&e, &a, &a, "key=1", &same);
    CK(rc == 0 && same == 1);
    rc = uf_delta_diff_diff(&e, &a, &b, "", &out);
    CK(rc == UF_ERR_INVALID && e.where && strcmp(e.where, "spec") != 0 && out.rows == NULL);
    uf_err_free(&e);
    ra[3].cells = d1; ra[3].n = 3;
    a.n = 4;
    rc = uf_delta_diff_diff(&e, &a, &b, "key=1", &out);
    CK(rc == UF_ERR_INVALID && e.where && strcmp(e.where, "before:4") == 0);
    uf_err_free(&e);
    (void)rb[3];
    return ng;
}

int main(int argc, char **argv)
{
    static const char *const files[] = {"delta_diff.tsv", NULL};
    int rc = wire_main(argc, argv, files);
    int ng = direct_checks();
    if (ng) printf("公開 API の直接の確かめ: %d 件不合格\n", ng);
    else printf("公開 API の直接の確かめ: 合格\n");
    return rc || ng ? 1 : 0;
}
