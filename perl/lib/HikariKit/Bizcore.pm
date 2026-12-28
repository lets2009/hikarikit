package HikariKit::Bizcore;
# 拡充の新しいモジュールが共有する部品（端数処理・muldiv・小数・spec・表・エラー）。Python 版 hikarikit/bizcore の Perl 版。
# 浮動小数点は使わない。外部ライブラリは使わない（多倍長はコアの Math::BigInt）。docs/bizcore.md・docs/porting-guide-4.md §3。
#
# Perl の整数は 64 ビットを超えると黙って浮動小数点になる。このモジュールの部品は
#   - 64 ビットに収まる値は普通の整数（IV）、
#   - 収まらない途中の値は Math::BigInt
# で扱い、答えを返すときは範囲を確かめてから普通の整数に戻す。**呼び出す側も、あふれうる計算はここの部品（または Math::BigInt）を通す**。
use strict;
use warnings;
use HikariKit::Bizcore::ErrorCodes;
use HikariKit::ComErrorCodes;
no warnings "once";
use utf8;
use Exporter 'import';
use Math::BigInt;
use HikariKit::Error;

our @EXPORT_OK = qw(
    I64 I32 invalid range_error parse_error shape_error
    big norm to_iv is_big ck check_i64 check_long_arg check_round_mode round_div muldiv isqrt
    parse_ascii_int is_ascii_digits pow10
    parse_decimal parse_decimal_parts format_decimal
    parse_spec spec_int spec_decimal
    need_columns need_count fullwidth_ascii_to_half
    ROUND_DOWN HALF_UP ROUND_UP HALF_EVEN HALF_DOWN
    fdiv fmod imul iadd isub divmod
);
our %EXPORT_TAGS = (all => [@EXPORT_OK]);

use constant I64 => 9223372036854775807;
use constant I32 => 2147483647;
use constant { ROUND_DOWN => 0, HALF_UP => 1, ROUND_UP => 2, HALF_EVEN => 3, HALF_DOWN => 4 };

my $BI64 = Math::BigInt->new('9223372036854775807');
my $BNEG64 = Math::BigInt->new('-9223372036854775807');

# ---- エラー（種類 RANGE・INVALID・PARSE・PROTOCOL と場所）

