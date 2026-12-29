package HikariKit::DatesText;
# 日付の読み書き：いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。
# 日付の計算モジュール（HikariKit::DatesCalc）に依存する。仕様は docs/dates-ext.md。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Dates::ErrorCodes;
use HikariKit::DatesCalc::ErrorCodes;
use HikariKit::DatesText::ErrorCodes;
use utf8;

use HikariKit::Error;
use HikariKit::DatesCalc::Core qw(
    @ERAS $WAREKI_MIN_ORD $WAREKI_MAX_ORD $WD_KANJI @WD_EN3 @WD_EN
    range_error invalid parse_error dim to_ord from_ord iso_wd ord_of date_of isdig parse_ym fmt_ym era_parts
);

our $VERSION = '0.1.0';

=head1 NAME

HikariKit::DatesText - 日付の読み書き（和暦・漢数字・曜日つきの日付を読む／Excel の書式で書く）

=head1 SYNOPSIS

    use utf8;
    use HikariKit::DatesText;
    print HikariKit::DatesText::parse_date('令和8年1月5日（月）');                 # 2026-01-05
    print HikariKit::DatesText::format_date('2026-12-10', 'ggge年m月d日(aaa)');    # 令和8年12月10日(木)
    print HikariKit::DatesText::format_range('2026-04-01', '2026-04-30', 1);      # 2026年4月1日〜30日
    print HikariKit::DatesText::parse_year_month('令和8年12月');                   # 2026-12
    print HikariKit::DatesText::format_year_month('2026-12', 2);                  # R8.12

=head1 関数

C<parse_date($text)>・C<format_date($date, $pattern)>・C<format_range($from, $to, $style)>・C<parse_year_month($text)>・
C<format_year_month($ym, $style)>。日付は C<'YYYY-MM-DD'>（か C<[年, 月, 日]>）で受け、C<'YYYY-MM-DD'> で返す。
format_range の書式: 0 西暦・1 西暦で省く・2 和暦・3 和暦で省く。format_year_month の書式: 0 2026年12月・1 令和8年12月・2 R8.12・3 R08.12。
読み取りの誤りは、読めない形が PARSE、形は読めるが存在しない日・元号の期間外・曜日の食い違いが INVALID、
範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が RANGE。例外は C<HikariKit::Error>。

=cut

use constant {
    RANGE_SEIREKI => 0, RANGE_SEIREKI_SHORT => 1, RANGE_WAREKI => 2, RANGE_WAREKI_SHORT => 3,
    YM_SEIREKI => 0, YM_WAREKI => 1, YM_ABBR => 2, YM_ABBR_ZERO => 3,
};

my $WS = '[ \t\r\n\x{3000}]';
my $KPOS = '〇一二三四五六七八九';
my $KDIGIT = '一二三四五六七八九';
my $KALL = $KPOS . '十百千';
# 長い記号から先に読む（yyyy・dddd・ggg・aaaa を短い記号 2 つにしない）
my @TOKENS = qw(yyyy dddd aaaa ddd ggg aaa yy mm dd gg ee m d g e E);

# 全角の記号・英数（U+FF01〜U+FF5E）を半角にする。
sub _norm {
    my ($t) = @_;
    $t =~ s/([\x{FF01}-\x{FF5E}])/chr(ord($1) - 0xFEE0)/ge;
    return $t;
}

sub _is_ws { return $_[0] =~ /\A$WS\z/ ? 1 : 0 }

sub _strip_ws {
    my ($s) = @_;
    $s =~ s/\A$WS+//;
    $s =~ s/$WS+\z//;
    return $s;
}

# s の i 文字目から str で始まるか
sub _at {
    my ($s, $i, $str) = @_;
    return 0 if $i > length($s);
    return substr($s, $i, length($str)) eq $str ? 1 : 0;
}

