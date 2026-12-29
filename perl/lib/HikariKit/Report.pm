package HikariKit::Report;
# 帳票の組み立て（report.break.*・report.page.*・report.format.*）。Python 版 hikarikit/report の Perl 版。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Report::ErrorCodes;
use utf8;
use Math::BigInt;
use HikariKit::Bizcore qw(invalid range_error parse_spec spec_int big);
use HikariKit::Bizcore::Scaled qw(fmt_ans fmt_dec need_list need_rows parse_dec rescale);

use constant { KEY_MAX => 8, PER_PAGE_MAX => 1000 };

sub _digits { return (defined $_[0] && $_[0] =~ /\A[0-9]+\z/) ? 1 : 0 }

# `1,2,3`（1 始まりの列番号）→ 配列。重複・0・形の誤りは !INVALID@what
sub _cols {
    my ($s, $what) = @_;
    return [] if $s eq '';
    my @out;
    for my $p (split /,/, $s, -1) {
        invalid($what, '列番号が不正です', HikariKit::Report::ErrorCodes::BAD_COLUMN_LIST) if !_digits($p) || length($p) > 4 || $p < 1;
        my $v = 0 + $p;
        invalid($what, '列番号が重複しています', HikariKit::Report::ErrorCodes::BAD_COLUMN_LIST) if grep { $_ == $v } @out;
        push @out, $v;
    }
    return \@out;
}

# 全部の行の列数が同じであること（列数を返す）
sub _rect {
    my ($rows, $minw) = @_;
    $minw //= 1;
    return 0 unless @$rows;
    my $w = @{ $rows->[0] };
    for my $r (@$rows) { invalid(undef, '行の列数がそろっていません', HikariKit::Report::ErrorCodes::RAGGED_ROWS) if @$r != $w }
    invalid(undef, '列がありません', HikariKit::Report::ErrorCodes::NO_COLUMNS) if $w < $minw;
    return $w;
}

# 各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0
sub _levels {
    my ($rows, $keys) = @_;
    my @out;
    for my $i (0 .. $#$rows) {
        my $lv = 0;
        if ($i > 0) {
            for my $j (0 .. $#$keys) {
                my $k = $keys->[$j];
                if ($rows->[$i][$k - 1] ne $rows->[$i - 1][$k - 1]) { $lv = $j + 1; last }
            }
        }
        push @out, $lv;
    }
    return \@out;
}

# spec に書かれた名前の並び（書いた順）
sub _spec_names {
    my ($spec) = @_;
    return () unless defined $spec && length $spec;
    return map { (split /=/, $_, 2)[0] } grep { $_ ne '' } split /;/, $spec, -1;
}

my @BREAK_KNOWN = (qw(keys sum grand labelcol single detail g), map { "s$_" } 1 .. KEY_MAX);

