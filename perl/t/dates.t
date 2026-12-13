use strict;
use warnings;
use utf8;
use FindBin;
use lib "$FindBin::Bin/lib";
use Test::More;
use Vectors;
use HikariKit;

binmode Test::More->builder->output, ':encoding(UTF-8)';
binmode Test::More->builder->failure_output, ':encoding(UTF-8)';

# 成功なら結果、HikariKit::Error なら kind
sub run(&) {
    my ($f) = @_;
    my $r = eval { $f->() };
    if (my $e = $@) {
        return ref $e && $e->isa('HikariKit::Error') ? $e->kind : die $e;
    }
    return $r;
}

sub kind_of(&) {
    my ($f) = @_;
    eval { $f->(); 1 } and return 'OK';
    return ref $@ ? $@->kind : "DIE:$@";
}

sub calendar {
    my ($flags, $extra) = @_;
    return HikariKit::Dates::BusinessCalendar->new(
        flags => $flags,
        closed_days => [ length $extra ? split(/;/, $extra) : () ],
    );
}

# ---- 和暦 ----
{
    my @styles = (HikariKit::Dates::STYLE_KANJI, HikariKit::Dates::STYLE_KANJI_NUM,
                  HikariKit::Dates::STYLE_ALPHA, HikariKit::Dates::STYLE_ALPHA_PAD);
    my @ng;
    my $n = 0;
    for my $r (@{ Vectors::csv('wareki.csv') }) {
        for my $i (0 .. 3) {
            my $got = run { HikariKit::Dates::wareki_format($r->[0], $styles[$i]) };
            push @ng, "$r->[0] $styles[$i] 期待=$r->[$i + 1] 結果=$got" if $got ne $r->[$i + 1];
            $n++;
        }
    }
    is(scalar @ng, 0, "和暦の書式 ($n 件)") or diag join "\n", @ng;
}
{
    my @ng;
    my $rows = Vectors::csv('wareki_parse.csv');
    for my $r (@$rows) {
        my $got = run { HikariKit::Dates::wareki_parse($r->[0]) };
        push @ng, "[$r->[0]] 期待=$r->[1] 結果=$got" if $got ne $r->[1];
    }
    is(scalar @ng, 0, '和暦の読み取り (' . @$rows . ' 件)') or diag join "\n", @ng;
    is(kind_of { HikariKit::Dates::wareki_parse(undef) }, 'PARSE', 'undef は PARSE');
    # uc で ASCII になる文字（ſ→S、ı→I）は元号の頭文字として受け付けない
    is(kind_of { HikariKit::Dates::wareki_parse("\x{17F}1.1.1") }, 'PARSE', 'ſ1.1.1 は PARSE');
    is(kind_of { HikariKit::Dates::wareki_parse("\x{131}1.1.1") }, 'PARSE', 'ı1.1.1 は PARSE');
}
{
    is(HikariKit::Dates::era_of('2019-05-01'), HikariKit::Dates::ERA_REIWA, '令和');
    is(HikariKit::Dates::era_year('2019-05-01'), 1, '元年');
    is(HikariKit::Dates::wareki_to_date(HikariKit::Dates::ERA_SHOWA, 64, 1, 7), '1989-01-07', 'toDate');
    is(kind_of { HikariKit::Dates::wareki_to_date(HikariKit::Dates::ERA_SHOWA, 64, 1, 8) }, 'INVALID', '昭和64年1月8日は INVALID');
    is(HikariKit::Dates::wareki_format([2026, 12, 8]), '令和8年12月8日', '配列で渡す');
    is(HikariKit::Dates::era_kanji(5), '令和', '元号名');
    is(HikariKit::Dates::date_string(2026, 12, 8), '2026-12-08', 'date_string');
    is(kind_of { HikariKit::Dates::date_string(2026, 2, 30) }, 'INVALID', '存在しない日付');
    is(kind_of { HikariKit::Dates::wareki_format('2026-02-30') }, 'INVALID', '文字列の存在しない日付');
}

