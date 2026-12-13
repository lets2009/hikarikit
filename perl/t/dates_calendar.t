use strict;
use warnings;
use utf8;
use FindBin;
use lib "$FindBin::Bin/lib";
use Test::More;
use Vectors;
use HikariKit;
use HikariKit::DatesCalendar;

binmode Test::More->builder->output, ':encoding(UTF-8)';
binmode Test::More->builder->failure_output, ':encoding(UTF-8)';

# 会社のカレンダー・祝日の一覧・営業時間のテスト（全言語共通の正解表 dates_ext_calendar_*・holidays・hours を全件照合）
my @TABLES = qw(dates_ext_calendar_def.tsv dates_ext_calendar_move.tsv dates_ext_calendar_count.tsv
                dates_ext_holidays.tsv dates_ext_hours.tsv);
sub D { return Vectors::date_arg($_[0]) }
my $K = 'HikariKit::DatesCalendar';

my %FNS = (
    'dates.calendar.normalize'         => ['string', sub { HikariKit::DatesCalendar::normalize($_[0]) }],
    'dates.calendar.is_business_day'   => ['bool',   sub { HikariKit::DatesCalendar::is_business_day(D($_[0]), $_[1]) }],
    'dates.calendar.closed_reason'     => ['string', sub { HikariKit::DatesCalendar::closed_reason(D($_[0]), $_[1]) }],
    'dates.calendar.next_business_day' => ['date',   sub { HikariKit::DatesCalendar::next_business_day(D($_[0]), $_[1]) }],
    'dates.calendar.prev_business_day' => ['date',   sub { HikariKit::DatesCalendar::prev_business_day(D($_[0]), $_[1]) }],
    'dates.calendar.add_business_days' => ['date',   sub { HikariKit::DatesCalendar::add_business_days(D($_[0]), $_[1], $_[2]) }],
    'dates.calendar.adjust'            => ['date',   sub { HikariKit::DatesCalendar::adjust(D($_[0]), $_[1], $_[2]) }],
    'dates.calendar.count_business_days' => ['int',  sub { HikariKit::DatesCalendar::count_business_days(D($_[0]), D($_[1]), $_[2]) }],
    'dates.calendar.list_business_days' => ['list',  sub { HikariKit::DatesCalendar::list_business_days(D($_[0]), D($_[1]), $_[2]) }],
    'dates.calendar.list_closed_days'  => ['table',  sub { HikariKit::DatesCalendar::list_closed_days(D($_[0]), D($_[1]), $_[2]) }],
    'dates.calendar.business_days_in_month' => ['int', sub { HikariKit::DatesCalendar::business_days_in_month($_[0], $_[1], $_[2]) }],
    'dates.calendar.nth_business_day'  => ['date',   sub { HikariKit::DatesCalendar::nth_business_day($_[0], $_[1], $_[2], $_[3]) }],
    'dates.calendar.last_business_day' => ['date',   sub { HikariKit::DatesCalendar::last_business_day($_[0], $_[1], $_[2]) }],
    'dates.calendar.add_business_minutes' => ['string', sub { HikariKit::DatesCalendar::add_business_minutes($_[0], $_[1], $_[2], $_[3]) }],
    'dates.calendar.business_minutes_between' => ['int', sub { HikariKit::DatesCalendar::business_minutes_between($_[0], $_[1], $_[2], $_[3]) }],
    'dates.holidays.list_year'         => ['table',  sub { HikariKit::DatesCalendar::holiday_list_year($_[0]) }],
    'dates.holidays.list_range'        => ['table',  sub { HikariKit::DatesCalendar::holiday_list_range(D($_[0]), D($_[1])) }],
    'dates.holidays.next_holiday'      => ['table',  sub { [ HikariKit::DatesCalendar::next_holiday(D($_[0])) ] }],
);

is(scalar(keys %FNS), 18, '関数は 18 個');
my $n = Vectors::check_functions(\@TABLES, \%FNS);
cmp_ok($n, '>', 1500, "正解表 $n 件を全件照合");
diag("照合 $n 件");

# 定義の誤りは場所つき
for my $c (['base=std;yearly=12-29..01-03,13-01', 'yearly:2'], ['foo=1', 'foo'], ['=1', ''], ['weekly=mon,xxx', 'weekly:2']) {
    eval { HikariKit::DatesCalendar::normalize($c->[0]) };
    is(ref $@ ? $@->kind : 'OK', 'INVALID', "定義の誤り: $c->[0]");
    is(ref $@ ? $@->where : undef, $c->[1], "場所: $c->[1]");
}
eval { HikariKit::DatesCalendar::adjust('2026-12-12', 9, 'base=std') };
ok(ref $@ && !defined $@->where, '列挙の誤りに場所は無い');

is(HikariKit::DatesCalendar::add_business_days('2026-12-25', 3, 'base=std'), '2026-12-30', '3 営業日後');
is(HikariKit::DatesCalendar::closed_reason('2026-12-10', 'base=std'), undef, '営業日は undef');
is(HikariKit::DatesCalendar::closed_reason('2026-12-12', 'base=std'), '土曜', '土曜');
is_deeply(HikariKit::DatesCalendar::next_holiday('2026-12-09'), ['2027-01-01', '元日'], '次の祝日');

done_testing;