sub _is_num_char {
    my ($c) = @_;
    return 1 if $c ge '0' && $c le '9';
    return index($KALL, $c) >= 0 ? 1 : 0;    # 空の文字列は含まれる扱い（手本と同じ）
}

# 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば undef
sub _weekday_token {
    my ($tok) = @_;
    return index($WD_KANJI, $tok) + 1 if length($tok) == 1 && index($WD_KANJI, $tok) >= 0;
    if (length($tok) == 3 && index($WD_KANJI, substr($tok, 0, 1)) >= 0 && substr($tok, 1) eq '曜日') {
        return index($WD_KANJI, substr($tok, 0, 1)) + 1;
    }
    (my $low = $tok) =~ tr/A-Z/a-z/;
    for my $i (0 .. 6) {
        return $i + 1 if $low eq lc($WD_EN3[$i]) || $low eq lc($WD_EN[$i]);
    }
    return undef;
}

# 語と語の間の空白（半角・全角・複数・タブ）を取り除く。数字の途中（`20 26`）に空白があれば PARSE。
sub _squeeze_ws {
    my ($s) = @_;
    my $len = length $s;
    my $out = '';
    for (my $i = 0; $i < $len; $i++) {
        my $c = substr($s, $i, 1);
        if (_is_ws($c)) {
            if ($i > 0 && $i < $len - 1) {
                my $pa = substr($s, $i - 1, 1);
                my $j = $i + 1;
                $j++ while $j < $len && _is_ws(substr($s, $j, 1));
                my $pb = $j < $len ? substr($s, $j, 1) : '';
                parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) if _is_num_char($pa) && _is_num_char($pb);
            }
            next;
        }
        $out .= $c;
    }
    return $out;
}

# 末尾の曜日を取り除く。(残り, ISO の曜日 or undef)。決め: `(月)` `(月曜日)` `(Mon)` `(Monday)` のかっこつきと、
# かっこなしの `月曜日` だけ。日付と曜日の間の空白は可。大文字小文字は区別しない（英語）。
sub _strip_weekday {
    my ($s) = @_;
    if ($s =~ /\)\z/) {
        my $i = rindex($s, '(');
        if ($i >= 0) {
            my $w = _weekday_token(substr($s, $i + 1, length($s) - $i - 2));
            return (_strip_ws(substr($s, 0, $i)), $w) if defined $w;
        }
    }
    if (length($s) >= 3 && $s =~ /曜日\z/ && index($WD_KANJI, substr($s, -3, 1)) >= 0) {
        return (_strip_ws(substr($s, 0, length($s) - 3)), index($WD_KANJI, substr($s, -3, 1)) + 1);
    }
    return ($s, undef);
}

# 漢数字の並びの値。[値, 形の種類, 形] 形は pos の文字数か place の千があるか。読めなければ undef。
# 位取り（二千二十六・十二）と、〇 の並べ書き（二〇二六・一二）の両方。両方の混在は読めない。
sub _kanji_value {
    my ($tok) = @_;
    my $len = length $tok;
    if ($tok =~ /\A[$KPOS]+\z/) {
        my $v = 0;
        $v = $v * 10 + index($KPOS, substr($tok, $_, 1)) for 0 .. $len - 1;
        return [$v, 'pos', $len];
    }
    my ($pos, $total, $has_sen) = (0, 0, 0);
    for my $u (['千', 1000], ['百', 100], ['十', 10]) {
        my ($unit, $mult) = @$u;
        if ($pos + 1 < $len && index($KDIGIT, substr($tok, $pos, 1)) >= 0 && substr($tok, $pos + 1, 1) eq $unit) {
            $total += index($KPOS, substr($tok, $pos, 1)) * $mult;
            $pos += 2;
            $has_sen = 1 if $unit eq '千';
        } elsif ($pos < $len && substr($tok, $pos, 1) eq $unit) {
            $total += $mult;
            $pos += 1;
            $has_sen = 1 if $unit eq '千';
        }
    }
    if ($pos < $len && index($KDIGIT, substr($tok, $pos, 1)) >= 0) {
        $total += index($KPOS, substr($tok, $pos, 1));
        $pos += 1;
    }
    return undef if $pos != $len;
    return [$total, 'place', $has_sen];
}