sub insert_totals {
    my ($table, $spec) = @_;
    my $rows = need_rows($table);
    my $sp = parse_spec($spec, \@BREAK_KNOWN);
    my $keys = _cols(exists $sp->{keys} ? $sp->{keys} : '', 'keys');
    my $sums = _cols(exists $sp->{sum} ? $sp->{sum} : '', 'sum');
    my $grand = spec_int($sp, 'grand', 0, 1, [1]);
    my $single = spec_int($sp, 'single', 0, 1, [1]);
    my $detail = spec_int($sp, 'detail', 0, 1, [1]);
    my $labelcol;
    if (exists $sp->{labelcol}) {
        my $lcs = _cols($sp->{labelcol}, 'labelcol');
        invalid('labelcol', 'labelcol は列 1 つです', HikariKit::Report::ErrorCodes::BAD_LABEL_COLUMN) if @$lcs != 1;
        $labelcol = $lcs->[0];
    }
    invalid('keys', 'キーは 8 つまでです', HikariKit::Report::ErrorCodes::TOO_MANY_KEYS) if @$keys > KEY_MAX;
    for my $k (@$keys) { invalid('sum', 'キーの列は合計できません', HikariKit::Report::ErrorCodes::SUM_KEY_OVERLAP) if grep { $_ == $k } @$sums }
    invalid('labelcol', '見出しの列がキー・合計の列と重なっています', HikariKit::Report::ErrorCodes::BAD_LABEL_COLUMN)
        if defined $labelcol && (grep { $_ == $labelcol } @$keys, @$sums);
    my $n_keys = @$keys;
    my %labels;
    for my $j (1 .. $n_keys) { $labels{$j} = exists $sp->{"s$j"} ? $sp->{"s$j"} : '小計' }
    my $glabel = exists $sp->{g} ? $sp->{g} : '合計';
    for my $name (_spec_names($spec)) {
        if ($name =~ /\As([0-9]+)\z/ && $1 > $n_keys) {
            invalid($name, 'キーの数より大きい段の見出しです', HikariKit::Report::ErrorCodes::BAD_LEVEL_LABEL);
        }
    }
    my $w = _rect($rows);
    for my $c (@$keys, @$sums, (defined $labelcol ? ($labelcol) : ())) {
        invalid(undef, '列番号が列数を超えています', HikariKit::Report::ErrorCodes::COLUMN_OUT_OF_TABLE) if $c > $w;
    }
    return [] unless @$rows;
    my (%sc, %xs);
    for my $c (@$sums) {
        my @ps = map { [ parse_dec($_->[$c - 1]) ] } @$rows;
        my $S = 0;
        for my $p (@ps) { $S = $p->[1] if $p->[1] > $S }
        $sc{$c} = $S;
        $xs{$c} = [ map { rescale($_->[0], $_->[1], $S) } @ps ];
    }
    my $lv = _levels($rows, $keys);
    my $n = @$rows;
    my @out;
    my @acc = map { +{ map { $_ => Math::BigInt->new(0) } @$sums } } 0 .. $n_keys;
    my @cnt = (0) x ($n_keys + 1);

    my $total_row = sub {
        my ($level, $i_last) = @_;
        my @row = ('') x $w;
        for my $j (0 .. $level - 1) { $row[ $keys->[$j] - 1 ] = $rows->[$i_last][ $keys->[$j] - 1 ] }
        for my $c (@$sums) { $row[$c - 1] = fmt_ans($acc[$level]{$c}, $sc{$c}) }
        $row[$labelcol - 1] = ($level >= 1 ? $labels{$level} : $glabel) if defined $labelcol;
        return [ ($level >= 1 ? "S$level" : 'G'), @row ];
    };
    my $close = sub {
        my ($level_from, $i_last) = @_;
        for (my $lev = $n_keys; $lev >= $level_from; $lev--) {
            push @out, $total_row->($lev, $i_last) if $cnt[$lev] >= 2 || $single == 1;
            $acc[$lev] = { map { $_ => Math::BigInt->new(0) } @$sums };
            $cnt[$lev] = 0;
        }
    };
    for my $i (0 .. $n - 1) {
        $close->($lv->[$i], $i - 1) if $i > 0 && $lv->[$i] > 0;
        push @out, [ 'D', @{ $rows->[$i] } ] if $detail == 1;
        for my $lev (0 .. $n_keys) {
            for my $c (@$sums) { $acc[$lev]{$c} = $acc[$lev]{$c} + $xs{$c}[$i] }
            $cnt[$lev]++;
        }
    }
    $close->(1, $n - 1);
    push @out, $total_row->(0, $n - 1) if $grand == 1;
    return \@out;
}

sub break_levels {
    my ($table, $keys) = @_;
    my $rows = need_rows($table);
    my $ks = _cols($keys, 'keys');
    invalid('keys', 'キーは 8 つまでです', HikariKit::Report::ErrorCodes::TOO_MANY_KEYS) if @$ks > KEY_MAX;
    my $w = _rect($rows);
    for my $k (@$ks) { invalid(undef, '列番号が列数を超えています', HikariKit::Report::ErrorCodes::COLUMN_OUT_OF_TABLE) if $k > $w }
    return _levels($rows, $ks);
}

