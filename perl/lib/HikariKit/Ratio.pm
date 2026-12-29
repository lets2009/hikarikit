package HikariKit::Ratio;
# 比率・伸び率（ratio.rate.*・ratio.series.*）。Python 版 hikarikit/ratio の Perl 版。
# 値の一覧は小数の文字列の配列リファレンス、表は行（配列リファレンス）の配列リファレンス。値なしは undef。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Ratio::ErrorCodes;
use utf8;
use Math::BigInt;
use HikariKit::Bizcore qw(invalid range_error big norm pow10);
use HikariKit::Bizcore::Scaled qw(N_MAX ck div_round div_round_nock fmt_ans fmt_dec need_rows p_digits p_mode parse_dec parse_dlist realign rescale);

my @UNITS = (100, 1000, 1);

# (mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0。
sub dec_ratio {
    my ($mn, $sn, $md, $sd, $factor, $d, $mode) = @_;
    my $num = big($mn) * $factor;
    my $den = big($md);
    if ($den < 0) { $num = -$num; $den = -$den }
    return div_round($num, $den, $d + $sd - $sn, $mode);
}

sub _col_dec {
    my ($rows, $c) = @_;
    my @ps;
    for my $r (@$rows) {
        invalid(undef, '行の列が足りません', HikariKit::Ratio::ErrorCodes::ROW_TOO_SHORT) if @$r <= $c;
        push @ps, [ parse_dec($r->[$c]) ];
    }
    return ([], 0) unless @ps;
    my $S = 0;
    for my $p (@ps) { $S = $p->[1] if $p->[1] > $S }
    return ([ map { rescale($_->[0], $_->[1], $S) } @ps ], $S);
}

sub _need_flag {
    invalid(undef, '0 か 1 です', HikariKit::ComErrorCodes::BAD_ENUM) if $_[0] < 0 || $_[0] > 1;
    return $_[0];
}

sub _series_key {
    my ($s) = @_;
    if (length($s) == 4 && $s =~ /\A[0-9]+\z/) {
        my $y = 0 + $s;
        range_error('0000 年は扱えません', HikariKit::Ratio::ErrorCodes::YEAR_ZERO) if $y < 1;
        return (0, $y);
    }
    if (length($s) == 7 && substr($s, 4, 1) eq '-' && substr($s, 0, 4) =~ /\A[0-9]+\z/ && substr($s, 5) =~ /\A[0-9]+\z/) {
        my ($y, $mo) = (0 + substr($s, 0, 4), 0 + substr($s, 5));
        invalid(undef, '月が不正です', HikariKit::Ratio::ErrorCodes::BAD_PERIOD_MONTH) if $mo < 1 || $mo > 12;
        range_error('0000 年は扱えません', HikariKit::Ratio::ErrorCodes::YEAR_ZERO) if $y < 1;
        return (1, $y * 12 + $mo - 1);
    }
    invalid(undef, '期の書き方が不正です', HikariKit::Ratio::ErrorCodes::BAD_PERIOD_TEXT);
}

sub _sum {
    my $s = Math::BigInt->new(0);
    $s = $s + $_ for @_;
    return $s;
}

sub percent {
    my ($numer, $denom, $unit, $digits, $mode) = @_;
    my ($nm, $ns) = parse_dec($numer);
    my ($dm, $ds) = parse_dec($denom);
    invalid(undef, '単位は 0〜2 です', HikariKit::ComErrorCodes::BAD_ENUM) if $unit < 0 || $unit > 2;
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    return undef if $dm == 0;
    return fmt_dec(dec_ratio($nm, $ns, $dm, $ds, $UNITS[$unit], $d, $m), $d);
}

sub share {
    my ($values, $digits, $mode) = @_;
    my ($xs, $S) = parse_dlist($values);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    return [] unless @$xs;
    my $total = _sum(@$xs);
    return undef if $total == 0;
    return [ map { fmt_dec(dec_ratio($_, $S, $total, $S, 100, $d, $m), $d) } @$xs ];
}

sub share_fit {
    my ($values, $digits) = @_;
    my ($xs, $S) = parse_dlist($values);
    my $d = p_digits($digits);
    for my $x (@$xs) { invalid(undef, '値が負です', HikariKit::Ratio::ErrorCodes::NEGATIVE_VALUE) if $x < 0 }
    return [] unless @$xs;
    my $total = _sum(@$xs);
    return undef if $total == 0;
    my $u = big(100) * pow10($d);
    my (@fl, @rem);
    for my $x (@$xs) {
        my $xu = big($x) * $u;
        push @fl, $xu / $total;
        push @rem, $xu % $total;
    }
    my $left = $u - _sum(@fl);
    my @order = sort { $rem[$b] <=> $rem[$a] || $a <=> $b } 0 .. $#$xs;
    my $nleft = 0 + "$left";
    for my $i (@order[0 .. ($nleft < @order ? $nleft : scalar @order) - 1]) { $fl[$i] = $fl[$i] + 1 }
    return [ map { fmt_dec($_, $d) } @fl ];
}

