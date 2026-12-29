package HikariKit::Stats;
# 統計（stats.basic.*）。値の一覧は小数の文字列の配列リファレンス（空は 0 件）。値なしは undef。
# 途中の計算は Math::BigInt。Python 版 hikarikit/stats/basic.py の Perl 版。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Bizcore::ErrorCodes;
use HikariKit::ComErrorCodes;
use HikariKit::Stats::ErrorCodes;
use utf8;
use Math::BigInt;
use HikariKit::Bizcore qw(invalid big norm check_i64 round_div pow10 fdiv);
use HikariKit::Bizcore::Scaled qw(ck div_round fmt_ans fmt_dec p_digits p_mode parse_dec parse_dlist scaled_div sqrt_ratio_round);

sub _mode_counts {
    my ($xs) = @_;
    my (%cnt, %val);
    for my $x (@$xs) { $cnt{"$x"}++; $val{"$x"} = $x }
    return (\%cnt, \%val);
}

# 昇順の ys（BigInt の配列）の p=a/b 分位を有理数 (分子, 分母) で返す。方法 1〜9 は Hyndman & Fan (1996)。
sub _quantile_rat {
    my ($ys, $a, $b, $method) = @_;
    my $n = @$ys;
    my $X = sub {
        my ($k) = @_;
        return $ys->[0] if $k < 1;
        return $ys->[$n - 1] if $k > $n;
        return $ys->[$k - 1];
    };
    if ($method == 1) {
        my $j = fdiv($n * $a + $b - 1, $b);
        return ($X->($j), 1);
    }
    if ($method == 2) {
        my $na = $n * $a;
        if ($na % $b == 0) {
            my $j = fdiv($na, $b);
            return ($X->($j) + $X->($j + 1), 2);
        }
        return ($X->(fdiv($na + $b - 1, $b)), 1);
    }
    if ($method == 3) {
        my $H = 2 * $n * $a - $b;
        my $D2 = 2 * $b;
        my $j = fdiv($H, $D2);
        my $r = $H - $j * $D2;
        my $gamma0 = ($r == 0 && $j % 2 == 0);
        return ($gamma0 ? $X->($j) : $X->($j + 1), 1);
    }
    my $na = $n * $a;
    my ($H, $Dn);
    if ($method == 4) { ($H, $Dn) = ($na, $b) }
    elsif ($method == 5) { ($H, $Dn) = (2 * $na + $b, 2 * $b) }
    elsif ($method == 6) { ($H, $Dn) = (($n + 1) * $a, $b) }
    elsif ($method == 7) { ($H, $Dn) = (($n - 1) * $a + $b, $b) }
    elsif ($method == 8) { ($H, $Dn) = ((3 * $n + 1) * $a + $b, 3 * $b) }
    else { ($H, $Dn) = ((8 * $n + 2) * $a + 3 * $b, 8 * $b) }
    my $j = fdiv($H, $Dn);
    my $r = $H - $j * $Dn;
    return ($X->($j) * ($Dn - $r) + $X->($j + 1) * $r, $Dn);
}

sub _parse_p {
    my ($p) = @_;
    my ($m, $s) = parse_dec($p);
    invalid(undef, '位置は 0〜1（小数点以下 4 桁まで）です', HikariKit::Stats::ErrorCodes::BAD_QUANTILE_POSITION) if $s > 4 || $m < 0 || $m > pow10($s);
    return ($m, pow10($s));
}

sub _need_method {
    my ($method) = @_;
    invalid(undef, '方法は 1〜9 です', HikariKit::ComErrorCodes::BAD_ENUM) if $method < 1 || $method > 9;
    return $method;
}

sub _need_flag {
    my ($v) = @_;
    invalid(undef, '0 か 1 です', HikariKit::ComErrorCodes::BAD_ENUM) if $v < 0 || $v > 1;
    return $v;
}

# n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）。
sub _ss {
    my ($xs) = @_;
    my $n = @$xs;
    my $t = Math::BigInt->new(0);
    my $q = Math::BigInt->new(0);
    my $x0 = big($xs->[0]);
    for my $x (@$xs) {
        my $r = big($x) - $x0;
        $t = $t + $r;
        $q = $q + $r * $r;
    }
    return ($n * $q - $t * $t, $t);
}

sub _var_den {
    my ($n, $kind) = @_;
    return $kind == 0 ? big($n) * $n : big($n) * ($n - 1);
}

sub _sum {
    my $s = Math::BigInt->new(0);
    for my $x (@_) { $s = $s + big($x) }
    return $s;
}

sub _sort_big { return sort { $a <=> $b } map { big($_) } @{ $_[0] } }

sub count {
    my ($values) = @_;
    my ($xs) = parse_dlist($values);
    return scalar @$xs;
}

