package HikariKit::ReconcileTotals;
# 移行の照合: 列・行・表のハッシュ（SHA-256 ベース）、合計（小数も正確に）、コントロールトータル、前後の突き合わせ。
# Python 版 hikarikit/reconcile_totals の Perl 版（説明書_データ移行モジュール.md）。SHA-256 は標準（コア）の Digest::SHA。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Migrate::ErrorCodes;
use HikariKit::ReconcileTotals::ErrorCodes;
use utf8;
use Digest::SHA ();
use Math::BigInt;

use HikariKit::Bizcore qw(invalid range_error shape_error);
use HikariKit::Migrate qw(MAX_COLS MAX_LEN MAX_SCALE_SUM at cell dec_cmp fmt_dec need_col opt_cols opt_int parse_opts
    read_number strip sum_scaled width data_rows isdig surrogate_free try_hk split_c);

sub _utf8 { my ($s) = @_; utf8::encode($s); return $s }

sub _enc { my $b = _utf8($_[0]); return length($b) . ':' . $b }

sub _cell_digest { return Digest::SHA::sha256('C' . _enc($_[0])) }

sub _row_digest { my ($cells) = @_; return Digest::SHA::sha256('R' . scalar(@$cells) . ';' . join('', map { _enc($_) } @$cells)) }

# 順序によらないハッシュ: 各ダイジェストの先頭 16 バイトを 128 ビットの整数として足し、2^128 で割った余りを 32 桁の 16 進にする
sub _set_hash {
    my ($digests) = @_;
    my $mod = Math::BigInt->new(2)->bpow(128);
    my $t = Math::BigInt->new(0);
    for my $d (@$digests) {
        $t->badd(Math::BigInt->from_hex('0x' . unpack('H*', substr($d, 0, 16))));
        $t->bmod($mod);
    }
    my $hex = substr($t->as_hex, 2);
    return ('0' x (32 - length $hex)) . $hex;
}

sub _ordered_hash {
    my ($digests) = @_;
    return substr(Digest::SHA::sha256_hex(join '', @$digests), 0, 32);
}

sub _norm_cell {
    my ($c, $trim, $num) = @_;
    $c = strip($c) if $trim;
    if ($num) {
        return '' if strip($c) eq '';
        my ($v, $s) = read_number($c, 2);
        return fmt_dec($v, $s);
    }
    return $c;
}

sub _colnorm {
    my ($rows, $col, $trim, $num) = @_;
    my @out;
    for my $ir (@$rows) {
        my ($i, $r) = @$ir;
        my ($ok, $v) = try_hk(sub { _norm_cell(cell($r, $col), $trim, $num) });
        at($v, "$i") unless $ok;
        push @out, $v;
    }
    return \@out;
}

sub _col_opts {
    my ($options) = @_;
    my $o = parse_opts($options, [qw(header trim num)]);
    return (opt_int($o, 'header', 0, 1, 0), opt_int($o, 'trim', 0, 1, 0), opt_int($o, 'num', 0, 1, 0));
}

sub _row_opts {
    my ($options, $allowed) = @_;
    $allowed ||= [qw(header trim num cols)];
    my $o = parse_opts($options, $allowed);
    return (opt_int($o, 'header', 0, 1, 0), opt_int($o, 'trim', 0, 1, 0), (opt_cols($o, 'num', MAX_COLS) || []), opt_cols($o, 'cols', MAX_COLS));
}

# 選んだ列（無ければ全列）のセルを整える。num は選んだ列の何番目か
sub _row_cells {
    my ($row, $cols, $ncols_all, $trim, $num, $ri) = @_;
    my @cs = $cols ? @$cols : (1 .. $ncols_all);
    my %numset = map { $_ => 1 } @$num;
    my @out;
    my $p = 0;
    for my $c (@cs) {
        $p++;
        my ($ok, $v) = try_hk(sub { _norm_cell(cell($row, $c), $trim, $numset{$p}) });
        at($v, "$ri:$c") unless $ok;
        push @out, $v;
    }
    return \@out;
}

sub _digests {
    my ($table, $h, $t, $num, $cols) = @_;
    my $rows = data_rows($table, $h);
    my $w = width($table);
    return [ map { _row_digest(_row_cells($_->[1], $cols, $w, $t, $num, $_->[0])) } @$rows ];
}

