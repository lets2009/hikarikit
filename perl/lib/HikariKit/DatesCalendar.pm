package HikariKit::DatesCalendar;
# 会社のカレンダー：文字で書いた定義（base=std;weekly=wed;dates=…）から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧。
# 日付の計算モジュール（HikariKit::DatesCalc）に依存する。仕様は docs/dates-ext.md。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Dates::ErrorCodes;
use HikariKit::DatesCalc::ErrorCodes;
use HikariKit::DatesCalendar::ErrorCodes;
use utf8;
use POSIX ();

use HikariKit::Error;
use HikariKit::DatesCalc::Core qw(
    LIST_LIMIT HOL_MIN HOL_MAX MIN_ORD MAX_ORD $WD_KANJI
    range_error dim to_ord from_ord iso_wd ord_of date_of fmt_date isdig parse_iso need_month need_year chk
    holiday_name idiv
);

our $VERSION = '0.1.0';

=head1 NAME

HikariKit::DatesCalendar - 会社のカレンダー（文字で書いた定義で営業日を数える・探す・動かす／営業時間／祝日の一覧）

=head1 SYNOPSIS

    use HikariKit::DatesCalendar;
    print HikariKit::DatesCalendar::add_business_days('2026-12-25', 3, 'base=std');      # 2026-12-30
    print HikariKit::DatesCalendar::closed_reason('2026-12-12', 'base=std');             # 土曜（営業日なら undef）
    my $r = HikariKit::DatesCalendar::next_holiday('2026-12-09');                        # ['2027-01-01', '元日']

=head1 関数

最後の引数 C<$calendar> が定義の文字列。日付は C<'YYYY-MM-DD'>（か C<[年, 月, 日]>）で受け、C<'YYYY-MM-DD'> で返す。一覧は配列リファレンス、
表（C<list_closed_days>・祝日の一覧）は C<[[日付, 理由か名前], ...]>。真偽は 1 / 0。

C<normalize>・C<is_business_day>・C<closed_reason>・C<next_business_day>・C<prev_business_day>・C<add_business_days>・C<adjust>・
C<count_business_days>・C<list_business_days>・C<list_closed_days>・C<business_days_in_month>・C<nth_business_day>・C<last_business_day>・
C<add_business_minutes>・C<business_minutes_between>。祝日の一覧は C<holiday_list_year>・C<holiday_list_range>・C<next_holiday>
（関数 id C<dates.holidays.list_year>・C<list_range>・C<next_holiday>）。

定義の誤りは C<HikariKit::Error>（kind INVALID）で、C<where> に場所（C<yearly:2>・C<weekly>・名前が空なら空文字）が入る（無ければ undef）。
祝日を使う定義（C<holiday=jp>・C<base> が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。
全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
adjust の寄せ方: 0 寄せない・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前営業日）・4 前営業日（月をまたぐなら翌営業日）。

=cut

use constant {
    ADJUST_NONE => 0, ADJUST_NEXT => 1, ADJUST_PREV => 2, ADJUST_NEXT_OR_PREV => 3, ADJUST_PREV_OR_NEXT => 4,
};

my @CAL_WD = qw(mon tue wed thu fri sat sun);
my %CAL_NAMES = map { $_ => 1 } qw(base weekly nth yearly holiday dates work);
my %CAL_BASES = map { $_ => 1 } qw(none std bank gov);
my %NTH_HEADS = map { $_ => 1 } qw(1 2 3 4 5 -1 -2 -3 -4 -5);

# カレンダーの定義の誤り（場所つきの INVALID）。where が undef なら場所なし。
sub _invalid_at {
    my ($where, $message, $code) = @_;
    $message = 'カレンダーの定義が不正です' unless defined $message;
    HikariKit::Error->throw(
        kind    => 'INVALID',
        message => $message . (defined $where && length $where ? "（$where）" : ''),
        where   => $where,
        error_code => $code,
    );
}

# 空の文字列は ('') にする（空の部分を不正として扱うため）。末尾の空の部分も残す。
sub _spl {
    my ($s, $sep) = @_;
    return ('') if $s eq '';
    return split /\Q$sep\E/, $s, -1;
}

sub _items { return $_[0] eq '' ? () : _spl($_[0], ',') }