sub growth {
    my ($current, $previous, $digits, $mode) = @_;
    my ($cm, $cs) = parse_dec($current);
    my ($pm, $ps) = parse_dec($previous);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    my $s = $cs > $ps ? $cs : $ps;
    my ($c, $p) = (rescale($cm, $cs, $s), rescale($pm, $ps, $s));
    return undef if $p == 0;
    return fmt_dec(dec_ratio($c - $p, $s, abs($p), $s, 100, $d, $m), $d);
}

sub achievement {
    my ($actual, $target, $cap, $digits, $mode) = @_;
    my ($am, $as) = parse_dec($actual);
    my ($tm, $ts) = parse_dec($target);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    my $capv;
    if ($cap ne '') {
        my ($cm, $cs) = parse_dec($cap);
        invalid(undef, '上限が負です', HikariKit::Ratio::ErrorCodes::NEGATIVE_VALUE) if $cm < 0;
        $capv = div_round_nock($cm, 1, $d - $cs, $m);
    }
    invalid(undef, '実績・目標が負です', HikariKit::Ratio::ErrorCodes::NEGATIVE_VALUE) if $am < 0 || $tm < 0;
    return undef if $tm == 0;
    my $v = dec_ratio($am, $as, $tm, $ts, 100, $d, $m);
    $v = $capv if defined $capv && $v > $capv;
    return fmt_ans($v, $d);
}

