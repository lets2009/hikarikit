/*
 * JP Hikari Kit csv モジュール（C 版）のテスト
 *   ./test_csv <tests/vectors のパス>
 * 共通の正解表（csv_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_csv.c"
void rn_register_all(void) { rn_register_csv(); }
#include "wire_vectors.h"

int main(int argc, char **argv)
{
    static const char *const files[] = {"csv_cell.tsv", "csv_line.tsv", "csv_sheet.tsv", NULL};
    return wire_main(argc, argv, files);
}
