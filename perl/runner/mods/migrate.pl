# データ移行の変換（migrate）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::Migrate::';
return {
    name     => 'migrate',
    requires => ['HikariKit::Migrate'],
    funcs    => [
        ['migrate.convert.apply', 'table table string', 'table', $P . 'convert_apply'],
        ['migrate.convert.apply_column', 'table int string list:string string', 'table', $P . 'convert_apply_column'],
        ['migrate.convert.check_defs', 'table int', 'int', $P . 'convert_check_defs'],
        ['migrate.convert.errors', 'table table string', 'table', $P . 'convert_errors'],
        ['migrate.convert.find_overflow', 'table table string', 'table', $P . 'convert_find_overflow'],
        ['migrate.convert.kinds', '', 'list:string', $P . 'convert_kinds'],
        ['migrate.convert.value', 'string string list:string', 'string', $P . 'convert_value'],
        ['migrate.value.fit_decimal', 'string int int enum', 'string', $P . 'value_fit_decimal'],
        ['migrate.value.fit_int', 'string int bool', 'string', $P . 'value_fit_int'],
        ['migrate.value.fit_text', 'string int enum enum', 'string', $P . 'value_fit_text'],
        ['migrate.value.is_blank', 'string', 'bool', $P . 'value_is_blank'],
        ['migrate.value.length', 'string enum', 'int', $P . 'value_length'],
        ['migrate.value.pad', 'string int string enum', 'string', $P . 'value_pad'],
        ['migrate.value.parse_bool', 'string', 'bool', $P . 'value_parse_bool'],
        ['migrate.value.parse_number', 'string enum', 'string', $P . 'value_parse_number'],
        ['migrate.value.set_scale', 'string int enum', 'string', $P . 'value_set_scale'],
        ['migrate.value.split_part', 'string string int', 'string', $P . 'value_split_part'],
        ['migrate.value.substr', 'string int int', 'string', $P . 'value_substr'],
    ],
};
