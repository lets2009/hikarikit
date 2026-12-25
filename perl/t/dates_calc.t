use strict;
use warnings;
use utf8;
use FindBin;
use lib "$FindBin::Bin/lib";
use Test::More;
use Vectors;
use HikariKit;
use HikariKit::DatesCalc;

binmode Test::More->builder->output, ':encoding(UTF-8)';
binmode Test::More->builder->failure_output, ':encoding(UTF-8)';

# 日付の計算モジュールのテスト（全言語共通の正解表 dates_ext_calc_*.tsv を、全関数・全件で照合）
my @TABLES = map { "dates_ext_calc_$_.tsv" } qw(weekday add diff month week fiscal period era);
sub D { return Vectors::date_arg($_[0]) }
my $C = 'HikariKit::DatesCalc';

my %FNS = (
    'dates.calc.weekday'         => ['int',    sub { HikariKit::DatesCalc::weekday(D($_[0]), $_[1]) }],
    'dates.calc.weekday_name'    => ['string', sub { HikariKit::DatesCalc::weekday_name(D($_[0]), $_[1]) }],
    'dates.calc.is_weekend'      => ['bool',   sub { HikariKit::DatesCalc::is_weekend(D($_[0])) }],
    'dates.calc.next_weekday'    => ['date',   sub { HikariKit::DatesCalc::next_weekday(D($_[0]), $_[1], $_[2] eq 'true') }],
    'dates.calc.prev_weekday'    => ['date',   sub { HikariKit::DatesCalc::prev_weekday(D($_[0]), $_[1], $_[2] eq 'true') }],
    'dates.calc.nth_weekday'     => ['date',   sub { HikariKit::DatesCalc::nth_weekday($_[0], $_[1], $_[2], $_[3]) }],
    'dates.calc.add_days'        => ['date',   sub { HikariKit::DatesCalc::add_days(D($_[0]), $_[1]) }],
    'dates.calc.add_weeks'       => ['date',   sub { HikariKit::DatesCalc::add_weeks(D($_[0]), $_[1]) }],
    'dates.calc.add_months'      => ['date',   sub { HikariKit::DatesCalc::add_months(D($_[0]), $_[1], $_[2]) }],
    'dates.calc.add_years'       => ['date',   sub { HikariKit::DatesCalc::add_years(D($_[0]), $_[1], $_[2]) }],
    'dates.calc.add_ymd'         => ['date',   sub { HikariKit::DatesCalc::add_ymd(D($_[0]), $_[1], $_[2], $_[3], $_[4]) }],
    'dates.calc.diff_days'       => ['int',    sub { HikariKit::DatesCalc::diff_days(D($_[0]), D($_[1])) }],
    'dates.calc.diff_weeks'      => ['int',    sub { HikariKit::DatesCalc::diff_weeks(D($_[0]), D($_[1])) }],
    'dates.calc.diff_months'     => ['int',    sub { HikariKit::DatesCalc::diff_months(D($_[0]), D($_[1])) }],
    'dates.calc.diff_years'      => ['int',    sub { HikariKit::DatesCalc::diff_years(D($_[0]), D($_[1])) }],
    'dates.calc.diff_ymd'        => ['list',   sub { HikariKit::DatesCalc::diff_ymd(D($_[0]), D($_[1])) }],
    'dates.calc.first_of_month'  => ['date',   sub { HikariKit::DatesCalc::first_of_month(D($_[0])) }],
    'dates.calc.end_of_month'    => ['date',   sub { HikariKit::DatesCalc::end_of_month(D($_[0])) }],
    'dates.calc.days_in_month'   => ['int',    sub { HikariKit::DatesCalc::days_in_month($_[0], $_[1]) }],
    'dates.calc.is_leap_year'    => ['bool',   sub { HikariKit::DatesCalc::is_leap_year($_[0]) }],
    'dates.calc.day_of_year'     => ['int',    sub { HikariKit::DatesCalc::day_of_year(D($_[0])) }],
    'dates.calc.add_year_month'  => ['string', sub { HikariKit::DatesCalc::add_year_month($_[0], $_[1]) }],
    'dates.calc.diff_year_month' => ['int',    sub { HikariKit::DatesCalc::diff_year_month($_[0], $_[1]) }],
    'dates.calc.list_year_months' => ['list',  sub { HikariKit::DatesCalc::list_year_months($_[0], $_[1]) }],
    'dates.calc.week_start'      => ['date',   sub { HikariKit::DatesCalc::week_start(D($_[0]), $_[1]) }],
    'dates.calc.week_end'        => ['date',   sub { HikariKit::DatesCalc::week_end(D($_[0]), $_[1]) }],
    'dates.calc.iso_week'        => ['int',    sub { HikariKit::DatesCalc::iso_week(D($_[0])) }],
    'dates.calc.iso_week_year'   => ['int',    sub { HikariKit::DatesCalc::iso_week_year(D($_[0])) }],
    'dates.calc.week_of_month'   => ['int',    sub { HikariKit::DatesCalc::week_of_month(D($_[0]), $_[1]) }],
    'dates.calc.fiscal_year'     => ['int',    sub { HikariKit::DatesCalc::fiscal_year(D($_[0]), $_[1]) }],
    'dates.calc.fiscal_year_start' => ['date', sub { HikariKit::DatesCalc::fiscal_year_start($_[0], $_[1]) }],
    'dates.calc.fiscal_year_end' => ['date',   sub { HikariKit::DatesCalc::fiscal_year_end($_[0], $_[1]) }],
    'dates.calc.fiscal_quarter'  => ['int',    sub { HikariKit::DatesCalc::fiscal_quarter(D($_[0]), $_[1]) }],
    'dates.calc.quarter_start'   => ['date',   sub { HikariKit::DatesCalc::quarter_start(D($_[0]), $_[1]) }],
    'dates.calc.quarter_end'     => ['date',   sub { HikariKit::DatesCalc::quarter_end(D($_[0]), $_[1]) }],
    'dates.calc.fiscal_half'     => ['int',    sub { HikariKit::DatesCalc::fiscal_half(D($_[0]), $_[1]) }],
    'dates.calc.overlaps'        => ['bool',   sub { HikariKit::DatesCalc::overlaps(D($_[0]), D($_[1]), D($_[2]), D($_[3])) }],
    'dates.calc.overlap_days'    => ['int',    sub { HikariKit::DatesCalc::overlap_days(D($_[0]), D($_[1]), D($_[2]), D($_[3])) }],
    'dates.calc.list_days'       => ['list',   sub { HikariKit::DatesCalc::list_days(D($_[0]), D($_[1]), $_[2]) }],
    'dates.calc.is_valid_date'   => ['bool',   sub { HikariKit::DatesCalc::is_valid_date($_[0]) }],
    'dates.wareki.era_of'        => ['string', sub { HikariKit::DatesCalc::era_of(D($_[0])) }],
    'dates.wareki.era_year'      => ['int',    sub { HikariKit::DatesCalc::era_year(D($_[0])) }],
    'dates.wareki.eras'          => ['table',  sub { HikariKit::DatesCalc::eras() }],
    'dates.wareki.to_seireki'    => ['int',    sub { HikariKit::DatesCalc::to_seireki($_[0], $_[1]) }],
    'dates.wareki.year_from_code' => ['int',   sub { HikariKit::DatesCalc::year_from_code($_[0], $_[1]) }],
    'dates.wareki.from_code'     => ['date',   sub { HikariKit::DatesCalc::from_code($_[0], $_[1]) }],
    'dates.wareki.to_code'       => ['string', sub { HikariKit::DatesCalc::to_code(D($_[0]), $_[1]) }],
    'dates.wareki.code_to_ymd'   => ['string', sub { HikariKit::DatesCalc::code_to_ymd($_[0], $_[1]) }],
    'dates.wareki.ymd_to_code'   => ['string', sub { HikariKit::DatesCalc::ymd_to_code($_[0], $_[1]) }],
    'dates.wareki.format_with_rule' => ['string', sub { HikariKit::DatesCalc::format_with_rule(D($_[0]), $_[1], $_[2]) }],
    'dates.calc.eto_of_year'     => ['string', sub { HikariKit::DatesCalc::eto_of_year($_[0]) }],
    'dates.calc.eto_of_day'      => ['string', sub { HikariKit::DatesCalc::eto_of_day(D($_[0])) }],
    'dates.ages.school_grade'    => ['int',    sub { HikariKit::DatesCalc::school_grade(D($_[0]), D($_[1])) }],
);

