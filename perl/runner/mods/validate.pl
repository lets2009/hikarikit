# 値の検査（validate）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::Validate::';
return {
    name     => 'validate',
    requires => ['HikariKit::Validate'],
    funcs    => [
        ['validate.rule.check_rules', 'table', 'int', $P . 'rule_check_rules'],
        ['validate.rule.check_value', 'string string list:string', 'int', $P . 'rule_check_value'],
        ['validate.rule.reasons', '', 'table', $P . 'rule_reasons'],
        ['validate.table.check', 'table table string', 'table', $P . 'table_check'],
        ['validate.table.check_ref', 'table list:string table list:string string', 'table', $P . 'table_check_ref'],
        ['validate.table.check_rows', 'table table string', 'table', $P . 'table_check_rows'],
        ['validate.table.check_sum', 'table table string', 'table', $P . 'table_check_sum'],
        ['validate.table.find_duplicates', 'table list:string string', 'table', $P . 'table_find_duplicates'],
        ['validate.table.summary', 'table', 'table', $P . 'table_summary'],
        ['validate.value.compare_decimal', 'string string', 'int', $P . 'value_compare_decimal'],
        ['validate.value.is_charset', 'string int', 'bool', $P . 'value_is_charset'],
        ['validate.value.is_date', 'string enum', 'bool', $P . 'value_is_date'],
        ['validate.value.is_decimal', 'string int int', 'bool', $P . 'value_is_decimal'],
        ['validate.value.is_email', 'string enum', 'bool', $P . 'value_is_email'],
        ['validate.value.is_integer', 'string', 'bool', $P . 'value_is_integer'],
        ['validate.value.is_postal', 'string enum', 'bool', $P . 'value_is_postal'],
        ['validate.value.is_time', 'string enum', 'bool', $P . 'value_is_time'],
        ['validate.value.is_year_month', 'string', 'bool', $P . 'value_is_year_month'],
        ['validate.value.matches_mask', 'string string', 'bool', $P . 'value_matches_mask'],
    ],
};
