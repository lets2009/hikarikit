package HikariKit::Dates;
# JP Hikari Kit 日付モジュール（Java 版 date パッケージの Perl 版）。
# 和暦・祝日・年齢・営業日の寄せ方。営業日のカレンダーは HikariKit::Dates::BusinessCalendar。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Dates::ErrorCodes;
use utf8;

use HikariKit::Error;

=head1 NAME

HikariKit::Dates - 和暦・祝日・年齢（JP Hikari Kit 日付モジュール）

=head1 日付の渡し方・返し方

日付は時刻やタイムゾーンに左右されず、年・月・日だけで扱います（内部では 1970-01-01 からの通算日数）。

=over

=item * 引数の日付は C<'YYYY-MM-DD'> 文字列か、C<[年, 月, 日]> の配列リファレンス。

=item * 年・月・日の整数 3 つから文字列を作るには C<date_string($y, $m, $d)>。

=item * 戻り値の日付は C<'YYYY-MM-DD'> 文字列（年は 1〜9999）。

=back

存在しない日付（2026-02-30 など）は INVALID、年が 1〜9999 の外は RANGE。

=cut

our $VERSION = '0.1.0';

# ---- 和暦の書式・寄せ方の定数 -------------------------------------------

use constant {
    STYLE_KANJI     => 'kanji',      # 令和元年5月1日
    STYLE_KANJI_NUM => 'kanji_num',  # 令和1年5月1日
    STYLE_ALPHA     => 'alpha',      # R1.5.1
    STYLE_ALPHA_PAD => 'alpha_pad',  # R01.05.01
};

use constant {
    ADJUST_NONE               => 0,  # 寄せない
    ADJUST_FOLLOWING          => 1,  # 翌営業日
    ADJUST_PRECEDING          => 2,  # 前営業日
    ADJUST_MODIFIED_FOLLOWING => 3,  # 翌営業日。ただし月をまたぐなら前営業日
    ADJUST_MODIFIED_PRECEDING => 4,  # 前営業日。ただし月をまたぐなら翌営業日
};

use constant {
    MIN_YEAR_HOLIDAYS => 1955,
    MAX_YEAR_HOLIDAYS => 2099,
};

# ---- 例外の補助 ------------------------------------------------------------

# 最後の引数はエラー番号（HikariKit::Dates::ErrorCodes などの定数）
sub _throw { HikariKit::Error->throw(kind => $_[0], message => $_[1], error_code => $_[2]) }
sub _range   { _throw('RANGE',   $_[0], $_[1]) }
sub _invalid { _throw('INVALID', $_[0], $_[1]) }
sub _parse_error { _throw('PARSE', '和暦として読めません', $_[1]) }

# ---- 暦の計算（整数だけ） --------------------------------------------------

# 切り下げの割り算（整数）
sub _fdiv { my ($a, $b) = @_; return ($a - ($a % $b)) / $b }

=head2 is_leap_year($year)

うるう年なら 1、そうでなければ 0。

=cut

sub is_leap_year {
    my ($y) = @_;
    return (($y % 4 == 0 && $y % 100 != 0) || $y % 400 == 0) ? 1 : 0;
}

=head2 days_in_month($year, $month)

その月の日数。

=cut

sub days_in_month {
    my ($y, $m) = @_;
    return is_leap_year($y) ? 29 : 28 if $m == 2;
    return 30 if $m == 4 || $m == 6 || $m == 9 || $m == 11;
    return 31;
}

# 年月日 → 1970-01-01 からの日数（検証なし）
sub _days_from_civil {
    my ($y, $m, $d) = @_;
    $y -= 1 if $m <= 2;
    my $era = _fdiv($y, 400);
    my $yoe = $y - $era * 400;
    my $doy = _fdiv(153 * ($m + ($m > 2 ? -3 : 9)) + 2, 5) + $d - 1;
    my $doe = $yoe * 365 + _fdiv($yoe, 4) - _fdiv($yoe, 100) + $doy;
    return $era * 146097 + $doe - 719468;
}

# 日数 → (年, 月, 日)
sub _civil_from_days {
    my ($z) = @_;
    $z += 719468;
    my $era = _fdiv($z, 146097);
    my $doe = $z - $era * 146097;
    my $yoe = _fdiv($doe - _fdiv($doe, 1460) + _fdiv($doe, 36524) - _fdiv($doe, 146096), 365);
    my $y   = $yoe + $era * 400;
    my $doy = $doe - (365 * $yoe + _fdiv($yoe, 4) - _fdiv($yoe, 100));
    my $mp  = _fdiv(5 * $doy + 2, 153);
    my $d   = $doy - _fdiv(153 * $mp + 2, 5) + 1;
    my $m   = $mp < 10 ? $mp + 3 : $mp - 9;
    $y += 1 if $m <= 2;
    return ($y, $m, $d);
}

