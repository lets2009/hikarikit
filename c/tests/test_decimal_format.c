/*
 * JP Hikari Kit decimal_format モジュール（C 版）のテスト
 *   ./test_decimal_format <tests/vectors のパス>
 * 共通の正解表（decimal_format_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_decimal_format.c"
void rn_register_all(void) { rn_register_decimal_format(); }
#include "wire_vectors.h"

int main(int argc, char **argv)
{
    static const char *const files[] = {"decimal_format_binary.tsv", "decimal_format_packed.tsv", "decimal_format_zoned.tsv", NULL};
    return wire_main(argc, argv, files);
}