sub _parse_md {
    my ($t, $name, $idx) = @_;
    _invalid_at("$name:$idx", undef, HikariKit::DatesCalendar::ErrorCodes::BAD_YEARLY_ITEM) unless $t =~ /\A([0-9]{2})-([0-9]{2})\z/;
    my ($m, $d) = ($1 + 0, $2 + 0);
    _invalid_at("$name:$idx", undef, HikariKit::DatesCalendar::ErrorCodes::BAD_YEARLY_ITEM) if $m < 1 || $m > 12 || $d < 1 || $d > dim(2000, $m);    # 2/29 は書いてよい（うるう年だけ休み）
    return [$m, $d];
}

sub _parse_date_item {
    my ($t, $name, $idx) = @_;
    my @parts = _spl($t, '..');
    _invalid_at("$name:$idx", undef, HikariKit::DatesCalendar::ErrorCodes::BAD_DATE_ITEM) if @parts > 2;
    my ($x, $y);
    my $ok = eval {
        $x = parse_iso($parts[0]);
        $y = @parts == 1 ? $x : parse_iso($parts[1]);
        1;
    };
    if (!$ok) {
        die $@ unless ref $@ && $@->isa('HikariKit::Error');
        _invalid_at("$name:$idx", undef, HikariKit::DatesCalendar::ErrorCodes::BAD_DATE_ITEM);
    }
    _invalid_at("$name:$idx", undef, HikariKit::DatesCalendar::ErrorCodes::BAD_DATE_ITEM) if $x > $y;
    return [$x, $y];
}

sub _fmt_md { return sprintf('%02d-%02d', $_[0][0], $_[0][1]) }

