package HikariKit::Ranking;
# 順位・ABC 分析（ranking.rank.*・ranking.abc.*）。Python 版 hikarikit/ranking の Perl 版。
# 値の一覧は小数の文字列の配列リファレンス、表は「行（配列リファレンス）の配列リファレンス」。値なしは undef。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Ranking::ErrorCodes;
use utf8;
use Math::BigInt;
use HikariKit::Bizcore qw(invalid range_error parse_spec spec_int big norm round_div pow10 fdiv);
use HikariKit::Bizcore::Scaled qw(DIG_FRAC N_MAX ck fmt_dec fmt_ans p_digits p_mode parse_dec parse_dlist realign rescale s_dec scaled_div sqrt_ratio_round need_rows);

# 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID
sub _col_dec {
    my ($rows, $c) = @_;
    my @ps;
    for my $r (@$rows) {
        invalid(undef, '行の列が足りません', HikariKit::Ranking::ErrorCodes::ROW_TOO_SHORT) if @$r <= $c;
        push @ps, [ parse_dec($r->[$c]) ];
    }
    return ([], 0) unless @ps;
    my $S = 0;
    for my $p (@ps) { $S = $p->[1] if $p->[1] > $S }
    return ([ map { rescale($_->[0], $_->[1], $S) } @ps ], $S);
}

sub _need01 {
    invalid(undef, '0 か 1 です', HikariKit::ComErrorCodes::BAD_ENUM) if $_[0] < 0 || $_[0] > 1;
    return $_[0];
}

sub _need_ties {
    invalid(undef, '同順位の付け方は 0〜3 です', HikariKit::ComErrorCodes::BAD_ENUM) if $_[0] < 0 || $_[0] > 3;
    return $_[0];
}

# 順位づけの並び（順位 1 が先頭）。同じ値は入力の順。
sub _order_idx {
    my ($xs, $order) = @_;
    my @i = 0 .. $#$xs;
    return $order == 0
        ? [ sort { $xs->[$b] <=> $xs->[$a] || $a <=> $b } @i ]
        : [ sort { $xs->[$a] <=> $xs->[$b] || $a <=> $b } @i ];
}

sub _ranks {
    my ($xs, $order, $ties) = @_;
    my $idx = _order_idx($xs, $order);
    my @out;
    my $pos = 0;
    my $dense = 0;
    my $n = @$idx;
    while ($pos < $n) {
        my $q = $pos;
        $q++ while $q < $n && $xs->[$idx->[$q]] == $xs->[$idx->[$pos]];
        $dense++;
        my $k = $q - $pos;
        for my $t ($pos .. $q - 1) {
            my $r;
            if ($ties == 0) { $r = '' . ($pos + 1) }
            elsif ($ties == 1) { $r = '' . $dense }
            elsif ($ties == 2) {
                my $v2 = 2 * ($pos + 1) + $k - 1;
                $r = int($v2 / 2) . '.' . ($v2 % 2 ? 5 : 0);
            }
            else { $r = '' . ($t + 1) }
            $out[$idx->[$t]] = $r;
        }
        $pos = $q;
    }
    return (\@out, $idx);
}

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

sub rank {
    my ($values, $order, $ties) = @_;
    my ($xs) = parse_dlist($values);
    my ($o, $t) = (_need01($order), _need_ties($ties));
    return (_ranks($xs, $o, $t))[0];
}

sub rank_table {
    my ($table, $order, $ties) = @_;
    my $rows = need_rows($table);
    my ($o, $t) = (_need01($order), _need_ties($ties));
    my ($xs) = _col_dec($rows, 1);
    my ($rk, $idx) = _ranks($xs, $o, $t);
    return [ map { [ $rows->[$_][0], $rows->[$_][1], $rk->[$_] ] } @$idx ];
}

sub top_n {
    my ($table, $n, $order, $with_ties) = @_;
    my $rows = need_rows($table);
    invalid(undef, '件数が負です', HikariKit::Ranking::ErrorCodes::TOP_N_NEGATIVE) if $n < 0;
    range_error('件数が多すぎます', HikariKit::Ranking::ErrorCodes::TOP_N_TOO_LARGE) if $n > N_MAX;
    my $o = _need01($order);
    my ($xs) = _col_dec($rows, 1);
    my ($rk, $idx) = _ranks($xs, $o, 0);
    return [] if $n == 0 || !@$rows;
    my $cut = $n < @$idx ? $n : scalar @$idx;
    if ($with_ties) {
        $cut++ while $cut < @$idx && $xs->[$idx->[$cut]] == $xs->[$idx->[$cut - 1]];
    }
    return [ map { [ $rk->[$_], $rows->[$_][0], $rows->[$_][1] ] } @{$idx}[0 .. $cut - 1] ];
}

