package HikariKit::DatesCalc;
# 日付の計算モジュール：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
# 日付モジュール（HikariKit::Dates）に依存する（エラーの型・祝日）。仕様は 説明書_日付の拡充モジュール.md。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Dates::ErrorCodes;
use HikariKit::DatesCalc::ErrorCodes;
use utf8;

use HikariKit::Error;
use HikariKit::Dates;
use HikariKit::DatesCalc::Core qw(
    LIST_LIMIT MIN_ORD MAX_ORD JDN_OFFSET WAREKI_MIN_YEAR WAREKI_MAX_YEAR @ERAS $WD_KANJI @WD_EN3 @WD_EN
    range_error invalid is_leap dim to_ord from_ord iso_wd ord_of date_of fmt_date parse_iso parse_ym fmt_ym ym_add
    need_year need_month fdiv idiv era_of_ord era_parts isdig parse_error
);

our $VERSION = '0.1.0';

=head1 NAME

HikariKit::DatesCalc - 日付の計算（曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺）

=head1 SYNOPSIS

    use HikariKit::DatesCalc;
    print HikariKit::DatesCalc::add_months('2026-01-31', 1);       # 2026-02-28
    print HikariKit::DatesCalc::fiscal_year('2027-03-31');         # 2026
    my $ymd = HikariKit::DatesCalc::diff_ymd('2020-02-29', '2026-12-10');   # [6, 9, 11]

=head1 日付の渡し方・返し方

日付は C<'YYYY-MM-DD'> 文字列か C<[年, 月, 日]> の配列リファレンスで受け、戻り値の日付は C<'YYYY-MM-DD'> 文字列。
範囲は 0001-01-01〜9999-12-31（外は RANGE）。列挙の番号（曜日の番号・月末の扱いなど）の誤りは INVALID。
一覧は配列リファレンス、表は配列リファレンスの配列リファレンス。真偽は 1 / 0。例外は C<HikariKit::Error>。

=head1 関数

関数 id と同じ名前（C<dates.calc.add_months> → C<add_months>）。曜日の番号 C<WEEKDAY_ISO>（1=月…7=日）・C<WEEKDAY_SUN0>（0=日…6=土）、
月末の扱い C<END_CLAMP>（丸める）・C<END_OVERFLOW>（あふれる）・C<END_KEEP>（月末を保つ）、2/29 の扱い C<LEAP_FEB28>・C<LEAP_MAR1>、
週の始まり C<WEEK_MON>・C<WEEK_SUN> の定数がある。

=cut

use constant {
    WEEKDAY_ISO => 0, WEEKDAY_SUN0 => 1,
    NAME_SHORT => 0, NAME_LONG => 1, NAME_EN3 => 2, NAME_EN => 3,
    END_CLAMP => 0, END_OVERFLOW => 1, END_KEEP => 2,
    LEAP_FEB28 => 0, LEAP_MAR1 => 1,
    WEEK_MON => 0, WEEK_SUN => 1,
    ERA_RULE_LAW => 0, ERA_RULE_FISCAL => 1,
};

my $STEMS = '甲乙丙丁戊己庚辛壬癸';
my $BRANCHES = '子丑寅卯辰巳午未申酉戌亥';

sub _def { return defined $_[0] ? $_[0] : $_[1] }

# 0 の方へ切り捨てる整数の割り算
sub _tdiv {
    my ($x, $y) = @_;
    my $q = idiv(abs($x), abs($y));
    return (($x >= 0) == ($y > 0)) ? $q : -$q;
}

sub _add_months_ord {
    my ($n, $k, $mode) = @_;
    invalid('月末の扱いは 0・1・2 です', HikariKit::ComErrorCodes::BAD_ENUM) unless $mode == 0 || $mode == 1 || $mode == 2;
    my ($y, $m, $d) = from_ord($n);
    my ($y2, $m2) = ym_add($y, $m, $k);
    my $dm = dim($y2, $m2);
    return to_ord($y2, $m2, $dm) + ($d - $dm) if $mode == 1 && $d > $dm;    # あふれた日数を翌月へ
    return to_ord($y2, $m2, $dm) if $mode == 2 && $d == dim($y, $m);
    return to_ord($y2, $m2, $d < $dm ? $d : $dm);
}

