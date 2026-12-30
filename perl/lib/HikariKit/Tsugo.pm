package HikariKit::Tsugo;
# 突合（2 つの表の突き合わせ・合算の組み合わせ探し）。手順は 説明書_突合モジュール.md。Java 版 Match・Combination と同じ仕様。
# 名寄せ（HikariKit::Nayose）に依存する。浮動小数点は使わない。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Tsugo::ErrorCodes;
use utf8;

use HikariKit::Error;
use HikariKit::Nayose;

=head1 NAME

HikariKit::Tsugo - 突合（請求と入金の突き合わせ・まとめ払いの組み合わせ探し）

=head1 SYNOPSIS

    use utf8;
    use HikariKit::Tsugo;
    my $rows = HikariKit::Tsugo::reconcile($invoices, $payments, 'key=1:1;cmp=3:3:amount:0,4:4:date:5');
    print join('|', @{ $_ }{qw(status left right columns)}), "\n" for @$rows;
    print HikariKit::Tsugo::summary($rows);          # MATCH 1|DIFF 1|LEFT 1|RIGHT 1|BAD 0
    my $idx = HikariKit::Tsugo::find([3000, 5000, 2000, 7000], 17000, '');   # [1, 2, 3, 4]

=head1 関数

C<reconcile($left, $right, $spec)>: 表（文字列の配列リファレンスの配列リファレンス）を突き合わせ、結果の行
（C<{status, left, right, columns}> のハッシュリファレンス）の配列リファレンスを返す。
C<row_to_list($row)>: 行を C<[状態, 左の件番号, 右の件番号, 違った列]> にする。
C<summary($rows)>: C<MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数>。
C<find($amounts, $target, $spec)>: 合計が C<$target>（±tol）になる組み合わせの件番号（1 始まり・昇順）の配列リファレンス。
見つからなければ空。spec・列・金額が不正なときは C<HikariKit::Error>（kind INVALID）。

=cut

my %KIND = map { $_ => 1 } qw(text amount date number);
my @STATUSES = qw(MATCH DIFF LEFT RIGHT BAD);
use constant AMOUNT_MAX => 1_000_000_000_000_000;

sub _bad { HikariKit::Error->throw(kind => 'INVALID', message => $_[0], error_code => $_[1]) }

# 空の文字列は ('') にする（空の部分を不正として扱うため）。末尾の空の部分も残す。
sub _spl {
    my ($s, $sep) = @_;
    return ('') if $s eq '';
    return split /\Q$sep\E/, $s, -1;
}

sub _cols {
    my ($a, $b, $code) = @_;
    _bad('列の組が不正です', $code) unless $a =~ /\A[1-9][0-9]{0,8}\z/ && $b =~ /\A[1-9][0-9]{0,8}\z/;
    return [ 0 + $a, 0 + $b ];
}