# 曜日（0=日 … 6=土）
sub _weekday { return ($_[0] + 4) % 7 }

# 検証つきで (y, m, d) → 日数
sub _checked_days {
    my ($y, $m, $d) = @_;
    for my $v ($y, $m, $d) {
        _invalid('日付に整数以外が指定されました') unless defined $v && $v =~ /\A-?[0-9]+\z/;
    }
    _range("年は 1〜9999 だけ扱えます: $y", HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE) if $y < 1 || $y > 9999;
    _invalid("存在しない日付です", HikariKit::ComErrorCodes::NO_SUCH_DATE) if $m < 1 || $m > 12 || $d < 1 || $d > days_in_month($y, $m);
    return _days_from_civil($y, $m, $d);
}

=head2 date_string($year, $month, $day)

年・月・日の整数から C<'YYYY-MM-DD'> を作る（存在しない日付は INVALID）。

=cut

sub date_string {
    my ($y, $m, $d) = @_;
    _checked_days($y, $m, $d);
    return sprintf('%04d-%02d-%02d', $y, $m, $d);
}

# 日付（文字列 or [y,m,d]）→ 日数
sub _to_days {
    my ($date) = @_;
    _invalid('日付が指定されていません') unless defined $date;
    if (ref $date eq 'ARRAY') {
        _invalid('日付の配列は [年, 月, 日] で指定してください') unless @$date == 3;
        return _checked_days(@$date);
    }
    _invalid("日付は 'YYYY-MM-DD' か [年, 月, 日] で指定してください")
        unless !ref $date && $date =~ /\A([0-9]{4})-([0-9]{2})-([0-9]{2})\z/;
    return _checked_days($1 + 0, $2 + 0, $3 + 0);
}

# 日数 → 'YYYY-MM-DD'（年が 1〜9999 の外なら RANGE）
sub _from_days {
    my ($n) = @_;
    my ($y, $m, $d) = _civil_from_days($n);
    _range('日付が範囲外になりました', HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE) if $y < 1 || $y > 9999;
    return sprintf('%04d-%02d-%02d', $y, $m, $d);
}

# 内部用に公開（BusinessCalendar から使う）
sub to_days   { goto &_to_days }
sub from_days { goto &_from_days }
sub weekday   { goto &_weekday }
sub civil_from_days { goto &_civil_from_days }
sub days_from_civil { goto &_days_from_civil }

=head2 weekday($days) / day_of_week($date)

C<day_of_week($date)> は曜日（0=日 1=月 … 6=土）。

=cut

sub day_of_week { return _weekday(_to_days($_[0])) }

=head2 add_days($date, $n)

C<$n> 日後（負なら前）の日付。

=cut

sub add_days { return _from_days(_to_days($_[0]) + $_[1]) }

# ---- 元号 --------------------------------------------------------------------

# [漢字, 英字, 開始日(日数), 開始年, 一字]
my @ERAS;
BEGIN {
    for my $e (['明治', 'M', 1868, 1, 25, '明'], ['大正', 'T', 1912, 7, 30, '大'],
               ['昭和', 'S', 1926, 12, 25, '昭'], ['平成', 'H', 1989, 1, 8, '平'],
               ['令和', 'R', 2019, 5, 1, '令']) {
        push @ERAS, {
            kanji  => $e->[0], letter => $e->[1], year => $e->[2], short => $e->[5],
            start  => _days_from_civil($e->[2], $e->[3], $e->[4]),
            start_str => sprintf('%04d-%02d-%02d', $e->[2], $e->[3], $e->[4]),
        };
    }
}
my $MIN_DATE = _days_from_civil(1873, 1, 1);

=head2 元号

元号は 1（明治）〜 5（令和）の番号で表します（C 版・Java 版の C<Era.code()> と同じ）。
定数 C<ERA_MEIJI> … C<ERA_REIWA>。

=over

=item era_kanji($era)  "令和"

=item era_letter($era) "R"

=item era_start($era)  元号の始まりの日（'2019-05-01'）

=back

=cut

use constant { ERA_MEIJI => 1, ERA_TAISHO => 2, ERA_SHOWA => 3, ERA_HEISEI => 4, ERA_REIWA => 5 };