sub _diff_months {
    my ($a, $b) = @_;
    return -_diff_months($b, $a) if $b < $a;
    my ($fy, $fm) = from_ord($a);
    my ($ty, $tm) = from_ord($b);
    my $m0 = ($ty * 12 + $tm) - ($fy * 12 + $fm);
    return _add_months_ord($a, $m0, 0) <= $b ? $m0 : $m0 - 1;
}

# 週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり）
sub _week_offset {
    my ($n, $start) = @_;
    return iso_wd($n) - 1 if $start == 0;
    return iso_wd($n) % 7 if $start == 1;
    invalid('週の始まりは 0（月曜）か 1（日曜）です', HikariKit::ComErrorCodes::BAD_ENUM);
}

sub _need_start {
    invalid('年度の始まりの月は 1〜12 です', HikariKit::DatesCalc::ErrorCodes::BAD_FISCAL_START_MONTH) if $_[0] < 1 || $_[0] > 12;
}

# (年, 月, 年度の最初の月から何か月目か（0〜11）)
sub _fiscal_k {
    my ($n, $sm) = @_;
    my ($y, $m) = from_ord($n);
    return ($y, $m, ($m - $sm) % 12);
}

sub _era_by_name {
    my ($tok) = @_;
    return undef unless defined $tok && !ref $tok;
    for my $e (@ERAS) {
        return $e if $tok eq $e->[0] || $tok eq $e->[2];
        return $e if length($tok) == 1 && $tok =~ /\A[A-Za-z]\z/ && uc($tok) eq $e->[1];
    }
    return undef;
}

# ---------------------------------------------------------------- 曜日

# 曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土。
sub weekday {
    my ($date, $style) = @_;
    $style = _def($style, 0);
    my $w = iso_wd(ord_of($date));
    return $w if $style == 0;
    return $w % 7 if $style == 1;
    invalid('style は 0 か 1 です', HikariKit::ComErrorCodes::BAD_ENUM);
}

# 曜日の名前。style 0 `月`・1 `月曜日`・2 `Mon`・3 `Monday`。
sub weekday_name {
    my ($date, $style) = @_;
    $style = _def($style, 0);
    my $w = iso_wd(ord_of($date)) - 1;
    return substr($WD_KANJI, $w, 1) if $style == 0;
    return substr($WD_KANJI, $w, 1) . '曜日' if $style == 1;
    return $WD_EN3[$w] if $style == 2;
    return $WD_EN[$w] if $style == 3;
    invalid('style は 0〜3 です', HikariKit::ComErrorCodes::BAD_ENUM);
}

sub is_weekend { return iso_wd(ord_of($_[0])) >= 6 ? 1 : 0 }

# その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include が真なら当日も含める。
sub next_weekday {
    my ($date, $weekday, $include) = @_;
    my $n = ord_of($date);
    invalid('曜日は 1〜7 です', HikariKit::ComErrorCodes::BAD_ENUM) if $weekday < 1 || $weekday > 7;
    my $delta = ($weekday - iso_wd($n)) % 7;
    $delta = 7 if $delta == 0 && !$include;
    return date_of($n + $delta);
}

sub prev_weekday {
    my ($date, $weekday, $include) = @_;
    my $n = ord_of($date);
    invalid('曜日は 1〜7 です', HikariKit::ComErrorCodes::BAD_ENUM) if $weekday < 1 || $weekday > 7;
    my $delta = (iso_wd($n) - $weekday) % 7;
    $delta = 7 if $delta == 0 && !$include;
    return date_of($n - $delta);
}

# 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID。
sub nth_weekday {
    my ($year, $month, $n, $weekday) = @_;
    need_month($month);
    invalid('n か曜日が範囲外です', HikariKit::DatesCalc::ErrorCodes::BAD_NTH_OR_WEEKDAY) if $weekday < 1 || $weekday > 7 || $n == 0 || $n > 5 || $n < -5;
    need_year($year);
    my $first = to_ord($year, $month, 1);
    my $dm = dim($year, $month);
    my $day;
    if ($n > 0) {
        $day = 1 + ($weekday - iso_wd($first)) % 7 + 7 * ($n - 1);
    } else {
        $day = $dm - (iso_wd($first + $dm - 1) - $weekday) % 7 - 7 * (-$n - 1);
    }
    invalid('その月に該当の日がありません', HikariKit::DatesCalc::ErrorCodes::NO_SUCH_WEEKDAY_IN_MONTH) if $day < 1 || $day > $dm;
    return date_of($first + $day - 1);
}

