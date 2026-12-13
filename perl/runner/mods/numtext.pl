# 数の書き方（numtext）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::Numtext::';
return {
    name     => 'numtext',
    requires => ['HikariKit::Numtext'],
    funcs    => [
        ['numtext.parse.amount', 'string enum', 'long', $P . 'parse_amount'],
        ['numtext.parse.fixed', 'string int enum', 'long', $P . 'parse_fixed'],
        ['numtext.kanji.parse', 'string', 'long', $P . 'kanji_parse'],
        ['numtext.kanji.to_positional', 'long', 'string', $P . 'kanji_to_positional'],
        ['numtext.format.fixed', 'long int bool', 'string', $P . 'format_fixed'],
        ['numtext.format.negative', 'long enum', 'string', $P . 'format_negative'],
        ['numtext.format.man_oku', 'long enum', 'string', $P . 'format_man_oku'],
        ['numtext.format.to_unit', 'long enum int enum', 'long', $P . 'format_to_unit'],
        ['numtext.format.from_unit', 'long int enum enum', 'long', $P . 'format_from_unit'],
        ['numtext.fixed.rescale', 'long int int enum', 'long', $P . 'fixed_rescale'],
    ],
};
