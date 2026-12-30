package HikariKit::Delta;
# 前後の 2 つの表をキーで突き合わせた差分（追加・削除・変更した列・件数）の抽出。Python 版 hikarikit/delta の Perl 版（説明書_データ移行モジュール.md）。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Delta::ErrorCodes;
use utf8;
use sort 'stable';

use HikariKit::Bizcore qw(invalid);
use HikariKit::Migrate qw(MAX_COLS cell check_table dec_cmp opt_cols opt_int parse_cols parse_opts read_number strip width try_hk);

sub _delta_spec {
    my ($spec) = @_;
    my $o = parse_opts($spec, [qw(key cols header dupkey trim num)], ['key']);
    my $key = parse_cols($o->{key}, 'key', 20);
    my $cols = opt_cols($o, 'cols', MAX_COLS);
    if ($cols) {
        my %k = map { $_ => 1 } @$key;
        invalid('cols', undef, HikariKit::Delta::ErrorCodes::COLS_OVERLAP_KEY) if grep { $k{$_} } @$cols;
    }
    my $num = opt_cols($o, 'num', MAX_COLS) || [];
    return ($key, $cols, opt_int($o, 'header', 0, 1, 0), opt_int($o, 'dupkey', 0, 2, 0), opt_int($o, 'trim', 0, 1, 0), $num);
}

sub _cmp_keys {
    my ($a, $b) = @_;
    for my $i (0 .. $#$a) {
        my $c = $a->[$i] cmp $b->[$i];
        return $c if $c;
    }
    return 0;
}

# キーの順に並べた [[キーの組, 行], ...]
sub _load_keyed {
    my ($table, $key, $header, $dupkey, $trim, $label) = @_;
    check_table($table);
    my @items;
    my $i = 0;
    for my $r (@$table) {
        $i++;
        next if $header && $i == 1;
        push @items, [ [ map { $trim ? strip(cell($r, $_)) : cell($r, $_) } @$key ], $i, $r ];
    }
    @items = sort { _cmp_keys($a->[0], $b->[0]) } @items;
    my (@out, @dups);
    for my $it (@items) {
        my ($k, $ri, $r) = @$it;
        if (@out && _cmp_keys($out[-1][0], $k) == 0) {
            push @dups, $ri;
            $out[-1] = [ $k, $r ] if $dupkey == 2;
            next;
        }
        push @out, [ $k, $r ];
    }
    if (@dups && $dupkey == 0) {
        my $m = $dups[0];
        for (@dups) { $m = $_ if $_ < $m }
        invalid("$label:$m", undef, HikariKit::Delta::ErrorCodes::DUPLICATE_KEY);
    }
    return \@out;
}

sub _cells_equal {
    my ($a, $b, $trim, $numeric) = @_;
    ($a, $b) = (strip($a), strip($b)) if $trim;
    if ($numeric) {
        return 1 if $a eq '' && $b eq '';
        my ($ok, $r) = try_hk(sub { dec_cmp([ read_number($a, 0) ], [ read_number($b, 0) ]) == 0 ? 1 : 0 });
        return $ok ? $r : ($a eq $b ? 1 : 0);
    }
    return $a eq $b ? 1 : 0;
}

# ([[種別, キーの組, 前の行, 後の行, [変わった列]], ...], key)
sub _delta {
    my ($before, $after, $spec) = @_;
    my ($key, $cols, $header, $dupkey, $trim, $num) = _delta_spec($spec);
    my $A = _load_keyed($before, $key, $header, $dupkey, $trim, 'before');
    my $B = _load_keyed($after, $key, $header, $dupkey, $trim, 'after');
    my ($wa, $wb) = (width($before), width($after));
    my $w = $wa > $wb ? $wa : $wb;
    my %inkey = map { $_ => 1 } @$key;
    my @cmp_cols = $cols ? @$cols : grep { !$inkey{$_} } 1 .. $w;
    my %numset = map { $_ => 1 } @$num;
    my @events;
    my ($i, $j) = (0, 0);
    while ($i < @$A || $j < @$B) {
        if ($j >= @$B || ($i < @$A && _cmp_keys($A->[$i][0], $B->[$j][0]) < 0)) {
            push @events, [ 'D', $A->[$i][0], $A->[$i][1], undef, [] ];
            $i++;
        } elsif ($i >= @$A || _cmp_keys($B->[$j][0], $A->[$i][0]) < 0) {
            push @events, [ 'A', $B->[$j][0], undef, $B->[$j][1], [] ];
            $j++;
        } else {
            my ($ra, $rb) = ($A->[$i][1], $B->[$j][1]);
            my @ch = grep { !_cells_equal(cell($ra, $_), cell($rb, $_), $trim, $numset{$_}) } @cmp_cols;
            push @events, [ (@ch ? 'C' : 'U'), $A->[$i][0], $ra, $rb, \@ch ];
            $i++;
            $j++;
        }
    }
    return (\@events, $key);
}

