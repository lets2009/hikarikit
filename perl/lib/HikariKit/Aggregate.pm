package HikariKit::Aggregate;
# 期間・分類の集計（aggregate.period.*・age.*・histogram.*・cross.*・group.*）。Python 版 hikarikit/aggregate の Perl 版。
# 日付は 'YYYY-MM-DD' の文字列、中では通日（0001-01-01 = 1）で計算する。表は行（配列リファレンス）の配列リファレンス。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Aggregate::ErrorCodes;
use HikariKit::Bizcore::ErrorCodes;
use HikariKit::ComErrorCodes;
use HikariKit::DatesCalc::ErrorCodes;
use utf8;
use Math::BigInt;
use HikariKit::Bizcore qw(invalid range_error parse_spec spec_int big fdiv);
use HikariKit::Bizcore::Scaled qw(DIG_FRAC ck fmt_ans fmt_dec need_list need_rows parse_dec parse_dlist realign rescale s_dec scaled_div);
use HikariKit::DatesCalc ();
use HikariKit::DatesCalc::Core qw(ord_of date_of);
use HikariKit::DatesTerms ();

use constant { SPAN_MAX => 36600, AGE_MAX => 200, HIST_MAX => 10000 };

# YYYY-MM-DD（ゼロ埋め・半角）→ 日付の文字列。形の誤り・存在しない日・0000 年は !INVALID
sub _pdate {
    my ($s) = @_;
    invalid(undef, '日付の形が不正です', HikariKit::DatesCalc::ErrorCodes::DATE_FORMAT) if !defined $s || ref $s || $s !~ /\A([0-9]{4})-([0-9]{2})-([0-9]{2})\z/;
    my ($y, $m, $d) = (0 + $1, 0 + $2, 0 + $3);
    my @dim = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31);
    my $leap = ($y % 4 == 0 && $y % 100 != 0) || $y % 400 == 0;
    my $max = ($m >= 1 && $m <= 12) ? ($m == 2 && $leap ? 29 : $dim[$m - 1]) : 0;
    invalid(undef, '存在しない日付です', HikariKit::ComErrorCodes::NO_SUCH_DATE) if $y < 1 || $m < 1 || $m > 12 || $d < 1 || $d > $max;
    return $s;
}

sub _col_dec {
    my ($rows, $c) = @_;
    my @ps;
    for my $r (@$rows) {
        invalid(undef, '行の列が足りません', HikariKit::Aggregate::ErrorCodes::ROW_TOO_SHORT) if @$r <= $c;
        push @ps, [ parse_dec($r->[$c]) ];
    }
    return ([], 0) unless @ps;
    my $S = 0;
    for my $p (@ps) { $S = $p->[1] if $p->[1] > $S }
    return ([ map { rescale($_->[0], $_->[1], $S) } @ps ], $S);
}

# 指定を読む。start は単位 3〜5、closing は単位 7 で必須。
sub _period_args {
    my ($spec, $unit) = @_;
    my $sp = parse_spec($spec, [qw(start closing naming fill)]);
    invalid('start', 'start が必要です', HikariKit::Bizcore::ErrorCodes::SPEC_MISSING_NAME) if ($unit == 3 || $unit == 4 || $unit == 5) && !exists $sp->{start};
    invalid('closing', 'closing が必要です', HikariKit::Bizcore::ErrorCodes::SPEC_MISSING_NAME) if $unit == 7 && !exists $sp->{closing};
    my $start = spec_int($sp, 'start', 1, 12, [4]);
    my $closing = spec_int($sp, 'closing', 0, 31, [31]);
    my $naming = spec_int($sp, 'naming', 0, 1, [0]);
    invalid('naming', 'naming=1 の締め日は 0〜28 です', HikariKit::Aggregate::ErrorCodes::BAD_NAMING_CLOSING) if $unit == 7 && $naming == 1 && $closing > 28;
    my $fill = spec_int($sp, 'fill', 0, 1, [0]);
    return ($start, $closing, $naming, $fill);
}

sub _need_unit {
    invalid(undef, '単位は 0〜7 です', HikariKit::ComErrorCodes::BAD_ENUM) if $_[0] < 0 || $_[0] > 7;
    return $_[0];
}

