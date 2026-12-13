/*
 * JP Hikari Kit time モジュール（C 版）のテスト
 *   ./test_time <tests/vectors のパス>
 * 共通の正解表（time_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_time.c"
void rn_register_all(void) { rn_register_time(); }
#include "wire_vectors.h"

int main(int argc, char **argv)
{
    static const char *const files[] = {"time_clock.tsv", "time_datetime.tsv", "time_duration.tsv", NULL};
    return wire_main(argc, argv, files);
}