# カレンダーの定義を読む。決め: 空の区切り（末尾の `;` など）は無視。`名前` だけで `=` が無いものは INVALID@名前。
# 値が空の `weekly=` などの並びは「なし」、`base=`・`holiday=` は INVALID@名前。
sub _parse_calendar_uncached {
    my ($text) = @_;
    my $cal = { base => 'none', weekly => [], nth => [], yearly => [], holiday => 'none', dates => [], work => [] };
    (my $s = $text) =~ s/[ \t\r\n\x{3000}]//g;
    my %seen;
    for my $seg (_spl($s, ';')) {
        next if $seg eq '';
        my $eq = index($seg, '=');
        my ($name, $value) = $eq < 0 ? ($seg, '') : (substr($seg, 0, $eq), substr($seg, $eq + 1));
        _invalid_at($name, undef, HikariKit::DatesCalendar::ErrorCodes::UNKNOWN_OR_DUPLICATE_NAME) unless $CAL_NAMES{$name};
        _invalid_at($name, undef, HikariKit::DatesCalendar::ErrorCodes::UNKNOWN_OR_DUPLICATE_NAME) if $seen{$name};
        $seen{$name} = 1;
        _invalid_at($name, undef, HikariKit::DatesCalendar::ErrorCodes::MISSING_EQUALS) if $eq < 0;
        if ($name eq 'base') {
            _invalid_at($name, undef, HikariKit::DatesCalendar::ErrorCodes::BAD_BASE_OR_HOLIDAY) unless $CAL_BASES{$value};
            $cal->{base} = $value;
        } elsif ($name eq 'holiday') {
            _invalid_at($name, undef, HikariKit::DatesCalendar::ErrorCodes::BAD_BASE_OR_HOLIDAY) unless $value eq 'jp' || $value eq 'none';
            $cal->{holiday} = $value;
        } elsif ($name eq 'weekly') {
            my %got;
            my $i = 0;
            for my $t (_items($value)) {
                $i++;
                my ($idx) = grep { $CAL_WD[$_] eq $t } 0 .. $#CAL_WD;
                _invalid_at("weekly:$i", undef, HikariKit::DatesCalendar::ErrorCodes::BAD_WEEKLY_OR_NTH) unless defined $idx;
                $got{$idx + 1} = 1;
            }
            $cal->{weekly} = [ sort { $a <=> $b } keys %got ];
        } elsif ($name eq 'nth') {
            my %got;
            my $i = 0;
            for my $t (_items($value)) {
                $i++;
                my $w = length($t) >= 3 ? substr($t, -3) : $t;
                my $head = length($t) >= 3 ? substr($t, 0, length($t) - 3) : '';
                my ($idx) = grep { $CAL_WD[$_] eq $w } 0 .. $#CAL_WD;
                _invalid_at("nth:$i", undef, HikariKit::DatesCalendar::ErrorCodes::BAD_WEEKLY_OR_NTH) unless defined $idx && $NTH_HEADS{$head};
                $got{"$head,@{[$idx + 1]}"} = [ $head + 0, $idx + 1 ];
            }
            $cal->{nth} = [ sort { $a->[1] <=> $b->[1] || $a->[0] <=> $b->[0] } values %got ];
        } elsif ($name eq 'yearly') {
            my %got;
            my $i = 0;
            for my $t (_items($value)) {
                $i++;
                my @parts = _spl($t, '..');
                _invalid_at("yearly:$i", undef, HikariKit::DatesCalendar::ErrorCodes::BAD_YEARLY_ITEM) if @parts > 2;
                my $x = _parse_md($parts[0], 'yearly', $i);
                my $y = @parts == 1 ? $x : _parse_md($parts[1], 'yearly', $i);
                $got{join ',', @$x, @$y} = [$x, $y];
            }
            $cal->{yearly} = [ sort {
                $a->[0][0] <=> $b->[0][0] || $a->[0][1] <=> $b->[0][1] || $a->[1][0] <=> $b->[1][0] || $a->[1][1] <=> $b->[1][1]
            } values %got ];
        } else {    # dates / work
            my %got;
            my $i = 0;
            for my $t (_items($value)) {
                $i++;
                my $r = _parse_date_item($t, $name, $i);
                $got{"$r->[0],$r->[1]"} = $r;
            }
            $cal->{$name} = [ sort { $a->[0] <=> $b->[0] || $a->[1] <=> $b->[1] } values %got ];
        }
    }
    $cal->{uses_holiday} = ($cal->{base} ne 'none' || $cal->{holiday} eq 'jp') ? 1 : 0;
    $cal->{weekly_set} = { map { $_ => 1 } @{ $cal->{weekly} } };
    # 決まった形
    my @parts;
    push @parts, "base=$cal->{base}" if $seen{base};
    push @parts, 'weekly=' . join(',', map { $CAL_WD[$_ - 1] } @{ $cal->{weekly} }) if @{ $cal->{weekly} };
    push @parts, 'nth=' . join(',', map { $_->[0] . $CAL_WD[$_->[1] - 1] } @{ $cal->{nth} }) if @{ $cal->{nth} };
    if (@{ $cal->{yearly} }) {
        push @parts, 'yearly=' . join(',', map {
            ($_->[0][0] == $_->[1][0] && $_->[0][1] == $_->[1][1]) ? _fmt_md($_->[0]) : _fmt_md($_->[0]) . '..' . _fmt_md($_->[1])
        } @{ $cal->{yearly} });
    }
    push @parts, "holiday=$cal->{holiday}" if $seen{holiday};
    for my $nm (qw(dates work)) {
        my $v = $cal->{$nm};
        next unless @$v;
        push @parts, "$nm=" . join(',', map { $_->[0] == $_->[1] ? fmt_date($_->[0]) : fmt_date($_->[0]) . '..' . fmt_date($_->[1]) } @$v);
    }
    $cal->{text} = join ';', @parts;
    return $cal;
}

my %CAL_CACHE;

# 定義を読む（同じ定義の読み直しを避ける小さな入れ物つき）。
sub _parse_calendar {
    my ($text) = @_;
    _invalid_at(undef) unless defined $text && !ref $text;
    my $cal = $CAL_CACHE{$text};
    if (!defined $cal) {
        $cal = _parse_calendar_uncached($text);
        %CAL_CACHE = () if keys(%CAL_CACHE) >= 256;
        $CAL_CACHE{$text} = $cal;
    }
    return $cal;
}

sub _in_ranges {
    my ($n, $rs) = @_;
    for my $r (@$rs) { return 1 if $r->[0] <= $n && $n <= $r->[1] }
    return 0;
}