sub _era { my $e = $_[0]; _invalid("元号の番号が不正です: " . ($e // 'undef')) unless defined $e && $e =~ /\A[1-5]\z/; return $ERAS[$e - 1] }
sub era_kanji  { _era($_[0])->{kanji} }
sub era_letter { _era($_[0])->{letter} }
sub era_start  { _era($_[0])->{start_str} }

# 日数 → 元号番号（1873-01-01 より前は RANGE）
sub _era_of_days {
    my ($n, $text) = @_;
    _range('1873-01-01 より前は扱えません', HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if $n < $MIN_DATE;
    for (my $i = $#ERAS; $i >= 0; $i--) {
        return $i + 1 if $n >= $ERAS[$i]{start};
    }
    die 'unreachable';
}

=head2 era_of($date)

日付の元号番号。1873-01-01 より前は RANGE。

=head2 era_year($date)

和暦の年（元年は 1）。

=cut

sub era_of {
    my $n = _to_days($_[0]);
    return _era_of_days($n, _fmt_iso($n));
}

sub _fmt_iso { my ($y, $m, $d) = _civil_from_days($_[0]); return sprintf('%04d-%02d-%02d', $y, $m, $d) }

sub era_year {
    my $n = _to_days($_[0]);
    my $era = _era_of_days($n, _fmt_iso($n));
    my ($y) = _civil_from_days($n);
    return $y - $ERAS[$era - 1]{year} + 1;
}

=head2 wareki_to_date($era, $era_year, $month, $day)

元号番号・和暦年・月・日 → 'YYYY-MM-DD'。
その元号の期間に無い日付（平成31年5月1日 など）は INVALID。

=cut

sub wareki_to_date {
    my ($era, $ey, $m, $d) = @_;
    my $e = _era($era);
    for my $v ($ey, $m, $d) {
        _invalid('和暦の引数に整数以外が指定されました') unless defined $v && $v =~ /\A-?[0-9]+\z/;
    }
    _invalid("和暦の年が不正です", HikariKit::Dates::ErrorCodes::BAD_ERA_YEAR) if $ey < 1 || $ey > 9999 - $e->{year} + 1;
    my $y = $e->{year} + $ey - 1;
    _invalid("存在しない日付です", HikariKit::ComErrorCodes::NO_SUCH_DATE)
        if $m < 1 || $m > 12 || $d < 1 || $d > days_in_month($y, $m);
    my $n = _days_from_civil($y, $m, $d);
    _range('1873-01-01 より前は扱えません', HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if $n < $MIN_DATE;
    _invalid("$e->{kanji}の期間外です", HikariKit::Dates::ErrorCodes::OUTSIDE_ERA) if _era_of_days($n, '') != $era;
    return _fmt_iso($n);
}

=head2 wareki_format($date, $style)

和暦の文字列にする。C<$style> は C<STYLE_KANJI>（省略時）・C<STYLE_KANJI_NUM>・C<STYLE_ALPHA>・C<STYLE_ALPHA_PAD>。
文字列は Perl の内部文字列（decode 済み）。1873-01-01 より前は RANGE。

=cut

sub wareki_format {
    my ($date, $style) = @_;
    $style //= STYLE_KANJI;
    my $n = _to_days($date);
    my $era = _era_of_days($n, _fmt_iso($n));
    my $e = $ERAS[$era - 1];
    my ($y, $m, $d) = _civil_from_days($n);
    my $ey = $y - $e->{year} + 1;
    if ($style eq STYLE_KANJI) {
        return $e->{kanji} . ($ey == 1 ? '元' : $ey) . "年${m}月${d}日";
    } elsif ($style eq STYLE_KANJI_NUM) {
        return "$e->{kanji}${ey}年${m}月${d}日";
    } elsif ($style eq STYLE_ALPHA) {
        return "$e->{letter}$ey.$m.$d";
    } elsif ($style eq STYLE_ALPHA_PAD) {
        return sprintf('%s%02d.%02d.%02d', $e->{letter}, $ey, $m, $d);
    }
    _invalid("書式が不正です: $style");
}

# 全角英数記号 → 半角、空白を除く
sub _wareki_normalize {
    my ($text) = @_;
    my $out = '';
    for my $c (split //, $text) {
        my $o = ord $c;
        next if $c eq ' ' || $c eq "\t" || $c eq "\r" || $c eq "\n" || $o == 0x3000;
        $o = $o - 0xFF01 + 0x21 if $o >= 0xFF01 && $o <= 0xFF5E;
        $out .= chr $o;
    }
    return $out;
}

# 数字を読む（最大 4 桁）
sub _read_number {
    my ($s, $pos, $original) = @_;
    my $p = $$pos;
    my $v = 0;
    my $n = 0;
    while ($p < length $s && substr($s, $p, 1) =~ /\A[0-9]\z/) {
        _parse_error($original, HikariKit::Dates::ErrorCodes::WAREKI_UNREADABLE) if $n >= 4;
        $v = $v * 10 + substr($s, $p, 1);
        $p++;
        $n++;
    }
    _parse_error($original, HikariKit::Dates::ErrorCodes::WAREKI_UNREADABLE) if $n == 0;
    $$pos = $p;
    return $v;
}

# 1=漢字, 2=記号, 0=なし
sub _read_separator {
    my ($s, $pos, $kanji) = @_;
    return 0 if $$pos >= length $s;
    my $c = substr($s, $$pos, 1);
    if ($c eq $kanji) { $$pos++; return 1 }
    if ($c eq '.' || $c eq '/' || $c eq '-') { $$pos++; return 2 }
    return 0;
}

=head2 wareki_parse($text)

和暦の文字列を読んで 'YYYY-MM-DD' を返す。

    令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日
    R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１（全角も可・空白は無視）

読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。

=cut

sub wareki_parse {
    my ($text) = @_;
    _parse_error($text, HikariKit::Dates::ErrorCodes::WAREKI_UNREADABLE) unless defined $text;
    my $s = _wareki_normalize($text);
    # 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
    $s = "$ERAS[$1 - 1]{letter}$2.$3.$4" if $s =~ /\A([1-5])([0-9]{2})([0-9]{2})([0-9]{2})\z/;
    my $pos = 0;
    my $era;
    for my $i (0 .. $#ERAS) {
        my $k = $ERAS[$i]{kanji};
        if (index($s, $k) == 0) { $era = $i + 1; $pos = length $k; last }
    }
    if (!$era) {
        for my $i (0 .. $#ERAS) {
            if (index($s, $ERAS[$i]{short}) == 0) { $era = $i + 1; $pos = 1; last }
        }
    }
    if (!$era && length $s) {
        my $c0 = substr($s, 0, 1);
        my $c = uc $c0;
        # 先に元の文字が ASCII か確かめる（uc で「ſ」→「S」「ı」→「I」になる文字を受け付けない）
        if (ord($c0) < 0x80) {
            for my $i (0 .. $#ERAS) {
                if ($c eq $ERAS[$i]{letter}) { $era = $i + 1; $pos = 1; last }
            }
        }
    }
    _parse_error($text, HikariKit::Dates::ErrorCodes::WAREKI_UNREADABLE) unless $era;

    my $ey;
    if (index($s, '元', $pos) == $pos) {
        $ey = 1;
        $pos++;
    } else {
        $ey = _read_number($s, \$pos, $text);
    }
    my $sep1 = _read_separator($s, \$pos, '年');
    _parse_error($text, HikariKit::Dates::ErrorCodes::WAREKI_UNREADABLE) if $sep1 == 0;
    my $m = _read_number($s, \$pos, $text);
    my $sep2 = _read_separator($s, \$pos, '月');
    _parse_error($text, HikariKit::Dates::ErrorCodes::WAREKI_UNREADABLE) if $sep2 == 0 || $sep1 != $sep2;
    my $d = _read_number($s, \$pos, $text);
    if ($sep1 == 1 && index($s, '日', $pos) == $pos) {
        $pos++;
    }
    _parse_error($text, HikariKit::Dates::ErrorCodes::WAREKI_UNREADABLE) if $pos != length $s;
    return wareki_to_date($era, $ey, $m, $d);
}

# ---- 祝日 --------------------------------------------------------------------

my $FURIKAE_START = _days_from_civil(1973, 4, 12);
my $KOKUMIN_START = _days_from_civil(1985, 12, 27);
my $LAW_2007      = _days_from_civil(2007, 1, 1);

# その月の第 n 月曜日の日
sub _nth_monday {
    my ($y, $m, $n) = @_;
    my $dow1 = _weekday(_days_from_civil($y, $m, 1));
    return 1 + (1 - $dow1) % 7 + 7 * ($n - 1);
}

# 0 方向への切り捨ての割り算（整数だけ。use integer の除算は C と同じく 0 方向）
sub _tdiv { use integer; return $_[0] / $_[1] }

# 春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）。
# 係数を 10^6 倍した整数で計算する（浮動小数点を使わない）。
sub _vernal_equinox {
    my ($y) = @_;
    return _tdiv(20_835_700 + 242_194 * ($y - 1980) - 1_000_000 * _tdiv($y - 1983, 4), 1_000_000) if $y <= 1979;
    return _tdiv(20_843_100 + 242_194 * ($y - 1980) - 1_000_000 * _tdiv($y - 1980, 4), 1_000_000);
}

# 秋分日
sub _autumnal_equinox {
    my ($y) = @_;
    return _tdiv(23_258_800 + 242_194 * ($y - 1980) - 1_000_000 * _tdiv($y - 1983, 4), 1_000_000) if $y <= 1979;
    return _tdiv(23_248_800 + 242_194 * ($y - 1980) - 1_000_000 * _tdiv($y - 1980, 4), 1_000_000);
}

# 国民の祝日（振替休日・国民の休日を除く）。日数から。祝日でなければ undef
sub _national {
    my ($n) = @_;
    my ($y, $mo, $d) = _civil_from_days($n);
    return undef if $y < MIN_YEAR_HOLIDAYS || $y > MAX_YEAR_HOLIDAYS;
    if ($mo == 1) {
        return '元日' if $d == 1;
        return '成人の日' if ($y <= 1999 ? $d == 15 : $d == _nth_monday($y, 1, 2));
    } elsif ($mo == 2) {
        return '建国記念の日' if $d == 11 && $y >= 1967;
        return '天皇誕生日' if $d == 23 && $y >= 2020;
        return '大喪の礼' if $y == 1989 && $d == 24;
    } elsif ($mo == 3) {
        return '春分の日' if $d == _vernal_equinox($y);
    } elsif ($mo == 4) {
        return $y <= 1988 ? '天皇誕生日' : ($y <= 2006 ? 'みどりの日' : '昭和の日') if $d == 29;
        return '結婚の儀' if $y == 1959 && $d == 10;
    } elsif ($mo == 5) {
        return '憲法記念日' if $d == 3;
        return 'みどりの日' if $d == 4 && $y >= 2007;
        return 'こどもの日' if $d == 5;
        return '休日（祝日扱い）' if $y == 2019 && $d == 1;
    } elsif ($mo == 6) {
        return '結婚の儀' if $y == 1993 && $d == 9;
    } elsif ($mo == 7) {
        if ($y == 2020) { return $d == 23 ? '海の日' : $d == 24 ? 'スポーツの日' : undef }
        if ($y == 2021) { return $d == 22 ? '海の日' : $d == 23 ? 'スポーツの日' : undef }
        return '海の日' if $y >= 1996 && $y <= 2002 && $d == 20;
        return '海の日' if $y >= 2003 && $d == _nth_monday($y, 7, 3);
    } elsif ($mo == 8) {
        if ($y == 2020) { return $d == 10 ? '山の日' : undef }
        if ($y == 2021) { return $d == 8 ? '山の日' : undef }
        return '山の日' if $y >= 2016 && $d == 11;
    } elsif ($mo == 9) {
        return '秋分の日' if $d == _autumnal_equinox($y);
        return '敬老の日' if $y >= 1966 && $y <= 2002 && $d == 15;
        return '敬老の日' if $y >= 2003 && $d == _nth_monday($y, 9, 3);
    } elsif ($mo == 10) {
        return undef if $y == 2020 || $y == 2021;    # 五輪の年は 7 月へ移動
        return '体育の日' if $y >= 1966 && $y <= 1999 && $d == 10;
        if ($y >= 2000 && $d == _nth_monday($y, 10, 2)) {
            return $y <= 2018 ? '体育の日' : $y == 2019 ? '体育の日（スポーツの日）' : 'スポーツの日';
        }
        return '休日（祝日扱い）' if $y == 2019 && $d == 22;
    } elsif ($mo == 11) {
        return '文化の日' if $d == 3;
        return '勤労感謝の日' if $d == 23;
        return '即位礼正殿の儀' if $y == 1990 && $d == 12;
    } elsif ($mo == 12) {
        return '天皇誕生日' if $d == 23 && $y >= 1989 && $y <= 2018;
    }
    return undef;
}

# 祝日の名前（日数から。範囲チェックは呼び出し側）
sub holiday_name_of_days {
    my ($n) = @_;
    my $name = _national($n);
    return $name if defined $name;
    # 振替休日
    if ($n >= $LAW_2007 + 1) {
        for (my $k = $n - 1; defined _national($k); $k--) {
            return '休日' if _weekday($k) == 0 && $k >= $LAW_2007;
        }
    }
    my $prev = $n - 1;
    if ($prev >= $FURIKAE_START && $prev < $LAW_2007 && _weekday($prev) == 0 && defined _national($prev)) {
        return '休日';
    }
    # 国民の休日
    if ($n >= $KOKUMIN_START && defined _national($prev) && defined _national($n + 1)) {
        return '休日' if $n >= $LAW_2007 || _weekday($n) != 0;
    }
    return undef;
}

=head2 holiday_name($date)

祝日・休日の名称。祝日でなければ undef。名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。
対応範囲は 1955-01-01〜2099-12-31 で、範囲外は RANGE。
内閣府が公表済みの年は全日照合済み、それより先は現行法と春分・秋分の近似式による予測。

=head2 is_holiday($date)

祝日・休日なら 1、そうでなければ 0。範囲外は RANGE。

=cut

sub holiday_name {
    my $n = _to_days($_[0]);
    my ($y) = _civil_from_days($n);
    _range('祝日は ' . MIN_YEAR_HOLIDAYS . '〜' . MAX_YEAR_HOLIDAYS . ' 年だけ扱えます', HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE)
        if $y < MIN_YEAR_HOLIDAYS || $y > MAX_YEAR_HOLIDAYS;
    return holiday_name_of_days($n);
}

sub is_holiday { return defined holiday_name($_[0]) ? 1 : 0 }

# ---- 年齢・学年 ---------------------------------------------------------------

=head2 age($birth, $on)

基準日 C<$on> 時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
基準日が生年月日より前なら INVALID。

=cut

sub age {
    my ($birth, $on) = @_;
    my $b = _to_days($birth);
    my $o = _to_days($on);
    _invalid('基準日が生年月日より前です', HikariKit::Dates::ErrorCodes::BASE_BEFORE_BIRTH) if $o < $b;
    my ($by, $bm, $bd) = _civil_from_days($b);
    my ($oy, $om, $od) = _civil_from_days($o);
    my $age = $oy - $by;
    $age-- if $om * 100 + $od < $bm * 100 + $bd;
    return $age;
}

=head2 school_entry_year($birth)

小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる。

=cut

sub school_entry_year {
    my ($by, $bm, $bd) = _civil_from_days(_to_days($_[0]));
    return $bm * 100 + $bd <= 401 ? $by + 6 : $by + 7;
}

=head2 adjust_of_code($code)

寄せ方の番号（0〜4）を検査して返す（不正なら INVALID）。

=cut

sub adjust_of_code {
    my ($c) = @_;
    _invalid("寄せ方の番号が不正です: " . ($c // 'undef'), HikariKit::ComErrorCodes::BAD_ENUM) unless defined $c && $c =~ /\A[0-4]\z/;
    return $c + 0;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Dates',
    age => [HikariKit::Dates::ErrorCodes::LOOK_AGES_AGE, HikariKit::Dates::ErrorCodes::LOOK_AGES_AGE_T],
    holiday_name => [HikariKit::Dates::ErrorCodes::LOOK_HOLIDAYS_NAME_OF, HikariKit::Dates::ErrorCodes::LOOK_HOLIDAYS_NAME_OF_T],
    is_holiday => [HikariKit::Dates::ErrorCodes::LOOK_HOLIDAYS_IS_HOLIDAY, HikariKit::Dates::ErrorCodes::LOOK_HOLIDAYS_IS_HOLIDAY_T],
    school_entry_year => [HikariKit::Dates::ErrorCodes::LOOK_AGES_SCHOOL_ENTRY_YEAR, HikariKit::Dates::ErrorCodes::LOOK_AGES_SCHOOL_ENTRY_YEAR_T],
    wareki_format => [HikariKit::Dates::ErrorCodes::LOOK_WAREKI_FORMAT, HikariKit::Dates::ErrorCodes::LOOK_WAREKI_FORMAT_T, sub { ($_[0], defined $_[1] ? {kanji => 0, kanji_num => 1, alpha => 2, alpha_pad => 3}->{$_[1]} : 0) }],
    wareki_parse => [HikariKit::Dates::ErrorCodes::LOOK_WAREKI_PARSE, HikariKit::Dates::ErrorCodes::LOOK_WAREKI_PARSE_T],
);

1;