# ---------------------------------------------------------------- 足し引き

sub add_days { return date_of(ord_of($_[0]) + $_[1]) }

sub add_weeks { return date_of(ord_of($_[0]) + 7 * $_[1]) }

# 月を足す。end_mode 0 丸める・1 あふれる・2 月末を保つ
sub add_months {
    my ($date, $n, $end_mode) = @_;
    return date_of(_add_months_ord(ord_of($date), $n, _def($end_mode, 0)));
}

# 年を足す。2/29 だけ leap_mode（0: 2/28、1: 3/1）で扱う。
sub add_years {
    my ($date, $n, $leap_mode) = @_;
    $leap_mode = _def($leap_mode, 0);
    invalid('leap_mode は 0 か 1 です', HikariKit::ComErrorCodes::BAD_ENUM) unless $leap_mode == 0 || $leap_mode == 1;
    my ($y, $m, $d) = from_ord(ord_of($date));
    my $y2 = $y + $n;
    need_year($y2);
    if ($m == 2 && $d == 29 && !is_leap($y2)) {
        return date_of($leap_mode == 0 ? to_ord($y2, 2, 28) : to_ord($y2, 3, 1));
    }
    return date_of(to_ord($y2, $m, $d));
}

sub add_ymd {
    my ($date, $years, $months, $days, $end_mode) = @_;
    my $r = _add_months_ord(ord_of($date), $years * 12 + $months, _def($end_mode, 0));
    return date_of($r + $days);
}

# ---------------------------------------------------------------- 差

sub diff_days { return ord_of($_[1]) - ord_of($_[0]) }

sub diff_weeks { return _tdiv(ord_of($_[1]) - ord_of($_[0]), 7) }

# 満の月数（add_months(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）。
sub diff_months { return _diff_months(ord_of($_[0]), ord_of($_[1])) }

sub diff_years { return _tdiv(_diff_months(ord_of($_[0]), ord_of($_[1])), 12) }

# [年, 月, 日]（整数 3 つ）。to が from より前なら INVALID。
sub diff_ymd {
    my ($a, $b) = (ord_of($_[0]), ord_of($_[1]));
    invalid('終了日が開始日より前です', HikariKit::DatesCalc::ErrorCodes::END_BEFORE_START) if $b < $a;
    my $m = _diff_months($a, $b);
    my $base = _add_months_ord($a, $m, 0);
    return [idiv($m, 12), $m % 12, $b - $base];
}

# ---------------------------------------------------------------- 月・年

sub first_of_month {
    my ($y, $m) = from_ord(ord_of($_[0]));
    return date_of(to_ord($y, $m, 1));
}

sub end_of_month {
    my ($y, $m) = from_ord(ord_of($_[0]));
    return date_of(to_ord($y, $m, dim($y, $m)));
}

sub days_in_month {
    my ($year, $month) = @_;
    need_month($month);
    need_year($year);
    return dim($year, $month);
}

sub is_leap_year {
    need_year($_[0]);
    return is_leap($_[0]);
}

sub day_of_year {
    my $n = ord_of($_[0]);
    my ($y) = from_ord($n);
    return $n - to_ord($y, 1, 1) + 1;
}

sub add_year_month {
    my ($ym, $n) = @_;
    my ($y, $m) = parse_ym($ym);
    my ($y2, $m2) = ym_add($y, $m, $n);
    return fmt_ym($y2, $m2);
}

sub diff_year_month {
    my ($fy, $fm) = parse_ym($_[0]);
    my ($ty, $tm) = parse_ym($_[1]);
    return ($ty * 12 + $tm) - ($fy * 12 + $fm);
}