# 休みの理由。営業日なら undef。
sub _closed_reason {
    my ($cal, $n) = @_;
    return undef if _in_ranges($n, $cal->{work});    # 決め: work に当たれば祝日の範囲も見ずに営業日
    my ($y, $m, $d) = from_ord($n);
    range_error(undef, HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE) if $cal->{uses_holiday} && ($y < HOL_MIN || $y > HOL_MAX);
    my $w = iso_wd($n);
    if ($cal->{base} ne 'none') {
        return '土曜' if $w == 6;
        return '日曜' if $w == 7;
    }
    if ($cal->{uses_holiday}) {
        my $h = holiday_name($n);
        return $h if defined $h;
    }
    return '年末年始' if $cal->{base} eq 'bank' && (($m == 12 && $d == 31) || ($m == 1 && $d <= 3));
    return '年末年始' if $cal->{base} eq 'gov' && (($m == 12 && $d >= 29) || ($m == 1 && $d <= 3));
    return '毎週' if $cal->{weekly_set}{$w};
    if (@{ $cal->{nth} }) {
        my $k = idiv($d - 1, 7) + 1;
        my $back = idiv(dim($y, $m) - $d, 7) + 1;
        my $wk = substr($WD_KANJI, $w - 1, 1);
        for my $p (@{ $cal->{nth} }) {
            my ($nn, $ww) = @$p;
            next unless $ww == $w && ($k == $nn || $back == -$nn);
            return "第${nn}${wk}曜" if $nn > 0;
            return "最終${wk}曜" if $nn == -1;
            return '後ろから第' . (-$nn) . "${wk}曜";
        }
    }
    my $md = $m * 100 + $d;
    for my $r (@{ $cal->{yearly} }) {
        my $am = $r->[0][0] * 100 + $r->[0][1];
        my $bm = $r->[1][0] * 100 + $r->[1][1];
        return '毎年' if $am <= $bm ? ($am <= $md && $md <= $bm) : ($md >= $am || $md <= $bm);
    }
    return '指定日' if _in_ranges($n, $cal->{dates});
    return undef;
}

sub _is_bd { return defined _closed_reason($_[0], $_[1]) ? 0 : 1 }

# n の次（direction=1）か前（-1）の営業日。LIST_LIMIT 日探して無ければ RANGE
sub _step {
    my ($cal, $n, $direction) = @_;
    my $c = $n;
    for (1 .. LIST_LIMIT) {
        $c += $direction;
        range_error(undef, HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE) if $c < MIN_ORD || $c > MAX_ORD;
        return $c if _is_bd($cal, $c);
    }
    range_error(undef, HikariKit::DatesCalendar::ErrorCodes::NO_BUSINESS_DAY_IN_LIMIT);
}

sub _ym { my ($y, $m) = from_ord($_[0]); return "$y-$m" }

# ---------------------------------------------------------------- 営業日

# 定義を検査して決まった形に並べ直す。誤りは HikariKit::Error（INVALID。where に場所）。
sub normalize { return _parse_calendar($_[0])->{text} }

sub is_business_day {
    my ($date, $calendar) = @_;
    my $n = ord_of($date);
    return _is_bd(_parse_calendar($calendar), $n);
}

# 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら undef。
sub closed_reason {
    my ($date, $calendar) = @_;
    my $n = ord_of($date);
    return _closed_reason(_parse_calendar($calendar), $n);
}

sub next_business_day {
    my ($date, $calendar) = @_;
    my $n = ord_of($date);
    return date_of(_step(_parse_calendar($calendar), $n, 1));
}

sub prev_business_day {
    my ($date, $calendar) = @_;
    my $n = ord_of($date);
    return date_of(_step(_parse_calendar($calendar), $n, -1));
}

# n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）。
sub add_business_days {
    my ($date, $k, $calendar) = @_;
    my $n = ord_of($date);
    my $cal = _parse_calendar($calendar);
    my $s = $k >= 0 ? 1 : -1;
    $n = _step($cal, $n, $s) for 1 .. abs($k);
    return date_of($n);
}

sub adjust {
    my ($date, $mode, $calendar) = @_;
    my $n = ord_of($date);
    _invalid_at(undef, undef, HikariKit::ComErrorCodes::BAD_ENUM) unless $mode == 0 || $mode == 1 || $mode == 2 || $mode == 3 || $mode == 4;    # 列挙の番号の誤りは、定義の誤りより先
    my $cal = _parse_calendar($calendar);
    return date_of($n) if $mode == 0 || _is_bd($cal, $n);
    return date_of(_step($cal, $n, 1)) if $mode == 1;
    return date_of(_step($cal, $n, -1)) if $mode == 2;
    my $ym = _ym($n);
    if ($mode == 3) {
        my $f = _step($cal, $n, 1);
        return date_of(_ym($f) eq $ym ? $f : _step($cal, $n, -1));
    }
    my $p = _step($cal, $n, -1);
    return date_of(_ym($p) eq $ym ? $p : _step($cal, $n, 1));
}

