/*
 * JP Hikari Kit 帳票の組み立て report（C 版）のテスト
 *   ./test_report <tests/vectors のパス>
 * 全言語共通の正解表（report_*.tsv）を、実行役を通して全行照合する（wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_report.c"

void rn_register_all(void) { rn_register_report(); }

#include "wire_vectors.h"

int main(int argc, char **argv)
{
    static const char *const files[] = {"report_break.tsv", "report_format.tsv", "report_page.tsv", NULL};
    return wire_main(argc, argv, files);
}