# 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE。
sub list_year_months {
    my ($fy, $fm) = parse_ym($_[0]);
    my ($ty, $tm) = parse_ym($_[1]);
    my $cnt = ($ty * 12 + $tm) - ($fy * 12 + $fm) + 1;
    return [] if $cnt <= 0;
    range_error('一覧が 3,700 個を超えます', HikariKit::DatesCalc::ErrorCodes::LIST_TOO_LONG) if $cnt > LIST_LIMIT;
    return [ map { fmt_ym(ym_add($fy, $fm, $_)) } 0 .. $cnt - 1 ];
}

# ---------------------------------------------------------------- 週

sub week_start {
    my ($date, $start) = @_;
    my $n = ord_of($date);
    return date_of($n - _week_offset($n, _def($start, 0)));
}

sub week_end {
    my ($date, $start) = @_;
    my $n = ord_of($date);
    return date_of($n - _week_offset($n, _def($start, 0)) + 6);
}

sub iso_week {
    my $n = ord_of($_[0]);
    my $th = $n - iso_wd($n) + 4;    # その週の木曜日
    my ($y) = from_ord($th);
    return idiv($th - to_ord($y, 1, 1), 7) + 1;
}

sub iso_week_year {
    my $n = ord_of($_[0]);
    my ($y) = from_ord($n - iso_wd($n) + 4);
    return $y;
}

# 1 日を含む週を第 1 週として、何週目か。
sub week_of_month {
    my ($date, $start) = @_;
    my ($y, $m, $d) = from_ord(ord_of($date));
    my $off = _week_offset(to_ord($y, $m, 1), _def($start, 0));
    return idiv($off + $d - 1, 7) + 1;
}

# ---------------------------------------------------------------- 年度・期

# 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）。
sub fiscal_year {
    my ($date, $sm) = @_;
    $sm = _def($sm, 4);
    _need_start($sm);
    my ($y, $m) = from_ord(ord_of($date));
    return $m >= $sm ? $y : $y - 1;
}

sub fiscal_year_start {
    my ($fy, $sm) = @_;
    $sm = _def($sm, 4);
    _need_start($sm);
    need_year($fy);
    return date_of(to_ord($fy, $sm, 1));
}

sub fiscal_year_end {
    my ($fy, $sm) = @_;
    $sm = _def($sm, 4);
    _need_start($sm);
    need_year($fy);
    return date_of(to_ord($fy, 12, 31)) if $sm == 1;
    need_year($fy + 1);
    return date_of(to_ord($fy + 1, $sm, 1) - 1);
}

sub fiscal_quarter {
    my ($date, $sm) = @_;
    $sm = _def($sm, 4);
    _need_start($sm);
    return idiv((_fiscal_k(ord_of($date), $sm))[2], 3) + 1;
}

sub quarter_start {
    my ($date, $sm) = @_;
    $sm = _def($sm, 4);
    _need_start($sm);
    my ($y, $m, $k) = _fiscal_k(ord_of($date), $sm);
    my ($y2, $m2) = ym_add($y, $m, -($k % 3));
    return date_of(to_ord($y2, $m2, 1));
}

sub quarter_end {
    my ($date, $sm) = @_;
    $sm = _def($sm, 4);
    _need_start($sm);
    my ($y, $m, $k) = _fiscal_k(ord_of($date), $sm);
    my ($y2, $m2) = ym_add($y, $m, 3 - ($k % 3));    # 次の四半期の最初の月
    return date_of(to_ord($y2, $m2, 1) - 1);
}

# 1 上期・2 下期。
sub fiscal_half {
    my ($date, $sm) = @_;
    $sm = _def($sm, 4);
    _need_start($sm);
    return (_fiscal_k(ord_of($date), $sm))[2] < 6 ? 1 : 2;
}

# ---------------------------------------------------------------- 期間

sub _max { return $_[0] > $_[1] ? $_[0] : $_[1] }
sub _min { return $_[0] < $_[1] ? $_[0] : $_[1] }

sub overlaps {
    my ($af, $at, $bf, $bt) = map { ord_of($_) } @_[0 .. 3];
    invalid('期間の始めが終わりより後です', HikariKit::DatesCalc::ErrorCodes::PERIOD_REVERSED) if $af > $at || $bf > $bt;
    return _max($af, $bf) <= _min($at, $bt) ? 1 : 0;
}

