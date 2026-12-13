# 按分・単価（allocate）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::Allocate::';
return {
    name     => 'allocate',
    requires => ['HikariKit::Allocate'],
    funcs    => [
        ['allocate.split.by_ratio', 'long list:long enum', 'list:long', $P . 'split_by_ratio'],
        ['allocate.split.equal', 'long int enum', 'list:long', $P . 'split_equal'],
        ['allocate.split.discount', 'list:long long enum', 'list:long', $P . 'split_discount'],
        ['allocate.split.tax_to_lines', 'list:long int enum enum', 'table', $P . 'split_tax_to_lines'],
        ['allocate.price.line_total', 'string string enum', 'long', $P . 'price_line_total'],
        ['allocate.price.apply_rate', 'long string enum', 'long', $P . 'price_apply_rate'],
        ['allocate.price.discount', 'long enum string enum', 'long', $P . 'price_discount'],
        ['allocate.price.margin_to_markup', 'string int enum', 'string', $P . 'price_margin_to_markup'],
        ['allocate.price.markup_to_margin', 'string int enum', 'string', $P . 'price_markup_to_margin'],
        ['allocate.price.price_from_cost', 'long enum string enum', 'long', $P . 'price_price_from_cost'],
        ['allocate.average.weighted', 'list:string list:string int enum', 'string', $P . 'average_weighted'],
        ['allocate.average.moving', 'table int enum', 'table', $P . 'average_moving'],
        ['allocate.average.total', 'table string int enum', 'list:string', $P . 'average_total'],
    ],
};
