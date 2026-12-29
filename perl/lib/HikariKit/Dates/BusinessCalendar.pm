package HikariKit::Dates::BusinessCalendar;
# 営業日のカレンダー（Java 版 BusinessCalendar の Perl 版）。作ったあとは変更しない。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use utf8;

use HikariKit::Error;
use HikariKit::Dates;
use HikariKit::Dates::ErrorCodes;

=head1 NAME

HikariKit::Dates::BusinessCalendar - 営業日のカレンダー

=head1 SYNOPSIS

    use HikariKit::Dates::BusinessCalendar;
    my $cal = HikariKit::Dates::BusinessCalendar->standard;          # 土日祝休み
    my $company = HikariKit::Dates::BusinessCalendar->government     # ＋年末年始
        ->with_closed_days(['2026-08-13']);                       # ＋会社の休み
    my $d = $cal->add_business_days('2026-12-25', 3);

日付は C<'YYYY-MM-DD'> か C<[年,月,日]>、戻り値の日付は C<'YYYY-MM-DD'>（HikariKit::Dates と同じ）。

=cut

use constant {
    OFF_SAT     => 0x01,   # 土曜
    OFF_SUN     => 0x02,   # 日曜
    OFF_HOLIDAY => 0x04,   # 祝日・休日
    OFF_YEAREND => 0x08,   # 12/29〜1/3（官公庁・多くの会社）
    OFF_BANK    => 0x10,   # 12/31〜1/3（銀行）
};

# 休みが続きすぎる設定で止まらないための上限
use constant MAX_CONSECUTIVE_OFF => 366;

sub _throw { HikariKit::Error->throw(kind => $_[0], message => $_[1], error_code => $_[2]) }

=head2 new(flags => $flags, closed_days => [...])

OFF_* の組み合わせ C<flags> と、会社独自の休み C<closed_days> から作る。

=cut

