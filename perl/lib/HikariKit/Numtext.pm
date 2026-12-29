package HikariKit::Numtext;
# 数の書き方（拡充）: 数字のゆれを読む・漢数字を読む・固定小数・単位（千円・万円）・負の金額の書き方。
# Python 版 hikarikit/numtext の Perl 版（docs/numtext.md・docs/numtext-design.md）。途中の値は 64 ビットを超えるので、
# 大きくなりうる計算は HikariKit::Bizcore の imul・iadd・round_div（必要なら Math::BigInt）を通す。浮動小数点は使わない。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Bizcore::ErrorCodes;
use HikariKit::ComErrorCodes;
use HikariKit::Numtext::ErrorCodes;
use utf8;
use Math::BigInt;

use HikariKit::Bizcore qw(check_long_arg fullwidth_ascii_to_half invalid parse_error range_error round_div big imul iadd pow10 norm);

use constant {
    AMOUNT_LIMIT   => 1_000_000_000_000_000,
    FIXED_LIMIT    => 1_000_000_000_000_000_000,
    TEXT_MAX       => 100,
    RUN_INT_MAX    => 18,
    RUN_FRAC_AMOUNT => 6,
    RUN_FRAC_FIXED => 18,
    KANJI_MAX      => 60,
    KANJI_VALUE_LIMIT => 10_000_000_000_000_000,
};

my $SPACES = " \x{3000}";