sub percent_rank {
    my ($values, $value, $digits, $mode) = @_;
    my ($xs, $S) = parse_dlist($values);
    my ($vm, $vs) = parse_dec($value);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    my $S2 = $S > $vs ? $S : $vs;
    my $xs2 = realign($xs, $S, $S2);
    my $v2 = rescale($vm, $vs, $S2);
    my $n = @$xs2;
    return undef if $n < 2 || !grep { $_ == $v2 } @$xs2;
    my $less = scalar grep { $_ < $v2 } @$xs2;
    return fmt_dec(scaled_div($less * 100, $n - 1, 0, $d, $m), $d);
}

sub deviation_score {
    my ($values, $digits, $mode) = @_;
    my ($xs) = parse_dlist($values);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    my $n = @$xs;
    return [] if $n == 0;
    my ($w, $tt) = _ss($xs);
    my @out;
    my $base = big(50) * pow10($d);
    my $x0 = big($xs->[0]);
    for my $x (@$xs) {
        if ($w == 0) { push @out, fmt_dec($base, $d); next }
        my $dev = $n * (big($x) - $x0) - $tt;
        my $v = sqrt_ratio_round($dev * $dev, $w, $d + 1, $m);
        push @out, fmt_ans($base + ($dev < 0 ? -big($v) : big($v)), $d);
    }
    return \@out;
}

# spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数
sub _pct2 {
    my ($sp, $name) = @_;
    my ($mm, $sc) = s_dec($sp, $name);
    invalid($name, '小数点以下は 2 桁までです', HikariKit::Ranking::ErrorCodes::PERCENT_TOO_MANY_DECIMALS) if $sc > 2;
    return $mm * pow10(2 - $sc);
}

sub _pct2_arg {
    my ($s) = @_;
    my ($mm, $sc) = parse_dec($s);
    invalid(undef, '小数点以下は 2 桁までです', HikariKit::Ranking::ErrorCodes::PERCENT_TOO_MANY_DECIMALS) if $sc > 2;
    return $mm * pow10(2 - $sc);
}

sub classify {
    my ($table, $spec) = @_;
    my $rows = need_rows($table);
    my $sp = parse_spec($spec, [qw(a b edge digits mode)], [qw(a b)]);
    my $a100 = _pct2($sp, 'a');
    my $b100 = _pct2($sp, 'b');
    invalid('b', '境目は 0 < a < b <= 100 です', HikariKit::Ranking::ErrorCodes::BAD_ABC_BOUNDARY) unless 0 < $a100 && $a100 < $b100 && $b100 <= 10000;
    my $edge = spec_int($sp, 'edge', 0, 1, [0]);
    my $d = spec_int($sp, 'digits', 0, DIG_FRAC, [2]);
    my $m = spec_int($sp, 'mode', 0, 3, [1]);
    my ($xs, $S) = _col_dec($rows, 1);
    for my $x (@$xs) { invalid(undef, '金額が負です', HikariKit::Ranking::ErrorCodes::NEGATIVE_AMOUNT) if $x < 0 }
    return [] unless @$rows;
    my $total = Math::BigInt->new(0);
    $total = $total + $_ for @$xs;
    invalid(undef, '合計が 0 です', HikariKit::Ranking::ErrorCodes::TOTAL_ZERO) if $total == 0;
    my @idx = sort { $xs->[$b] <=> $xs->[$a] || $a <=> $b } 0 .. $#$xs;
    my @out;
    my $cum = Math::BigInt->new(0);
    my $rk = 0;
    for my $i (@idx) {
        $rk++;
        my $before = $cum;
        $cum = $cum + $xs->[$i];
        my $ref = $edge == 0 ? $cum : $before;
        my $lhs = $ref * 10000;
        my $cls;
        if ($edge == 0) {
            $cls = $lhs <= $a100 * $total ? 'A' : ($lhs <= $b100 * $total ? 'B' : 'C');
        } else {
            $cls = $lhs < $a100 * $total ? 'A' : ($lhs < $b100 * $total ? 'B' : 'C');
        }
        my $share = scaled_div(big($xs->[$i]) * 100, $total, 0, $d, $m);
        my $cs = scaled_div($cum * 100, $total, 0, $d, $m);
        push @out, ['' . $rk, $rows->[$i][0], fmt_dec($xs->[$i], $S), fmt_dec($share, $d), fmt_dec($cs, $d), $cls];
    }
    return \@out;
}