# 最後の引数 $code はエラー番号（HikariKit::<分野>::ErrorCodes の定数）。省くと番号なし。
sub range_error { HikariKit::Error->throw(kind => 'RANGE', message => ($_[0] // '範囲の外です'), error_code => $_[1]) }

sub invalid {
    my ($where, $message, $code) = @_;
    $message //= '不正な値です';
    HikariKit::Error->throw(kind => 'INVALID', message => $message . (defined $where && length $where ? "（$where）" : ''), where => $where, error_code => $code);
}

sub parse_error {
    my ($message, $where, $code) = @_;
    HikariKit::Error->throw(kind => 'PARSE', message => ($message // '読み取れません'), where => $where, error_code => $code);
}

sub shape_error { HikariKit::Error->throw(kind => 'PROTOCOL', message => ($_[0] // '表の列の数が違います')) }

# ---- 整数（普通の整数と Math::BigInt の橋渡し）

sub is_big { ref($_[0]) ? 1 : 0 }

# 値を Math::BigInt にする（すでに BigInt ならそのまま）
sub big {
    my ($x) = @_;
    return $x if ref $x;
    return Math::BigInt->new("$x");
}

# 64 ビットに入る BigInt は普通の整数にし、入らなければ BigInt のまま返す
sub norm {
    my ($x) = @_;
    return $x unless ref $x;
    return $x if $x > $BI64 || $x < $BNEG64;
    return 0 + "$x";
}

# 答えを普通の整数にする。|x| が 2^63−1 を超えたら !RANGE
sub to_iv {
    my ($x) = @_;
    return $x unless ref $x;
    range_error('64 ビットの整数に入りません', HikariKit::Bizcore::ErrorCodes::INT64_OVERFLOW) if $x > $BI64 || $x < $BNEG64;
    return 0 + "$x";
}

# 答えの確かめ（check_i64 と同じ。普通の整数か BigInt を受け、普通の整数を返す）
sub check_i64 {
    my ($x, $err) = @_;
    if (ref $x) {
        if ($x > $BI64 || $x < $BNEG64) { die $err if $err; range_error('64 ビットの整数に入りません', HikariKit::Bizcore::ErrorCodes::INT64_OVERFLOW) }
        return 0 + "$x";
    }
    return $x;
}
*ck = \&check_i64;

sub check_long_arg {
    my ($x) = @_;
    invalid(undef, '64 ビットの最小値は受けません', HikariKit::ComErrorCodes::INT64_MIN) if !ref($x) && $x == -9223372036854775807 - 1;
    return $x;
}

sub check_round_mode {
    my ($mode, $allow_half_down) = @_;
    invalid(undef, '端数処理の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) if !defined $mode || $mode !~ /\A-?[0-9]+\z/ || $mode < 0 || $mode > ($allow_half_down ? 4 : 3);
    return $mode;
}

# 10^k（k は 0〜18 は普通の整数、それ以上は BigInt）
my @P10 = (1);
push @P10, $P10[-1] * 10 for 1 .. 18;
sub pow10 {
    my ($k) = @_;
    return $P10[$k] if $k >= 0 && $k <= 18;
    return Math::BigInt->new(10)->bpow($k);
}

# 床の割り算・余り（普通の整数。0 以外で割る）
sub fdiv {
    my ($a, $b) = @_;
    return big($a) / big($b) if ref($a) || ref($b);
    use integer;
    my $q = $a / $b;
    $q-- if ($a % $b != 0) && (($a < 0) != ($b < 0));
    return $q;
}

sub fmod {
    my ($a, $b) = @_;
    return big($a) % big($b) if ref($a) || ref($b);
    use integer;
    my $r = $a % $b;
    $r += $b if $r != 0 && (($r < 0) != ($b < 0));
    return $r;
}

# 床の割り算の商と余り（b > 0。普通の整数でも BigInt でもよい。結果は 64 ビットに入れば普通の整数）
sub divmod {
    my ($a, $b) = @_;
    return (fdiv($a, $b), fmod($a, $b)) if !ref($a) && !ref($b);
    my ($q, $r) = big($a)->copy->bdiv(big($b));
    return (norm($q), norm($r));
}

# あふれない掛け算・足し算・引き算（64 ビットに入れば普通の整数、入らなければ BigInt。imul・iadd・isub）
sub imul {
    my ($a, $b) = @_;
    return $a * $b if !ref($a) && !ref($b) && abs($a) <= 3037000499 && abs($b) <= 3037000499;
    return norm(big($a) * big($b));
}

sub iadd {
    my ($a, $b) = @_;
    return $a + $b if !ref($a) && !ref($b) && abs($a) <= 4611686018427387903 && abs($b) <= 4611686018427387903;
    return norm(big($a) + big($b));
}

sub isub {
    my ($a, $b) = @_;
    return $a - $b if !ref($a) && !ref($b) && abs($a) <= 4611686018427387903 && abs($b) <= 4611686018427387903;
    return norm(big($a) - big($b));
}

# n ÷ d（d > 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す（0 を中心に対称）。
sub round_div {
    my ($n, $d, $mode) = @_;
    invalid(undef, '割る数が 0 以下です', HikariKit::Bizcore::ErrorCodes::BAD_DIVISOR) if $d <= 0;
    invalid(undef, '端数処理の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless defined $mode && $mode =~ /\A[0-4]\z/;
    if (!ref($n) && !ref($d) && $n > -9223372036854775807 && $n < 9223372036854775807) {
        my $neg = $n < 0;
        my $a = $neg ? -$n : $n;
        my ($q, $r);
        { use integer; $q = $a / $d; $r = $a % $d; }
        my $up;
        if ($r == 0 || $mode == 0) { $up = 0 }
        elsif ($mode == 2) { $up = 1 }
        else {
            my $rest = $d - $r;    # 2r と d の比べ（あふれない）
            if ($r != $rest) { $up = $r > $rest ? 1 : 0 }
            elsif ($mode == 1) { $up = 1 }
            elsif ($mode == 3) { $up = ($q % 2 == 1) ? 1 : 0 }
            else { $up = 0 }
        }
        my $v = $q + $up;    # $q は a/d なので +1 しても 2^63 を超えない（a < 2^63−1）
        return $neg ? -$v : $v;
    }
    my $nb = big($n);
    my $db = big($d);
    my $neg = $nb < 0;
    my $a = $neg ? -$nb : $nb;
    my $q = $a / $db;
    my $r = $a % $db;
    my $up;
    if ($r == 0 || $mode == 0) { $up = 0 }
    elsif ($mode == 2) { $up = 1 }
    else {
        my $twice = $r * 2;
        my $c = $twice <=> $db;
        if ($c != 0) { $up = $c > 0 ? 1 : 0 }
        elsif ($mode == 1) { $up = 1 }
        elsif ($mode == 3) { $up = ($q % 2 == 1) ? 1 : 0 }
        else { $up = 0 }
    }
    my $v = $up ? $q + 1 : $q;
    $v = -$v if $neg;
    return norm($v);
}

# a × b ÷ c（c > 0）を端数処理した整数。答えの絶対値が limit（既定 2^63−1）を超えたら !RANGE。
sub muldiv {
    my ($a, $b, $c, $mode, $limit) = @_;
    my $prod;
    if (!ref($a) && !ref($b) && abs($a) <= 3037000499 && abs($b) <= 3037000499) { $prod = $a * $b }
    else { $prod = big($a) * big($b) }
    my $v = round_div($prod, $c, $mode);
    if (defined $limit) {
        range_error('答えが範囲に入りません', HikariKit::Bizcore::ErrorCodes::ANSWER_OUT_OF_RANGE) if $v > $limit || $v < -$limit;
    }
    return to_iv($v);
}

# n（0 以上）の平方根の整数部（BigInt の整数平方根。浮動小数点を使わない）
sub isqrt {
    my ($n) = @_;
    invalid(undef, '負の数の平方根です', HikariKit::Bizcore::ErrorCodes::NEGATIVE_SQRT) if $n < 0;
    return 0 if $n == 0;
    my $r = big($n)->copy->bsqrt;
    return norm($r);
}

sub is_ascii_digits { return (defined $_[0] && $_[0] =~ /\A[0-9]+\z/) ? 1 : 0 }

# 文字列の中の整数。形は -?[0-9]+（ASCII だけ）で 18 桁まで。
sub parse_ascii_int {
    my ($s, $lo, $hi, $where, $range_is_error) = @_;
    invalid($where, '整数ではありません', HikariKit::Bizcore::ErrorCodes::NOT_INTEGER) if !defined $s || ref $s || $s !~ /\A(-?)([0-9]+)\z/ || length($2) > 18;
    my $v = 0 + $s;
    invalid($where, '範囲の外です', HikariKit::Bizcore::ErrorCodes::INTEGER_NOT_ALLOWED) if defined $lo && $v < $lo;
    if (defined $hi && $v > $hi) {
        range_error('範囲の外です', HikariKit::Bizcore::ErrorCodes::INTEGER_TOO_LARGE) if $range_is_error;
        invalid($where, '範囲の外です', HikariKit::Bizcore::ErrorCodes::INTEGER_NOT_ALLOWED);
    }
    return $v;
}

# ---- 小数（10^scale 倍の整数。値は 18 桁を超えうるときは BigInt）

sub parse_decimal_parts {
    my ($s, $where) = @_;
    invalid($where, '小数ではありません', HikariKit::Bizcore::ErrorCodes::NOT_DECIMAL) if !defined $s || ref $s || $s !~ /\A(-?)([0-9]+)(?:\.([0-9]+))?\z/;
    my ($neg, $ip, $fp) = ($1, $2, $3 // '');
    my $digits = $ip . $fp;
    my $v = length($digits) <= 18 ? 0 + $digits : Math::BigInt->new($digits);
    $v = -$v if $neg ne '';
    return (norm($v), length $fp);
}

sub parse_decimal {
    my ($s, $scale, $allow_neg, $where, $max_int_digits) = @_;
    invalid($where, '小数ではありません', HikariKit::Bizcore::ErrorCodes::NOT_DECIMAL) if !defined $s || ref $s || $s !~ /\A(-?)([0-9]+)(?:\.([0-9]+))?\z/ || ($1 ne '' && !$allow_neg);
    my ($neg, $ip, $fp) = ($1, $2, $3 // '');
    invalid($where, '小数点以下の桁が多すぎます', HikariKit::Bizcore::ErrorCodes::TOO_MANY_DECIMALS) if length($fp) > $scale;
    if (defined $max_int_digits) {
        (my $t = $ip) =~ s/\A0+//;
        invalid($where, '桁が多すぎます', HikariKit::Bizcore::ErrorCodes::TOO_MANY_INT_DIGITS) if length($t) > $max_int_digits;
    }
    $fp .= '0' x ($scale - length $fp);
    my $digits = $ip . $fp;
    my $v = length($digits) <= 18 ? 0 + $digits : Math::BigInt->new($digits);
    $v = -$v if $neg ne '';
    return norm($v);
}

sub format_decimal {
    my ($v, $scale, $trim) = @_;
    my $neg = $v < 0;
    my $s = ref $v ? ($neg ? (-$v)->bstr : $v->bstr) : ($neg ? "" . (-$v) : "$v");
    if ($scale > 0) {
        $s = ('0' x ($scale + 1 - length $s)) . $s if length($s) < $scale + 1;
        my $ip = substr($s, 0, length($s) - $scale);
        my $f = substr($s, -$scale);
        $f =~ s/0+\z// if $trim;
        $s = $ip . (length $f ? ".$f" : '');
    }
    return ($neg && $v != 0) ? "-$s" : $s;
}

# ---- spec（名前=値;名前=値）

# allowed・required は配列リファレンス。結果は { 名前 => 値の文字列 } のハッシュリファレンス
sub parse_spec {
    my ($text, $allowed, $required, $where) = @_;
    $where //= 'spec';
    my %ok = map { $_ => 1 } @$allowed;
    my %out;
    if (defined $text && length $text) {
        for my $part (split /;/, $text, -1) {
            next if $part eq '';
            my $i = index($part, '=');
            invalid($where, 'spec の書き方が不正です', HikariKit::Bizcore::ErrorCodes::SPEC_SYNTAX) if $i <= 0;
            my ($name, $value) = (substr($part, 0, $i), substr($part, $i + 1));
            invalid($name, 'spec の名前が不正です', HikariKit::Bizcore::ErrorCodes::SPEC_UNKNOWN_NAME) if !$ok{$name} || exists $out{$name};
            $out{$name} = $value;
        }
    }
    for my $name (@{ $required || [] }) {
        invalid($name, 'spec に必要な名前がありません', HikariKit::Bizcore::ErrorCodes::SPEC_MISSING_NAME) unless exists $out{$name};
    }
    return \%out;
}

# default を渡したいときは 6 つ目の引数に [値]（配列リファレンス）で渡す。無ければ必須
sub spec_int {
    my ($spec, $name, $lo, $hi, $default, $range_is_error) = @_;
    if (!exists $spec->{$name}) {
        invalid($name, 'spec に必要な名前がありません', HikariKit::Bizcore::ErrorCodes::SPEC_MISSING_NAME) unless $default;
        return $default->[0];
    }
    return parse_ascii_int($spec->{$name}, $lo, $hi, $name, $range_is_error);
}

sub spec_decimal {
    my ($spec, $name, $scale, $allow_neg, $default, $max_int_digits) = @_;
    if (!exists $spec->{$name}) {
        invalid($name, 'spec に必要な名前がありません', HikariKit::Bizcore::ErrorCodes::SPEC_MISSING_NAME) unless $default;
        return $default->[0];
    }
    return parse_decimal($spec->{$name}, $scale, $allow_neg, $name, $max_int_digits);
}

# ---- 表・一覧

# 表の各行の列の数が ncols（整数か、受ける数の配列リファレンス）でなければ表の形の誤り（!PROTOCOL）
sub need_columns {
    my ($rows, $ncols) = @_;
    my @ok = ref $ncols ? @$ncols : ($ncols);
    for my $r (@$rows) {
        my $n = @$r;
        shape_error('表の列の数が ' . join('・', @ok) . ' ではありません') unless grep { $_ == $n } @ok;
    }
    return $rows;
}

sub need_count {
    my ($items, $limit) = @_;
    range_error("件数が多すぎます（$limit 件まで）", HikariKit::Bizcore::ErrorCodes::TOO_MANY_ITEMS) if @$items > $limit;
    return $items;
}

# 全角の英数字・記号（U+FF01〜U+FF5E）を半角に、全角の空白（U+3000）を半角の空白に（NFKC は使わない）
sub fullwidth_ascii_to_half {
    my ($s) = @_;
    $s =~ s/([\x{FF01}-\x{FF5E}])/chr(ord($1) - 0xFEE0)/ge;
    $s =~ s/\x{3000}/ /g;
    return $s;
}

1;