sub _parse_spec {
    my ($spec) = @_;
    my %seen;
    for my $part (_spl($spec, ';')) {
        my $i = index($part, '=');
        _bad('spec は 名前=値 を ; でつなぐ', HikariKit::Tsugo::ErrorCodes::SPEC_SYNTAX) if $i < 0;
        my ($name, $value) = (substr($part, 0, $i), substr($part, $i + 1));
        _bad("spec の名前が不正です: $name", HikariKit::Tsugo::ErrorCodes::BAD_SPEC_NAME) if $name !~ /\A(?:key|cmp|norm|match)\z/ || exists $seen{$name};
        $seen{$name} = $value;
    }
    _bad('spec に key がありません', HikariKit::Tsugo::ErrorCodes::MISSING_KEY) unless exists $seen{key};
    my @keys;
    for my $x (_spl($seen{key}, ',')) {
        my @f = _spl($x, ':');
        _bad('key の列の組が不正です', HikariKit::Tsugo::ErrorCodes::BAD_KEY) if @f != 2;
        push @keys, _cols(@f, HikariKit::Tsugo::ErrorCodes::BAD_KEY);
    }
    my @cmps;
    if (exists $seen{cmp}) {
        for my $x (_spl($seen{cmp}, ',')) {
            my @f = _spl($x, ':');
            _bad('cmp の項目が不正です', HikariKit::Tsugo::ErrorCodes::BAD_CMP) if @f != 4 || !$KIND{ $f[2] } || $f[3] !~ /\A(?:0|[1-9][0-9]{0,17})\z/;
            my $c = _cols($f[0], $f[1], HikariKit::Tsugo::ErrorCodes::BAD_CMP);
            my $tol = 0 + $f[3];
            _bad('text・number の許容は 0', HikariKit::Tsugo::ErrorCodes::BAD_CMP) if ($f[2] eq 'text' || $f[2] eq 'number') && $tol != 0;
            push @cmps, [ $c->[0], $c->[1], $f[2], $tol ];
        }
    }
    my $norm = 0;
    if (exists $seen{norm}) {
        _bad('norm は 0〜255', HikariKit::Tsugo::ErrorCodes::BAD_NORM) if $seen{norm} !~ /\A(?:0|[1-9][0-9]{0,2})\z/ || $seen{norm} > 255;
        $norm = 0 + $seen{norm};
    }
    my $mode = exists $seen{match} ? $seen{match} : 'order';
    _bad('match は order か best', HikariKit::Tsugo::ErrorCodes::BAD_MATCH_MODE) unless $mode eq 'order' || $mode eq 'best';
    return (\@keys, \@cmps, $norm, $mode);
}

sub _read_int { return $_[0] =~ /\A-?[0-9]{1,18}\z/ ? 0 + $_[0] : undef }

sub _days_from_civil {
    my ($y, $m, $d) = @_;
    use integer;
    $y -= 1 if $m <= 2;
    my $era = ($y >= 0 ? $y : $y - 399) / 400;
    my $yoe = $y - $era * 400;
    my $doy = (153 * ($m > 2 ? $m - 3 : $m + 9) + 2) / 5 + $d - 1;
    my $doe = $yoe * 365 + $yoe / 4 - $yoe / 100 + $doy;
    return $era * 146097 + $doe - 719468;
}

sub _read_date {
    my ($s) = @_;
    return undef unless $s =~ /\A([0-9]{4})-([0-9]{2})-([0-9]{2})\z/;
    my ($y, $m, $d) = (0 + $1, 0 + $2, 0 + $3);
    return undef if $y < 1 || $m < 1 || $m > 12;
    my $leap = ($y % 4 == 0 && $y % 100 != 0) || $y % 400 == 0;
    my $dim = (31, $leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)[$m - 1];
    return undef if $d < 1 || $d > $dim;
    return _days_from_civil($y, $m, $d);
}

sub _cell { my ($row, $c) = @_; return $c <= @$row ? $row->[$c - 1] : '' }

sub _nz { my ($s, $norm) = @_; return $norm ? HikariKit::Nayose::normalize_text($s, $norm) : $s }

# 1 組の評価: [状態, 違った項目の番号の配列, 違う数]
sub _evaluate {
    my ($cmps, $norm, $lrow, $rrow) = @_;
    my (@bad, @diff);
    my $n = 0;
    for my $c (@$cmps) {
        $n++;
        my ($lc, $rc, $kind, $tol) = @$c;
        my ($a, $b) = (_cell($lrow, $lc), _cell($rrow, $rc));
        if ($kind eq 'text') {
            push @diff, $n if _nz($a, $norm) ne _nz($b, $norm);
            next;
        }
        my ($x, $y) = $kind eq 'date' ? (_read_date($a), _read_date($b)) : (_read_int($a), _read_int($b));
        if (!defined $x || !defined $y) {
            push @bad, $n;
        } elsif (abs($x - $y) > $tol) {
            push @diff, $n;
        }
    }
    return ['BAD', \@bad, @bad + @diff] if @bad;
    return ['DIFF', \@diff, scalar @diff] if @diff;
    return ['MATCH', [], 0];
}

