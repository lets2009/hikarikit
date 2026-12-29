package HikariKit::Time;
# 時刻モジュール（拡充）。時刻（HH:MM。00:00〜47:59）の読み書き・時間（分）の換算・日時の足し引き。
# Python 版 hikarikit/time の Perl 版。仕様は docs/time.md・docs/time-design.md。
# 時刻は 'HH:MM'、日時は 'YYYY-MM-DD HH:MM' の文字列。時間（長さ）は分の整数。浮動小数点は使わない。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Bizcore::ErrorCodes;
use HikariKit::ComErrorCodes;
use HikariKit::Time::ErrorCodes;
use utf8;

use HikariKit::Bizcore qw(invalid parse_error range_error check_round_mode round_div fdiv fmod is_ascii_digits
    fullwidth_ascii_to_half);
use HikariKit::DatesCalc::Core ();

use constant CLOCK_MAX => 2879;
use constant ADD_LIMIT => 10_000_000;
use constant DT_ADD_LIMIT => 10_000_000_000;
use constant DUR_MAX => 5999999;
use constant SEC_MAX => (5999999 + 1) * 60 - 1;

# ---- 読み取りの小さな部品

sub read_text {
    my ($text) = @_;
    my $s = fullwidth_ascii_to_half($text);
    $s =~ s/\A[ \t\r\n]+//;
    $s =~ s/[ \t\r\n]+\z//;
    return $s;
}

sub _last { return length($_[0]) ? substr($_[0], -1) : '' }
sub _dig { return is_ascii_digits($_[0]) }

# ---- 時刻

sub clock_minutes {
    my ($text) = @_;
    invalid(undef, 'HH:MM の形ではありません', HikariKit::Time::ErrorCodes::CLOCK_FORMAT)
        if length($text) != 5 || substr($text, 2, 1) ne ':' || !_dig(substr($text, 0, 2)) || !_dig(substr($text, 3));
    my ($h, $m) = (0 + substr($text, 0, 2), 0 + substr($text, 3));
    invalid(undef, '分は 00〜59 です', HikariKit::Time::ErrorCodes::MINUTE_OVER_59) if $m > 59;
    range_error('時は 00〜47 です', HikariKit::Time::ErrorCodes::CLOCK_HOUR_OUT_OF_RANGE) if $h > 47;
    return $h * 60 + $m;
}

sub format_clock { my ($t) = @_; return sprintf('%02d:%02d', fdiv($t, 60), fmod($t, 60)) }

sub clock_parse {
    my ($text) = @_;
    my $s = read_text($text);
    my $ampm;
    if (substr($s, 0, 2) eq '午前') { $ampm = 0; $s = substr($s, 2) }
    elsif (substr($s, 0, 2) eq '午後') { $ampm = 1; $s = substr($s, 2) }
    my ($hh, $m);
    my $ci = index($s, ':');
    my $ji = index($s, '時');
    if ($ci >= 0) {
        my ($h, $mm) = (substr($s, 0, $ci), substr($s, $ci + 1));
        parse_error(undef, undef, HikariKit::Time::ErrorCodes::UNREADABLE) unless length($h) >= 1 && length($h) <= 2 && _dig($h) && length($mm) == 2 && _dig($mm);
        ($hh, $m) = (0 + $h, 0 + $mm);
    } elsif ($ji >= 0) {
        my ($h, $rest) = (substr($s, 0, $ji), substr($s, $ji + 1));
        parse_error(undef, undef, HikariKit::Time::ErrorCodes::UNREADABLE) unless length($h) >= 1 && length($h) <= 2 && _dig($h);
        $hh = 0 + $h;
        if ($rest eq '') { $m = 0 }
        elsif ($rest eq '半') { $m = 30 }
        elsif (_last($rest) eq '分' && length($rest) - 1 >= 1 && length($rest) - 1 <= 2 && _dig(substr($rest, 0, -1))) {
            $m = 0 + substr($rest, 0, -1);
        } else { parse_error(undef, undef, HikariKit::Time::ErrorCodes::UNREADABLE) }
    } elsif (length($s) == 4 && _dig($s) && !defined $ampm) {
        ($hh, $m) = (0 + substr($s, 0, 2), 0 + substr($s, 2));
    } else {
        parse_error(undef, undef, HikariKit::Time::ErrorCodes::UNREADABLE);
    }
    invalid(undef, '分は 00〜59 です', HikariKit::Time::ErrorCodes::MINUTE_OVER_59) if $m > 59;
    if (defined $ampm) {
        invalid(undef, '午前・午後は 0〜11 時です', HikariKit::Time::ErrorCodes::BAD_AMPM_HOUR) if $hh > 11;
        $hh += 12 * $ampm;
    } elsif ($hh > 47) {
        range_error('時は 00〜47 です', HikariKit::Time::ErrorCodes::CLOCK_HOUR_OUT_OF_RANGE);
    }
    return format_clock($hh * 60 + $m);
}