sub overlap_days {
    my ($af, $at, $bf, $bt) = map { ord_of($_) } @_[0 .. 3];
    invalid('期間の始めが終わりより後です', HikariKit::DatesCalc::ErrorCodes::PERIOD_REVERSED) if $af > $at || $bf > $bt;
    return _max(0, _min($at, $bt) - _max($af, $bf) + 1);
}

# 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。
sub list_days {
    my ($from, $to, $weekdays) = @_;
    $weekdays = _def($weekdays, 127);
    my ($f, $t) = (ord_of($from), ord_of($to));
    invalid('weekdays は 1〜127 です', HikariKit::DatesCalc::ErrorCodes::BAD_WEEKDAY_MASK) if $weekdays < 1 || $weekdays > 127;
    my @out;
    for (my $n = $f; $n <= $t; $n++) {
        next unless $weekdays & (1 << (iso_wd($n) - 1));
        push @out, date_of($n);
        range_error('一覧が 3,700 個を超えます', HikariKit::DatesCalc::ErrorCodes::LIST_TOO_LONG) if @out > LIST_LIMIT;
    }
    return \@out;
}

# YYYY-MM-DD（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら 1。
sub is_valid_date {
    my ($text) = @_;
    return 1 if eval { parse_iso($text); 1 };
    die $@ unless ref $@ && $@->isa('HikariKit::Error');
    return 0;
}

# ---------------------------------------------------------------- 暦の周辺

# 元号（令和 など）。1873-01-01〜2099-12-31 の外は RANGE。
sub era_of { return era_of_ord(ord_of($_[0]))->[0] }

# 元号の年（元年は 1）。
sub era_year { return (era_parts(ord_of($_[0])))[1] }

# 元号の表 [[元号, 略記, 初日, 末日], ...]（末日の無い令和は空文字）。
sub eras {
    return [ map { [ $_->[0], $_->[1], fmt_date($_->[3]), defined $_->[4] ? fmt_date($_->[4]) : '' ] } @ERAS ];
}