sub _read_col_nums {
    my ($rows, $col, $blank_mode) = @_;
    my @vals;
    for my $ir (@$rows) {
        my ($i, $r) = @$ir;
        my $c = cell($r, $col);
        if (strip($c) eq '') {
            invalid("$i", undef, HikariKit::ReconcileTotals::ErrorCodes::BLANK_NUMBER) if $blank_mode == 1;
            next;
        }
        my ($ok, @v) = try_hk(sub { [ read_number($c, 0) ] });
        at($v[0], "$i") unless $ok;
        push @vals, $v[0];
    }
    return \@vals;
}

my @CT_KINDS = qw(sum hash ordhash nonblank blank distinct);

sub _parse_ct_spec {
    my ($spec) = @_;
    my $o = parse_opts($spec, [qw(cols table)]);
    my @items;
    if (exists $o->{cols}) {
        my @parts = split_c($o->{cols}, ',');
        invalid('cols', undef, HikariKit::ReconcileTotals::ErrorCodes::BAD_CONTROL_SPEC) if @parts > MAX_COLS;
        for my $p (@parts) {
            my $c = index($p, ':');
            my ($col, $k) = $c >= 0 ? (substr($p, 0, $c), substr($p, $c + 1)) : ($p, '');
            invalid('cols', undef, HikariKit::ReconcileTotals::ErrorCodes::BAD_CONTROL_SPEC) if !isdig($col) || length($col) > 4 || substr($col, 0, 1) eq '0' || $col > MAX_COLS || !grep { $_ eq $k } @CT_KINDS;
            push @items, [ 0 + $col, $k ];
        }
    }
    my $tk = $o->{table};
    invalid('table', undef, HikariKit::ReconcileTotals::ErrorCodes::BAD_CONTROL_SPEC) if defined $tk && $tk ne 'hash' && $tk ne 'ordhash';
    return (\@items, $tk);
}

