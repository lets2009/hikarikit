package HikariKit::Allocate;
# 按分・単価・掛け率・加重平均の単価（拡充）。Python 版 hikarikit/allocate の Perl 版（docs/allocate.md・docs/allocate-design.md）。
# 途中の積は 64 ビットを超える（最大約 10^45）ので、掛け算・足し算は HikariKit::Bizcore の imul・iadd・isub・divmod・round_div を通す。
# 依存: HikariKit::Bizcore・HikariKit::Money（消費税 tax_of_net）。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Allocate::ErrorCodes;
use HikariKit::Bizcore::ErrorCodes;
use HikariKit::ComErrorCodes;
use utf8;

use HikariKit::Bizcore qw(check_long_arg format_decimal invalid parse_decimal_parts range_error round_div imul iadd isub divmod pow10);
use HikariKit::Money ();

use constant {
    AMOUNT_LIMIT => 1_000_000_000_000_000,
    FIXED_LIMIT  => 1_000_000_000_000_000_000,
    LIST_MAX     => 1000,
    REMAINDER_MODES => 4,
    QTY_SCALE    => 3,
};

# ---- 内部の部品（_dec）

sub _check_enum { invalid(undef, '番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) if $_[0] < 0 || $_[0] >= $_[1] }
sub _check_longs { check_long_arg($_) for @{ $_[0] } }
sub _need_items { range_error('件数が多すぎます（' . LIST_MAX . ' 件まで）', HikariKit::Bizcore::ErrorCodes::TOO_MANY_ITEMS) if @{ $_[0] } > LIST_MAX }

sub _parse_dec {
    my ($s, $max_digits, $max_frac) = @_;
    $max_digits = 18 unless defined $max_digits;
    $max_frac = 9 unless defined $max_frac;
    my ($v, $frac) = parse_decimal_parts($s);
    my $digits = length($s) - (substr($s, 0, 1) eq '-' ? 1 : 0) - (index($s, '.') >= 0 ? 1 : 0);
    range_error('桁数が多すぎます', HikariKit::Bizcore::ErrorCodes::DECIMAL_TOO_LONG) if $frac > $max_frac || $digits > $max_digits;
    return ($v, $frac);
}

sub _parse_dec_list {
    my ($items, $max_digits, $max_frac) = @_;
    _need_items($items);
    return [ map { [ _parse_dec($_, $max_digits, $max_frac) ] } @$items ];
}

sub _amount_ok { range_error('金額が範囲の外です', HikariKit::Allocate::ErrorCodes::AMOUNT_OUT_OF_RANGE) if abs($_[0]) >= AMOUNT_LIMIT; return $_[0] }

sub _fmt_dec_checked {
    my ($u, $scale) = @_;
    range_error('結果が範囲の外です', HikariKit::Allocate::ErrorCodes::RESULT_OUT_OF_RANGE) if abs($u) >= FIXED_LIMIT;
    return format_decimal($u, $scale);
}

sub _sum { my $t = 0; $t = iadd($t, $_) for @_; return $t }

# ---- 按分

# total（0 以上）を重み w（0 以上・合計は正）で配る
sub _split_abs {
    my ($total, $w, $mode) = @_;
    my $s = _sum(@$w);
    my $n = @$w;
    my @pos = grep { $w->[$_] > 0 } 0 .. $n - 1;
    if ($mode == 3) {
        my @shares = map { round_div(imul($total, $_), $s, 1) } @$w;
        $shares[ $pos[-1] ] = iadd($shares[ $pos[-1] ], isub($total, _sum(@shares)));
        range_error('調整した値が負になります', HikariKit::Allocate::ErrorCodes::ADJUSTED_NEGATIVE) if $shares[ $pos[-1] ] < 0;
        return \@shares;
    }
    my (@shares, @rems);
    for my $i (0 .. $n - 1) {
        my ($q, $r) = divmod(imul($total, $w->[$i]), $s);
        push @shares, $q;
        push @rems, $r;
    }
    my $rem = isub($total, _sum(@shares));
    if ($mode == 0) {
        my @order = sort { $rems[$b] <=> $rems[$a] || $a <=> $b } @pos;
        $shares[$_] = iadd($shares[$_], 1) for @order[ 0 .. $rem - 1 ];
    } elsif ($mode == 1) {
        $shares[ $pos[0] ] = iadd($shares[ $pos[0] ], $rem);
    } else {
        $shares[ $pos[-1] ] = iadd($shares[ $pos[-1] ], $rem);
    }
    return \@shares;
}

sub _by_ratio {
    my ($total, $weights, $mode) = @_;
    _check_enum($mode, REMAINDER_MODES);
    invalid(undef, '重みが不正です', HikariKit::Allocate::ErrorCodes::WEIGHTS_INVALID) if !@$weights || (grep { $_ < 0 } @$weights) || _sum(@$weights) == 0;
    _amount_ok($total);
    range_error('重みの合計が範囲の外です', HikariKit::Allocate::ErrorCodes::SUM_OUT_OF_RANGE) if _sum(@$weights) >= AMOUNT_LIMIT;
    my $sh = _split_abs(abs($total), $weights, $mode);
    return $total < 0 ? [ map { -$_ } @$sh ] : $sh;
}

sub split_by_ratio {
    my ($total, $weights, $remainder) = @_;
    _check_enum($remainder, REMAINDER_MODES);
    _check_longs([$total]);
    _check_longs($weights);
    _need_items($weights);
    return _by_ratio($total, $weights, $remainder);
}

sub split_equal {
    my ($total, $n, $remainder) = @_;
    _check_enum($remainder, 4);
    _check_longs([$total]);
    invalid(undef, '人数が 1 未満です', HikariKit::Allocate::ErrorCodes::PEOPLE_LESS_THAN_1) if $n < 1;
    _amount_ok($total);
    range_error('人数が多すぎます', HikariKit::Allocate::ErrorCodes::PEOPLE_TOO_MANY) if $n > 1000;
    my ($q, $r) = divmod(abs($total), $n);
    my @out = ($q) x $n;
    if ($remainder == 0) { $out[$_]++ for 0 .. $r - 1 }
    elsif ($remainder == 1) { $out[ $n - 1 - $_ ]++ for 0 .. $r - 1 }
    elsif ($remainder == 2) { $out[0] += $r }
    else { $out[-1] += $r }
    return $total < 0 ? [ map { -$_ } @out ] : \@out;
}

# 明細ごとの値引き額（行ごと）
sub _discount_shares {
    my ($amounts, $disc, $mode) = @_;
    my $n = @$amounts;
    my $total = _sum(@$amounts);
    return [ (0) x $n ] if $disc == 0 || $total == 0;
    if ($mode == 3) {
        my @sh = map { round_div(imul($disc, $_), $total, 1) } @$amounts;
        my $carry = isub($disc, _sum(@sh));
        for (my $i = $n - 1; $i >= 0; $i--) {
            my $v = iadd($sh[$i], $carry);
            my $c = $v < 0 ? 0 : $v;
            $c = $amounts->[$i] if $c > $amounts->[$i];
            $sh[$i] = $c;
            $carry = isub($v, $c);
        }
        return \@sh;
    }
    my (@sh, @rems);
    for my $i (0 .. $n - 1) {
        my ($q, $r) = divmod(imul($disc, $amounts->[$i]), $total);
        push @sh, $q;
        push @rems, $r;
    }
    my $rem = isub($disc, _sum(@sh));
    if ($mode == 0) {
        my @order = sort { $rems[$b] <=> $rems[$a] || $a <=> $b } grep { $amounts->[$_] > 0 } 0 .. $n - 1;
        $sh[$_] = iadd($sh[$_], 1) for @order[ 0 .. $rem - 1 ];
    } else {
        for my $i ($mode == 1 ? (0 .. $n - 1) : reverse(0 .. $n - 1)) {
            my $room = isub($amounts->[$i], $sh[$i]);
            my $take = $rem < $room ? $rem : $room;
            $sh[$i] = iadd($sh[$i], $take);
            $rem = isub($rem, $take);
        }
    }
    return \@sh;
}

sub split_discount_shares {
    my ($amounts, $discount, $remainder) = @_;
    _check_enum($remainder, REMAINDER_MODES);
    _check_longs($amounts);
    _check_longs([$discount]);
    invalid(undef, '明細・値引きが不正です', HikariKit::Allocate::ErrorCodes::LINES_DISCOUNT_INVALID) if !@$amounts || (grep { $_ < 0 } @$amounts) || $discount < 0 || $discount > _sum(@$amounts);
    return _discount_shares([@$amounts], $discount, $remainder);
}

sub split_discount {
    my ($amounts, $discount, $remainder) = @_;
    _check_enum($remainder, REMAINDER_MODES);
    _check_longs($amounts);
    _check_longs([$discount]);
    _need_items($amounts);
    invalid(undef, '明細・値引きが不正です', HikariKit::Allocate::ErrorCodes::LINES_DISCOUNT_INVALID) if !@$amounts || (grep { $_ < 0 } @$amounts) || $discount < 0 || $discount > _sum(@$amounts);
    return [@$amounts] if $discount == 0;
    _amount_ok($discount);
    range_error('明細の合計が範囲の外です', HikariKit::Allocate::ErrorCodes::SUM_OUT_OF_RANGE) if _sum(@$amounts) >= AMOUNT_LIMIT;
    my $sh = _discount_shares([@$amounts], $discount, $remainder);
    return [ map { $amounts->[$_] - $sh->[$_] } 0 .. $#$amounts ];
}

sub split_tax_to_lines {
    my ($nets, $rate, $rounding, $remainder) = @_;
    _check_enum($rounding, 4);
    _check_enum($remainder, REMAINDER_MODES);
    _check_longs($nets);
    _need_items($nets);
    invalid(undef, '明細・税率が不正です', HikariKit::Allocate::ErrorCodes::LINES_TAX_INVALID) if !@$nets || (grep { $_ < 0 } @$nets) || $rate < 0 || $rate > 100;
    my $total = _sum(@$nets);
    _amount_ok($total);
    my $tax = HikariKit::Money::tax_of_net($total, $rate, $rounding);
    my $sh = $total > 0 ? _by_ratio($tax, $nets, $remainder) : [ (0) x @$nets ];
    return [ map { [ "$nets->[$_]", "$sh->[$_]", '' . ($nets->[$_] + $sh->[$_]) ] } 0 .. $#$nets ];
}

# ---- 単価・掛け率

sub price_line_total {
    my ($unit_price, $quantity, $rounding) = @_;
    _check_enum($rounding, 4);
    my ($p, $sp) = _parse_dec($unit_price);
    my ($q, $sq) = _parse_dec($quantity);
    return _amount_ok(round_div(imul($p, $q), pow10($sp + $sq), $rounding));
}

sub price_apply_rate {
    my ($amount, $rate, $rounding) = @_;
    _check_enum($rounding, 4);
    check_long_arg($amount);
    my ($r, $s) = _parse_dec($rate);
    invalid(undef, '掛け率が負です', HikariKit::Allocate::ErrorCodes::NEGATIVE_VALUE) if $r < 0;
    _amount_ok($amount);
    return _amount_ok(round_div(imul($amount, $r), imul(100, pow10($s)), $rounding));
}

sub price_discount {
    my ($amount, $kind, $value, $rounding) = @_;
    _check_enum($kind, 2);
    _check_enum($rounding, 4);
    check_long_arg($amount);
    my ($v, $s) = _parse_dec($value);
    invalid(undef, '金額・値が負です', HikariKit::Allocate::ErrorCodes::NEGATIVE_VALUE) if $amount < 0 || $v < 0;
    my $d;
    if ($kind == 0) {
        invalid(undef, '率が 100 を超えています', HikariKit::Allocate::ErrorCodes::DISCOUNT_RATE_OVER_100) if $v > imul(100, pow10($s));
    } else {
        invalid(undef, '値引きの額が不正です', HikariKit::Allocate::ErrorCodes::DISCOUNT_AMOUNT_INVALID) if $s != 0 || $v > $amount;
        $d = $v;
    }
    _amount_ok($amount);
    $d = round_div(imul($amount, $v), imul(100, pow10($s)), $rounding) unless defined $d;
    return $amount - $d;
}

sub price_margin_to_markup {
    my ($margin, $scale, $rounding) = @_;
    _check_enum($rounding, 4);
    my ($m, $s) = _parse_dec($margin);
    invalid(undef, '桁数・利益率が不正です', HikariKit::Allocate::ErrorCodes::MARGIN_INVALID) if $scale < 0 || $scale > 9 || $m >= imul(100, pow10($s));
    return _fmt_dec_checked(round_div(imul(imul(100, $m), pow10($scale)), isub(imul(100, pow10($s)), $m), $rounding), $scale);
}

sub price_markup_to_margin {
    my ($markup, $scale, $rounding) = @_;
    _check_enum($rounding, 4);
    my ($u, $s) = _parse_dec($markup);
    invalid(undef, '桁数・値入率が不正です', HikariKit::Allocate::ErrorCodes::MARKUP_INVALID) if $scale < 0 || $scale > 9 || iadd(imul(100, pow10($s)), $u) <= 0;
    return _fmt_dec_checked(round_div(imul(imul(100, $u), pow10($scale)), iadd(imul(100, pow10($s)), $u), $rounding), $scale);
}

sub price_price_from_cost {
    my ($cost, $kind, $percent, $rounding) = @_;
    _check_enum($kind, 2);
    _check_enum($rounding, 4);
    check_long_arg($cost);
    my ($p, $s) = _parse_dec($percent);
    my $one = imul(100, pow10($s));
    invalid(undef, '原価が負です', HikariKit::Allocate::ErrorCodes::NEGATIVE_VALUE) if $cost < 0;
    invalid(undef, '利益率が 100 以上です', HikariKit::Allocate::ErrorCodes::MARGIN_INVALID) if $kind == 0 && $p >= $one;
    invalid(undef, '値入率が −100 以下です', HikariKit::Allocate::ErrorCodes::MARKUP_INVALID) if $kind == 1 && iadd($one, $p) <= 0;
    _amount_ok($cost);
    my $v = $kind == 0 ? round_div(imul($cost, $one), isub($one, $p), $rounding)
                       : round_div(imul($cost, iadd($one, $p)), $one, $rounding);
    return _amount_ok($v);
}

# ---- 加重平均・移動平均・総平均

sub _qty {
    my ($cell) = @_;
    my ($q, $s) = _parse_dec($cell);
    invalid(undef, '数量は小数点以下 3 桁までです', HikariKit::Allocate::ErrorCodes::QTY_TOO_MANY_DECIMALS) if $s > QTY_SCALE;
    $q = imul($q, pow10(QTY_SCALE - $s));
    invalid(undef, '数量が負です', HikariKit::Allocate::ErrorCodes::NEGATIVE_VALUE) if $q < 0;
    return $q;
}

sub _amt {
    my ($cell) = @_;
    my ($a, $s) = _parse_dec($cell);
    invalid(undef, '金額は 0 以上の整数です', HikariKit::Allocate::ErrorCodes::AMOUNT_NOT_NONNEG_INTEGER) if $s != 0 || $a < 0;
    return $a;
}

# 表の行 → [[種類, 数量×1000, 金額]]。形の誤りは INVALID
sub _rows {
    my ($rows, $only_in) = @_;
    invalid(undef, '表が空です', HikariKit::Allocate::ErrorCodes::TABLE_EMPTY) unless @$rows;
    my @out;
    for my $r (@$rows) {
        if (@$r == 3 && $r->[0] eq 'I') {
            my ($q, $a) = (_qty($r->[1]), _amt($r->[2]));
            invalid(undef, '数量が 0 以下です', HikariKit::Allocate::ErrorCodes::QTY_NOT_POSITIVE) if $q <= 0;
            push @out, [ 'I', $q, $a ];
        } elsif (@$r == 2 && $r->[0] eq 'O' && !$only_in) {
            my $q = _qty($r->[1]);
            invalid(undef, '数量が 0 以下です', HikariKit::Allocate::ErrorCodes::QTY_NOT_POSITIVE) if $q <= 0;
            push @out, [ 'O', $q, 0 ];
        } else {
            invalid(undef, '受払の行の形が不正です', HikariKit::Allocate::ErrorCodes::BAD_LEDGER_ROW);
        }
    }
    return \@out;
}

sub _price { my ($a, $q, $ps, $mode) = @_; return $q > 0 ? round_div(imul($a, pow10($ps + QTY_SCALE)), $q, $mode) : 0 }

sub _pay {
    my ($q_out, $q_all, $a_all, $price, $ps, $mode) = @_;
    return $a_all if $q_out == $q_all;
    my $v = round_div(imul($q_out, $price), pow10($ps + QTY_SCALE), $mode);
    return $a_all < $v ? $a_all : $v;
}

sub average_weighted {
    my ($prices, $quantities, $scale, $rounding) = @_;
    _check_enum($rounding, 4);
    my $pr = _parse_dec_list($prices, 12, 6);
    my $qs = _parse_dec_list($quantities, 12, 6);
    invalid(undef, '件数・桁数が不正です', HikariKit::Allocate::ErrorCodes::WEIGHTED_ARGS_INVALID) if !@$pr || @$pr != @$qs || $scale < 0 || $scale > 6;
    invalid(undef, '負の単価・数量です', HikariKit::Allocate::ErrorCodes::NEGATIVE_VALUE) if (grep { $_->[0] < 0 } @$pr) || (grep { $_->[0] < 0 } @$qs);
    my ($sp, $sq) = (0, 0);
    for (@$pr) { $sp = $_->[1] if $_->[1] > $sp }
    for (@$qs) { $sq = $_->[1] if $_->[1] > $sq }
    my @P = map { imul($_->[0], pow10($sp - $_->[1])) } @$pr;
    my @Q = map { imul($_->[0], pow10($sq - $_->[1])) } @$qs;
    my $sumq = _sum(@Q);
    invalid(undef, '数量の合計が 0 です', HikariKit::Allocate::ErrorCodes::QTY_TOTAL_ZERO) if $sumq == 0;
    my $num = _sum(map { imul($P[$_], $Q[$_]) } 0 .. $#P);
    return _fmt_dec_checked(round_div(imul($num, pow10($scale)), imul($sumq, pow10($sp)), $rounding), $scale);
}

sub average_moving {
    my ($rows, $price_scale, $rounding) = @_;
    _check_enum($rounding, 4);
    _need_items($rows);
    my $ps = $price_scale;
    invalid(undef, '平均単価の桁数が不正です', HikariKit::Allocate::ErrorCodes::PRICE_SCALE_OUT_OF_RANGE) if $ps < 0 || $ps > 6;
    my $rs = _rows($rows, 0);
    my ($Q, $A, $price) = (0, 0, 0);
    my @out;
    for my $e (@$rs) {
        my ($kind, $q, $a) = @$e;
        my $pay = 0;
        if ($kind eq 'I') {
            $Q = iadd($Q, $q);
            $A = iadd($A, $a);
            $price = _price($A, $Q, $ps, $rounding);
        } else {
            invalid(undef, '在庫より多い払出です', HikariKit::Allocate::ErrorCodes::ISSUE_MORE_THAN_STOCK) if $q > $Q;
            $pay = _pay($q, $Q, $A, $price, $ps, $rounding);
            $Q = isub($Q, $q);
            $A = isub($A, $pay);
            $price = 0 if $Q == 0;
        }
        range_error('在庫が範囲の外です', HikariKit::Allocate::ErrorCodes::STOCK_OUT_OF_RANGE) if $Q >= AMOUNT_LIMIT || $A >= AMOUNT_LIMIT || $price >= FIXED_LIMIT;
        push @out, [ format_decimal($Q, QTY_SCALE), "$A", format_decimal($price, $ps), "$pay" ];
    }
    return \@out;
}

sub average_total {
    my ($rows, $issue_qty, $price_scale, $rounding) = @_;
    _check_enum($rounding, 4);
    _need_items($rows);
    my ($iq, $isc) = _parse_dec($issue_qty);
    my $ps = $price_scale;
    invalid(undef, '平均単価の桁数が不正です', HikariKit::Allocate::ErrorCodes::PRICE_SCALE_OUT_OF_RANGE) if $ps < 0 || $ps > 6;
    my $rs = _rows($rows, 1);
    invalid(undef, '払出数量が不正です', HikariKit::Allocate::ErrorCodes::ISSUE_QTY_INVALID) if $isc > QTY_SCALE || $iq < 0;
    $iq = imul($iq, pow10(QTY_SCALE - $isc));
    my $Q = _sum(map { $_->[1] } @$rs);
    my $A = _sum(map { $_->[2] } @$rs);
    invalid(undef, '払出数量が在庫より多いです', HikariKit::Allocate::ErrorCodes::ISSUE_MORE_THAN_STOCK) if $iq > $Q;
    range_error('在庫が範囲の外です', HikariKit::Allocate::ErrorCodes::STOCK_OUT_OF_RANGE) if $Q >= AMOUNT_LIMIT || $A >= AMOUNT_LIMIT;
    my $price = _price($A, $Q, $ps, $rounding);
    my $pay = $iq > 0 ? _pay($iq, $Q, $A, $price, $ps, $rounding) : 0;
    return [ _fmt_dec_checked($price, $ps), "$pay", format_decimal($Q - $iq, QTY_SCALE), '' . ($A - $pay) ];
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Allocate',
    average_moving => [HikariKit::Allocate::ErrorCodes::LOOK_AVERAGE_MOVING, HikariKit::Allocate::ErrorCodes::LOOK_AVERAGE_MOVING_T],
    average_total => [HikariKit::Allocate::ErrorCodes::LOOK_AVERAGE_TOTAL, HikariKit::Allocate::ErrorCodes::LOOK_AVERAGE_TOTAL_T],
    average_weighted => [HikariKit::Allocate::ErrorCodes::LOOK_AVERAGE_WEIGHTED, HikariKit::Allocate::ErrorCodes::LOOK_AVERAGE_WEIGHTED_T],
    price_apply_rate => [HikariKit::Allocate::ErrorCodes::LOOK_PRICE_APPLY_RATE, HikariKit::Allocate::ErrorCodes::LOOK_PRICE_APPLY_RATE_T],
    price_discount => [HikariKit::Allocate::ErrorCodes::LOOK_PRICE_DISCOUNT, HikariKit::Allocate::ErrorCodes::LOOK_PRICE_DISCOUNT_T],
    price_line_total => [HikariKit::Allocate::ErrorCodes::LOOK_PRICE_LINE_TOTAL, HikariKit::Allocate::ErrorCodes::LOOK_PRICE_LINE_TOTAL_T],
    price_margin_to_markup => [HikariKit::Allocate::ErrorCodes::LOOK_PRICE_MARGIN_TO_MARKUP, HikariKit::Allocate::ErrorCodes::LOOK_PRICE_MARGIN_TO_MARKUP_T],
    price_markup_to_margin => [HikariKit::Allocate::ErrorCodes::LOOK_PRICE_MARKUP_TO_MARGIN, HikariKit::Allocate::ErrorCodes::LOOK_PRICE_MARKUP_TO_MARGIN_T],
    price_price_from_cost => [HikariKit::Allocate::ErrorCodes::LOOK_PRICE_PRICE_FROM_COST, HikariKit::Allocate::ErrorCodes::LOOK_PRICE_PRICE_FROM_COST_T],
    split_by_ratio => [HikariKit::Allocate::ErrorCodes::LOOK_SPLIT_BY_RATIO, HikariKit::Allocate::ErrorCodes::LOOK_SPLIT_BY_RATIO_T],
    split_discount => [HikariKit::Allocate::ErrorCodes::LOOK_SPLIT_DISCOUNT, HikariKit::Allocate::ErrorCodes::LOOK_SPLIT_DISCOUNT_T],
    split_equal => [HikariKit::Allocate::ErrorCodes::LOOK_SPLIT_EQUAL, HikariKit::Allocate::ErrorCodes::LOOK_SPLIT_EQUAL_T],
    split_tax_to_lines => [HikariKit::Allocate::ErrorCodes::LOOK_SPLIT_TAX_TO_LINES, HikariKit::Allocate::ErrorCodes::LOOK_SPLIT_TAX_TO_LINES_T],
);

1;