sub new {
    my ($class, %a) = @_;
    my $flags = $a{flags} // 0;
    my %closed;
    for my $d (@{ $a{closed_days} // [] }) {
        $closed{ HikariKit::Dates::to_days($d) } = 1;
    }
    return bless { flags => $flags, closed => \%closed }, $class;
}

sub of          { my ($class, $flags) = @_; return $class->new(flags => $flags) }
sub standard    { $_[0]->new(flags => OFF_SAT | OFF_SUN | OFF_HOLIDAY) }
sub government  { $_[0]->new(flags => OFF_SAT | OFF_SUN | OFF_HOLIDAY | OFF_YEAREND) }
sub bank        { $_[0]->new(flags => OFF_SAT | OFF_SUN | OFF_HOLIDAY | OFF_BANK) }

=head2 with_closed_days(\@dates)

会社独自の休み（創立記念日・夏季休業など）を足した新しいカレンダーを返す。

=cut

sub with_closed_days {
    my ($self, $days) = @_;
    my $new = bless { flags => $self->{flags}, closed => { %{ $self->{closed} } } }, ref $self;
    $new->{closed}{ HikariKit::Dates::to_days($_) } = 1 for @$days;
    return $new;
}

sub flags { $_[0]->{flags} }

# 日数で判定
sub _is_bd {
    my ($self, $n) = @_;
    my $f = $self->{flags};
    my $w = HikariKit::Dates::weekday($n);
    my (undef, $m, $d) = HikariKit::Dates::civil_from_days($n);
    return 0 if ($f & OFF_SAT) && $w == 6;
    return 0 if ($f & OFF_SUN) && $w == 0;
    return 0 if ($f & OFF_YEAREND) && (($m == 12 && $d >= 29) || ($m == 1 && $d <= 3));
    return 0 if ($f & OFF_BANK) && (($m == 12 && $d == 31) || ($m == 1 && $d <= 3));
    if ($f & OFF_HOLIDAY) {
        my ($y) = HikariKit::Dates::civil_from_days($n);
        _throw('RANGE', '祝日は 1955〜2099 年だけ扱えます', HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE)
            if $y < HikariKit::Dates::MIN_YEAR_HOLIDAYS() || $y > HikariKit::Dates::MAX_YEAR_HOLIDAYS();
        return 0 if defined HikariKit::Dates::holiday_name_of_days($n);
    }
    return $self->{closed}{$n} ? 0 : 1;
}

=head2 is_business_day($date)

営業日なら 1、そうでなければ 0。祝日を見る設定で範囲外の年は RANGE。

=cut

sub is_business_day { my ($self, $date) = @_; return $self->_is_bd(HikariKit::Dates::to_days($date)) }

sub _step {
    my ($self, $n, $step) = @_;
    for (1 .. MAX_CONSECUTIVE_OFF) {
        $n += $step;
        my ($y) = HikariKit::Dates::civil_from_days($n);
        _throw('RANGE', '日付が範囲外になりました', HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE) if $y < 1 || $y > 9999;
        return $n if $self->_is_bd($n);
    }
    _throw('INVALID', '営業日が見つかりません（休みが続きすぎます）', HikariKit::Dates::ErrorCodes::NO_BUSINESS_DAY);
}

=head2 add_business_days($date, $n)

C<$n> 営業日後（負なら前）。起点は数えない。C<$n> が 0 なら起点のまま（Excel の WORKDAY と同じ）。

=cut

sub add_business_days {
    my ($self, $date, $n) = @_;
    my $d = HikariKit::Dates::to_days($date);
    my $s = $n >= 0 ? 1 : -1;
    my $cnt = abs $n;
    $d = $self->_step($d, $s) for 1 .. $cnt;
    return HikariKit::Dates::from_days($d);
}

# 日数 → 日数
sub _adjust_days {
    my ($self, $n, $mode) = @_;
    HikariKit::Dates::adjust_of_code($mode);
    return $n if $mode == HikariKit::Dates::ADJUST_NONE() || $self->_is_bd($n);
    my $month = sub { (HikariKit::Dates::civil_from_days($_[0]))[1] };
    if ($mode == HikariKit::Dates::ADJUST_FOLLOWING()) {
        return $self->_step($n, 1);
    } elsif ($mode == HikariKit::Dates::ADJUST_PRECEDING()) {
        return $self->_step($n, -1);
    } elsif ($mode == HikariKit::Dates::ADJUST_MODIFIED_FOLLOWING()) {
        my $f = $self->_step($n, 1);
        return $month->($f) == $month->($n) ? $f : $self->_step($n, -1);
    }
    my $p = $self->_step($n, -1);    # ADJUST_MODIFIED_PRECEDING
    return $month->($p) == $month->($n) ? $p : $self->_step($n, 1);
}

=head2 adjust($date, $mode)

休みの日を営業日に寄せる。営業日ならそのまま。C<$mode> は C<HikariKit::Dates::ADJUST_*>（0〜4）。

=cut

sub adjust {
    my ($self, $date, $mode) = @_;
    return HikariKit::Dates::from_days($self->_adjust_days(HikariKit::Dates::to_days($date), $mode));
}

=head2 count_business_days($from, $to)

C<$from>〜C<$to>（両端を含む）の営業日数。C<$from> が後なら負（Excel の NETWORKDAYS と同じ）。

=cut

sub count_business_days {
    my ($self, $from, $to) = @_;
    my $a = HikariKit::Dates::to_days($from);
    my $b = HikariKit::Dates::to_days($to);
    my $sign = 1;
    if ($a > $b) {
        ($a, $b) = ($b, $a);
        $sign = -1;
    }
    my $c = 0;
    for my $n ($a .. $b) {
        $c++ if $self->_is_bd($n);
    }
    return $c * $sign;
}

=head2 payment_date($date, $closing_day, $months_after, $pay_day, $mode)

締め日・支払日の計算（例: 20日締め翌月10日払い）。

=over

=item C<$date> 取引日（納品日・請求日など）

=item C<$closing_day> 締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）

=item C<$months_after> 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）

=item C<$pay_day> 支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）

=item C<$mode> 支払日が休みのときの寄せ方（C<HikariKit::Dates::ADJUST_*>）

=back

=cut

sub payment_date {
    my ($self, $date, $closing_day, $months_after, $pay_day, $mode) = @_;
    my $n = HikariKit::Dates::to_days($date);
    _throw('INVALID', '締め日・支払日の指定が不正です', HikariKit::Dates::ErrorCodes::BAD_PAYMENT_TERMS)
        if $closing_day < 0 || ($closing_day > 31 && $closing_day != 99) || $pay_day < 0 || ($pay_day > 31 && $pay_day != 99) || $months_after < 0 || $months_after > 120;
    my ($y, $m, $d) = HikariKit::Dates::civil_from_days($n);
    my $len = HikariKit::Dates::days_in_month($y, $m);
    my $close = ($closing_day == 0 || $closing_day > $len) ? $len : $closing_day;
    my $idx = $y * 12 + $m - 1;
    $idx++ if $d > $close;
    $idx += $months_after;
    $y = int($idx / 12);
    $m = $idx % 12 + 1;
    _throw('RANGE', '日付が範囲外になりました', HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE) if $y > 9999;
    $len = HikariKit::Dates::days_in_month($y, $m);
    my $pd = ($pay_day == 0 || $pay_day > $len) ? $len : $pay_day;
    return HikariKit::Dates::from_days(
        $self->_adjust_days(HikariKit::Dates::days_from_civil($y, $m, $pd), $mode));
}

=head2 nth_business_day_of_month($year, $month, $n)

その月の C<$n> 番目の営業日（1 で月初の営業日、-1 で月末の営業日）。
0 や、その月の営業日の数を超える C<$n> は INVALID。

=cut

sub nth_business_day_of_month {
    my ($self, $year, $month, $n) = @_;
    _throw('INVALID', 'n または月が不正です', HikariKit::Dates::ErrorCodes::BAD_NTH_OR_MONTH) if !$n || $month < 1 || $month > 12;
    _throw('RANGE', "年が範囲外です（1〜9999）", HikariKit::Dates::ErrorCodes::YEAR_OUT_OF_RANGE) if $year < 1 || $year > 9999;
    my $len = HikariKit::Dates::days_in_month($year, $month);
    my $first = HikariKit::Dates::days_from_civil($year, $month, 1);
    my $count = 0;
    my $target = abs $n;
    for my $i (1 .. $len) {
        my $day = $first + ($n > 0 ? $i - 1 : $len - $i);
        if ($self->_is_bd($day) && ++$count == $target) {
            return HikariKit::Dates::from_days($day);
        }
    }
    _throw('INVALID', "${year}年${month}月の営業日は $count 日しかありません", HikariKit::Dates::ErrorCodes::NOT_ENOUGH_BUSINESS_DAYS);
}

=head2 first_business_day_of_month($year, $month) / last_business_day_of_month($year, $month)

その月の最初・最後の営業日。

=cut

sub first_business_day_of_month { return $_[0]->nth_business_day_of_month($_[1], $_[2], 1) }
sub last_business_day_of_month  { return $_[0]->nth_business_day_of_month($_[1], $_[2], -1) }

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Dates::BusinessCalendar',
    add_business_days => [HikariKit::Dates::ErrorCodes::LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS, HikariKit::Dates::ErrorCodes::LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS_T, sub { @_[1 .. $#_] }],
    adjust => [HikariKit::Dates::ErrorCodes::LOOK_BUSINESS_CALENDAR_ADJUST, HikariKit::Dates::ErrorCodes::LOOK_BUSINESS_CALENDAR_ADJUST_T, sub { @_[1 .. $#_] }],
    count_business_days => [HikariKit::Dates::ErrorCodes::LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS, HikariKit::Dates::ErrorCodes::LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS_T, sub { @_[1 .. $#_] }],
    is_business_day => [HikariKit::Dates::ErrorCodes::LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY, HikariKit::Dates::ErrorCodes::LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY_T, sub { @_[1 .. $#_] }],
    nth_business_day_of_month => [HikariKit::Dates::ErrorCodes::LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH, HikariKit::Dates::ErrorCodes::LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH_T, sub { @_[1 .. $#_] }],
    payment_date => [HikariKit::Dates::ErrorCodes::LOOK_BUSINESS_CALENDAR_PAYMENT_DATE, HikariKit::Dates::ErrorCodes::LOOK_BUSINESS_CALENDAR_PAYMENT_DATE_T, sub { @_[1 .. $#_] }],
);

1;