is(scalar(keys %FNS), 53, '関数は 53 個');
my $n = Vectors::check_functions(\@TABLES, \%FNS);
cmp_ok($n, '>', 4000, "正解表 $n 件を全件照合");
diag("照合 $n 件");

# ---- API
is(HikariKit::DatesCalc::add_months('2026-01-31', 1), '2026-02-28', '月末は丸める');
is(HikariKit::DatesCalc::add_months([2026, 1, 31], 1, HikariKit::DatesCalc::END_OVERFLOW), '2026-03-03', '配列で渡してあふれる');
is(HikariKit::DatesCalc::era_of('2019-05-01'), '令和', '元号');
is(HikariKit::DatesCalc::fiscal_year('2027-03-31'), 2026, '年度');
is(HikariKit::DatesCalc::add_days('0001-01-02', -1), '0001-01-01', '0001 年の端');
is(HikariKit::DatesCalc::weekday('0001-01-01'), 1, '0001-01-01 は月曜');
is(HikariKit::DatesCalc::add_days('9999-12-30', 1), '9999-12-31', '9999 年の端');
is(join('|', @{ HikariKit::DatesCalc::diff_ymd('2020-02-29', '2026-12-10') }), '6|9|11', '年月日の差');
is(join('|', @{ HikariKit::DatesCalc::list_year_months('2026-11', '2027-01') }), '2026-11|2026-12|2027-01', '年月の一覧');
for my $t ([sub { HikariKit::DatesCalc::add_days('9999-12-31', 1) }, 'RANGE'],
           [sub { HikariKit::DatesCalc::weekday('2026-01-01', 2) }, 'INVALID'],
           [sub { HikariKit::DatesCalc::weekday('2026-02-30') }, 'INVALID'],
           [sub { HikariKit::DatesCalc::weekday(undef) }, 'INVALID']) {
    eval { $t->[0]->() };
    is(ref $@ ? $@->kind : 'OK', $t->[1], "エラーの種類 $t->[1]");
}

done_testing;
