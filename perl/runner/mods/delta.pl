# 差分の抽出（delta）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::Delta::';
return {
    name     => 'delta',
    requires => ['HikariKit::Delta'],
    funcs    => [
        ['delta.diff.added', 'table table string', 'table', $P . 'diff_added'],
        ['delta.diff.changed_columns', 'table table string', 'table', $P . 'diff_changed_columns'],
        ['delta.diff.changed_rows', 'table table string', 'table', $P . 'diff_changed_rows'],
        ['delta.diff.deleted', 'table table string', 'table', $P . 'diff_deleted'],
        ['delta.diff.diff', 'table table string', 'table', $P . 'diff_diff'],
        ['delta.diff.is_same', 'table table string', 'bool', $P . 'diff_is_same'],
        ['delta.diff.summary', 'table table string', 'list:int', $P . 'diff_summary'],
    ],
};
