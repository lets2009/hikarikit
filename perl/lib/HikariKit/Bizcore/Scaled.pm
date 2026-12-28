package HikariKit::Bizcore::Scaled;
# 小数の一覧・固定小数の計算の部品（stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）。Python 版 bizcore/scaled.py の Perl 版。
# 小数は「整数 ＋ 小数点以下の桁数」で持つ。途中の計算は Math::BigInt（普通の整数に収まるなら普通の整数）。答えだけ ck で 64 ビットに戻す。
use strict;
use warnings;
use HikariKit::Bizcore::ErrorCodes;
use utf8;
use Exporter 'import';
use Math::BigInt;
use HikariKit::Bizcore qw(invalid range_error big norm to_iv check_i64 check_round_mode isqrt round_div pow10);

our @EXPORT_OK = qw(
    N_MAX DIG_TOTAL DIG_FRAC SCALED_MAX
    ck parse_dec s_dec rescale parse_dlist realign need_list need_rows fmt_dec fmt_ans
    p_mode p_digits p_range div_round_nock div_round scaled_div sqrt_ratio_round
);
our %EXPORT_TAGS = (all => [@EXPORT_OK]);

use constant { N_MAX => 100000, DIG_TOTAL => 15, DIG_FRAC => 9 };
my $SCALED_MAX = Math::BigInt->new('1000000000000000');
sub SCALED_MAX { 1000000000000000 }

sub ck { return check_i64($_[0]) }

# 小数の文字列 → (整数, 小数点以下の桁数)
sub parse_dec {
    my ($s) = @_;
    invalid(undef, '小数ではありません', HikariKit::Bizcore::ErrorCodes::NOT_DECIMAL) if !defined $s || ref $s || $s !~ /\A(-?)([0-9]+)(?:\.([0-9]+))?\z/;
    my ($neg, $ip, $fp) = ($1, $2, $3 // '');
    range_error('小数の桁が多すぎます', HikariKit::Bizcore::ErrorCodes::DECIMAL_TOO_LONG) if length($ip) + length($fp) > DIG_TOTAL || length($fp) > DIG_FRAC;
    my $v = 0 + ($ip . $fp);
    return ($neg ne '' ? -$v : $v, length $fp);
}

sub s_dec {
    my ($spec, $name) = @_;
    my @r = eval { parse_dec($spec->{$name}) };
    if (my $e = $@) {
        die $e unless ref $e && $e->isa('HikariKit::Error');
        invalid($name, '小数の指定が不正です', HikariKit::Bizcore::ErrorCodes::BAD_DECIMAL_SPEC);
    }
    return @r;
}

# 桁数 sc の整数 m を桁数 S（S >= sc）にそろえる。絶対値が 10^15 以上なら !RANGE。
sub rescale {
    my ($m, $sc, $S) = @_;
    my $x = big($m) * pow10($S - $sc);    # |m| < 10^15・S-sc <= 9 なので 10^24 未満（BigInt になりうる）
    range_error('値が大きすぎます', HikariKit::Bizcore::ErrorCodes::VALUE_TOO_LARGE) if abs($x) >= $SCALED_MAX;
    return norm($x);
}

# 小数の文字列の一覧 → (共通の桁数にそろえた整数の配列リファレンス, S)。空は ([], 0)
sub parse_dlist {
    my ($items, $nmax) = @_;
    $nmax //= N_MAX;
    return ([], 0) unless @$items;
    my @ps = map { [ parse_dec($_) ] } @$items;
    range_error('件数が多すぎます', HikariKit::Bizcore::ErrorCodes::TOO_MANY_ITEMS) if @ps > $nmax;
    my $S = 0;
    for my $p (@ps) { $S = $p->[1] if $p->[1] > $S }
    return ([ map { rescale($_->[0], $_->[1], $S) } @ps ], $S);
}

sub realign {
    my ($xs, $S, $S2) = @_;
    return [ map { rescale($_, $S, $S2) } @$xs ];
}

sub need_list {
    my ($items, $nmax) = @_;
    range_error('件数が多すぎます', HikariKit::Bizcore::ErrorCodes::TOO_MANY_ITEMS) if @$items > ($nmax // N_MAX);
    return $items;
}

sub need_rows {
    my ($rows, $nmax) = @_;
    range_error('行が多すぎます', HikariKit::Bizcore::ErrorCodes::TOO_MANY_ROWS) if @$rows > ($nmax // N_MAX);
    return $rows;
}

# (整数, 桁数) → 小数の文字列（桁数どおり。-0 は 0）
sub fmt_dec {
    my ($m, $sc) = @_;
    my $neg = $m < 0;
    my $a = $neg ? -$m : $m;
    my $body = ref $a ? $a->bstr : "$a";
    if ($sc > 0) {
        $body = ('0' x ($sc + 1 - length $body)) . $body if length($body) < $sc + 1;
        $body = substr($body, 0, length($body) - $sc) . '.' . substr($body, -$sc);
    }
    return ($neg && $a != 0) ? "-$body" : $body;
}

sub fmt_ans {
    my ($m, $sc) = @_;
    return fmt_dec(ck($m), $sc);
}

sub p_mode { return check_round_mode($_[0]) }

sub p_digits {
    my ($d) = @_;
    invalid(undef, '桁数が 0〜9 ではありません', HikariKit::Bizcore::ErrorCodes::BAD_DIGITS) if !defined $d || $d < 0 || $d > DIG_FRAC;
    return $d;
}

sub p_range {
    my ($v, $lo, $hi) = @_;
    invalid(undef, '範囲の外です') if $v < $lo || $v > $hi;
    return $v;
}

# num ÷ den × 10^e（den > 0。e は負でもよい）を端数処理した整数（答えの確かめなし）
sub div_round_nock {
    my ($num, $den, $e, $mode) = @_;
    return round_div(big($num) * pow10($e), $den, $mode) if $e >= 0;
    return round_div($num, big($den) * pow10(-$e), $mode);
}

sub div_round {
    my ($num, $den, $e, $mode) = @_;
    return ck(div_round_nock($num, $den, $e, $mode));
}

sub scaled_div {
    my ($num, $den, $s_from, $d, $mode) = @_;
    return div_round($num, $den, $d - $s_from, $mode);
}

# sqrt(W/D) × 10^e（W >= 0, D > 0, e >= 0）を端数処理した整数
sub sqrt_ratio_round {
    my ($W, $D, $e, $mode) = @_;
    my $X = big($W) * pow10(2 * $e);
    my $r = big(isqrt($X / big($D)));
    return ck($r) if $mode == 0;
    my $exact = ($r * $r * big($D) == $X);
    return ck($r + ($exact ? 0 : 1)) if $mode == 2;
    my $lhs = 4 * $X;
    my $rhs = big($D) * (2 * $r + 1) * (2 * $r + 1);
    my $up;
    if ($mode == 1) { $up = $lhs >= $rhs }
    else { $up = $lhs > $rhs || ($lhs == $rhs && $r % 2 == 1) }
    return ck($r + ($up ? 1 : 0));
}

1;
