/*
 * JP Hikari Kit migrate モジュール（C 版）のテスト
 *   ./test_migrate <tests/vectors のパス>
 * 共通の正解表（migrate_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_migrate.c"
void rn_register_all(void) { rn_register_migrate(); }
#include "wire_vectors.h"


/* ---- 公開 API を直接呼ぶ小さな確かめ（正常・エラーの種類と場所・解放） ---- */
#define CK(cond) do { if (!(cond)) { printf("  NG: %s（%d 行目）\n", #cond, __LINE__); ng++; } } while (0)

static int direct_checks(void)
{
    int ng = 0, rc, v = 0;
    uf_err e;
    char *s = NULL;
    uf_row kinds;
    uf_rows t, defs, table;
    static char *r1[] = {"x", "bad", "no_such_kind"};
    static char *r2[] = {"1"};
    uf_row dr[1], tr[1];

    uf_err_init(&e);
    rc = uf_migrate_value_parse_number(&e, "△1,234円", 0, &s);
    CK(rc == 0 && s && strcmp(s, "-1234") == 0);
    uf_free(s);
    s = NULL;
    rc = uf_migrate_value_parse_number(&e, "12.", 0, &s);
    CK(rc == UF_ERR_PARSE && s == NULL);
    uf_err_free(&e);
    rc = uf_migrate_value_parse_bool(&e, "NULL", &v);
    CK(rc == 0 && v == -1);
    rc = uf_migrate_value_parse_bool(&e, "有", &v);
    CK(rc == 0 && v == 1);
    rc = uf_migrate_value_parse_bool(&e, "x", &v);
    CK(rc == UF_ERR_INVALID && e.where == NULL);
    uf_err_free(&e);
    rc = uf_migrate_value_fit_int(&e, "200", 8, 1, &s);
    CK(rc == UF_ERR_RANGE && s == NULL && e.where == NULL);
    uf_err_free(&e);
    rc = uf_migrate_value_length(&e, "ｱｲｳあ", 1, &v);
    CK(rc == 0 && v == 5);
    rc = uf_migrate_convert_kinds(&e, &kinds);
    CK(rc == 0 && kinds.n == 38 && strcmp(kinds.cells[0], "blank") == 0);
    uf_row_free(&kinds);
    dr[0].cells = r1;
    dr[0].n = 3;
    defs.rows = dr;
    defs.n = 1;
    tr[0].cells = r2;
    tr[0].n = 1;
    table.rows = tr;
    table.n = 1;
    rc = uf_migrate_convert_apply(&e, &table, &defs, "", &t);
    CK(rc == UF_ERR_INVALID && e.where && strcmp(e.where, "defs:1") == 0 && t.rows == NULL);
    uf_err_free(&e);
    return ng;
}

/* 変換関数（text・nayose・number の部品）が負を返す側。正解表の文字列は UTF-8 として正しいので、不正な UTF-8 のバイト列はここで確かめる */
static int lib_invalid_checks(void)
{
    static const char *const kinds[] = {"hankaku", "zenkaku", "hira2kata", "kata2hira", "nayose_text", "nayose_kana", "nayose_person",
                                        "nayose_address", "kanji", "cp932_safe", "code_normalize"};
    int ng = 0;
    size_t i;
    for (i = 0; i < sizeof kinds / sizeof *kinds; i++) {
        uf_err e;
        char *s = NULL;
        int rc;
        uf_err_init(&e);
        rc = uf_migrate_convert_value(&e, "\xff\xfe", kinds[i], NULL, 0, &s);
        if (rc != UF_ERR_INVALID || s != NULL) { printf("  NG: %s に不正な UTF-8（rc=%d）\n", kinds[i], rc); ng++; }
        uf_err_free(&e);
    }
    return ng;
}

int main(int argc, char **argv)
{
    static const char *const files[] = {"migrate_blank_bool.tsv", "migrate_convert_table.tsv", "migrate_convert_value.tsv", "migrate_number.tsv", "migrate_text.tsv", NULL};
    int rc = wire_main(argc, argv, files);
    int ng = direct_checks() + lib_invalid_checks();
    if (ng) printf("公開 API の直接の確かめ: %d 件不合格\n", ng);
    else printf("公開 API の直接の確かめ: 合格\n");
    return rc || ng ? 1 : 0;
}