sub running_total {
    my ($table, $spec) = @_;
    my $rows = need_rows($table);
    my $sp = parse_spec($spec, [qw(keys sum)]);
    my $keys = _cols(exists $sp->{keys} ? $sp->{keys} : '', 'keys');
    my $sc = _cols(exists $sp->{sum} ? $sp->{sum} : '', 'sum');
    invalid('sum', 'sum は列 1 つです', HikariKit::Report::ErrorCodes::BAD_SUM_COUNT) if @$sc != 1;
    invalid('keys', 'キーは 8 つまでです', HikariKit::Report::ErrorCodes::TOO_MANY_KEYS) if @$keys > KEY_MAX;
    my $w = _rect($rows);
    for my $k (@$keys, @$sc) { invalid(undef, '列番号が列数を超えています', HikariKit::Report::ErrorCodes::COLUMN_OUT_OF_TABLE) if $k > $w }
    my @ps = map { [ parse_dec($_->[ $sc->[0] - 1 ]) ] } @$rows;
    return [] unless @$rows;
    my $S = 0;
    for my $p (@ps) { $S = $p->[1] if $p->[1] > $S }
    my @xs = map { rescale($_->[0], $_->[1], $S) } @ps;
    my $lv = _levels($rows, $keys);
    my (@out, $t);
    $t = Math::BigInt->new(0);
    for my $i (0 .. $#xs) {
        $t = Math::BigInt->new(0) if $lv->[$i] > 0;
        $t = $t + $xs[$i];
        push @out, fmt_ans($t, $S);
    }
    return \@out;
}

sub _kinds {
    my ($ks) = @_;
    for my $k (@$ks) {
        invalid(undef, '行の種類が不正です', HikariKit::Report::ErrorCodes::BAD_ROW_KIND) unless $k eq 'D' || $k eq 'G' || $k =~ /\AS[1-8]\z/;
    }
    return $ks;
}

sub _page_starts {
    my ($kinds, $per_page, $sp) = @_;
    my $head = spec_int($sp, 'head', 0, PER_PAGE_MAX, [0]);
    my $keep = spec_int($sp, 'keep', 0, 1, [1]);
    my $newpage = spec_int($sp, 'newpage', 0, KEY_MAX, [0]);
    my $cap = $per_page - $head;
    invalid('head', '見出しの行数が 1 ページの行数以上です', HikariKit::Report::ErrorCodes::HEAD_TOO_LARGE) if $cap < 1;
    my $n = @$kinds;
    my @starts;
    return \@starts if $n == 0;
    my $page_start = 0;
    push @starts, 0;
    my $forced = 0;
    for my $i (0 .. $n - 1) {
        if ($i > $page_start) {
            my $cnt = $i - $page_start;
            my ($newp, $j) = (0, 0);
            if ($forced) {
                $newp = 1;
                $j = $i;
            } elsif ($cnt >= $cap) {
                $newp = 1;
                $j = $i;
                if ($keep == 1 && $kinds->[$i] ne 'D') {
                    my $t = $i;
                    $t-- while $t > $page_start + 1 && $kinds->[$t] ne 'D';
                    $j = $t if $kinds->[$t] eq 'D';
                }
            }
            if ($newp) {
                push @starts, $j;
                $page_start = $j;
            }
        }
        my $k = $kinds->[$i];
        $forced = ($newpage > 0 && substr($k, 0, 1) eq 'S' && substr($k, 1, 1) <= $newpage) ? 1 : 0;
    }
    return \@starts;
}

sub _per_page {
    invalid(undef, '1 ページの行数は 1 以上です', HikariKit::Report::ErrorCodes::PER_PAGE_TOO_SMALL) if $_[0] < 1;
    range_error('1 ページの行数は 1000 までです', HikariKit::Report::ErrorCodes::PER_PAGE_TOO_LARGE) if $_[0] > PER_PAGE_MAX;
    return $_[0];
}

sub breaks {
    my ($kinds, $per_page, $spec) = @_;
    my $ks = _kinds(need_list($kinds));
    my $pp = _per_page($per_page);
    my $sp = parse_spec($spec, [qw(head keep newpage)]);
    return [ map { $_ + 1 } @{ _page_starts($ks, $pp, $sp) } ];
}

sub numbers {
    my ($kinds, $per_page, $spec) = @_;
    my $ks = _kinds(need_list($kinds));
    my $pp = _per_page($per_page);
    my $sp = parse_spec($spec, [qw(head keep newpage)]);
    my $starts = _page_starts($ks, $pp, $sp);
    my (@out, $pg, $nxt);
    ($pg, $nxt) = (0, 0);
    for my $i (0 .. $#$ks) {
        while ($nxt < @$starts && $starts->[$nxt] <= $i) { $pg++; $nxt++ }
        push @out, $pg;
    }
    return \@out;
}