sub diff_diff {
    my ($before, $after, $spec) = @_;
    my ($events, $key) = _delta($before, $after, $spec);
    my @out;
    for my $e (@$events) {
        my ($kind, $k, $ra, $rb, $ch) = @$e;
        my $src = defined $rb ? $rb : $ra;
        my @keycells = map { cell($src, $_) } @$key;
        if ($kind eq 'A' || $kind eq 'D') { push @out, [ $kind, '0', '', '', @keycells ] }
        elsif ($kind eq 'C') { push @out, [ 'C', "$_", cell($ra, $_), cell($rb, $_), @keycells ] for @$ch }
    }
    return \@out;
}

sub diff_added { my ($events) = _delta(@_); return [ map { [ @{ $_->[3] } ] } grep { $_->[0] eq 'A' } @$events ] }
sub diff_deleted { my ($events) = _delta(@_); return [ map { [ @{ $_->[2] } ] } grep { $_->[0] eq 'D' } @$events ] }
sub diff_changed_rows { my ($events) = _delta(@_); return [ map { [ @{ $_->[3] } ] } grep { $_->[0] eq 'C' } @$events ] }

sub diff_summary {
    my ($events) = _delta(@_);
    my %n = (A => 0, C => 0, D => 0, U => 0);
    $n{ $_->[0] }++ for @$events;
    return [ $n{A}, $n{C}, $n{D}, $n{U} ];
}

sub diff_changed_columns {
    my ($events) = _delta(@_);
    my %cnt;
    for my $e (@$events) { $cnt{$_}++ for @{ $e->[4] } }
    return [ map { [ "$_", "$cnt{$_}" ] } sort { $a <=> $b } keys %cnt ];
}

sub diff_is_same {
    my ($events) = _delta(@_);
    for my $e (@$events) { return 0 if $e->[0] ne 'U' }
    return 1;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Delta',
    diff_added => [HikariKit::Delta::ErrorCodes::LOOK_DIFF_ADDED, HikariKit::Delta::ErrorCodes::LOOK_DIFF_ADDED_T],
    diff_changed_columns => [HikariKit::Delta::ErrorCodes::LOOK_DIFF_CHANGED_COLUMNS, HikariKit::Delta::ErrorCodes::LOOK_DIFF_CHANGED_COLUMNS_T],
    diff_changed_rows => [HikariKit::Delta::ErrorCodes::LOOK_DIFF_CHANGED_ROWS, HikariKit::Delta::ErrorCodes::LOOK_DIFF_CHANGED_ROWS_T],
    diff_deleted => [HikariKit::Delta::ErrorCodes::LOOK_DIFF_DELETED, HikariKit::Delta::ErrorCodes::LOOK_DIFF_DELETED_T],
    diff_diff => [HikariKit::Delta::ErrorCodes::LOOK_DIFF_DIFF, HikariKit::Delta::ErrorCodes::LOOK_DIFF_DIFF_T],
    diff_is_same => [HikariKit::Delta::ErrorCodes::LOOK_DIFF_IS_SAME, HikariKit::Delta::ErrorCodes::LOOK_DIFF_IS_SAME_T],
    diff_summary => [HikariKit::Delta::ErrorCodes::LOOK_DIFF_SUMMARY, HikariKit::Delta::ErrorCodes::LOOK_DIFF_SUMMARY_T],
);

1;