# ---- 祝日 ----
{
    my %expect;
    my $max_year = 0;
    for my $r (@{ Vectors::csv('holidays.csv') }) {
        $expect{ $r->[0] } = $r->[1];
        my ($y) = $r->[0] =~ /\A(\d+)/;
        $max_year = $y if $y > $max_year;
    }
    my @ng;
    my $days = 0;
    my $n = HikariKit::Dates::days_from_civil(1955, 1, 1);
    my $end = HikariKit::Dates::days_from_civil($max_year + 1, 1, 1);
    for (; $n < $end; $n++) {
        my $d = HikariKit::Dates::from_days($n);
        my $e = $expect{$d};
        my $g = HikariKit::Dates::holiday_name($d);
        if (defined $e ? !defined $g || $e ne $g : defined $g) {
            push @ng, "$d 期待=" . ($e // 'undef') . ' 結果=' . ($g // 'undef');
        }
        push @ng, "$d is_holiday" if HikariKit::Dates::is_holiday($d) != (defined $e ? 1 : 0);
        $days++;
    }
    is(scalar @ng, 0, "祝日が内閣府の表と全日一致 ($days 日)") or diag join "\n", @ng[0 .. ($#ng < 19 ? $#ng : 19)];
    cmp_ok($days, '>', 26000, '日数');

    is(kind_of { HikariKit::Dates::holiday_name('1954-12-31') }, 'RANGE', '1954 は RANGE');
    is(kind_of { HikariKit::Dates::is_holiday('2100-01-01') }, 'RANGE', '2100 は RANGE');

    my $bad = 0;
    for my $y (2028 .. 2099) {
        my $cnt = 0;
        for my $m (1 .. 12) {
            for my $d (1 .. HikariKit::Dates::days_in_month($y, $m)) {
                $cnt++ if HikariKit::Dates::is_holiday([$y, $m, $d]);
            }
        }
        $bad++ if $cnt < 16 || $cnt > 22;
    }
    is($bad, 0, '公表前の年は予測として妥当な数');
    is(HikariKit::Dates::holiday_name('2028-01-10'), '成人の日', '2028 成人の日');
    is(HikariKit::Dates::holiday_name('2032-09-21'), '休日', '2032 国民の休日');
}

# ---- 営業日 ----
{
    my @ng;
    for my $r (@{ Vectors::csv('bd_is.csv') }) {
        my $got = run { calendar($r->[1], $r->[2])->is_business_day($r->[0]) };
        push @ng, "is $r->[0] flags=$r->[1] 期待=$r->[3] 結果=$got" if $got ne $r->[3];
    }
    is(scalar @ng, 0, '営業日の判定') or diag join "\n", @ng;
}
{
    my @ng;
    for my $r (@{ Vectors::csv('bd_add.csv') }) {
        my $got = run { calendar($r->[2], $r->[3])->add_business_days($r->[0], $r->[1]) };
        push @ng, "add $r->[0] n=$r->[1] flags=$r->[2] 期待=$r->[4] 結果=$got" if $got ne $r->[4];
    }
    is(scalar @ng, 0, 'n 営業日後') or diag join "\n", @ng;
}
{
    my @ng;
    for my $r (@{ Vectors::csv('bd_adjust.csv') }) {
        my $got = run { calendar($r->[2], $r->[3])->adjust($r->[0], HikariKit::Dates::adjust_of_code($r->[1])) };
        push @ng, "adjust $r->[0] mode=$r->[1] 期待=$r->[4] 結果=$got" if $got ne $r->[4];
    }
    is(scalar @ng, 0, '寄せ') or diag join "\n", @ng;
}
{
    my @ng;
    for my $r (@{ Vectors::csv('bd_count.csv') }) {
        my $got = run { calendar($r->[2], $r->[3])->count_business_days($r->[0], $r->[1]) };
        push @ng, "count $r->[0]〜$r->[1] 期待=$r->[4] 結果=$got" if $got ne $r->[4];
    }
    is(scalar @ng, 0, '営業日数') or diag join "\n", @ng;
}
{
    my @ng;
    for my $r (@{ Vectors::csv('payment.csv') }) {
        my $got = run { calendar($r->[5], $r->[6])->payment_date($r->[0], $r->[1], $r->[2], $r->[3],
            HikariKit::Dates::adjust_of_code($r->[4])) };
        push @ng, "payment @$r[0..6] 期待=$r->[7] 結果=$got" if $got ne $r->[7];
    }
    is(scalar @ng, 0, '締め日と支払日') or diag join "\n", @ng;
}
{
    my @ng;
    for my $r (@{ Vectors::csv('bd_nth.csv') }) {
        my $got = run { calendar($r->[3], $r->[4])->nth_business_day_of_month($r->[0], $r->[1], $r->[2]) };
        push @ng, "nth $r->[0]-$r->[1] n=$r->[2] flags=$r->[3] 期待=$r->[5] 結果=$got" if $got ne $r->[5];
    }
    is(scalar @ng, 0, '月の n 番目の営業日') or diag join "\n", @ng;
    my $gov = HikariKit::Dates::BusinessCalendar->government;
    is($gov->last_business_day_of_month(2026, 12), '2026-12-28', '月末の営業日');
    is($gov->first_business_day_of_month(2027, 1), '2027-01-04', '月初の営業日');
}
{
    my $std = HikariKit::Dates::BusinessCalendar->standard;
    is(kind_of { $std->is_business_day('2100-01-04') }, 'RANGE', '2100 年は RANGE');
    is(HikariKit::Dates::BusinessCalendar->of(0)->is_business_day('2100-01-04'), 1, '祝日を見なければ 2100 年も可');
    is(kind_of { $std->add_business_days('2099-12-30', 5) }, 'RANGE', '範囲外へ進むと RANGE');
    is(kind_of { HikariKit::Dates::adjust_of_code(9) }, 'INVALID', '寄せ方の番号が不正');
    is(kind_of { $std->payment_date('2026-01-01', -1, 1, 0, HikariKit::Dates::ADJUST_NONE) }, 'INVALID', '締め日が不正');
    my @all;
    for my $n (HikariKit::Dates::days_from_civil(2026, 1, 1) .. HikariKit::Dates::days_from_civil(2027, 1, 1)) {
        push @all, HikariKit::Dates::from_days($n);
    }
    is(kind_of { HikariKit::Dates::BusinessCalendar->of(0)->with_closed_days(\@all)->add_business_days('2025-12-31', 1) },
        'INVALID', '毎日休みでも止まる');
}

# ---- 年齢・学年 ----
{
    my @ng;
    for my $r (@{ Vectors::csv('age.csv') }) {
        my $got = HikariKit::Dates::age($r->[0], $r->[1]);
        push @ng, "age $r->[0] $r->[1] 期待=$r->[2] 結果=$got" if $got != $r->[2];
    }
    is(scalar @ng, 0, '満年齢') or diag join "\n", @ng;
    is(kind_of { HikariKit::Dates::age('2026-12-09', '2026-12-08') }, 'INVALID', '基準日が前');
    @ng = ();
    for my $r (@{ Vectors::csv('school_entry.csv') }) {
        my $got = HikariKit::Dates::school_entry_year($r->[0]);
        push @ng, "entry $r->[0] 期待=$r->[1] 結果=$got" if $got != $r->[1];
    }
    is(scalar @ng, 0, '入学年') or diag join "\n", @ng;
}

done_testing;