# 両端を含む営業日数。from が後なら負。
sub count_business_days {
    my ($from, $to, $calendar) = @_;
    my ($x, $y) = (ord_of($from), ord_of($to));
    my $cal = _parse_calendar($calendar);
    my $sign = 1;
    if ($x > $y) { ($x, $y) = ($y, $x); $sign = -1 }
    # 休みが毎週の曜日だけの定義（祝日・第 n○曜・毎年・指定日が無い）は、日ごとに調べず数で求める（0001〜9999 年でも速い）
    if ($cal->{base} eq 'none' && !$cal->{uses_holiday} && !@{ $cal->{nth} } && !@{ $cal->{yearly} }
        && !@{ $cal->{dates} } && !@{ $cal->{work} }) {
        my $c = $y - $x + 1;
        for my $w (@{ $cal->{weekly} }) {
            my $r = $w - 1;    # iso_wd(n) == w は (n - 1) % 7 == w - 1
            $c -= POSIX::floor(($y - 1 - $r) / 7) - POSIX::floor(($x - 2 - $r) / 7);
        }
        return $c * $sign;
    }
    my $c = 0;
    for (my $n = $x; $n <= $y; $n++) { $c++ if _is_bd($cal, $n) }
    return $c * $sign;
}

sub list_business_days {
    my ($from, $to, $calendar) = @_;
    my ($x, $y) = (ord_of($from), ord_of($to));
    my $cal = _parse_calendar($calendar);
    my @out;
    for (my $n = $x; $n <= $y; $n++) {
        next unless _is_bd($cal, $n);
        push @out, date_of($n);
        range_error(undef, HikariKit::DatesCalc::ErrorCodes::LIST_TOO_LONG) if @out > LIST_LIMIT;
    }
    return \@out;
}

# 休みの日と理由の表 [[YYYY-MM-DD, 理由], ...]。
sub list_closed_days {
    my ($from, $to, $calendar) = @_;
    my ($x, $y) = (ord_of($from), ord_of($to));
    my $cal = _parse_calendar($calendar);
    my @out;
    for (my $n = $x; $n <= $y; $n++) {
        my $r = _closed_reason($cal, $n);
        next unless defined $r;
        push @out, [ fmt_date($n), $r ];
        range_error(undef, HikariKit::DatesCalc::ErrorCodes::LIST_TOO_LONG) if @out > LIST_LIMIT;
    }
    return \@out;
}

# その月の日の通日（最初, 最後）
sub _month_range {
    my ($y, $m) = @_;
    need_month($m);
    need_year($y);
    my $first = to_ord($y, $m, 1);
    return ($first, $first + dim($y, $m) - 1);
}

sub business_days_in_month {
    my ($y, $m, $calendar) = @_;
    my $cal = _parse_calendar($calendar);
    my ($first, $last) = _month_range($y, $m);
    my $c = 0;
    for (my $n = $first; $n <= $last; $n++) { $c++ if _is_bd($cal, $n) }
    return $c;
}

sub _nth_bd {
    my ($cal, $y, $m, $k) = @_;
    _invalid_at(undef, undef, HikariKit::Dates::ErrorCodes::BAD_NTH_OR_MONTH) if $k == 0;
    my ($first, $last) = _month_range($y, $m);
    my $c = 0;
    my $step = $k < 0 ? -1 : 1;
    for (my $n = $k < 0 ? $last : $first; $n >= $first && $n <= $last; $n += $step) {
        next unless _is_bd($cal, $n);
        $c++;
        return $n if $c == abs($k);
    }
    _invalid_at(undef, undef, HikariKit::Dates::ErrorCodes::NOT_ENOUGH_BUSINESS_DAYS);
}

# 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID。
sub nth_business_day {
    my ($y, $m, $k, $calendar) = @_;
    return date_of(_nth_bd(_parse_calendar($calendar), $y, $m, $k));
}

sub last_business_day {
    my ($y, $m, $calendar) = @_;
    return date_of(_nth_bd(_parse_calendar($calendar), $y, $m, -1));
}

# ---------------------------------------------------------------- 祝日の一覧

sub _hol_rows {
    my ($x, $y) = @_;
    my @rows;
    for (my $n = $x; $n <= $y; $n++) {
        my $h = holiday_name($n);
        next unless defined $h;
        push @rows, [ fmt_date($n), $h ];
        range_error(undef, HikariKit::DatesCalc::ErrorCodes::LIST_TOO_LONG) if @rows > LIST_LIMIT;
    }
    return \@rows;
}