sub _row { my ($st, $l, $r, $cols) = @_; return { status => $st, left => $l, right => $r, columns => defined $cols ? $cols : '' } }

# 結果の行を [状態, 左の件番号, 右の件番号, 違った列]（すべて文字列）にする
sub row_to_list { my ($r) = @_; return [ $r->{status}, "$r->{left}", "$r->{right}", $r->{columns} ] }

# left・right（表）を spec に従って突き合わせ、結果の行の配列リファレンスを返す
sub reconcile {
    my ($left, $right, $spec) = @_;
    my ($keys, $cmps, $norm, $mode) = _parse_spec($spec);
    for my $side (0, 1) {
        my $tbl = $side ? $right : $left;
        next unless @$tbl;
        my $width = 0;
        for my $r (@$tbl) { $width = @$r if @$r > $width }
        for my $c ((map { $_->[$side] } @$keys), (map { $_->[$side] } @$cmps)) {
            _bad('列の番号が表の幅を超えています', HikariKit::Tsugo::ErrorCodes::COLUMN_BEYOND_WIDTH) if $c > $width;
        }
    }
    my $keyof = sub {
        my ($row, $side) = @_;
        my @v = map { _nz(_cell($row, $_->[$side]), $norm) } @$keys;
        return (grep { $_ eq '' } @v) ? undef : join("\0", map { length($_) . ':' . $_ } @v);
    };
    my @lkeys = map { $keyof->($_, 0) } @$left;
    my @rkeys = map { $keyof->($_, 1) } @$right;
    my (%lby, %rby);
    for my $i (0 .. $#lkeys) { push @{ $lby{ $lkeys[$i] } }, $i + 1 if defined $lkeys[$i] }
    for my $j (0 .. $#rkeys) { push @{ $rby{ $rkeys[$j] } }, $j + 1 if defined $rkeys[$j] }

    my (%pairs, %used_right);
    for my $k (keys %lby) {
        my $ls = $lby{$k};
        my $rs = $rby{$k} or next;
        my (%evs, @chosen);
        if ($mode eq 'order') {
            my $m = @$ls < @$rs ? scalar @$ls : scalar @$rs;
            for my $t (0 .. $m - 1) {
                push @chosen, [ $ls->[$t], $rs->[$t] ];
                $evs{"$ls->[$t],$rs->[$t]"} = _evaluate($cmps, $norm, $left->[ $ls->[$t] - 1 ], $right->[ $rs->[$t] - 1 ]);
            }
        } else {
            my @all;
            for my $l (@$ls) {
                for my $r (@$rs) {
                    my $e = _evaluate($cmps, $norm, $left->[ $l - 1 ], $right->[ $r - 1 ]);
                    $evs{"$l,$r"} = $e;
                    push @all, [ $e->[2], $l, $r ];
                }
            }
            my (%ul, %ur);
            for my $p (sort { $a->[0] <=> $b->[0] || $a->[1] <=> $b->[1] || $a->[2] <=> $b->[2] } @all) {
                next if $ul{ $p->[1] } || $ur{ $p->[2] };
                $ul{ $p->[1] } = 1;
                $ur{ $p->[2] } = 1;
                push @chosen, [ $p->[1], $p->[2] ];
            }
        }
        for my $p (@chosen) {
            my ($l, $r) = @$p;
            my $e = $evs{"$l,$r"};
            $pairs{$l} = [ $r, $e->[0], join(',', @{ $e->[1] }) ];
            $used_right{$r} = 1;
        }
    }
    my @out;
    for my $i (1 .. @$left) {
        if (!defined $lkeys[ $i - 1 ]) {
            push @out, _row('BAD', $i, 0);
        } elsif (my $p = $pairs{$i}) {
            push @out, _row($p->[1], $i, $p->[0], $p->[2]);
        } else {
            push @out, _row('LEFT', $i, 0);
        }
    }
    for my $j (1 .. @$right) {
        if (!defined $rkeys[ $j - 1 ]) {
            push @out, _row('BAD', 0, $j);
        } elsif (!$used_right{$j}) {
            push @out, _row('RIGHT', 0, $j);
        }
    }
    return \@out;
}

# 結果の行を数えて "MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数" にする
sub summary {
    my ($rows) = @_;
    my %c = map { $_ => 0 } @STATUSES;
    for my $r (@$rows) {
        _bad('状態が不正です', HikariKit::Tsugo::ErrorCodes::BAD_STATUS) unless defined $r->{status} && exists $c{ $r->{status} };
        $c{ $r->{status} }++;
    }
    return join('|', map { "$_ $c{$_}" } @STATUSES);
}

# amounts（金額の配列リファレンス）から、合計が target（± tol）になる組み合わせを 1 つ探し、
# 件番号（1 始まり・昇順）の配列リファレンスを返す。見つからなければ空
sub find {
    my ($amounts, $target, $spec) = @_;
    $spec = '' unless defined $spec;
    my ($mx, $tol, $limit) = (5, 0, 1_000_000);
    if ($spec ne '') {
        my %pat = (
            max   => qr/\A[1-9][0-9]{0,2}\z/,
            tol   => qr/\A(?:0|[1-9][0-9]{0,14})\z/,
            limit => qr/\A[1-9][0-9]{0,11}\z/,
        );
        my %seen;
        for my $part (_spl($spec, ';')) {
            my $i = index($part, '=');
            _bad('spec は 名前=値 を ; でつなぐ', HikariKit::Tsugo::ErrorCodes::SPEC_SYNTAX) if $i < 0;
            my ($name, $value) = (substr($part, 0, $i), substr($part, $i + 1));
            _bad("spec が不正です: $part", HikariKit::Tsugo::ErrorCodes::BAD_FIND_SPEC) if !$pat{$name} || $seen{$name}++ || $value !~ $pat{$name};
            if    ($name eq 'max') { $mx = 0 + $value }
            elsif ($name eq 'tol') { $tol = 0 + $value }
            else                   { $limit = 0 + $value }
        }
        _bad('max は 1〜100', HikariKit::Tsugo::ErrorCodes::MAX_TOO_LARGE) if $mx > 100;
    }
    _bad('金額は 0〜10^15', HikariKit::Tsugo::ErrorCodes::AMOUNT_OUT_OF_RANGE) if $target < 0 || $target > AMOUNT_MAX || grep { $_ < 0 || $_ > AMOUNT_MAX } @$amounts;
    my $n = @$amounts;
    my $examined = 0;
    my $kmax = $mx < $n ? $mx : $n;
    for my $k (1 .. $kmax) {
        my @idx = (0 .. $k - 1);
        while (1) {
            $examined++;
            my $total = 0;
            $total += $amounts->[$_] for @idx;
            return [ map { $_ + 1 } @idx ] if abs($total - $target) <= $tol;
            return [] if $examined >= $limit;
            my $p = $k - 1;
            $p-- while $p >= 0 && $idx[$p] == $n - $k + $p;
            last if $p < 0;
            $idx[$p]++;
            $idx[$_] = $idx[ $_ - 1 ] + 1 for $p + 1 .. $k - 1;
        }
    }
    return [];
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Tsugo',
    find => [HikariKit::Tsugo::ErrorCodes::LOOK_COMBINATION_FIND, HikariKit::Tsugo::ErrorCodes::LOOK_COMBINATION_FIND_T],
    reconcile => [HikariKit::Tsugo::ErrorCodes::LOOK_MATCH_RECONCILE, HikariKit::Tsugo::ErrorCodes::LOOK_MATCH_RECONCILE_T],
    summary => [HikariKit::Tsugo::ErrorCodes::LOOK_MATCH_SUMMARY, HikariKit::Tsugo::ErrorCodes::LOOK_MATCH_SUMMARY_T],
);

1;
