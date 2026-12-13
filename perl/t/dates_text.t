use strict;
use warnings;
use utf8;
use FindBin;
use lib "$FindBin::Bin/lib";
use Test::More;
use Vectors;
use HikariKit;
use HikariKit::DatesText;

binmode Test::More->builder->output, ':encoding(UTF-8)';
binmode Test::More->builder->failure_output, ':encoding(UTF-8)';

# 日付の読み書きモジュールのテスト（全言語共通の正解表 dates_ext_text_*.tsv を全件照合）
my @TABLES = qw(dates_ext_text_parse.tsv dates_ext_text_format.tsv);
sub D { return Vectors::date_arg($_[0]) }

my %FNS = (
    'dates.text.parse_date'        => ['date',   sub { HikariKit::DatesText::parse_date($_[0]) }],
    'dates.text.format_date'       => ['string', sub { HikariKit::DatesText::format_date(D($_[0]), $_[1]) }],
    'dates.text.format_range'      => ['string', sub { HikariKit::DatesText::format_range(D($_[0]), D($_[1]), $_[2]) }],
    'dates.text.parse_year_month'  => ['string', sub { HikariKit::DatesText::parse_year_month($_[0]) }],
    'dates.text.format_year_month' => ['string', sub { HikariKit::DatesText::format_year_month($_[0], $_[1]) }],
);

is(scalar(keys %FNS), 5, '関数は 5 個');
my $n = Vectors::check_functions(\@TABLES, \%FNS);
cmp_ok($n, '>', 800, "正解表 $n 件を全件照合");
diag("照合 $n 件");

is(HikariKit::DatesText::parse_date('令和8年1月5日（月）'), '2026-01-05', '曜日つき');
is(HikariKit::DatesText::parse_date('令和元年5月1日'), '2019-05-01', '元年');
for my $c (['1/5', 'PARSE'], ['2026/2/30', 'INVALID'], ['2026年1月5日(火)', 'INVALID'], ['平成32年1月1日', 'INVALID'],
           ['２０２６年１２月１０日', 'OK'], ['٢٠٢٦年1月1日', 'PARSE']) {
    eval { HikariKit::DatesText::parse_date($c->[0]) };
    is(ref $@ ? $@->kind : 'OK', $c->[1], "読み取り: $c->[0]");
}
is(HikariKit::DatesText::format_date('2026-12-10', 'ggge年m月d日(aaa)'), '令和8年12月10日(木)', '書式');
is(HikariKit::DatesText::format_range('2026-04-01', '2026-04-30', HikariKit::DatesText::RANGE_SEIREKI_SHORT), '2026年4月1日〜30日', '期間');

done_testing;