sub contribution {
    my ($current, $previous, $kind, $digits, $mode) = @_;
    my ($cs_, $sc) = parse_dlist($current);
    my ($ps_, $sp) = parse_dlist($previous);
    my $k = _need_flag($kind);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    invalid(undef, '件数が違います', HikariKit::Ratio::ErrorCodes::COUNT_MISMATCH) if @$cs_ != @$ps_;
    return [] unless @$cs_;
    my $s = $sc > $sp ? $sc : $sp;
    my ($cs2, $ps2) = (realign($cs_, $sc, $s), realign($ps_, $sp, $s));
    my $c_all = _sum(@$cs2);
    my $p_all = _sum(@$ps2);
    my $den = $k == 0 ? $p_all : $c_all - $p_all;
    return undef if $den == 0;
    return [ map { fmt_dec(dec_ratio($cs2->[$_] - $ps2->[$_], $s, $den, $s, 100, $d, $m), $d) } 0 .. $#$cs2 ];
}

sub series_change {
    my ($table, $lag, $digits, $mode) = @_;
    my $rows = need_rows($table);
    invalid(undef, '期数は 1〜1200 です', HikariKit::Ratio::ErrorCodes::BAD_LAG) if $lag < 1 || $lag > 1200;
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    for my $r (@$rows) { invalid(undef, '行の列が足りません', HikariKit::Ratio::ErrorCodes::ROW_TOO_SHORT) if @$r < 2 }
    my @keys = map { [ _series_key($_->[0]) ] } @$rows;
    my ($xs, $S) = _col_dec($rows, 1);
    return [] unless @$rows;
    my %kinds = map { $_->[0] => 1 } @keys;
    invalid(undef, '期の書き方がそろっていません', HikariKit::Ratio::ErrorCodes::PERIOD_STYLE_MIXED) if keys(%kinds) > 1;
    my %pos;
    for my $i (0 .. $#keys) {
        my $idx = $keys[$i][1];
        invalid(undef, '同じ期が 2 回あります', HikariKit::Ratio::ErrorCodes::DUPLICATE_PERIOD) if exists $pos{$idx};
        $pos{$idx} = $xs->[$i];
    }
    my @out;
    for my $i (0 .. $#$rows) {
        my ($r, $x) = ($rows->[$i], $xs->[$i]);
        my $idx = $keys[$i][1];
        my $base = $pos{ $idx - $lag };
        if (!defined $base) {
            push @out, [ $r->[0], fmt_dec($x, $S), '', '', '' ];
        } elsif ($base == 0) {
            push @out, [ $r->[0], fmt_dec($x, $S), fmt_dec($base, $S), '', '' ];
        } else {
            my $ratio = dec_ratio($x, $S, $base, $S, 100, $d, $m);
            my $growth = dec_ratio(big($x) - $base, $S, abs($base), $S, 100, $d, $m);
            push @out, [ $r->[0], fmt_dec($x, $S), fmt_dec($base, $S), fmt_dec($ratio, $d), fmt_dec($growth, $d) ];
        }
    }
    return \@out;
}

sub moving_average {
    my ($values, $window, $partial, $digits, $mode) = @_;
    my ($xs, $S) = parse_dlist($values);
    invalid(undef, '窓は 1〜100000 です', HikariKit::Ratio::ErrorCodes::BAD_WINDOW) if $window < 1 || $window > N_MAX;
    my $pt = _need_flag($partial);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    my @pre = (Math::BigInt->new(0));
    for my $x (@$xs) { push @pre, $pre[-1] + $x }
    my @out;
    for my $i (0 .. $#$xs) {
        my $lo = $i - $window + 1;
        $lo = 0 if $lo < 0;
        my $cnt = $i - $lo + 1;
        if ($cnt < $window && $pt == 0) { push @out, '' }
        else { push @out, fmt_dec(div_round($pre[$i + 1] - $pre[$lo], $cnt, $d - $S, $m), $d) }
    }
    return \@out;
}

sub cumulative {
    my ($values) = @_;
    my ($xs, $S) = parse_dlist($values);
    my (@out, $t);
    $t = Math::BigInt->new(0);
    for my $x (@$xs) {
        $t = $t + $x;
        push @out, fmt_ans($t, $S);
    }
    return \@out;
}

sub cumulative_share {
    my ($values, $digits, $mode) = @_;
    my ($xs, $S) = parse_dlist($values);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    return [] unless @$xs;
    my $total = _sum(@$xs);
    return undef if $total == 0;
    my (@out, $t);
    $t = Math::BigInt->new(0);
    for my $x (@$xs) {
        $t = $t + $x;
        push @out, fmt_dec(dec_ratio($t, $S, $total, $S, 100, $d, $m), $d);
    }
    return \@out;
}

sub index_ {
    my ($values, $base_pos, $digits, $mode) = @_;
    my ($xs, $S) = parse_dlist($values);
    invalid(undef, '基準の位置は 1 以上です', HikariKit::Ratio::ErrorCodes::BAD_BASE_POSITION) if $base_pos < 1;
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    invalid(undef, '基準の位置が件数を超えています', HikariKit::Ratio::ErrorCodes::BAD_BASE_POSITION) if $base_pos > @$xs;
    my $base = $xs->[$base_pos - 1];
    return undef if $base == 0;
    return [ map { fmt_dec(dec_ratio($_, $S, $base, $S, 100, $d, $m), $d) } @$xs ];
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Ratio',
    achievement => [HikariKit::Ratio::ErrorCodes::LOOK_RATE_ACHIEVEMENT, HikariKit::Ratio::ErrorCodes::LOOK_RATE_ACHIEVEMENT_T],
    contribution => [HikariKit::Ratio::ErrorCodes::LOOK_RATE_CONTRIBUTION, HikariKit::Ratio::ErrorCodes::LOOK_RATE_CONTRIBUTION_T],
    cumulative => [HikariKit::Ratio::ErrorCodes::LOOK_SERIES_CUMULATIVE, HikariKit::Ratio::ErrorCodes::LOOK_SERIES_CUMULATIVE_T],
    cumulative_share => [HikariKit::Ratio::ErrorCodes::LOOK_SERIES_CUMULATIVE_SHARE, HikariKit::Ratio::ErrorCodes::LOOK_SERIES_CUMULATIVE_SHARE_T],
    growth => [HikariKit::Ratio::ErrorCodes::LOOK_RATE_GROWTH, HikariKit::Ratio::ErrorCodes::LOOK_RATE_GROWTH_T],
    index_ => [HikariKit::Ratio::ErrorCodes::LOOK_SERIES_INDEX, HikariKit::Ratio::ErrorCodes::LOOK_SERIES_INDEX_T],
    moving_average => [HikariKit::Ratio::ErrorCodes::LOOK_SERIES_MOVING_AVERAGE, HikariKit::Ratio::ErrorCodes::LOOK_SERIES_MOVING_AVERAGE_T],
    percent => [HikariKit::Ratio::ErrorCodes::LOOK_RATE_PERCENT, HikariKit::Ratio::ErrorCodes::LOOK_RATE_PERCENT_T],
    series_change => [HikariKit::Ratio::ErrorCodes::LOOK_RATE_SERIES_CHANGE, HikariKit::Ratio::ErrorCodes::LOOK_RATE_SERIES_CHANGE_T],
    share => [HikariKit::Ratio::ErrorCodes::LOOK_RATE_SHARE, HikariKit::Ratio::ErrorCodes::LOOK_RATE_SHARE_T],
    share_fit => [HikariKit::Ratio::ErrorCodes::LOOK_RATE_SHARE_FIT, HikariKit::Ratio::ErrorCodes::LOOK_RATE_SHARE_FIT_T],
);

1;