sub summary {
    my ($result, $digits, $mode) = @_;
    my $rows = need_rows($result);
    my ($d, $m) = (p_digits($digits), p_mode($mode));
    my ($xs, $S) = _col_dec($rows, 2);
    for my $r (@$rows) {
        invalid(undef, 'classify の結果の形ではありません', HikariKit::Ranking::ErrorCodes::BAD_CLASSIFY_RESULT) if @$r < 6 || $r->[5] !~ /\A[ABC]\z/;
    }
    my %cnt = (A => 0, B => 0, C => 0);
    my %amt = (A => Math::BigInt->new(0), B => Math::BigInt->new(0), C => Math::BigInt->new(0));
    my $total = Math::BigInt->new(0);
    for my $i (0 .. $#$rows) {
        my $c = $rows->[$i][5];
        $cnt{$c}++;
        $amt{$c} = $amt{$c} + $xs->[$i];
        $total = $total + $xs->[$i];
    }
    return undef if $total == 0;
    return [ map { [ $_, '' . $cnt{$_}, fmt_ans($amt{$_}, $S), fmt_dec(scaled_div($amt{$_} * 100, $total, 0, $d, $m), $d) ] } qw(A B C) ];
}

sub pareto_count {
    my ($values, $pct) = @_;
    my ($xs) = parse_dlist($values);
    my $p = _pct2_arg($pct);
    invalid(undef, '累積構成比は 0 より大きく 100 以下です', HikariKit::Ranking::ErrorCodes::BAD_PARETO_PERCENT) unless 0 < $p && $p <= 10000;
    for my $x (@$xs) { invalid(undef, '金額が負です', HikariKit::Ranking::ErrorCodes::NEGATIVE_AMOUNT) if $x < 0 }
    my $total = Math::BigInt->new(0);
    $total = $total + $_ for @$xs;
    return undef if $total == 0;
    my $cum = Math::BigInt->new(0);
    my $k = 0;
    for my $x (sort { $b <=> $a } @$xs) {
        $k++;
        $cum = $cum + $x;
        return $k if $cum * 10000 >= $p * $total;
    }
    return scalar @$xs;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Ranking',
    classify => [HikariKit::Ranking::ErrorCodes::LOOK_ABC_CLASSIFY, HikariKit::Ranking::ErrorCodes::LOOK_ABC_CLASSIFY_T],
    deviation_score => [HikariKit::Ranking::ErrorCodes::LOOK_RANK_DEVIATION_SCORE, HikariKit::Ranking::ErrorCodes::LOOK_RANK_DEVIATION_SCORE_T],
    pareto_count => [HikariKit::Ranking::ErrorCodes::LOOK_ABC_PARETO_COUNT, HikariKit::Ranking::ErrorCodes::LOOK_ABC_PARETO_COUNT_T],
    percent_rank => [HikariKit::Ranking::ErrorCodes::LOOK_RANK_PERCENT_RANK, HikariKit::Ranking::ErrorCodes::LOOK_RANK_PERCENT_RANK_T],
    rank => [HikariKit::Ranking::ErrorCodes::LOOK_RANK_RANK, HikariKit::Ranking::ErrorCodes::LOOK_RANK_RANK_T],
    rank_table => [HikariKit::Ranking::ErrorCodes::LOOK_RANK_RANK_TABLE, HikariKit::Ranking::ErrorCodes::LOOK_RANK_RANK_TABLE_T],
    summary => [HikariKit::Ranking::ErrorCodes::LOOK_ABC_SUMMARY, HikariKit::Ranking::ErrorCodes::LOOK_ABC_SUMMARY_T],
    top_n => [HikariKit::Ranking::ErrorCodes::LOOK_RANK_TOP_N, HikariKit::Ranking::ErrorCodes::LOOK_RANK_TOP_N_T],
);

1;