# その年の祝日の表 [[YYYY-MM-DD, 名前], ...]（振替休日・国民の休日を含む）。1955〜2099 年だけ（外は RANGE）。
sub holiday_list_year {
    my ($y) = @_;
    range_error(undef, HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE) if $y < HOL_MIN || $y > HOL_MAX;
    return _hol_rows(to_ord($y, 1, 1), to_ord($y, 12, 31));
}

sub holiday_list_range {
    my ($x, $y) = (ord_of($_[0]), ord_of($_[1]));
    for my $n ($x, $y) {
        my ($yy) = from_ord($n);
        range_error(undef, HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE) if $yy < HOL_MIN || $yy > HOL_MAX;
    }
    return _hol_rows($x, $y);
}

# その日より後の最初の祝日（[YYYY-MM-DD, 名前]）。2099 年を超えるなら RANGE。
sub next_holiday {
    my $n = ord_of($_[0]);
    my ($y) = from_ord($n);
    range_error(undef, HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE) if $y < HOL_MIN || $y > HOL_MAX;
    my $last = to_ord(HOL_MAX, 12, 31);
    for (my $c = $n + 1; $c <= $last; $c++) {
        my $h = holiday_name($c);
        return [ fmt_date($c), $h ] if defined $h;
    }
    range_error(undef, HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE);
}

# ---------------------------------------------------------------- 営業時間

# 営業時間の定義 `09:00-12:00,13:00-18:00` → ([開始の分, 終了の分], ...)。誤りは INVALID。
# 決め: 空白は許さない（空白があれば INVALID）。時間帯が接している（09:00-12:00,12:00-13:00）のは可。
sub _parse_hours {
    my ($text) = @_;
    _invalid_at(undef, undef, HikariKit::DatesCalendar::ErrorCodes::BAD_HOURS) if !defined $text || ref $text || $text eq '';
    my @out;
    for my $part (_spl($text, ',')) {
        _invalid_at(undef, undef, HikariKit::DatesCalendar::ErrorCodes::BAD_HOURS) unless length($part) == 11 && substr($part, 5, 1) eq '-';
        my ($x, $y) = (_hm(substr($part, 0, 5), 0, HikariKit::DatesCalendar::ErrorCodes::BAD_HOURS), _hm(substr($part, 6, 5), 1, HikariKit::DatesCalendar::ErrorCodes::BAD_HOURS));
        _invalid_at(undef, undef, HikariKit::DatesCalendar::ErrorCodes::BAD_HOURS) if $x >= $y || (@out && $x < $out[-1][1]);
        push @out, [ $x, $y ];
    }
    return \@out;
}

# 第 3 引数 $code は、時刻の形が誤っているときの番号
sub _hm {
    my ($t, $allow24, $code) = @_;
    _invalid_at(undef, undef, $code) unless $t =~ /\A([0-9]{2}):([0-9]{2})\z/;
    my ($h, $mi) = ($1 + 0, $2 + 0);
    _invalid_at(undef, undef, $code) if $mi > 59 || $h > 24 || ($h == 24 && ($mi != 0 || !$allow24));
    return $h * 60 + $mi;
}

# `YYYY-MM-DD HH:MM` → (通日, 0 時からの分)。形の誤りは INVALID
sub _parse_dt {
    my ($s) = @_;
    _invalid_at(undef, undef, HikariKit::DatesCalendar::ErrorCodes::BAD_DATETIME) unless defined $s && !ref $s && length($s) == 16 && substr($s, 10, 1) eq ' ';
    my $n = parse_iso(substr($s, 0, 10));
    my $hm = _hm(substr($s, 11, 5), 0, HikariKit::DatesCalendar::ErrorCodes::BAD_DATETIME);
    return ($n, $hm);
}

sub _fmt_dt {
    my ($n, $hm) = @_;
    if ($hm >= 1440) {
        $n += 1;
        $hm -= 1440;
        chk($n);
    }
    return sprintf('%s %02d:%02d', fmt_date($n), idiv($hm, 60), $hm % 60);
}