# 数を読む。[種類 'a'|'k', 値, 形, 次の位置] か undef（数でなければ）。漢数字の文法違反は PARSE。
sub _read_num {
    my ($s, $i) = @_;
    my $len = length $s;
    return undef if $i >= $len;
    my $c = substr($s, $i, 1);
    if ($c ge '0' && $c le '9') {
        my $j = $i;
        $j++ while $j < $len && substr($s, $j, 1) ge '0' && substr($s, $j, 1) le '9';
        return ['a', substr($s, $i, $j - $i) + 0, $j - $i, $j];
    }
    if (index($KALL, $c) >= 0) {
        my $j = $i;
        $j++ while $j < $len && index($KALL, substr($s, $j, 1)) >= 0;
        my $r = _kanji_value(substr($s, $i, $j - $i));
        parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) unless defined $r;
        return ['k', $r->[0], [$r->[1], $r->[2]], $j];
    }
    return undef;
}

# 元号の書き出し。(元号, 読んだ長さ) か (undef, 0)
sub _read_era_prefix {
    my ($s) = @_;
    for my $e (@ERAS) { return ($e, 2) if _at($s, 0, $e->[0]) }
    for my $e (@ERAS) { return ($e, 1) if _at($s, 0, $e->[2]) }
    if ($s =~ /\A[A-Za-z]/) {
        my $u = uc substr($s, 0, 1);
        for my $e (@ERAS) { return ($e, 1) if $u eq $e->[1] }
    }
    return (undef, 0);
}

# 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り（2 桁・3 桁の年はあいまい → PARSE）
sub _greg_year_ok {
    my ($tok) = @_;
    my ($kind, undef, $form) = @$tok;
    return $form == 4 ? 1 : 0 if $kind eq 'a';
    return (($form->[0] eq 'pos' && $form->[1] == 4) || ($form->[0] eq 'place' && $form->[1])) ? 1 : 0;
}

# 日付（年月日）か年月の書き方を読む。意味の検査はしない。(元号 or undef, 年 or 元年を 1, 月, 日 or undef)
sub _scan {
    my ($s, $with_day) = @_;
    return (undef, substr($s, 0, 4) + 0, substr($s, 4, 2) + 0, substr($s, 6, 2) + 0) if $with_day && length($s) == 8 && isdig($s);
    return (undef, substr($s, 0, 4) + 0, substr($s, 4, 2) + 0, undef) if !$with_day && length($s) == 6 && isdig($s);
    my ($era, $i) = _read_era_prefix($s);
    my $gan = 0;
    my ($yv, $ykind, $t);
    if (defined $era) {
        if (_at($s, $i, '元')) {
            $gan = 1;
            $yv = 1;
            $ykind = 'g';
            $i += 1;
        } else {
            $t = _read_num($s, $i);
            parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) unless defined $t;
            parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) if $t->[0] eq 'a' && $t->[2] > 3;
            ($ykind, $yv, $i) = ($t->[0], $t->[1], $t->[3]);
        }
    } else {
        $t = _read_num($s, $i);
        parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) if !defined $t || !_greg_year_ok($t);
        ($ykind, $yv, $i) = ($t->[0], $t->[1], $t->[3]);
    }
    parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) if $i >= length($s);
    my $sep = substr($s, $i, 1);
    my $marker;
    if ($sep eq '年') {
        $marker = 1;
    } elsif (index('./-', $sep) >= 0 && !$gan && $ykind eq 'a') {
        $marker = 0;    # 記号の区切りは半角の数だけ
    } else {
        parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE);
    }
    $i += 1;
    $t = _read_num($s, $i);
    parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) if !defined $t || ($t->[0] eq 'a' && $t->[2] > 2) || (!$marker && $t->[0] ne 'a');
    my $mv = $t->[1];
    $i = $t->[3];
    my $dv;
    if ($marker) {
        parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) unless _at($s, $i, '月');
        $i += 1;
        if ($with_day) {
            $t = _read_num($s, $i);
            parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) if !defined $t || ($t->[0] eq 'a' && $t->[2] > 2);
            ($dv, $i) = ($t->[1], $t->[3]);
            parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) unless _at($s, $i, '日');
            $i += 1;
        }
    } elsif ($with_day) {
        parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) unless _at($s, $i, $sep);
        $t = _read_num($s, $i + 1);
        parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) if !defined $t || $t->[0] ne 'a' || $t->[2] > 2;
        ($dv, $i) = ($t->[1], $t->[3]);
    }
    parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) if $i != length($s);
    return ($era, $yv, $mv, $dv);
}