sub _check_mode {
    invalid(undef, '端数処理の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) if $_[0] < 0 || $_[0] > 3;
}

sub _check_enum { invalid(undef, '番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) if $_[0] < 0 || $_[0] >= $_[1] }

sub _to_half {
    my ($s) = @_;
    $s = fullwidth_ascii_to_half($s);
    $s =~ s/\x{2212}/-/g;
    $s =~ s/\x{FFE5}/\x{A5}/g;
    return $s;
}

# 前後の SPACES を取る（正規表現は使わず 1 文字ずつ見る）
sub _strip { my ($s) = @_; return _rstrip(_lstrip($s)) }
sub _lstrip { my ($s) = @_; my $i = 0; my $n = length $s; $i++ while $i < $n && index($SPACES, substr($s, $i, 1)) >= 0; return substr($s, $i) }
sub _rstrip { my ($s) = @_; my $n = length $s; $n-- while $n > 0 && index($SPACES, substr($s, $n - 1, 1)) >= 0; return substr($s, 0, $n) }

sub _strip_wrappers {
    my ($text) = @_;
    parse_error('文字列が長すぎます', undef, HikariKit::Numtext::ErrorCodes::TEXT_TOO_LONG) if length($text) > TEXT_MAX;
    my $t = _strip(_to_half($text));
    my @signs;
    if (length($t) >= 2 && substr($t, 0, 1) eq '(' && substr($t, -1) eq ')') {
        push @signs, '(';
        $t = _strip(substr($t, 1, length($t) - 2));
    }
    my $is_sign = sub { return $_[0] ne '' && index('-+▲△', substr($_[0], 0, 1)) >= 0 };
    if ($is_sign->($t)) { push @signs, substr($t, 0, 1); $t = _lstrip(substr($t, 1)) }
    my $cur = 0;
    if (substr($t, 0, 1) eq "\x{A5}") { $cur = 1; $t = _lstrip(substr($t, 1)) }
    if ($is_sign->($t)) { push @signs, substr($t, 0, 1); $t = _lstrip(substr($t, 1)) }
    if (substr($t, -1) eq '円') {
        parse_error('¥ と 円 が両方あります', undef, HikariKit::Numtext::ErrorCodes::CURRENCY_MARK_CONFLICT) if $cur;
        $t = _rstrip(substr($t, 0, length($t) - 1));
    }
    parse_error('符号が 2 つあります', undef, HikariKit::Numtext::ErrorCodes::TOO_MANY_SIGNS) if @signs > 1;
    my $neg = (@signs && ($signs[0] eq '(' || $signs[0] eq '-' || $signs[0] eq '▲' || $signs[0] eq '△')) ? 1 : 0;
    return ($t, $neg);
}

# 数字の並び（桁区切り・小数点あり）→ (整数部と小数部をつなげた整数, 小数部の桁数)。桁数の上限超過は $flags に記録（あとで RANGE）
sub _num_value {
    my ($text, $frac_max, $flags) = @_;
    (my $s = $text) =~ tr/,//d;
    my ($ip, $fp) = split /\./, $s, 2;
    $fp = '' unless defined $fp;
    if (length($ip) > RUN_INT_MAX || length($fp) > $frac_max) {
        $$flags = 1;
        return (0, 0);
    }
    my $digits = $ip . $fp;
    return (length($digits) <= 18 ? 0 + $digits : Math::BigInt->new($digits), length $fp);
}

my $NUM_RE = qr/(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)?/;
my %SMALL = ('千' => 3, '百' => 2, '十' => 1);
my %BIG = ('兆' => 3, '億' => 2, '万' => 1);
use constant K => 1_000_000;

sub parse_fixed {
    my ($text, $scale, $rounding) = @_;
    _check_mode($rounding);
    invalid(undef, '小数点以下の桁数が 0〜9 の外です', HikariKit::Bizcore::ErrorCodes::BAD_DIGITS) if $scale < 0 || $scale > 9;
    my ($body, $neg) = _strip_wrappers($text);
    parse_error('数字として読めません', undef, HikariKit::Numtext::ErrorCodes::NOT_A_NUMBER) unless $body =~ /\A($NUM_RE)\z/;
    my $flags = 0;
    my ($u, $f) = _num_value($body, RUN_FRAC_FIXED, \$flags);
    range_error('桁数が多すぎます', HikariKit::Numtext::ErrorCodes::TOO_MANY_DIGITS) if $flags;
    my $v = round_div(imul($u, pow10($scale)), pow10($f), $rounding);
    range_error('範囲の外です', HikariKit::Numtext::ErrorCodes::VALUE_OUT_OF_RANGE) if $v >= FIXED_LIMIT;
    return $neg ? -$v : $v;
}

sub parse_amount {
    my ($text, $rounding) = @_;
    _check_mode($rounding);
    my ($body, $neg) = _strip_wrappers($text);
    parse_error('数字がありません', undef, HikariKit::Numtext::ErrorCodes::NOT_A_NUMBER) if $body eq '';
    my $flags = 0;
    my $n = length $body;
    my $num_at = sub {
        my ($pos) = @_;
        pos($body) = $pos;
        if ($body =~ /\G($NUM_RE)/gc) {
            my $m = $1;
            my $end = $pos + length $m;
            my ($u, $f) = _num_value($m, RUN_FRAC_AMOUNT, \$flags);
            return (imul($u, pow10(RUN_FRAC_AMOUNT - $f)), $end);
        }
        return (undef, $pos);
    };
    my $pos = 0;
    my $last_big = 4;
    my $total = 0;
    while (1) {
        my ($sec, $last_small, $any_term) = (0, 4, 0);
        while (1) {
            my $num;
            ($num, $pos) = $num_at->($pos);
            my $c = $pos < $n ? substr($body, $pos, 1) : '';
            if ($c ne '' && exists $SMALL{$c}) {
                my $o = $SMALL{$c};
                parse_error('単位の順序が不正です', undef, HikariKit::Numtext::ErrorCodes::BAD_UNIT_ORDER) if $o >= $last_small;
                $sec = iadd($sec, imul(defined $num ? $num : K, pow10($o)));
                $last_small = $o;
                $pos++;
                $any_term = 1;
                next;
            }
            if (defined $num) {
                $sec = iadd($sec, $num);
                $any_term = 1;
            }
            last;
        }
        parse_error('数字がありません', undef, HikariKit::Numtext::ErrorCodes::NOT_A_NUMBER) unless $any_term;
        my $c = $pos < $n ? substr($body, $pos, 1) : '';
        if ($c ne '' && exists $BIG{$c}) {
            my $o = $BIG{$c};
            parse_error('単位の順序が不正です', undef, HikariKit::Numtext::ErrorCodes::BAD_UNIT_ORDER) if $o >= $last_big;
            $total = iadd($total, imul($sec, pow10(4 * $o)));
            $last_big = $o;
            $pos++;
            last if $pos == $n;
            next;
        }
        $total = iadd($total, $sec);
        parse_error('読めない文字があります', undef, HikariKit::Numtext::ErrorCodes::NOT_A_NUMBER) if $pos != $n;
        last;
    }
    range_error('桁数が多すぎます', HikariKit::Numtext::ErrorCodes::TOO_MANY_DIGITS) if $flags;
    my $v = round_div($total, K, $rounding);
    range_error('範囲の外です', HikariKit::Numtext::ErrorCodes::VALUE_OUT_OF_RANGE) if $v >= AMOUNT_LIMIT;
    return $neg ? -$v : $v;
}

# ---- 漢数字・大字の読み取り

my %KD = ('〇' => 0, '一' => 1, '二' => 2, '三' => 3, '四' => 4, '五' => 5, '六' => 6, '七' => 7, '八' => 8, '九' => 9, '壱' => 1, '弐' => 2, '参' => 3);
my %KS = ('十' => 1, '拾' => 1, '百' => 2, '千' => 3);
my %KB = ('万' => 1, '億' => 2, '兆' => 3);

sub kanji_parse {
    my ($text) = @_;
    parse_error('文字列が長すぎます', undef, HikariKit::Numtext::ErrorCodes::TEXT_TOO_LONG) if length($text) > KANJI_MAX;
    my $t = $text;
    $t = substr($t, 1) if substr($t, 0, 1) eq '金';
    if (length($t) >= 2 && substr($t, -2) eq '円也') { $t = substr($t, 0, length($t) - 2) }
    elsif (substr($t, -1) eq '円') { $t = substr($t, 0, length($t) - 1) }
    parse_error('数字がありません', undef, HikariKit::Numtext::ErrorCodes::NOT_A_NUMBER) if $t eq '';
    return 0 if $t eq '零';
    my @c = split //, $t;
    my $allk = 1;
    for my $ch (@c) { if (!exists $KD{$ch}) { $allk = 0; last } }
    if ($allk) {
        range_error('桁数が多すぎます', HikariKit::Numtext::ErrorCodes::TOO_MANY_DIGITS) if @c > 16;
        my $v = 0;
        $v = $v * 10 + $KD{$_} for @c;
        return $v;
    }
    my ($pos, $n) = (0, scalar @c);
    my ($last_big, $total) = (4, 0);
    while (1) {
        my ($sec, $last_small, $any_term) = (0, 4, 0);
        while (1) {
            my $d;
            if ($pos < $n && exists $KD{ $c[$pos] } && $c[$pos] ne '〇') { $d = $KD{ $c[$pos] }; $pos++ }
            if ($pos < $n && exists $KS{ $c[$pos] }) {
                my $o = $KS{ $c[$pos] };
                parse_error('単位の順序が不正です', undef, HikariKit::Numtext::ErrorCodes::BAD_UNIT_ORDER) if $o >= $last_small;
                $sec += (defined $d ? $d : 1) * 10**$o;
                $last_small = $o;
                $pos++;
                $any_term = 1;
                next;
            }
            if (defined $d) { $sec += $d; $any_term = 1 }
            last;
        }
        parse_error('数字がありません', undef, HikariKit::Numtext::ErrorCodes::NOT_A_NUMBER) unless $any_term;
        if ($pos < $n && exists $KB{ $c[$pos] }) {
            my $o = $KB{ $c[$pos] };
            parse_error('単位の順序が不正です', undef, HikariKit::Numtext::ErrorCodes::BAD_UNIT_ORDER) if $o >= $last_big;
            $total += $sec * pow10(4 * $o);
            $last_big = $o;
            $pos++;
            last if $pos == $n;
            next;
        }
        $total += $sec;
        parse_error('読めない文字があります', undef, HikariKit::Numtext::ErrorCodes::NOT_A_NUMBER) if $pos != $n;
        last;
    }
    return $total;
}

sub kanji_to_positional {
    my ($number) = @_;
    check_long_arg($number);
    range_error('範囲の外です', HikariKit::Numtext::ErrorCodes::VALUE_OUT_OF_RANGE) if $number < 0 || $number >= KANJI_VALUE_LIMIT;
    my @k = split //, '〇一二三四五六七八九';
    return join '', map { $k[$_] } split //, "$number";
}

# ---- 書き出し

my @UNIT_FACTOR = (1, 1000, 10000, 1_000_000, 10_000_000, 100_000_000);

# 数字の文字列（0 以上）に 3 桁区切りのコンマを入れる
sub _commas {
    my ($d) = @_;
    $d =~ s/\A0+(?=[0-9])//;
    1 while $d =~ s/\A([0-9]+)([0-9]{3})/$1,$2/;
    return $d;
}

sub format_fixed {
    my ($value, $scale, $with_comma) = @_;
    check_long_arg($value);
    invalid(undef, '小数点以下の桁数が 0〜18 の外です', HikariKit::Numtext::ErrorCodes::SCALE_OUT_OF_RANGE) if $scale < 0 || $scale > 18;
    my $neg = $value < 0;
    my $s = substr("$value", $neg ? 1 : 0);
    $s = ('0' x ($scale + 1 - length $s)) . $s if length($s) < $scale + 1;
    my ($ip, $fp) = $scale ? (substr($s, 0, length($s) - $scale), substr($s, -$scale)) : ($s, '');
    $ip = _commas($ip) if $with_comma;
    return ($neg ? '-' : '') . $ip . ($scale ? ".$fp" : '');
}

sub format_negative {
    my ($amount, $style) = @_;
    _check_enum($style, 4);
    check_long_arg($amount);
    my $s = _commas(substr("$amount", $amount < 0 ? 1 : 0));
    return $s if $amount >= 0;
    return ("-$s", "▲$s", "△$s", "($s)")[$style];
}

sub format_man_oku {
    my ($amount, $style) = @_;
    _check_enum($style, 2);
    check_long_arg($amount);
    my $a = abs($amount);
    range_error('範囲の外です', HikariKit::Numtext::ErrorCodes::VALUE_OUT_OF_RANGE) if $a >= KANJI_VALUE_LIMIT;
    my @parts;
    {
        use integer;    # 浮動小数点の割り算にしない（a は 0 以上 1 京未満）
        @parts = ([ $a / 1_000_000_000_000, '兆' ], [ $a / 100_000_000 % 10000, '億' ], [ $a / 10000 % 10000, '万' ], [ $a % 10000, '' ]);
    }
    my $s = join '', map { _commas("$_->[0]") . $_->[1] } grep { $_->[0] } @parts;
    $s = '0' if $s eq '';
    $s .= '円' if $style == 1;
    return ($amount < 0 ? '-' : '') . $s;
}

sub format_to_unit {
    my ($amount, $unit, $scale, $rounding) = @_;
    _check_enum($unit, 6);
    _check_mode($rounding);
    check_long_arg($amount);
    invalid(undef, '小数点以下の桁数が 0〜9 の外です', HikariKit::Bizcore::ErrorCodes::BAD_DIGITS) if $scale < 0 || $scale > 9;
    range_error('金額が範囲の外です', HikariKit::Numtext::ErrorCodes::VALUE_OUT_OF_RANGE) if abs($amount) >= AMOUNT_LIMIT;
    my $v = round_div(imul($amount, pow10($scale)), $UNIT_FACTOR[$unit], $rounding);
    range_error('結果が範囲の外です', HikariKit::Numtext::ErrorCodes::VALUE_OUT_OF_RANGE) if abs($v) >= FIXED_LIMIT;
    return $v;
}

sub format_from_unit {
    my ($value, $scale, $unit, $rounding) = @_;
    _check_enum($unit, 6);
    _check_mode($rounding);
    check_long_arg($value);
    invalid(undef, '小数点以下の桁数が 0〜9 の外です', HikariKit::Bizcore::ErrorCodes::BAD_DIGITS) if $scale < 0 || $scale > 9;
    range_error('値が範囲の外です', HikariKit::Numtext::ErrorCodes::VALUE_OUT_OF_RANGE) if abs($value) >= FIXED_LIMIT;
    my $v = round_div(imul($value, $UNIT_FACTOR[$unit]), pow10($scale), $rounding);
    range_error('結果が範囲の外です', HikariKit::Numtext::ErrorCodes::VALUE_OUT_OF_RANGE) if abs($v) >= AMOUNT_LIMIT;
    return $v;
}

sub fixed_rescale {
    my ($value, $from, $to, $rounding) = @_;
    _check_mode($rounding);
    check_long_arg($value);
    invalid(undef, '小数点以下の桁数が 0〜18 の外です', HikariKit::Numtext::ErrorCodes::SCALE_OUT_OF_RANGE) if $from < 0 || $from > 18 || $to < 0 || $to > 18;
    range_error('値が範囲の外です', HikariKit::Numtext::ErrorCodes::VALUE_OUT_OF_RANGE) if abs($value) >= FIXED_LIMIT;
    my $v = $to >= $from ? imul($value, pow10($to - $from)) : round_div($value, pow10($from - $to), $rounding);
    range_error('結果が範囲の外です', HikariKit::Numtext::ErrorCodes::VALUE_OUT_OF_RANGE) if abs($v) >= FIXED_LIMIT;
    return $v;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Numtext',
    fixed_rescale => [HikariKit::Numtext::ErrorCodes::LOOK_FIXED_RESCALE, HikariKit::Numtext::ErrorCodes::LOOK_FIXED_RESCALE_T],
    format_fixed => [HikariKit::Numtext::ErrorCodes::LOOK_FORMAT_FIXED, HikariKit::Numtext::ErrorCodes::LOOK_FORMAT_FIXED_T],
    format_from_unit => [HikariKit::Numtext::ErrorCodes::LOOK_FORMAT_FROM_UNIT, HikariKit::Numtext::ErrorCodes::LOOK_FORMAT_FROM_UNIT_T],
    format_man_oku => [HikariKit::Numtext::ErrorCodes::LOOK_FORMAT_MAN_OKU, HikariKit::Numtext::ErrorCodes::LOOK_FORMAT_MAN_OKU_T],
    format_negative => [HikariKit::Numtext::ErrorCodes::LOOK_FORMAT_NEGATIVE, HikariKit::Numtext::ErrorCodes::LOOK_FORMAT_NEGATIVE_T],
    format_to_unit => [HikariKit::Numtext::ErrorCodes::LOOK_FORMAT_TO_UNIT, HikariKit::Numtext::ErrorCodes::LOOK_FORMAT_TO_UNIT_T],
    kanji_parse => [HikariKit::Numtext::ErrorCodes::LOOK_KANJI_PARSE, HikariKit::Numtext::ErrorCodes::LOOK_KANJI_PARSE_T],
    kanji_to_positional => [HikariKit::Numtext::ErrorCodes::LOOK_KANJI_TO_POSITIONAL, HikariKit::Numtext::ErrorCodes::LOOK_KANJI_TO_POSITIONAL_T],
    parse_amount => [HikariKit::Numtext::ErrorCodes::LOOK_PARSE_AMOUNT, HikariKit::Numtext::ErrorCodes::LOOK_PARSE_AMOUNT_T],
    parse_fixed => [HikariKit::Numtext::ErrorCodes::LOOK_PARSE_FIXED, HikariKit::Numtext::ErrorCodes::LOOK_PARSE_FIXED_T],
);

1;
