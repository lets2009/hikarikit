/*
 * JP Hikari Kit validate モジュール（C 版）のテスト
 *   ./test_validate <tests/vectors のパス>
 * 共通の正解表（validate_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_validate.c"
void rn_register_all(void) { rn_register_validate(); }
#include "wire_vectors.h"


/* ---- 公開 API を直接呼ぶ小さな確かめ（正常・エラーの種類と場所・解放） ---- */
#define CK(cond) do { if (!(cond)) { printf("  NG: %s（%d 行目）\n", #cond, __LINE__); ng++; } } while (0)

static int direct_checks(void)
{
    int ng = 0, rc, v = 0;
    uf_err e;
    uf_rows tb, rules, out;
    static char *t1[] = {"abc", "2026-02-30"}, *t2[] = {"12", "2026-01-05"};
    static char *ru1[] = {"1", "int"}, *ru2[] = {"2", "date"}, *bad[] = {"1", "nope"};
    uf_row trows[2], rrows[3];

    uf_err_init(&e);
    rc = uf_validate_value_is_integer(&e, "-12", &v);
    CK(rc == 0 && v == 1);
    rc = uf_validate_value_is_decimal(&e, "1.5", 0, 0, &v);
    CK(rc == UF_ERR_INVALID && e.where == NULL);
    uf_err_free(&e);
    rc = uf_validate_value_compare_decimal(&e, "1,000", "999.5", &v);
    CK(rc == 0 && v == 1);
    rc = uf_validate_value_compare_decimal(&e, "x", "1", &v);
    CK(rc == UF_ERR_PARSE);
    uf_err_free(&e);
    trows[0].cells = t1; trows[0].n = 2;
    trows[1].cells = t2; trows[1].n = 2;
    tb.rows = trows; tb.n = 2;
    rrows[0].cells = ru1; rrows[0].n = 2;
    rrows[1].cells = ru2; rrows[1].n = 2;
    rules.rows = rrows; rules.n = 2;
    rc = uf_validate_table_check(&e, &tb, &rules, "", &out);
    CK(rc == 0 && out.n == 2 && strcmp(out.rows[0].cells[2], "111") == 0 && strcmp(out.rows[1].cells[2], "113") == 0);
    uf_rows_free(&out);
    rrows[2].cells = bad; rrows[2].n = 2;
    rules.n = 3;
    rc = uf_validate_table_check(&e, &tb, &rules, "", &out);
    CK(rc == UF_ERR_INVALID && e.where && strcmp(e.where, "rules:3") == 0 && out.rows == NULL);
    uf_err_free(&e);
    return ng;
}

int main(int argc, char **argv)
{
    static const char *const files[] = {"validate_rule.tsv", "validate_table.tsv", "validate_value.tsv", NULL};
    int rc = wire_main(argc, argv, files);
    int ng = direct_checks();
    if (ng) printf("公開 API の直接の確かめ: %d 件不合格\n", ng);
    else printf("公開 API の直接の確かめ: 合格\n");
    return rc || ng ? 1 : 0;
}
