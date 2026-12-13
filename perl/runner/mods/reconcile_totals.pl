# 移行の照合（reconcile_totals）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::ReconcileTotals::';
return {
    name     => 'reconcile_totals',
    requires => ['HikariKit::ReconcileTotals'],
    funcs    => [
        ['reconcile_totals.total.block_hashes', 'table int string', 'table', $P . 'total_block_hashes'],
        ['reconcile_totals.total.column_hash', 'table int string', 'string', $P . 'total_column_hash'],
        ['reconcile_totals.total.column_hash_ordered', 'table int string', 'string', $P . 'total_column_hash_ordered'],
        ['reconcile_totals.total.column_sum', 'table int string', 'string', $P . 'total_column_sum'],
        ['reconcile_totals.total.compare_totals', 'table table', 'table', $P . 'total_compare_totals'],
        ['reconcile_totals.total.control_totals', 'table string string', 'table', $P . 'total_control_totals'],
        ['reconcile_totals.total.group_totals', 'table int int string', 'table', $P . 'total_group_totals'],
        ['reconcile_totals.total.row_hash', 'list:string string', 'string', $P . 'total_row_hash'],
        ['reconcile_totals.total.sha256_hex', 'string', 'string', $P . 'total_sha256_hex'],
        ['reconcile_totals.total.table_hash', 'table string', 'string', $P . 'total_table_hash'],
        ['reconcile_totals.total.table_hash_ordered', 'table string', 'string', $P . 'total_table_hash_ordered'],
        ['reconcile_totals.total.unmatched_rows', 'table table string', 'table', $P . 'total_unmatched_rows'],
    ],
};