sub period_label {
    my ($d, $unit, $start, $closing, $naming) = @_;
    return $d if $unit == 0;
    return sprintf('%04d-W%02d', HikariKit::DatesCalc::iso_week_year($d), HikariKit::DatesCalc::iso_week($d)) if $unit == 1;
    my ($y, $mo) = (0 + substr($d, 0, 4), 0 + substr($d, 5, 2));
    return sprintf('%04d-%02d', $y, $mo) if $unit == 2;
    return sprintf('%04d-Q%d', HikariKit::DatesCalc::fiscal_year($d, $start), HikariKit::DatesCalc::fiscal_quarter($d, $start)) if $unit == 3;
    return sprintf('%04d-H%d', HikariKit::DatesCalc::fiscal_year($d, $start), HikariKit::DatesCalc::fiscal_half($d, $start)) if $unit == 4;
    return sprintf('%04d', HikariKit::DatesCalc::fiscal_year($d, $start)) if $unit == 5;
    return sprintf('%04d', $y) if $unit == 6;
    return HikariKit::DatesTerms::terms_fiscal_month($d, $closing, $naming);
}

sub _all_labels {
    my ($d1, $d2, $unit, $start, $closing, $naming) = @_;
    my ($n1, $n2) = (ord_of($d1), ord_of($d2));
    range_error('期間が長すぎます', HikariKit::Aggregate::ErrorCodes::PERIOD_TOO_LONG) if $n2 - $n1 > SPAN_MAX;
    my %seen;
    for my $n ($n1 .. $n2) {
        $seen{ period_label(date_of($n), $unit, $start, $closing, $naming) } = 1;
    }
    return [ sort keys %seen ];
}

sub period_of {
    my ($date, $unit, $spec) = @_;
    my $d = _pdate($date);
    my $u = _need_unit($unit);
    my ($start, $closing, $naming) = _period_args($spec, $u);
    return period_label($d, $u, $start, $closing, $naming);
}

sub list_periods {
    my ($from_date, $to_date, $unit, $spec) = @_;
    my ($a, $b) = (_pdate($from_date), _pdate($to_date));
    my $u = _need_unit($unit);
    my ($start, $closing, $naming) = _period_args($spec, $u);
    invalid(undef, '開始が終了より後です', HikariKit::DatesCalc::ErrorCodes::PERIOD_REVERSED) if $a gt $b;
    return _all_labels($a, $b, $u, $start, $closing, $naming);
}

sub by_period {
    my ($table, $unit, $spec) = @_;
    my $rows = need_rows($table);
    my $u = _need_unit($unit);
    my ($start, $closing, $naming, $fill) = _period_args($spec, $u);
    my @dates;
    for my $r (@$rows) {
        invalid(undef, '行の列が足りません', HikariKit::Aggregate::ErrorCodes::ROW_TOO_SHORT) if @$r < 2;
        push @dates, _pdate($r->[0]);
    }
    my ($xs, $S) = _col_dec($rows, 1);
    return [] unless @$rows;
    my %agg;
    for my $i (0 .. $#dates) {
        my $lab = period_label($dates[$i], $u, $start, $closing, $naming);
        my $e = $agg{$lab} //= [ 0, Math::BigInt->new(0) ];
        $e->[0]++;
        $e->[1] = $e->[1] + $xs->[$i];
    }
    my @labs;
    if ($fill) {
        my @sd = sort @dates;
        @labs = @{ _all_labels($sd[0], $sd[-1], $u, $start, $closing, $naming) };
    } else {
        @labs = sort keys %agg;
    }
    return [ map {
        my $e = $agg{$_} // [ 0, 0 ];
        [ $_, '' . $e->[0], fmt_ans($e->[1], $S) ]
    } @labs ];
}

sub _age {
    my ($birth, $on) = @_;
    my ($by, $bm, $bd) = (0 + substr($birth, 0, 4), 0 + substr($birth, 5, 2), 0 + substr($birth, 8, 2));
    my ($oy, $om, $od) = (0 + substr($on, 0, 4), 0 + substr($on, 5, 2), 0 + substr($on, 8, 2));
    my $a = $oy - $by;
    $a-- if $om * 100 + $od < $bm * 100 + $bd;
    return $a;
}

