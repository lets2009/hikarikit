/*
 * JP Hikari Kit reconcile_totals モジュール（C 版）のテスト
 *   ./test_reconcile_totals <tests/vectors のパス>
 * 共通の正解表（reconcile_totals_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_reconcile_totals.c"
void rn_register_all(void) { rn_register_reconcile_totals(); }
#include "wire_vectors.h"


/* ---- 公開 API を直接呼ぶ小さな確かめ（正常・エラーの種類と場所・解放） ---- */
#define CK(cond) do { if (!(cond)) { printf("  NG: %s（%d 行目）\n", #cond, __LINE__); ng++; } } while (0)

static int direct_checks(void)
{
    int ng = 0, rc;
    uf_err e;
    char *s = NULL;
    uf_rows tb;
    static char *h[] = {"id", "amt"}, *r1[] = {"1", "100"}, *r2[] = {"2", "50.5"}, *r3[] = {"3", "x"};
    uf_row rows[4];

    rows[0].cells = h; rows[0].n = 2;
    rows[1].cells = r1; rows[1].n = 2;
    rows[2].cells = r2; rows[2].n = 2;
    tb.rows = rows;
    tb.n = 3;
    uf_err_init(&e);
    rc = uf_reconcile_totals_total_sha256_hex(&e, "abc", &s);
    CK(rc == 0 && s && strcmp(s, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad") == 0);
    uf_free(s);
    s = NULL;
    rc = uf_reconcile_totals_total_column_sum(&e, &tb, 2, "header=1", &s);
    CK(rc == 0 && s && strcmp(s, "150.5") == 0);
    uf_free(s);
    s = NULL;
    rows[3].cells = r3; rows[3].n = 2;
    tb.n = 4;
    rc = uf_reconcile_totals_total_column_sum(&e, &tb, 2, "header=1", &s);
    CK(rc == UF_ERR_INVALID && s == NULL && e.where && strcmp(e.where, "4") == 0);
    uf_err_free(&e);
    rc = uf_reconcile_totals_total_column_sum(&e, &tb, 1, "bogus=1", &s);
    CK(rc == UF_ERR_INVALID && e.where && strcmp(e.where, "bogus") == 0);
    uf_err_free(&e);
    return ng;
}

int main(int argc, char **argv)
{
    static const char *const files[] = {"reconcile_totals_hash.tsv", "reconcile_totals_totals.tsv", NULL};
    int rc = wire_main(argc, argv, files);
    int ng = direct_checks();
    if (ng) printf("公開 API の直接の確かめ: %d 件不合格\n", ng);
    else printf("公開 API の直接の確かめ: 合格\n");
    return rc || ng ? 1 : 0;
}