sub carry {
    my ($amounts, $pages) = @_;
    my $items = need_list($amounts);
    my $ps = need_list($pages);
    invalid(undef, '件数が違います', HikariKit::Report::ErrorCodes::COUNT_MISMATCH) if @$items != @$ps;
    return [] unless @$ps;
    my $bad = $ps->[0] != 1;
    for my $i (1 .. $#$ps) {
        my $df = $ps->[$i] - $ps->[$i - 1];
        $bad = 1 if $df != 0 && $df != 1;
    }
    invalid(undef, 'ページ番号は 1 から 0 か 1 ずつ増えます', HikariKit::Report::ErrorCodes::BAD_PAGE_NUMBERS) if $bad;
    my @parsed = map { $_ ne '' ? [ parse_dec($_) ] : undef } @$items;
    my $S = 0;
    for my $pr (@parsed) { $S = $pr->[1] if $pr && $pr->[1] > $S }
    my @xs = map { $_ ? rescale($_->[0], $_->[1], $S) : 0 } @parsed;
    my $npage = $ps->[-1];
    my @tot = map { Math::BigInt->new(0) } 0 .. $npage;
    for my $i (0 .. $#$ps) { $tot[ $ps->[$i] ] = $tot[ $ps->[$i] ] + $xs[$i] }
    my @out;
    my $cin = Math::BigInt->new(0);
    for my $p (1 .. $npage) {
        my $cout = $cin + $tot[$p];
        push @out, [ '' . $p, fmt_ans($cin, $S), fmt_ans($tot[$p], $S), fmt_ans($cout, $S) ];
        $cin = $cout;
    }
    return \@out;
}

sub _cp_width {
    my ($ch) = @_;
    my $o = ord $ch;
    invalid(undef, '制御文字は幅を決められません', HikariKit::Report::ErrorCodes::CONTROL_CHAR) if $o < 0x20 || $o == 0x7F;
    return 1 if ($o >= 0x20 && $o <= 0x7E) || ($o >= 0xFF61 && $o <= 0xFF9F);
    return 2;
}

sub _width {
    my $s = 0;
    $s += _cp_width($_) for split //, $_[0];
    return $s;
}

my $FW_DIGIT = '０１２３４５６７８９';

# 第 4 引数は番号（省くと区分の番号の外 com.BAD_ENUM。手本 report/report.py の _need_range と同じ）
sub _need_range {
    invalid(undef, '範囲の外です', defined $_[3] ? $_[3] : HikariKit::ComErrorCodes::BAD_ENUM) if $_[0] < $_[1] || $_[0] > $_[2];
    return $_[0];
}

sub blank_repeats {
    my ($table, $spec) = @_;
    my $rows = need_rows($table);
    my $sp = parse_spec($spec, [qw(cols mode starts)]);
    my $cols = _cols(exists $sp->{cols} ? $sp->{cols} : '', 'cols');
    my $mode = spec_int($sp, 'mode', 0, 1, [0]);
    my $st = _cols(exists $sp->{starts} ? $sp->{starts} : '', 'starts');
    my $w = _rect($rows);
    for my $c (@$cols) { invalid(undef, '列番号が列数を超えています', HikariKit::Report::ErrorCodes::COLUMN_OUT_OF_TABLE) if $c > $w }
    my %starts = map { $_ => 1 } @$st;
    my @out;
    for my $i (0 .. $#$rows) {
        my $r = $rows->[$i];
        my @row = @$r;
        if ($i > 0 && !$starts{ $i + 1 }) {
            my $prev = $rows->[$i - 1];
            my $same = 1;
            for my $c (@$cols) {
                my $eq = $r->[$c - 1] eq $prev->[$c - 1];
                if ($mode == 0) {
                    $same = $same && $eq;
                    $row[$c - 1] = '' if $same;
                } elsif ($eq) {
                    $row[$c - 1] = '';
                }
            }
        }
        push @out, \@row;
    }
    return \@out;
}

sub display_width { return _width($_[0]) }

sub fit {
    my ($text, $width, $align, $overflow) = @_;
    my $w = _need_range($width, 0, 1000, HikariKit::Report::ErrorCodes::BAD_WIDTH);
    my $al = _need_range($align, 0, 2);
    my $ov = _need_range($overflow, 0, 1);
    my $tw = _width($text);
    if ($tw > $w) {
        range_error('幅に入りません', HikariKit::Report::ErrorCodes::TEXT_TOO_WIDE) if $ov == 0;
        my ($cut, $acc) = ('', 0);
        for my $ch (split //, $text) {
            my $cw = _cp_width($ch);
            last if $acc + $cw > $w;
            $cut .= $ch;
            $acc += $cw;
        }
        ($text, $tw) = ($cut, $acc);
    }
    my $extra = $w - $tw;
    return $text . (' ' x $extra) if $al == 0;
    return (' ' x $extra) . $text if $al == 1;
    my $left = int($extra / 2);
    return (' ' x $left) . $text . (' ' x ($extra - $left));
}

sub amount {
    my ($value, $width, $neg_style, $comma, $fullwidth) = @_;
    my ($m, $sc) = parse_dec($value);
    my $w = _need_range($width, 0, 1000, HikariKit::Report::ErrorCodes::BAD_WIDTH);
    my $ns = _need_range($neg_style, 0, 4);
    my $neg = $m < 0;
    my $body = fmt_dec(abs($m), $sc);
    my ($ip, $fp) = split /\./, $body, 2;
    $fp //= '';
    if ($comma) {
        my @g;
        while (length($ip) > 3) {
            unshift @g, substr($ip, -3);
            $ip = substr($ip, 0, length($ip) - 3);
        }
        unshift @g, $ip;
        $ip = join ',', @g;
    }
    my $s = $ip . (length $fp ? ".$fp" : '');
    if ($fullwidth) {
        my $res = '';
        for my $ch (split //, $s) {
            if ($ch eq ',') { $res .= '，' }
            elsif ($ch eq '.') { $res .= '．' }
            else { $res .= substr($FW_DIGIT, $ch, 1) }
        }
        $s = $res;
    }
    if ($neg) {
        if ($ns == 0) { $s = ($fullwidth ? '－' : '-') . $s }
        elsif ($ns == 1) { $s = '▲' . $s }
        elsif ($ns == 2) { $s = '△' . $s }
        elsif ($ns == 3) { $s = $fullwidth ? "（$s）" : "($s)" }
        else { $s = $s . ($fullwidth ? '－' : '-') }
    }
    my $tw = _width($s);
    range_error('幅に入りません', HikariKit::Report::ErrorCodes::TEXT_TOO_WIDE) if $tw > $w && $w > 0;
    my $pad = $fullwidth ? '　' : ' ';
    if ($w > 0) {
        my $unit = $fullwidth ? 2 : 1;
        my $k = int(($w - $tw) / $unit);
        $s = ($pad x $k) . $s;
        $s = ' ' . $s if ($w - $tw) % $unit;
    }
    return $s;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Report',
    amount => [HikariKit::Report::ErrorCodes::LOOK_FORMAT_AMOUNT, HikariKit::Report::ErrorCodes::LOOK_FORMAT_AMOUNT_T],
    blank_repeats => [HikariKit::Report::ErrorCodes::LOOK_FORMAT_BLANK_REPEATS, HikariKit::Report::ErrorCodes::LOOK_FORMAT_BLANK_REPEATS_T],
    break_levels => [HikariKit::Report::ErrorCodes::LOOK_BREAK_BREAK_LEVELS, HikariKit::Report::ErrorCodes::LOOK_BREAK_BREAK_LEVELS_T],
    breaks => [HikariKit::Report::ErrorCodes::LOOK_PAGE_BREAKS, HikariKit::Report::ErrorCodes::LOOK_PAGE_BREAKS_T],
    carry => [HikariKit::Report::ErrorCodes::LOOK_PAGE_CARRY, HikariKit::Report::ErrorCodes::LOOK_PAGE_CARRY_T],
    display_width => [HikariKit::Report::ErrorCodes::LOOK_FORMAT_DISPLAY_WIDTH, HikariKit::Report::ErrorCodes::LOOK_FORMAT_DISPLAY_WIDTH_T],
    fit => [HikariKit::Report::ErrorCodes::LOOK_FORMAT_FIT, HikariKit::Report::ErrorCodes::LOOK_FORMAT_FIT_T],
    insert_totals => [HikariKit::Report::ErrorCodes::LOOK_BREAK_INSERT_TOTALS, HikariKit::Report::ErrorCodes::LOOK_BREAK_INSERT_TOTALS_T],
    numbers => [HikariKit::Report::ErrorCodes::LOOK_PAGE_NUMBERS, HikariKit::Report::ErrorCodes::LOOK_PAGE_NUMBERS_T],
    running_total => [HikariKit::Report::ErrorCodes::LOOK_BREAK_RUNNING_TOTAL, HikariKit::Report::ErrorCodes::LOOK_BREAK_RUNNING_TOTAL_T],
);

1;