sub _resolve_date {
    my ($era, $yv, $m, $d) = @_;
    if (!defined $era) {
        invalid(undef, HikariKit::ComErrorCodes::NO_SUCH_DATE) if $m < 1 || $m > 12 || $d < 1 || $d > dim($yv, $m);
        range_error(undef, HikariKit::Dates::ErrorCodes::YEAR_OUT_OF_RANGE) if $yv < 1 || $yv > 9999;
        return to_ord($yv, $m, $d);
    }
    invalid(undef, HikariKit::Dates::ErrorCodes::BAD_ERA_YEAR) if $yv < 1;
    my $gy = (from_ord($era->[3]))[0] + $yv - 1;
    invalid(undef, HikariKit::ComErrorCodes::NO_SUCH_DATE) if $m < 1 || $m > 12 || $d < 1 || $d > dim($gy, $m);
    my $n = to_ord($gy, $m, $d);
    range_error(undef, HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if $n < $WAREKI_MIN_ORD;
    invalid(undef, HikariKit::Dates::ErrorCodes::OUTSIDE_ERA) if $n < $era->[3] || (defined $era->[4] && $n > $era->[4]);
    range_error(undef, HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if $n > $WAREKI_MAX_ORD;
    return $n;
}

sub _parse_date_ord {
    my ($text) = @_;
    parse_error() unless defined $text && !ref $text;
    my $s = _strip_ws(_norm($text));
    my $wd;
    ($s, $wd) = _strip_weekday($s);
    parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) if $s eq '';
    $s = _squeeze_ws($s);
    my ($era, $yv, $m, $d) = _scan($s, 1);
    my $n = _resolve_date($era, $yv, $m, $d);
    invalid(undef, HikariKit::DatesText::ErrorCodes::WEEKDAY_MISMATCH) if defined $wd && iso_wd($n) != $wd;    # 曜日が日付と合わない
    return $n;
}

sub _fmt_era_year { return $_[0] == 1 ? '元' : "$_[0]" }

sub _format_date_ord {
    my ($n, $pattern) = @_;
    my ($y, $m, $d) = from_ord($n);
    my $wd = iso_wd($n) - 1;
    my $out = '';
    my $i = 0;
    # 文字列の substr・index は、全角を含むと 1 回ごとに先頭から数えて長い書式で 2 乗になるので、文字の配列で走査する
    my @p = split //, $pattern;
    my $plen = scalar @p;
    while ($i < $plen) {
        my $c = $p[$i];
        if ($c eq '"') {
            my $j = $i + 1;
            $j++ while $j < $plen && $p[$j] ne '"';
            invalid(undef, HikariKit::DatesText::ErrorCodes::UNCLOSED_QUOTE) if $j >= $plen;    # 決め: 閉じていない引用符は INVALID
            $out .= join('', @p[$i + 1 .. $j - 1]);
            $i = $j + 1;
            next;
        }
        my $tok;
        for my $t (@TOKENS) {
            my $tl = length $t;
            next if $i + $tl > $plen;
            if (join('', @p[$i .. $i + $tl - 1]) eq $t) { $tok = $t; last }
        }
        if (!defined $tok) {
            $out .= $c;
            $i += 1;
            next;
        }
        $i += length $tok;
        if ($tok eq 'yyyy') { $out .= sprintf('%04d', $y) }
        elsif ($tok eq 'yy') { $out .= sprintf('%02d', $y % 100) }
        elsif ($tok eq 'm') { $out .= $m }
        elsif ($tok eq 'mm') { $out .= sprintf('%02d', $m) }
        elsif ($tok eq 'd') { $out .= $d }
        elsif ($tok eq 'dd') { $out .= sprintf('%02d', $d) }
        elsif ($tok eq 'dddd') { $out .= $WD_EN[$wd] }
        elsif ($tok eq 'ddd') { $out .= $WD_EN3[$wd] }
        elsif ($tok eq 'aaaa') { $out .= substr($WD_KANJI, $wd, 1) . '曜日' }
        elsif ($tok eq 'aaa') { $out .= substr($WD_KANJI, $wd, 1) }
        else {
            my ($e, $ey) = era_parts($n);
            if ($tok eq 'ggg') { $out .= $e->[0] }
            elsif ($tok eq 'gg') { $out .= $e->[2] }
            elsif ($tok eq 'g') { $out .= $e->[1] }
            elsif ($tok eq 'e') { $out .= $ey }
            elsif ($tok eq 'ee') { $out .= sprintf('%02d', $ey) }
            else { $out .= _fmt_era_year($ey) }    # E
        }
    }
    return $out;
}

sub _format_range_ord {
    my ($a, $b, $style) = @_;
    invalid(undef, HikariKit::ComErrorCodes::BAD_ENUM) unless $style == 0 || $style == 1 || $style == 2 || $style == 3;
    invalid(undef, HikariKit::DatesCalc::ErrorCodes::END_BEFORE_START) if $a > $b;
    if ($style <= 1) {
        my ($ay, $am, $ad) = from_ord($a);
        my ($by, $bm, $bd) = from_ord($b);
        my $left = "${ay}年${am}月${ad}日";
        return $left if $style == 1 && $a == $b;    # 同じ日なら日付 1 つだけ
        my $right;
        if ($style == 0 || $ay != $by) { $right = "${by}年${bm}月${bd}日" }
        elsif ($am != $bm) { $right = "${bm}月${bd}日" }
        else { $right = "${bd}日" }
        return $left . '〜' . $right;
    }
    my ($ea, $eya) = era_parts($a);
    my ($eb, $eyb) = era_parts($b);
    my ($am, $ad) = (from_ord($a))[1, 2];
    my ($bm, $bd) = (from_ord($b))[1, 2];
    my $left = $ea->[0] . _fmt_era_year($eya) . "年${am}月${ad}日";
    return $left if $style == 3 && $a == $b;
    my $right;
    if ($style == 2 || $ea->[0] ne $eb->[0] || $eya != $eyb) { $right = $eb->[0] . _fmt_era_year($eyb) . "年${bm}月${bd}日" }
    elsif ($am != $bm) { $right = "${bm}月${bd}日" }
    else { $right = "${bd}日" }
    return $left . '〜' . $right;
}

# ---------------------------------------------------------------- 公開の関数

# 西暦・和暦・漢数字・曜日つきの日付を読んで 'YYYY-MM-DD' にする。
sub parse_date { return date_of(_parse_date_ord($_[0])) }

# Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く。
sub format_date {
    my ($date, $pattern) = @_;
    my $n = ord_of($date);
    invalid('書式は文字列で指定してください') unless defined $pattern && !ref $pattern;
    return _format_date_ord($n, $pattern);
}

# 期間を文字にする。from が後なら INVALID。
sub format_range {
    my ($from, $to, $style) = @_;
    return _format_range_ord(ord_of($from), ord_of($to), defined $style ? $style : 0);
}

# 年月を読んで YYYY-MM にする。
sub parse_year_month {
    my ($text) = @_;
    parse_error() unless defined $text && !ref $text;
    my $s = _squeeze_ws(_strip_ws(_norm($text)));
    $s = substr($s, 0, length($s) - 1) if length($s) > 1 && index('分度', substr($s, -1)) >= 0;    # 決め: `分` `度` はどの書き方の後ろにもつけてよい
    parse_error(undef, HikariKit::DatesText::ErrorCodes::UNREADABLE) if $s eq '';
    my ($era, $yv, $m) = _scan($s, 0);
    invalid(undef, HikariKit::DatesCalc::ErrorCodes::BAD_MONTH) if $m < 1 || $m > 12;
    if (!defined $era) {
        range_error(undef, HikariKit::Dates::ErrorCodes::YEAR_OUT_OF_RANGE) if $yv < 1 || $yv > 9999;
        return fmt_ym($yv, $m);
    }
    invalid(undef, HikariKit::Dates::ErrorCodes::BAD_ERA_YEAR) if $yv < 1;
    my $gy = (from_ord($era->[3]))[0] + $yv - 1;
    my ($first, $last) = (to_ord($gy, $m, 1), to_ord($gy, $m, dim($gy, $m)));
    range_error(undef, HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if $last < $WAREKI_MIN_ORD;
    # 平成 31 年 5 月・令和元年 4 月など、その元号の日が 1 日も無い月
    invalid(undef, HikariKit::Dates::ErrorCodes::OUTSIDE_ERA) if $last < $era->[3] || (defined $era->[4] && $first > $era->[4]);
    range_error(undef, HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if $first > $WAREKI_MAX_ORD;
    return fmt_ym($gy, $m);
}

# YYYY-MM を文字にする（元号をまたぐ月は月末の日の元号）。
sub format_year_month {
    my ($ym, $style) = @_;
    $style = 0 unless defined $style;
    my ($y, $m) = parse_ym($ym);
    return "${y}年${m}月" if $style == 0;
    invalid(undef, HikariKit::ComErrorCodes::BAD_ENUM) unless $style == 1 || $style == 2 || $style == 3;
    my $last = to_ord($y, $m, dim($y, $m));    # 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
    my ($e, $ey) = era_parts($last);
    return $e->[0] . _fmt_era_year($ey) . "年${m}月" if $style == 1;
    return $e->[1] . "$ey.$m" if $style == 2;
    return sprintf('%s%02d.%02d', $e->[1], $ey, $m);
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::DatesText',
    format_date => [HikariKit::DatesText::ErrorCodes::LOOK_TEXT_FORMAT_DATE, HikariKit::DatesText::ErrorCodes::LOOK_TEXT_FORMAT_DATE_T],
    format_range => [HikariKit::DatesText::ErrorCodes::LOOK_TEXT_FORMAT_RANGE, HikariKit::DatesText::ErrorCodes::LOOK_TEXT_FORMAT_RANGE_T],
    format_year_month => [HikariKit::DatesText::ErrorCodes::LOOK_TEXT_FORMAT_YEAR_MONTH, HikariKit::DatesText::ErrorCodes::LOOK_TEXT_FORMAT_YEAR_MONTH_T],
    parse_date => [HikariKit::DatesText::ErrorCodes::LOOK_TEXT_PARSE_DATE, HikariKit::DatesText::ErrorCodes::LOOK_TEXT_PARSE_DATE_T],
    parse_year_month => [HikariKit::DatesText::ErrorCodes::LOOK_TEXT_PARSE_YEAR_MONTH, HikariKit::DatesText::ErrorCodes::LOOK_TEXT_PARSE_YEAR_MONTH_T],
);

1;