# 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE。
sub to_seireki {
    my ($era, $year) = @_;
    my $e = _era_by_name($era);
    invalid('元号か年が不正です', HikariKit::DatesCalc::ErrorCodes::BAD_ERA_NAME_OR_YEAR) if !defined $e || $year < 1;
    my $gy = (from_ord($e->[3]))[0] + $year - 1;
    invalid('その元号にない年です', HikariKit::DatesCalc::ErrorCodes::NO_SUCH_ERA_YEAR) if defined $e->[4] && $gy > (from_ord($e->[4]))[0];
    range_error('和暦は 1873〜2099 年だけです', HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if $gy < WAREKI_MIN_YEAR || $gy > WAREKI_MAX_YEAR;
    return $gy;
}

# ---- 元号の番号つきの和暦（元号の番号は ERAS の並び順 + 1。1 明治・2 大正・3 昭和・4 平成・5 令和）

# 半角数字 $width けたを確かめ、(元号の番号, 年) を返す。
sub _split_code {
    my ($text, $width) = @_;
    parse_error("半角数字 $width けたで書いてください", HikariKit::DatesCalc::ErrorCodes::CODE_DIGITS)
        unless defined $text && !ref $text && length($text) == $width && isdig($text);
    my ($g, $yy) = (substr($text, 0, 1) + 0, substr($text, 1, 2) + 0);
    invalid('元号の番号（1〜5）か年が不正です', HikariKit::DatesCalc::ErrorCodes::BAD_ERA_NUMBER_OR_YEAR) if $g < 1 || $g > 5 || $yy < 1;
    return ($g, $yy);
}

sub _need_rule {
    my ($rule) = @_;
    invalid('rule は 0（法律どおり）か 1（年度で切り替え）です', HikariKit::ComErrorCodes::BAD_ENUM)
        unless defined $rule && !ref $rule && $rule =~ /\A[01]\z/;
    return $rule + 0;
}

# 改元の日 $start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）。
sub _fiscal_first_year {
    my ($y, $m, $d) = from_ord($_[0]);
    return ($m < 4 || ($m == 4 && $d == 1)) ? $y : $y + 1;
}

# 元号 $g の、ルールでの (最初の年, 最後の年 or undef)。
sub _era_years {
    my ($g, $rule) = @_;
    my $e = $ERAS[$g - 1];
    return ((from_ord($e->[3]))[0], defined $e->[4] ? (from_ord($e->[4]))[0] : undef) if $rule == 0;
    return (_fiscal_first_year($e->[3]), $g == @ERAS ? undef : _fiscal_first_year($ERAS[$g]->[3]));
}

sub _code_year {
    my ($g, $yy, $rule) = @_;
    my ($first, $last) = _era_years($g, $rule);
    my $gy = (from_ord($ERAS[$g - 1]->[3]))[0] + $yy - 1;
    invalid('その元号にない年です', HikariKit::DatesCalc::ErrorCodes::NO_SUCH_ERA_YEAR) if $gy < $first || (defined $last && $gy > $last);
    range_error('和暦は 1873〜2099 年だけです', HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if $gy < WAREKI_MIN_YEAR || $gy > WAREKI_MAX_YEAR;
    return $gy;
}

# 通日 $n の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は RANGE。
sub _era_index {
    my ($n, $rule) = @_;
    era_of_ord($n);    # 範囲の確かめ
    if ($rule == 1) {
        my ($y, $m) = from_ord($n);
        $n = to_ord($m >= 4 ? $y : $y - 1, 4, 1);    # 年度の初日
    }
    my $g = 1;
    for my $k (0 .. $#ERAS) { $g = $k + 1 if $n >= $ERAS[$k]->[3] }
    return $g;
}

sub _era_index_year {
    my ($n, $rule) = @_;
    my $g = _era_index($n, $rule);
    return ($g, (from_ord($n))[0] - (from_ord($ERAS[$g - 1]->[3]))[0] + 1);
}

# 元号の番号つきの年 GYY（例 "504" = 令和 4 年）から西暦の年。rule は 0 法律どおり・1 年度で切り替え
# （1 では平成 32 年がある・令和元年は無い）。半角数字 3 けた以外は PARSE、番号が 1〜5 の外・年が 00・
# その元号に無い年・rule が 0/1 以外は INVALID、1873〜2099 年の外は RANGE。
sub year_from_code {
    my ($text, $rule) = @_;
    my ($g, $yy) = _split_code($text, 3);
    return _code_year($g, $yy, _need_rule(_def($rule, 0)));
}

# 元号の番号つきの日付 GYYMMDD（例 "5040401" = 令和 4 年 4 月 1 日）を日付にする。
# 年までは year_from_code と同じ決まり。存在しない日や、そのルールでその元号にならない日
# （rule 0 の "4310501" = 平成 31 年 5 月 1 日 など）は INVALID。
sub from_code {
    my ($text, $rule) = @_;
    my ($g, $yy) = _split_code($text, 7);
    my $r = _need_rule(_def($rule, 0));
    my $gy = _code_year($g, $yy, $r);
    my ($m, $d) = (substr($text, 3, 2) + 0, substr($text, 5, 2) + 0);
    invalid('存在しない日です', HikariKit::ComErrorCodes::NO_SUCH_DATE) if $m < 1 || $m > 12 || $d < 1 || $d > dim($gy, $m);
    my $n = to_ord($gy, $m, $d);
    invalid('その元号の期間にない日です', HikariKit::Dates::ErrorCodes::OUTSIDE_ERA) if _era_index($n, $r) != $g;
    return date_of($n);
}

# 日付を元号の番号つきの 7 けた GYYMMDD にする（例 2022-04-01 → "5040401"）。1873-01-01〜2099-12-31 の外は RANGE。
sub to_code {
    my ($date, $rule) = @_;
    my $n = ord_of($date);
    era_of_ord($n);    # 1873〜2099 年の外は RANGE（rule より先）
    my $r = _need_rule(_def($rule, 0));
    my ($g, $yy) = _era_index_year($n, $r);
    my (undef, $m, $d) = from_ord($n);
    return sprintf('%d%02d%02d%02d', $g, $yy, $m, $d);
}

# 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。
# 決まりは from_code と同じ。
sub code_to_ymd {
    my ($text, $rule) = @_;
    return sprintf('%04d%02d%02d', from_ord(ord_of(from_code($text, $rule))));
}

# 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
# 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
sub ymd_to_code {
    my ($text, $rule) = @_;
    parse_error('半角数字 8 けたで書いてください', HikariKit::DatesCalc::ErrorCodes::CODE_DIGITS)
        unless defined $text && !ref $text && length($text) == 8 && isdig($text);
    my ($y, $m, $d) = (substr($text, 0, 4) + 0, substr($text, 4, 2) + 0, substr($text, 6, 2) + 0);
    invalid('存在しない日です', HikariKit::ComErrorCodes::NO_SUCH_DATE) if $y < 1 || $m < 1 || $m > 12 || $d < 1 || $d > dim($y, $m);
    return to_code(date_of(to_ord($y, $m, $d)), $rule);
}

# 元号の切り替わりのルールを選んで和暦の文字列にする。style は dates.wareki.format と同じ
# （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。rule 0 は dates.wareki.format と同じ答え。
# 1 では 2020-01-15 が 平成32年1月15日、令和は 2 年 4 月 1 日から。style・rule の範囲外は INVALID。
sub format_with_rule {
    my ($date, $style, $rule) = @_;
    my $n = ord_of($date);
    era_of_ord($n);    # 1873〜2099 年の外は RANGE（style・rule より先）
    invalid('style は 0〜3 です', HikariKit::ComErrorCodes::BAD_ENUM) unless defined $style && !ref $style && $style =~ /\A[0-3]\z/;
    my $r = _need_rule($rule);
    my ($g, $ey) = _era_index_year($n, $r);
    my (undef, $m, $d) = from_ord($n);
    my ($kanji, $letter) = @{ $ERAS[$g - 1] }[0, 1];
    return $kanji . ($ey == 1 ? '元' : $ey) . "年${m}月${d}日" if $style == 0;
    return "$kanji${ey}年${m}月${d}日" if $style == 1;
    return "$letter$ey.$m.$d" if $style == 2;
    return sprintf('%s%02d.%02d.%02d', $letter, $ey, $m, $d);
}

# 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）。
sub eto_of_year {
    my ($year) = @_;
    need_year($year);
    my $i = ($year - 4) % 60;    # 4 年が甲子
    return substr($STEMS, $i % 10, 1) . substr($BRANCHES, $i % 12, 1);
}

# 日の干支（60 日の周期。2000-01-01 は戊午）。
sub eto_of_day {
    my $n = ord_of($_[0]);
    my $i = ($n + JDN_OFFSET + 49) % 60;    # 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
    return substr($STEMS, $i % 10, 1) . substr($BRANCHES, $i % 12, 1);
}

# 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）。
sub school_grade {
    my ($birth, $on) = @_;
    my ($b, $o) = (ord_of($birth), ord_of($on));
    invalid('基準日が生年月日より前です', HikariKit::Dates::ErrorCodes::BASE_BEFORE_BIRTH) if $o < $b;
    my ($by, $bm, $bd) = from_ord($b);
    my ($oy, $om) = from_ord($o);
    my $school_year = $om >= 4 ? $oy : $oy - 1;
    my $entry = ($bm < 4 || ($bm == 4 && $bd <= 1)) ? $by + 6 : $by + 7;
    my $g = $school_year - $entry + 1;
    return 0 if $g < 1;
    return $g > 12 ? 13 : $g;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::DatesCalc',
    add_days => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ADD_DAYS, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ADD_DAYS_T],
    add_months => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ADD_MONTHS, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ADD_MONTHS_T],
    add_weeks => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ADD_WEEKS, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ADD_WEEKS_T],
    add_year_month => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ADD_YEAR_MONTH, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ADD_YEAR_MONTH_T],
    add_years => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ADD_YEARS, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ADD_YEARS_T],
    add_ymd => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ADD_YMD, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ADD_YMD_T],
    code_to_ymd => [HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_CODE_TO_YMD, HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_CODE_TO_YMD_T],
    day_of_year => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DAY_OF_YEAR, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DAY_OF_YEAR_T],
    days_in_month => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DAYS_IN_MONTH, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DAYS_IN_MONTH_T],
    diff_days => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DIFF_DAYS, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DIFF_DAYS_T],
    diff_months => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DIFF_MONTHS, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DIFF_MONTHS_T],
    diff_weeks => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DIFF_WEEKS, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DIFF_WEEKS_T],
    diff_year_month => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DIFF_YEAR_MONTH, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DIFF_YEAR_MONTH_T],
    diff_years => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DIFF_YEARS, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DIFF_YEARS_T],
    diff_ymd => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DIFF_YMD, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_DIFF_YMD_T],
    end_of_month => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_END_OF_MONTH, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_END_OF_MONTH_T],
    era_of => [HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_ERA_OF, HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_ERA_OF_T],
    era_year => [HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_ERA_YEAR, HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_ERA_YEAR_T],
    eto_of_day => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ETO_OF_DAY, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ETO_OF_DAY_T],
    eto_of_year => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ETO_OF_YEAR, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ETO_OF_YEAR_T],
    first_of_month => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_FIRST_OF_MONTH, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_FIRST_OF_MONTH_T],
    fiscal_half => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_FISCAL_HALF, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_FISCAL_HALF_T],
    fiscal_quarter => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_FISCAL_QUARTER, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_FISCAL_QUARTER_T],
    fiscal_year => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_FISCAL_YEAR, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_FISCAL_YEAR_T],
    fiscal_year_end => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_FISCAL_YEAR_END, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_FISCAL_YEAR_END_T],
    fiscal_year_start => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_FISCAL_YEAR_START, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_FISCAL_YEAR_START_T],
    format_with_rule => [HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_FORMAT_WITH_RULE, HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_FORMAT_WITH_RULE_T],
    from_code => [HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_FROM_CODE, HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_FROM_CODE_T],
    is_leap_year => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_IS_LEAP_YEAR, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_IS_LEAP_YEAR_T],
    is_weekend => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_IS_WEEKEND, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_IS_WEEKEND_T],
    iso_week => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ISO_WEEK, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ISO_WEEK_T],
    iso_week_year => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ISO_WEEK_YEAR, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_ISO_WEEK_YEAR_T],
    list_days => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_LIST_DAYS, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_LIST_DAYS_T],
    list_year_months => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_LIST_YEAR_MONTHS, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_LIST_YEAR_MONTHS_T],
    next_weekday => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_NEXT_WEEKDAY, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_NEXT_WEEKDAY_T],
    nth_weekday => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_NTH_WEEKDAY, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_NTH_WEEKDAY_T],
    overlap_days => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_OVERLAP_DAYS, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_OVERLAP_DAYS_T],
    overlaps => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_OVERLAPS, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_OVERLAPS_T],
    prev_weekday => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_PREV_WEEKDAY, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_PREV_WEEKDAY_T],
    quarter_end => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_QUARTER_END, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_QUARTER_END_T],
    quarter_start => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_QUARTER_START, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_QUARTER_START_T],
    school_grade => [HikariKit::DatesCalc::ErrorCodes::LOOK_AGES_SCHOOL_GRADE, HikariKit::DatesCalc::ErrorCodes::LOOK_AGES_SCHOOL_GRADE_T],
    to_code => [HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_TO_CODE, HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_TO_CODE_T],
    to_seireki => [HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_TO_SEIREKI, HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_TO_SEIREKI_T],
    week_end => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_WEEK_END, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_WEEK_END_T],
    week_of_month => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_WEEK_OF_MONTH, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_WEEK_OF_MONTH_T],
    week_start => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_WEEK_START, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_WEEK_START_T],
    weekday => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_WEEKDAY, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_WEEKDAY_T],
    weekday_name => [HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_WEEKDAY_NAME, HikariKit::DatesCalc::ErrorCodes::LOOK_CALC_WEEKDAY_NAME_T],
    year_from_code => [HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_YEAR_FROM_CODE, HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_YEAR_FROM_CODE_T],
    ymd_to_code => [HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_YMD_TO_CODE, HikariKit::DatesCalc::ErrorCodes::LOOK_WAREKI_YMD_TO_CODE_T],
);

1;