sub sum {
    my ($values) = @_;
    my ($xs, $S) = parse_dlist($values);
    return fmt_ans(_sum(@$xs), $S);
}

sub _minmax {
    my ($xs) = @_;
    my ($mn, $mx) = ($xs->[0], $xs->[0]);
    for my $x (@$xs) {
        $mn = $x if $x < $mn;
        $mx = $x if $x > $mx;
    }
    return ($mn, $mx);
}

sub min {
    my ($values) = @_;
    my ($xs, $S) = parse_dlist($values);
    return undef unless @$xs;
    return fmt_dec((_minmax($xs))[0], $S);
}

sub max {
    my ($values) = @_;
    my ($xs, $S) = parse_dlist($values);
    return undef unless @$xs;
    return fmt_dec((_minmax($xs))[1], $S);
}

sub range {
    my ($values) = @_;
    my ($xs, $S) = parse_dlist($values);
    return undef unless @$xs;
    my ($mn, $mx) = _minmax($xs);
    return fmt_dec($mx - $mn, $S);
}

sub mean {
    my ($values, $digits, $mode) = @_;
    my ($xs, $S) = parse_dlist($values);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    return undef unless @$xs;
    return fmt_dec(scaled_div(_sum(@$xs), scalar(@$xs), $S, $d, $m), $d);
}

sub median {
    my ($values, $digits, $mode) = @_;
    my ($xs, $S) = parse_dlist($values);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    return undef unless @$xs;
    my @ys = _sort_big($xs);
    my $n = @ys;
    return fmt_dec(scaled_div($ys[int($n / 2)], 1, $S, $d, $m), $d) if $n % 2 == 1;
    return fmt_dec(scaled_div($ys[$n / 2 - 1] + $ys[$n / 2], 2, $S, $d, $m), $d);
}

sub _mode_cands {
    my ($xs) = @_;
    return undef unless @$xs;
    my ($cnt, $val) = _mode_counts($xs);
    my $mx = 0;
    for my $c (values %$cnt) { $mx = $c if $c > $mx }
    return undef if $mx == 1;
    my @c = sort { $a <=> $b } map { big($val->{$_}) } grep { $cnt->{$_} == $mx } keys %$cnt;
    return \@c;
}

sub mode {
    my ($values, $tie) = @_;
    my ($xs, $S) = parse_dlist($values);
    my $t = _need_flag($tie);
    my $c = _mode_cands($xs) or return undef;
    return fmt_dec($t == 0 ? $c->[0] : $c->[-1], $S);
}

sub modes {
    my ($values) = @_;
    my ($xs, $S) = parse_dlist($values);
    my $c = _mode_cands($xs) or return undef;
    return [ map { fmt_dec($_, $S) } @$c ];
}

sub quantile {
    my ($values, $p, $method, $digits, $mode) = @_;
    my ($xs, $S) = parse_dlist($values);
    my ($num, $den) = _parse_p($p);
    my $meth = _need_method($method);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    return undef unless @$xs;
    my @ys = _sort_big($xs);
    my ($n_, $dn) = _quantile_rat(\@ys, $num, $den, $meth);
    return fmt_dec(scaled_div($n_, $dn, $S, $d, $m), $d);
}

sub iqr {
    my ($values, $method, $digits, $mode) = @_;
    my ($xs, $S) = parse_dlist($values);
    my $meth = _need_method($method);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    return undef unless @$xs;
    my @ys = _sort_big($xs);
    my ($n1, $d1) = _quantile_rat(\@ys, 1, 4, $meth);
    my ($n3, $d3) = _quantile_rat(\@ys, 3, 4, $meth);
    return fmt_dec(scaled_div($n3 * $d1 - $n1 * $d3, big($d1) * $d3, $S, $d, $m), $d);
}

sub variance {
    my ($values, $kind, $digits, $mode) = @_;
    my ($xs, $S) = parse_dlist($values);
    my $k = _need_flag($kind);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    my $n = @$xs;
    return undef if $n == 0 || ($k == 1 && $n < 2);
    my ($w) = _ss($xs);
    return fmt_dec(scaled_div($w, _var_den($n, $k), 2 * $S, $d, $m), $d);
}

sub stddev {
    my ($values, $kind, $digits, $mode) = @_;
    my ($xs, $S) = parse_dlist($values);
    my $k = _need_flag($kind);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    my $n = @$xs;
    return undef if $n == 0 || ($k == 1 && $n < 2);
    my ($w) = _ss($xs);
    return fmt_dec(sqrt_ratio_round($w, _var_den($n, $k) * pow10(2 * $S), $d, $m), $d);
}

