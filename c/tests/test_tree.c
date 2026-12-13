/*
 * JP Hikari Kit 階層（ツリー） tree（C 版）のテスト
 *   ./test_tree <tests/vectors のパス>
 * 全言語共通の正解表（tree_*.tsv）を、実行役を通して全行照合する（wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_tree.c"

void rn_register_all(void) { rn_register_tree(); }

#include "wire_vectors.h"

int main(int argc, char **argv)
{
    static const char *const files[] = {"tree_diag.tsv", "tree_order.tsv", "tree_query.tsv", NULL};
    return wire_main(argc, argv, files);
}