# 営業時間だけを数えて minutes 分後の日時（YYYY-MM-DD HH:MM）。hours は 09:00-12:00,13:00-18:00 の形。
sub add_business_minutes {
    my ($dt, $minutes, $hours, $calendar) = @_;
    my ($n, $t) = _parse_dt($dt);
    _invalid_at(undef, undef, HikariKit::DatesCalendar::ErrorCodes::NEGATIVE_MINUTES) if $minutes < 0;
    my $periods = _parse_hours($hours);
    my $cal = _parse_calendar($calendar);
    my $day = $n;
    if (!_is_bd($cal, $day)) {
        $day = _step($cal, $day, 1);
        $t = 0;
    }
    my $remaining = $minutes;
    while (1) {
        for my $p (@$periods) {
            my ($s, $e) = @$p;
            next if $e <= $t;    # もう終わった時間帯
            my $start = $s > $t ? $s : $t;
            return _fmt_dt($day, $start + $remaining) if $remaining <= $e - $start;
            $remaining -= $e - $start;
        }
        $day = _step($cal, $day, 1);
        $t = 0;
    }
}

# 2 つの日時の間の営業時間（分）。from が後なら負。
sub business_minutes_between {
    my ($fdt, $tdt, $hours, $calendar) = @_;
    my @a = _parse_dt($fdt);
    my @b = _parse_dt($tdt);
    my $periods = _parse_hours($hours);
    my $cal = _parse_calendar($calendar);
    my $sign = 1;
    if ($a[0] > $b[0] || ($a[0] == $b[0] && $a[1] > $b[1])) {
        my @t = @a;
        @a = @b;
        @b = @t;
        $sign = -1;
    }
    my $total = 0;
    for (my $n = $a[0]; $n <= $b[0]; $n++) {
        next unless _is_bd($cal, $n);
        my $lo = $n == $a[0] ? $a[1] : 0;
        my $hi = $n == $b[0] ? $b[1] : 1440;
        for my $p (@$periods) {
            my ($s, $e) = @$p;
            my $top = $e < $hi ? $e : $hi;
            my $bot = $s > $lo ? $s : $lo;
            $total += $top - $bot if $top > $bot;
        }
    }
    return $total * $sign;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::DatesCalendar',
    add_business_days => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_ADD_BUSINESS_DAYS, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_ADD_BUSINESS_DAYS_T],
    add_business_minutes => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_ADD_BUSINESS_MINUTES, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_ADD_BUSINESS_MINUTES_T],
    adjust => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_ADJUST, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_ADJUST_T],
    business_days_in_month => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH_T],
    business_minutes_between => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN_T],
    closed_reason => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_CLOSED_REASON, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_CLOSED_REASON_T],
    count_business_days => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_COUNT_BUSINESS_DAYS, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_COUNT_BUSINESS_DAYS_T],
    holiday_list_range => [HikariKit::DatesCalendar::ErrorCodes::LOOK_HOLIDAYS_LIST_RANGE, HikariKit::DatesCalendar::ErrorCodes::LOOK_HOLIDAYS_LIST_RANGE_T],
    holiday_list_year => [HikariKit::DatesCalendar::ErrorCodes::LOOK_HOLIDAYS_LIST_YEAR, HikariKit::DatesCalendar::ErrorCodes::LOOK_HOLIDAYS_LIST_YEAR_T],
    is_business_day => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_IS_BUSINESS_DAY, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_IS_BUSINESS_DAY_T],
    last_business_day => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_LAST_BUSINESS_DAY, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_LAST_BUSINESS_DAY_T],
    list_business_days => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_LIST_BUSINESS_DAYS, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_LIST_BUSINESS_DAYS_T],
    list_closed_days => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_LIST_CLOSED_DAYS, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_LIST_CLOSED_DAYS_T],
    next_business_day => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_NEXT_BUSINESS_DAY, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_NEXT_BUSINESS_DAY_T],
    next_holiday => [HikariKit::DatesCalendar::ErrorCodes::LOOK_HOLIDAYS_NEXT_HOLIDAY, HikariKit::DatesCalendar::ErrorCodes::LOOK_HOLIDAYS_NEXT_HOLIDAY_T],
    normalize => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_NORMALIZE, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_NORMALIZE_T],
    nth_business_day => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_NTH_BUSINESS_DAY, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_NTH_BUSINESS_DAY_T],
    prev_business_day => [HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_PREV_BUSINESS_DAY, HikariKit::DatesCalendar::ErrorCodes::LOOK_CALENDAR_PREV_BUSINESS_DAY_T],
);

1;
