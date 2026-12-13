# コード変換表（codemap）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::Codemap::';
return {
    name     => 'codemap',
    requires => ['HikariKit::Codemap'],
    funcs    => [
        ['codemap.map.apply', 'string table string', 'string', $P . 'map_apply'],
        ['codemap.map.apply_all', 'list:string table string', 'list:string', $P . 'map_apply_all'],
        ['codemap.map.apply_column', 'table int table string', 'table', $P . 'map_apply_column'],
        ['codemap.map.check', 'table string', 'table', $P . 'map_check'],
        ['codemap.map.compose', 'table table string', 'table', $P . 'map_compose'],
        ['codemap.map.find_cycles', 'table string', 'table', $P . 'map_find_cycles'],
        ['codemap.map.invert', 'table string', 'table', $P . 'map_invert'],
        ['codemap.map.many_to_one', 'table string', 'table', $P . 'map_many_to_one'],
        ['codemap.map.normalize_key', 'string int', 'string', $P . 'map_normalize_key'],
        ['codemap.map.one_to_many', 'table string', 'table', $P . 'map_one_to_many'],
        ['codemap.map.unmapped', 'list:string table string', 'list:string', $P . 'map_unmapped'],
        ['codemap.map.unused', 'list:string table string', 'list:string', $P . 'map_unused'],
    ],
};