# 数字の文字列の正準形（先頭の 0 を除く。空は 0）
sub _canon { my $s = $_[0]; $s =~ s/\A0+//; return $s eq '' ? '0' : $s }

sub total_sha256_hex {
    my ($t) = @_;
    surrogate_free($t);
    return Digest::SHA::sha256_hex(_utf8($t));
}

sub total_column_hash {
    my ($table, $col, $options) = @_;
    need_col($col);
    my ($h, $t, $n) = _col_opts($options);
    my $vals = _colnorm(data_rows($table, $h), $col, $t, $n);
    return _set_hash([ map { _cell_digest($_) } @$vals ]);
}

sub total_column_hash_ordered {
    my ($table, $col, $options) = @_;
    need_col($col);
    my ($h, $t, $n) = _col_opts($options);
    my $vals = _colnorm(data_rows($table, $h), $col, $t, $n);
    return _ordered_hash([ map { _cell_digest($_) } @$vals ]);
}

sub total_row_hash {
    my ($cells, $options) = @_;
    my $o = parse_opts($options, [qw(trim num)]);
    my $t = opt_int($o, 'trim', 0, 1, 0);
    my $num = opt_cols($o, 'num', MAX_COLS) || [];
    range_error(undef, HikariKit::ReconcileTotals::ErrorCodes::ROW_TOO_WIDE) if @$cells > MAX_COLS;
    return substr(unpack('H*', _row_digest(_row_cells($cells, undef, scalar(@$cells), $t, $num, 1))), 0, 32);
}

sub total_table_hash {
    my ($table, $options) = @_;
    my ($h, $t, $num, $cols) = _row_opts($options);
    return _set_hash(_digests($table, $h, $t, $num, $cols));
}

sub total_table_hash_ordered {
    my ($table, $options) = @_;
    my ($h, $t, $num, $cols) = _row_opts($options);
    return _ordered_hash(_digests($table, $h, $t, $num, $cols));
}

sub total_column_sum {
    my ($table, $col, $options) = @_;
    need_col($col);
    my $o = parse_opts($options, [qw(header blank)]);
    my ($h, $b) = (opt_int($o, 'header', 0, 1, 0), opt_int($o, 'blank', 0, 1, 0));
    my ($t, $s) = sum_scaled(_read_col_nums(data_rows($table, $h), $col, $b));
    return fmt_dec($t, $s);
}

sub total_group_totals {
    my ($table, $kcol, $vcol, $options) = @_;
    need_col($kcol);
    need_col($vcol);
    my $o = parse_opts($options, [qw(header trim)]);
    my ($h, $tr) = (opt_int($o, 'header', 0, 1, 0), opt_int($o, 'trim', 0, 1, 0));
    my $rows = data_rows($table, $h);
    my %groups;
    my @allv;
    for my $ir (@$rows) {
        my ($i, $r) = @$ir;
        my $k = cell($r, $kcol);
        $k = strip($k) if $tr;
        my $g = ($groups{$k} ||= [ 0, [] ]);
        $g->[0]++;
        my $c = cell($r, $vcol);
        if (strip($c) ne '') {
            my ($ok, @v) = try_hk(sub { [ read_number($c, 0) ] });
            at($v[0], "$i") unless $ok;
            push @{ $g->[1] }, $v[0];
            push @allv, $v[0];
        }
    }
    my $sc = 0;
    for my $p (@allv) { $sc = $p->[1] if $p->[1] > $sc }
    range_error(undef, HikariKit::Migrate::ErrorCodes::SCALE_TOO_LARGE) if $sc > MAX_SCALE_SUM;
    my @out;
    for my $k (sort keys %groups) {
        my ($n, $vs) = @{ $groups{$k} };
        my ($tot) = sum_scaled([ @$vs, [ 0, $sc ] ]);
        push @out, [ $k, "$n", fmt_dec($tot, $sc) ];
    }
    return \@out;
}

sub total_control_totals {
    my ($table, $spec, $options) = @_;
    my ($items, $tk) = _parse_ct_spec($spec);
    my ($h, $t, $num) = _row_opts($options, [qw(header trim num)]);
    my %numset = map { $_ => 1 } @$num;
    my $rows = data_rows($table, $h);
    my @out = ([ '0', 'rows', scalar(@$rows) . '' ]);
    for my $it (@$items) {
        my ($col, $k) = @$it;
        if ($k eq 'sum') {
            my ($ts, $sc) = sum_scaled(_read_col_nums($rows, $col, 0));
            push @out, [ "$col", $k, fmt_dec($ts, $sc) ];
            next;
        }
        my $vals = _colnorm($rows, $col, $t, $numset{$col} ? 1 : 0);
        if ($k eq 'hash') { push @out, [ "$col", $k, _set_hash([ map { _cell_digest($_) } @$vals ]) ] }
        elsif ($k eq 'ordhash') { push @out, [ "$col", $k, _ordered_hash([ map { _cell_digest($_) } @$vals ]) ] }
        elsif ($k eq 'nonblank') { push @out, [ "$col", $k, '' . scalar(grep { strip($_) ne '' } @$vals) ] }
        elsif ($k eq 'blank') { push @out, [ "$col", $k, '' . scalar(grep { strip($_) eq '' } @$vals) ] }
        else { my %d = map { $_ => 1 } grep { strip($_) ne '' } @$vals; push @out, [ "$col", $k, '' . scalar(keys %d) ] }
    }
    if ($tk) {
        my $ds = _digests($table, $h, $t, $num, undef);
        push @out, [ '0', "table$tk", $tk eq 'hash' ? _set_hash($ds) : _ordered_hash($ds) ];
    }
    return \@out;
}

sub _cmp_key {
    my ($a, $b) = @_;
    return length($a->[0]) <=> length($b->[0]) || $a->[0] cmp $b->[0] || $a->[1] cmp $b->[1];
}

sub total_compare_totals {
    my ($ta, $tb) = @_;
    for my $r (@$ta, @$tb) { shape_error() if @$r != 3 }
    for my $r (@$ta, @$tb) { invalid(undef, undef, HikariKit::ReconcileTotals::ErrorCodes::BAD_TOTAL_COLUMN) unless isdig($r->[0]) }
    my (%da, %db, %keys);
    for my $r (@$ta) { my $k = [ _canon($r->[0]), $r->[1] ]; $da{"$k->[0]\0$k->[1]"} = $r->[2]; $keys{"$k->[0]\0$k->[1]"} = $k }
    for my $r (@$tb) { my $k = [ _canon($r->[0]), $r->[1] ]; $db{"$k->[0]\0$k->[1]"} = $r->[2]; $keys{"$k->[0]\0$k->[1]"} = $k }
    my @out;
    for my $k (sort { _cmp_key($keys{$a}, $keys{$b}) } keys %keys) {
        my $kk = $keys{$k};
        if (exists $da{$k} && exists $db{$k}) {
            my ($x, $y) = ($da{$k}, $db{$k});
            my $same = $x eq $y;
            if (!$same && $kk->[1] eq 'sum') {
                my ($ok, $r) = try_hk(sub { dec_cmp([ read_number($x) ], [ read_number($y) ]) == 0 ? 1 : 0 });
                $same = $ok ? $r : 0;
            }
            push @out, [ $kk->[0], $kk->[1], $x, $y, $same ? 'OK' : 'NG' ];
        } elsif (exists $da{$k}) {
            push @out, [ $kk->[0], $kk->[1], $da{$k}, '', '前のみ' ];
        } else {
            push @out, [ $kk->[0], $kk->[1], '', $db{$k}, '後のみ' ];
        }
    }
    return \@out;
}

sub total_unmatched_rows {
    my ($before, $after, $options) = @_;
    my $o = parse_opts($options, [qw(header trim num cols cols_b)]);
    my ($h, $t) = (opt_int($o, 'header', 0, 1, 0), opt_int($o, 'trim', 0, 1, 0));
    my $num = opt_cols($o, 'num', MAX_COLS) || [];
    my $ca = opt_cols($o, 'cols', MAX_COLS);
    my $cb = opt_cols($o, 'cols_b', MAX_COLS) || $ca;
    my $digs = sub {
        my ($table, $cols) = @_;
        my $w = width($table);
        return [ map { [ $_->[0], substr(unpack('H*', _row_digest(_row_cells($_->[1], $cols, $w, $t, $num, $_->[0]))), 0, 32) ] } @{ data_rows($table, $h) } ];
    };
    my ($da, $db) = ($digs->($before, $ca), $digs->($after, $cb));
    my @sa = sort { $a->[1] cmp $b->[1] || $a->[0] <=> $b->[0] } @$da;
    my @sb = sort { $a->[1] cmp $b->[1] || $a->[0] <=> $b->[0] } @$db;
    my ($i, $j) = (0, 0);
    my (@ua, @ub);
    while ($i < @sa && $j < @sb) {
        if ($sa[$i][1] eq $sb[$j][1]) { $i++; $j++ }
        elsif ($sa[$i][1] lt $sb[$j][1]) { push @ua, $sa[$i]; $i++ }
        else { push @ub, $sb[$j]; $j++ }
    }
    push @ua, @sa[ $i .. $#sa ] if $i < @sa;
    push @ub, @sb[ $j .. $#sb ] if $j < @sb;
    my $cmp = sub { $a->[0] <=> $b->[0] || $a->[1] cmp $b->[1] };
    return [ (map { [ '前', "$_->[0]", $_->[1] ] } sort $cmp @ua), (map { [ '後', "$_->[0]", $_->[1] ] } sort $cmp @ub) ];
}

sub total_block_hashes {
    my ($table, $size, $options) = @_;
    invalid(undef, undef, HikariKit::ReconcileTotals::ErrorCodes::BAD_BLOCK_SIZE) if $size < 1;
    range_error(undef, HikariKit::ReconcileTotals::ErrorCodes::BLOCK_SIZE_TOO_LARGE) if $size > MAX_LEN * 10;
    my ($h, $t, $num, $cols) = _row_opts($options);
    my $rows = data_rows($table, $h);
    my $w = width($table);
    my @out;
    for (my $s = 0; $s < @$rows; $s += $size) {
        my $e = $s + $size - 1;
        $e = $#$rows if $e > $#$rows;
        my @blk = @$rows[ $s .. $e ];
        my @ds = map { _row_digest(_row_cells($_->[1], $cols, $w, $t, $num, $_->[0])) } @blk;
        push @out, [ "$blk[0][0]", "$blk[-1][0]", _ordered_hash(\@ds) ];
    }
    return \@out;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::ReconcileTotals',
    total_block_hashes => [HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_BLOCK_HASHES, HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_BLOCK_HASHES_T],
    total_column_hash => [HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_COLUMN_HASH, HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_COLUMN_HASH_T],
    total_column_hash_ordered => [HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_COLUMN_HASH_ORDERED, HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_COLUMN_HASH_ORDERED_T],
    total_column_sum => [HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_COLUMN_SUM, HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_COLUMN_SUM_T],
    total_compare_totals => [HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_COMPARE_TOTALS, HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_COMPARE_TOTALS_T],
    total_control_totals => [HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_CONTROL_TOTALS, HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_CONTROL_TOTALS_T],
    total_group_totals => [HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_GROUP_TOTALS, HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_GROUP_TOTALS_T],
    total_row_hash => [HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_ROW_HASH, HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_ROW_HASH_T],
    total_table_hash => [HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_TABLE_HASH, HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_TABLE_HASH_T],
    total_table_hash_ordered => [HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_TABLE_HASH_ORDERED, HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_TABLE_HASH_ORDERED_T],
    total_unmatched_rows => [HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_UNMATCHED_ROWS, HikariKit::ReconcileTotals::ErrorCodes::LOOK_TOTAL_UNMATCHED_ROWS_T],
);

1;