sub covariance {
    my ($xs_, $ys_, $kind, $digits, $mode) = @_;
    my ($xs, $sx) = parse_dlist($xs_);
    my ($ys, $sy) = parse_dlist($ys_);
    my $k = _need_flag($kind);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    invalid(undef, '件数が違います', HikariKit::Stats::ErrorCodes::COUNT_MISMATCH) if @$xs != @$ys;
    my $n = @$xs;
    return undef if $n == 0 || ($k == 1 && $n < 2);
    my ($tx, $ty, $q) = (Math::BigInt->new(0), Math::BigInt->new(0), Math::BigInt->new(0));
    my ($x0, $y0) = (big($xs->[0]), big($ys->[0]));
    for my $i (0 .. $n - 1) {
        my $rx = big($xs->[$i]) - $x0;
        my $ry = big($ys->[$i]) - $y0;
        $tx = $tx + $rx;
        $ty = $ty + $ry;
        $q = $q + $rx * $ry;
    }
    return fmt_dec(scaled_div($n * $q - $tx * $ty, _var_den($n, $k), $sx + $sy, $d, $m), $d);
}

sub weighted_mean {
    my ($values, $weights, $digits, $mode) = @_;
    my ($xs, $sx) = parse_dlist($values);
    my ($ws) = parse_dlist($weights);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    invalid(undef, '件数が違います', HikariKit::Stats::ErrorCodes::COUNT_MISMATCH) if @$xs != @$ws;
    for my $w (@$ws) { invalid(undef, '重みが負です', HikariKit::Stats::ErrorCodes::NEGATIVE_WEIGHT) if $w < 0 }
    return undef unless @$xs;
    my $num = Math::BigInt->new(0);
    for my $i (0 .. $#$xs) { $num = $num + big($xs->[$i]) * $ws->[$i] }
    my $tw = _sum(@$ws);
    return undef if $tw == 0;
    return fmt_dec(scaled_div($num, $tw, $sx, $d, $m), $d);
}

sub sqrt {
    my ($value, $digits, $mode) = @_;
    my ($mm, $s) = parse_dec($value);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    invalid(undef, '負の値の平方根です', HikariKit::Bizcore::ErrorCodes::NEGATIVE_SQRT) if $mm < 0;
    return fmt_dec(sqrt_ratio_round($mm, pow10($s), $d, $m), $d);
}

sub round {
    my ($value, $digits, $mode) = @_;
    my ($mm, $s) = parse_dec($value);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    return fmt_dec(ck(big($mm) * pow10($d - $s)), $d) if $d >= $s;
    return fmt_dec(round_div($mm, pow10($s - $d), $m), $d);
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Stats',
    count => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_COUNT, HikariKit::Stats::ErrorCodes::LOOK_BASIC_COUNT_T],
    covariance => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_COVARIANCE, HikariKit::Stats::ErrorCodes::LOOK_BASIC_COVARIANCE_T],
    iqr => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_IQR, HikariKit::Stats::ErrorCodes::LOOK_BASIC_IQR_T],
    max => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_MAX, HikariKit::Stats::ErrorCodes::LOOK_BASIC_MAX_T],
    mean => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_MEAN, HikariKit::Stats::ErrorCodes::LOOK_BASIC_MEAN_T],
    median => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_MEDIAN, HikariKit::Stats::ErrorCodes::LOOK_BASIC_MEDIAN_T],
    min => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_MIN, HikariKit::Stats::ErrorCodes::LOOK_BASIC_MIN_T],
    mode => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_MODE, HikariKit::Stats::ErrorCodes::LOOK_BASIC_MODE_T],
    modes => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_MODES, HikariKit::Stats::ErrorCodes::LOOK_BASIC_MODES_T],
    quantile => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_QUANTILE, HikariKit::Stats::ErrorCodes::LOOK_BASIC_QUANTILE_T],
    range => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_RANGE, HikariKit::Stats::ErrorCodes::LOOK_BASIC_RANGE_T],
    round => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_ROUND, HikariKit::Stats::ErrorCodes::LOOK_BASIC_ROUND_T],
    sqrt => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_SQRT, HikariKit::Stats::ErrorCodes::LOOK_BASIC_SQRT_T],
    stddev => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_STDDEV, HikariKit::Stats::ErrorCodes::LOOK_BASIC_STDDEV_T],
    sum => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_SUM, HikariKit::Stats::ErrorCodes::LOOK_BASIC_SUM_T],
    variance => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_VARIANCE, HikariKit::Stats::ErrorCodes::LOOK_BASIC_VARIANCE_T],
    weighted_mean => [HikariKit::Stats::ErrorCodes::LOOK_BASIC_WEIGHTED_MEAN, HikariKit::Stats::ErrorCodes::LOOK_BASIC_WEIGHTED_MEAN_T],
);

1;