sub _need_band {
    my ($width, $open_from) = @_;
    invalid(undef, '幅は 1〜100 です', HikariKit::Aggregate::ErrorCodes::BAD_BAND_WIDTH) if $width < 1 || $width > 100;
    invalid(undef, 'まとめる年齢は 0〜200 です', HikariKit::Aggregate::ErrorCodes::BAD_OPEN_FROM) if $open_from < 0 || $open_from > AGE_MAX;
    invalid(undef, 'まとめる年齢は幅の倍数です', HikariKit::Aggregate::ErrorCodes::BAD_OPEN_FROM) if $open_from > 0 && $open_from % $width != 0;
}

sub age_band {
    my ($age, $width, $open_from) = @_;
    invalid(undef, '年齢が負です', HikariKit::Aggregate::ErrorCodes::AGE_NEGATIVE) if $age < 0;
    range_error('年齢は 200 までです', HikariKit::Aggregate::ErrorCodes::AGE_TOO_LARGE) if $age > AGE_MAX;
    _need_band($width, $open_from);
    return "$open_from+" if $open_from > 0 && $age >= $open_from;
    my $lo = int($age / $width) * $width;
    return $lo . '-' . ($lo + $width - 1);
}

sub by_age_band {
    my ($births, $asof, $width, $open_from) = @_;
    my $bs = need_list($births);
    my $on = _pdate($asof);
    _need_band($width, $open_from);
    my @ds = map { _pdate($_) } @$bs;
    for my $d (@ds) { invalid(undef, '基準日より後の生年月日があります', HikariKit::Aggregate::ErrorCodes::BIRTH_AFTER_BASE_DATE) if $d gt $on }
    return [] unless @ds;
    my @ages = map { _age($_, $on) } @ds;
    my $mx = $ages[0];
    for my $a (@ages) { $mx = $a if $a > $mx }
    range_error('年齢は 200 までです', HikariKit::Aggregate::ErrorCodes::AGE_TOO_LARGE) if $mx > AGE_MAX;
    my @key = map { ($open_from > 0 && $_ >= $open_from) ? $open_from : int($_ / $width) * $width } @ages;
    my ($lo, $hi) = ($key[0], $key[0]);
    for my $k (@key) { $lo = $k if $k < $lo; $hi = $k if $k > $hi }
    my %cnt;
    $cnt{$_}++ for @key;
    my @out;
    my $k = $lo;
    while ($k <= $hi) {
        my $lab = ($open_from > 0 && $k >= $open_from) ? "$open_from+" : $k . '-' . ($k + $width - 1);
        push @out, [ $lab, '' . ($cnt{$k} // 0) ];
        $k += $width;
    }
    return \@out;
}

# 床割り算。古い Math::BigInt（Perl 5.16 付属の 1.998）は負の割り算で商を 0 方向へ切り捨て、余りだけ床にする（-15/10 が 商 -1・余り 5）。
# 余りは信用できるので、(被除数 - 余り) / 除数 の割り切れる割り算で商を作り直す（新しい版でも同じ答え）。
sub _fdiv {
    my ($n, $d) = @_;
    my ($q, $r) = $n->copy->bdiv($d);
    return $q if $q * $d + $r == $n;
    my $e = ($n - $r)->bdiv($d);
    return $e;
}

sub _class_index {
    my ($x, $w, $st, $right) = @_;
    my $q = big($x) - big($st);
    return _fdiv($q, big($w)) if $right == 0;
    my $f = _fdiv(-$q, big($w));
    return -$f - 1;
}

sub bins {
    my ($values, $spec) = @_;
    my ($xs, $S) = parse_dlist($values);
    my $sp = parse_spec($spec, [qw(width start right)], ['width']);
    my ($wm, $ws) = s_dec($sp, 'width');
    my ($sm, $ss) = exists $sp->{start} ? s_dec($sp, 'start') : (0, 0);
    my $right = spec_int($sp, 'right', 0, 1, [0]);
    invalid('width', '階級の幅は正です', HikariKit::Aggregate::ErrorCodes::BAD_CLASS_WIDTH) if $wm <= 0;
    return [] unless @$xs;
    my $sh = $S;
    $sh = $ws if $ws > $sh;
    $sh = $ss if $ss > $sh;
    my $xs2 = realign($xs, $S, $sh);
    my $w = rescale($wm, $ws, $sh);
    my $st = rescale($sm, $ss, $sh);
    my @ks = map { _class_index($_, $w, $st, $right) } @$xs2;
    my ($k0, $k1) = ($ks[0], $ks[0]);
    for my $k (@ks) { $k0 = $k if $k < $k0; $k1 = $k if $k > $k1 }
    range_error('階級が多すぎます', HikariKit::Aggregate::ErrorCodes::TOO_MANY_CLASSES) if $k1 - $k0 + 1 > HIST_MAX;
    my %cnt;
    $cnt{"$_"}++ for @ks;
    my @out;
    my $kk = big($k0);
    my $bw = big($w);
    for (my $i = 0; $i <= $k1 - $k0; $i++) {
        my $k = $kk + $i;
        my $lo = big($st) + $k * $bw;
        push @out, [ fmt_ans($lo, $sh), fmt_ans($lo + $bw, $sh), '' . ($cnt{"$k"} // 0) ];
    }
    return \@out;
}

sub class_of {
    my ($value, $width, $start, $right) = @_;
    my ($vm, $vs) = parse_dec($value);
    my ($wm, $ws) = parse_dec($width);
    my ($sm, $ss) = parse_dec($start);
    invalid(undef, 'right は 0 か 1 です', HikariKit::ComErrorCodes::BAD_ENUM) if $right < 0 || $right > 1;
    invalid(undef, '階級の幅は正です', HikariKit::Aggregate::ErrorCodes::BAD_CLASS_WIDTH) if $wm <= 0;
    my $sh = $vs;
    $sh = $ws if $ws > $sh;
    $sh = $ss if $ss > $sh;
    my $x = rescale($vm, $vs, $sh);
    my $w = rescale($wm, $ws, $sh);
    my $st = rescale($sm, $ss, $sh);
    my $k = _class_index($x, $w, $st, $right);
    my $lo = big($st) + $k * big($w);
    return [ fmt_ans($lo, $sh), fmt_ans($lo + big($w), $sh) ];
}

# 並べ方: first は出てきた順、asc は昇順
sub _order_keys {
    my ($keys_in_order, $order) = @_;
    return $order eq 'first' ? [ @$keys_in_order ] : [ sort @$keys_in_order ];
}

sub crosstab {
    my ($table, $spec) = @_;
    my $rows = need_rows($table);
    my $sp = parse_spec($spec, [qw(agg order total label)]);
    my $agg = exists $sp->{agg} ? $sp->{agg} : 'sum';
    my $order = exists $sp->{order} ? $sp->{order} : 'first';
    my $total = spec_int($sp, 'total', 0, 1, [0]);
    my $label = exists $sp->{label} ? $sp->{label} : '合計';
    invalid('agg', 'agg は sum か count です', HikariKit::Aggregate::ErrorCodes::BAD_AGG) if $agg ne 'sum' && $agg ne 'count';
    invalid('order', 'order は first か asc です', HikariKit::Aggregate::ErrorCodes::BAD_ORDER) if $order ne 'first' && $order ne 'asc';
    for my $r (@$rows) {
        invalid(undef, '行の列が足りません', HikariKit::Aggregate::ErrorCodes::ROW_TOO_SHORT) if @$r < ($agg eq 'sum' ? 3 : 2);
    }
    my ($xs, $S);
    if ($agg eq 'sum') { ($xs, $S) = _col_dec($rows, 2) }
    else { ($xs, $S) = ([ (0) x @$rows ], 0) }
    return [] unless @$rows;
    my (@rk, @ck_, %rseen, %cseen);
    for my $r (@$rows) {
        push @rk, $r->[0] unless $rseen{ $r->[0] }++;
        push @ck_, $r->[1] unless $cseen{ $r->[1] }++;
    }
    my $rkeys = _order_keys(\@rk, $order);
    my $ckeys = _order_keys(\@ck_, $order);
    my %cell;
    for my $i (0 .. $#$rows) {
        my ($a, $b) = @{ $rows->[$i] }[0, 1];
        $cell{$a}{$b} = ($cell{$a}{$b} // Math::BigInt->new(0)) + ($agg eq 'sum' ? $xs->[$i] : 1);
    }
    my $f = sub { return $agg eq 'sum' ? fmt_ans($_[0], $S) : '' . ck($_[0]) };
    my @out = ([ '', @$ckeys, ($total ? ($label) : ()) ]);
    my @coltot = map { Math::BigInt->new(0) } @$ckeys;
    my $grand = Math::BigInt->new(0);
    for my $rkey (@$rkeys) {
        my @line = ($rkey);
        my $rt = Math::BigInt->new(0);
        for my $j (0 .. $#$ckeys) {
            my $v = $cell{$rkey}{ $ckeys->[$j] } // 0;
            push @line, $f->($v);
            $rt = $rt + $v;
            $coltot[$j] = $coltot[$j] + $v;
        }
        $grand = $grand + $rt;
        push @line, $f->($rt) if $total;
        push @out, \@line;
    }
    push @out, [ $label, (map { $f->($_) } @coltot), $f->($grand) ] if $total;
    return \@out;
}

sub group_by {
    my ($table, $spec) = @_;
    my $rows = need_rows($table);
    my $sp = parse_spec($spec, [qw(order digits mode)]);
    my $order = exists $sp->{order} ? $sp->{order} : 'first';
    my $d = spec_int($sp, 'digits', 0, DIG_FRAC, [2]);
    my $m = spec_int($sp, 'mode', 0, 3, [1]);
    invalid('order', 'order は first か asc です', HikariKit::Aggregate::ErrorCodes::BAD_ORDER) if $order ne 'first' && $order ne 'asc';
    my ($xs, $S) = _col_dec($rows, 1);
    return [] unless @$rows;
    my (%g, @keys);
    for my $i (0 .. $#$rows) {
        my $k = $rows->[$i][0];
        push @keys, $k unless exists $g{$k};
        push @{ $g{$k} }, $xs->[$i];
    }
    my @out;
    for my $key (@{ _order_keys(\@keys, $order) }) {
        my $v = $g{$key};
        my $t = Math::BigInt->new(0);
        my ($mn, $mx) = ($v->[0], $v->[0]);
        for my $x (@$v) { $t = $t + $x; $mn = $x if $x < $mn; $mx = $x if $x > $mx }
        push @out, [ $key, '' . scalar(@$v), fmt_ans($t, $S), fmt_dec($mn, $S), fmt_dec($mx, $S), fmt_dec(scaled_div($t, scalar(@$v), $S, $d, $m), $d) ];
    }
    return \@out;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Aggregate',
    age_band => [HikariKit::Aggregate::ErrorCodes::LOOK_AGE_AGE_BAND, HikariKit::Aggregate::ErrorCodes::LOOK_AGE_AGE_BAND_T],
    bins => [HikariKit::Aggregate::ErrorCodes::LOOK_HISTOGRAM_BINS, HikariKit::Aggregate::ErrorCodes::LOOK_HISTOGRAM_BINS_T],
    by_age_band => [HikariKit::Aggregate::ErrorCodes::LOOK_AGE_BY_AGE_BAND, HikariKit::Aggregate::ErrorCodes::LOOK_AGE_BY_AGE_BAND_T],
    by_period => [HikariKit::Aggregate::ErrorCodes::LOOK_PERIOD_BY_PERIOD, HikariKit::Aggregate::ErrorCodes::LOOK_PERIOD_BY_PERIOD_T],
    class_of => [HikariKit::Aggregate::ErrorCodes::LOOK_HISTOGRAM_CLASS_OF, HikariKit::Aggregate::ErrorCodes::LOOK_HISTOGRAM_CLASS_OF_T],
    crosstab => [HikariKit::Aggregate::ErrorCodes::LOOK_CROSS_CROSSTAB, HikariKit::Aggregate::ErrorCodes::LOOK_CROSS_CROSSTAB_T],
    group_by => [HikariKit::Aggregate::ErrorCodes::LOOK_GROUP_GROUP_BY, HikariKit::Aggregate::ErrorCodes::LOOK_GROUP_GROUP_BY_T],
    list_periods => [HikariKit::Aggregate::ErrorCodes::LOOK_PERIOD_LIST_PERIODS, HikariKit::Aggregate::ErrorCodes::LOOK_PERIOD_LIST_PERIODS_T],
    period_of => [HikariKit::Aggregate::ErrorCodes::LOOK_PERIOD_PERIOD_OF, HikariKit::Aggregate::ErrorCodes::LOOK_PERIOD_PERIOD_OF_T],
);

1;