sub clock_format {
    my ($time, $style) = @_;
    invalid(undef, '書き方の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) if $style < 0 || $style > 4;
    my $t = clock_minutes($time);
    my ($h, $m) = (fdiv($t, 60), fmod($t, 60));
    return sprintf('%02d:%02d', $h, $m) if $style == 0;
    return sprintf('%d:%02d', $h, $m) if $style == 1;
    return sprintf('%d時%d分', $h, $m) if $style == 2;
    if ($style == 3) {
        return sprintf('%d時', $h) if $m == 0;
        return sprintf('%d時半', $h) if $m == 30;
        return sprintf('%d時%d分', $h, $m);
    }
    range_error('午前・午後は 24 時未満だけです', HikariKit::Time::ErrorCodes::AMPM_NOT_ALLOWED) if $h >= 24;
    return sprintf('%s%d時%d分', $h < 12 ? '午前' : '午後', $h % 12, $m);
}

sub clock_to_minutes { return clock_minutes($_[0]) }

sub clock_from_minutes {
    my ($minutes) = @_;
    range_error('分は 0〜2879 です', HikariKit::Time::ErrorCodes::CLOCK_RESULT_OUT_OF_RANGE) if $minutes < 0 || $minutes > CLOCK_MAX;
    return format_clock($minutes);
}

sub clock_diff_minutes {
    my ($from, $to, $overnight) = @_;
    my ($x, $y) = (clock_minutes($from), clock_minutes($to));
    if ($y < $x) {
        invalid(undef, '終了が開始より前です', HikariKit::Time::ErrorCodes::TIME_PERIOD_REVERSED) unless $overnight;
        return $y + 1440 - $x;
    }
    return $y - $x;
}

sub clock_add_minutes {
    my ($time, $minutes) = @_;
    my $t = clock_minutes($time);
    range_error('分が大きすぎます', HikariKit::Time::ErrorCodes::ADD_MINUTES_TOO_LARGE) if abs($minutes) > ADD_LIMIT;
    my $r = $t + $minutes;
    range_error('結果が 00:00〜47:59 の外です', HikariKit::Time::ErrorCodes::CLOCK_RESULT_OUT_OF_RANGE) if $r < 0 || $r > CLOCK_MAX;
    return format_clock($r);
}

sub clock_overlap_minutes {
    my ($af, $at, $bf, $bt) = @_;
    my ($x1, $x2, $y1, $y2) = (clock_minutes($af), clock_minutes($at), clock_minutes($bf), clock_minutes($bt));
    invalid(undef, '開始が終了より後です', HikariKit::Time::ErrorCodes::TIME_PERIOD_REVERSED) if $x1 > $x2 || $y1 > $y2;
    my $lo = $x1 > $y1 ? $x1 : $y1;
    my $hi = $x2 < $y2 ? $x2 : $y2;
    my $v = $hi - $lo;
    return $v > 0 ? $v : 0;
}

# ---- 時間（長さ）

sub duration_minutes {
    my ($text) = @_;
    my $s = read_text($text);
    my $ci = index($s, ':');
    if ($ci >= 0) {
        my ($h, $mm) = (substr($s, 0, $ci), substr($s, $ci + 1));
        parse_error(undef, undef, HikariKit::Time::ErrorCodes::UNREADABLE) unless length($h) >= 1 && length($h) <= 5 && _dig($h) && length($mm) == 2 && _dig($mm);
        invalid(undef, '分は 00〜59 です', HikariKit::Time::ErrorCodes::MINUTE_OVER_59) if $mm > 59;
        return $h * 60 + $mm;
    }
    my $ki = index($s, '時間');
    if ($ki >= 0) {
        my ($hp, $rest) = (substr($s, 0, $ki), substr($s, $ki + 2));
        my $di = index($hp, '.');
        if ($di >= 0) {
            my ($ip, $fp) = (substr($hp, 0, $di), substr($hp, $di + 1));
            parse_error(undef, undef, HikariKit::Time::ErrorCodes::UNREADABLE) if $rest ne '' || !_dig($ip) || length($ip) > 5 || !_dig($fp);
            invalid(undef, '小数点以下は 4 桁までです', HikariKit::Bizcore::ErrorCodes::TOO_MANY_DECIMALS) if length($fp) > 4;
            my $d = 10**length($fp);
            my $num = ($ip * $d + $fp) * 60;
            invalid(undef, '分で割り切れません（丸めるなら from_decimal）', HikariKit::Time::ErrorCodes::NOT_WHOLE_MINUTE) if $num % $d != 0;
            return int($num / $d);
        }
        parse_error(undef, undef, HikariKit::Time::ErrorCodes::UNREADABLE) unless _dig($hp) && length($hp) <= 5;
        my $h = 0 + $hp;
        return $h * 60 if $rest eq '';
        return $h * 60 + 30 if $rest eq '半';
        if (_last($rest) eq '分' && length($rest) - 1 >= 1 && length($rest) - 1 <= 2 && _dig(substr($rest, 0, -1))) {
            my $m = 0 + substr($rest, 0, -1);
            invalid(undef, '分は 0〜59 です', HikariKit::Time::ErrorCodes::MINUTE_OVER_59) if $m > 59;
            return $h * 60 + $m;
        }
        parse_error(undef, undef, HikariKit::Time::ErrorCodes::UNREADABLE);
    }
    if (_last($s) eq '分' && length($s) - 1 >= 1 && length($s) - 1 <= 7 && _dig(substr($s, 0, -1))) {
        my $v = 0 + substr($s, 0, -1);
        range_error('時間が大きすぎます', HikariKit::Time::ErrorCodes::DURATION_OUT_OF_RANGE) if $v > DUR_MAX;
        return $v;
    }
    parse_error(undef, undef, HikariKit::Time::ErrorCodes::UNREADABLE);
}

sub duration_parse {
    my ($text) = @_;
    my $v = duration_minutes($text);
    range_error('時間が大きすぎます', HikariKit::Time::ErrorCodes::DURATION_OUT_OF_RANGE) if $v > DUR_MAX;
    return $v;
}

sub duration_format {
    my ($minutes, $style) = @_;
    invalid(undef, '書き方の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) if $style < 0 || $style > 3;
    range_error('分は 0〜5999999 です', HikariKit::Time::ErrorCodes::DURATION_OUT_OF_RANGE) if $minutes < 0 || $minutes > DUR_MAX;
    my ($h, $m) = (fdiv($minutes, 60), fmod($minutes, 60));
    return sprintf('%d:%02d', $h, $m) if $style == 0;
    return sprintf('%02d:%02d', $h, $m) if $style == 1;
    return sprintf('%d時間%d分', $h, $m) if $style == 2;
    return sprintf('%d分', $m) if $h == 0;
    return $m == 0 ? sprintf('%d時間', $h) : sprintf('%d時間%d分', $h, $m);
}

sub duration_to_decimal {
    my ($minutes, $digits, $mode) = @_;
    check_round_mode($mode);
    invalid(undef, '桁数は 0〜4 です', HikariKit::Time::ErrorCodes::BAD_DECIMAL_DIGITS) if $digits < 0 || $digits > 4;
    range_error('分は 0〜5999999 です', HikariKit::Time::ErrorCodes::DURATION_OUT_OF_RANGE) if $minutes < 0 || $minutes > DUR_MAX;
    my $d = 10**$digits;
    my $v = round_div($minutes * $d, 60, $mode);
    return "$v" if $digits == 0;
    return sprintf('%d.%0*d', fdiv($v, $d), $digits, fmod($v, $d));
}

sub duration_from_decimal {
    my ($text, $mode) = @_;
    check_round_mode($mode);
    my $s = read_text($text);
    my $di = index($s, '.');
    my ($ip, $dot, $fp) = $di >= 0 ? (substr($s, 0, $di), 1, substr($s, $di + 1)) : ($s, 0, '');
    parse_error(undef, undef, HikariKit::Time::ErrorCodes::UNREADABLE) if !_dig($ip) || ($dot && !_dig($fp));
    invalid(undef, '小数点以下は 4 桁までです', HikariKit::Bizcore::ErrorCodes::TOO_MANY_DECIMALS) if length($fp) > 4;
    range_error('時間が大きすぎます', HikariKit::Time::ErrorCodes::DURATION_OUT_OF_RANGE) if length($ip) > 5;
    my $d = 10**length($fp);
    return round_div(($ip * $d + ($dot ? 0 + $fp : 0)) * 60, $d, $mode);
}

sub duration_hms_to_seconds {
    my ($text) = @_;
    my $s = read_text($text);
    my @p = split /:/, $s, -1;
    parse_error(undef, undef, HikariKit::Time::ErrorCodes::UNREADABLE) if @p != 3;
    my ($h, $m, $sec) = @p;
    parse_error(undef, undef, HikariKit::Time::ErrorCodes::UNREADABLE) unless length($h) >= 1 && length($h) <= 5 && _dig($h) && length($m) == 2 && _dig($m) && length($sec) == 2 && _dig($sec);
    invalid(undef, '分・秒は 00〜59 です', HikariKit::Time::ErrorCodes::MINUTE_OVER_59) if $m > 59 || $sec > 59;
    return $h * 3600 + $m * 60 + $sec;
}

sub duration_seconds_to_hms {
    my ($seconds) = @_;
    range_error('秒は 0〜359999999 です', HikariKit::Time::ErrorCodes::DURATION_OUT_OF_RANGE) if $seconds < 0 || $seconds > SEC_MAX;
    return sprintf('%d:%02d:%02d', fdiv($seconds, 3600), fmod(fdiv($seconds, 60), 60), fmod($seconds, 60));
}

sub duration_round_minutes {
    my ($minutes, $unit, $mode) = @_;
    check_round_mode($mode);
    invalid(undef, '単位は 1〜1440 分です', HikariKit::Time::ErrorCodes::BAD_ROUND_UNIT) if $unit < 1 || $unit > 1440;
    range_error('分は 0〜5999999 です', HikariKit::Time::ErrorCodes::DURATION_OUT_OF_RANGE) if $minutes < 0 || $minutes > DUR_MAX;
    return round_div($minutes, $unit, $mode) * $unit;
}

# ---- 日時

sub _parse_dt {
    my ($s) = @_;
    invalid(undef, 'YYYY-MM-DD HH:MM の形ではありません', HikariKit::Time::ErrorCodes::DATETIME_FORMAT)
        if length($s) != 16 || substr($s, 10, 1) ne ' ' || substr($s, 13, 1) ne ':' || !_dig(substr($s, 11, 2)) || !_dig(substr($s, 14));
    my $n = HikariKit::DatesCalc::Core::parse_iso(substr($s, 0, 10));
    my ($h, $m) = (0 + substr($s, 11, 2), 0 + substr($s, 14));
    invalid(undef, '時刻が不正です', HikariKit::Time::ErrorCodes::BAD_DATETIME_TIME) if $h > 23 || $m > 59;
    return $n * 1440 + $h * 60 + $m;
}

sub datetime_add_minutes {
    my ($text, $minutes) = @_;
    my $t = _parse_dt($text);
    range_error('分が大きすぎます', HikariKit::Time::ErrorCodes::ADD_MINUTES_TOO_LARGE) if abs($minutes) > DT_ADD_LIMIT;
    $t += $minutes;
    my ($n, $hm) = (fdiv($t, 1440), fmod($t, 1440));
    range_error('日時が範囲の外です', HikariKit::Time::ErrorCodes::DATETIME_OUT_OF_RANGE) if $n < HikariKit::DatesCalc::Core::MIN_ORD() || $n > HikariKit::DatesCalc::Core::MAX_ORD();
    return sprintf('%s %02d:%02d', HikariKit::DatesCalc::Core::fmt_date($n), fdiv($hm, 60), fmod($hm, 60));
}

sub datetime_diff_minutes {
    my ($a, $b) = @_;
    my $x = _parse_dt($a);
    my $y = _parse_dt($b);
    return $y - $x;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Time',
    clock_add_minutes => [HikariKit::Time::ErrorCodes::LOOK_CLOCK_ADD_MINUTES, HikariKit::Time::ErrorCodes::LOOK_CLOCK_ADD_MINUTES_T],
    clock_diff_minutes => [HikariKit::Time::ErrorCodes::LOOK_CLOCK_DIFF_MINUTES, HikariKit::Time::ErrorCodes::LOOK_CLOCK_DIFF_MINUTES_T],
    clock_format => [HikariKit::Time::ErrorCodes::LOOK_CLOCK_FORMAT, HikariKit::Time::ErrorCodes::LOOK_CLOCK_FORMAT_T],
    clock_from_minutes => [HikariKit::Time::ErrorCodes::LOOK_CLOCK_FROM_MINUTES, HikariKit::Time::ErrorCodes::LOOK_CLOCK_FROM_MINUTES_T],
    clock_overlap_minutes => [HikariKit::Time::ErrorCodes::LOOK_CLOCK_OVERLAP_MINUTES, HikariKit::Time::ErrorCodes::LOOK_CLOCK_OVERLAP_MINUTES_T],
    clock_parse => [HikariKit::Time::ErrorCodes::LOOK_CLOCK_PARSE, HikariKit::Time::ErrorCodes::LOOK_CLOCK_PARSE_T],
    clock_to_minutes => [HikariKit::Time::ErrorCodes::LOOK_CLOCK_TO_MINUTES, HikariKit::Time::ErrorCodes::LOOK_CLOCK_TO_MINUTES_T],
    datetime_add_minutes => [HikariKit::Time::ErrorCodes::LOOK_DATETIME_ADD_MINUTES, HikariKit::Time::ErrorCodes::LOOK_DATETIME_ADD_MINUTES_T],
    datetime_diff_minutes => [HikariKit::Time::ErrorCodes::LOOK_DATETIME_DIFF_MINUTES, HikariKit::Time::ErrorCodes::LOOK_DATETIME_DIFF_MINUTES_T],
    duration_format => [HikariKit::Time::ErrorCodes::LOOK_DURATION_FORMAT, HikariKit::Time::ErrorCodes::LOOK_DURATION_FORMAT_T],
    duration_from_decimal => [HikariKit::Time::ErrorCodes::LOOK_DURATION_FROM_DECIMAL, HikariKit::Time::ErrorCodes::LOOK_DURATION_FROM_DECIMAL_T],
    duration_hms_to_seconds => [HikariKit::Time::ErrorCodes::LOOK_DURATION_HMS_TO_SECONDS, HikariKit::Time::ErrorCodes::LOOK_DURATION_HMS_TO_SECONDS_T],
    duration_parse => [HikariKit::Time::ErrorCodes::LOOK_DURATION_PARSE, HikariKit::Time::ErrorCodes::LOOK_DURATION_PARSE_T],
    duration_round_minutes => [HikariKit::Time::ErrorCodes::LOOK_DURATION_ROUND_MINUTES, HikariKit::Time::ErrorCodes::LOOK_DURATION_ROUND_MINUTES_T],
    duration_seconds_to_hms => [HikariKit::Time::ErrorCodes::LOOK_DURATION_SECONDS_TO_HMS, HikariKit::Time::ErrorCodes::LOOK_DURATION_SECONDS_TO_HMS_T],
    duration_to_decimal => [HikariKit::Time::ErrorCodes::LOOK_DURATION_TO_DECIMAL, HikariKit::Time::ErrorCodes::LOOK_DURATION_TO_DECIMAL_T],
);

1;
