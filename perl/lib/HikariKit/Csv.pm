package HikariKit::Csv;
# CSV・TSV・Excel のセル番地（拡充）。Python 版 hikarikit/csv の Perl 版（説明書_CSVモジュール.md）。標準のモジュールも浮動小数点も使わない。
# 表は「行 × 文字列の列」（配列リファレンスの配列リファレンス）。区切り delim: 0 ``,``・1 タブ・2 ``;``・3 ``|``。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Csv::ErrorCodes;
use utf8;

use HikariKit::Bizcore qw(invalid parse_error range_error);

use constant { MAX_COL => 16384, MAX_ROW => 1048576, MAX_RECORDS => 1000000 };
my @DELIMS = (',', "\t", ';', '|');
my @NEWLINES = ("\r\n", "\n", "\r");
my $BOM = "\x{FEFF}";

sub _delim {
    my ($d) = @_;
    invalid(undef, '区切りの番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) if $d < 0 || $d > 3;
    return $DELIMS[$d];
}

sub _digits { return $_[0] =~ /\A[0-9]+\z/ ? 1 : 0 }

sub _is_plain_number {
    my ($s) = @_;
    my $t = substr($s, 0, 1) eq '-' ? substr($s, 1) : $s;
    return 0 if $t eq '';
    my $dot = index($t, '.');
    if ($dot >= 0) { return (_digits(substr($t, 0, $dot)) && _digits(substr($t, $dot + 1))) ? 1 : 0 }
    return _digits($t);
}

sub _quote {
    my ($s, $d, $mode) = @_;
    invalid(undef, '引用の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $mode == 0 || $mode == 1 || $mode == 2;
    my $need = (index($s, $d) >= 0 || index($s, '"') >= 0 || index($s, "\r") >= 0 || index($s, "\n") >= 0) ? 1 : 0;
    if ($mode == 1) { $need = 1 }
    elsif ($mode == 2) { $need = ($need || !($s eq '' || _is_plain_number($s))) ? 1 : 0 }
    return $s unless $need;
    (my $e = $s) =~ s/"/""/g;
    return '"' . $e . '"';
}

# text → [[項目…]…]。PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字
sub _parse_records {
    my ($text, $d) = @_;
    my @t = split //, $text;
    my @recs;
    my ($i, $n) = (0, scalar @t);
    while ($i < $n) {
        my @row;
        while (1) {
            if ($i < $n && $t[$i] eq '"') {
                $i++;
                my $buf = '';
                while (1) {
                    parse_error('引用符が閉じていません', undef, HikariKit::Csv::ErrorCodes::UNCLOSED_QUOTE) if $i >= $n;
                    my $c = $t[$i];
                    if ($c eq '"') {
                        if ($i + 1 < $n && $t[$i + 1] eq '"') { $buf .= '"'; $i += 2; next }
                        $i++;
                        last;
                    }
                    $buf .= $c;
                    $i++;
                }
                push @row, $buf;
                if ($i < $n && $t[$i] ne $d && $t[$i] ne "\r" && $t[$i] ne "\n") {
                    parse_error('閉じ引用符のあとに余計な文字があります', undef, HikariKit::Csv::ErrorCodes::TEXT_AFTER_QUOTE);
                }
            } else {
                my $j = $i;
                $j++ while $j < $n && $t[$j] ne $d && $t[$j] ne "\r" && $t[$j] ne "\n";
                push @row, join('', @t[ $i .. $j - 1 ]);
                $i = $j;
            }
            if ($i < $n && $t[$i] eq $d) {
                $i++;
                if ($i >= $n) { push @row, ''; last }
                next;
            }
            last;
        }
        push @recs, \@row;
        range_error('行が多すぎます', HikariKit::Csv::ErrorCodes::TOO_MANY_RECORDS) if @recs > MAX_RECORDS;
        if ($i < $n) {
            if ($t[$i] eq "\r") { $i += ($i + 1 < $n && $t[$i + 1] eq "\n") ? 2 : 1 }
            else { $i++ }
        }
    }
    return \@recs;
}

sub _sheet_parse {
    my ($text, $delim, $bom) = @_;
    my $d = _delim($delim);
    $text = substr($text, 1) if $bom && substr($text, 0, 1) eq $BOM;
    return _parse_records($text, $d);
}

sub line_quote_field { my ($s, $delim, $mode) = @_; return _quote($s, _delim($delim), $mode) }

sub line_neutralize_formula {
    my ($s, $allow) = @_;
    if ($s ne '' && index("=+-\@\t\r", substr($s, 0, 1)) >= 0) {
        return $s if $allow && _is_plain_number($s);
        return "'" . $s;
    }
    return $s;
}

sub line_parse_record {
    my ($text, $delim) = @_;
    my $d = _delim($delim);
    my $recs = _parse_records($text, $d);
    parse_error('1 件ではありません', undef, HikariKit::Csv::ErrorCodes::NOT_ONE_RECORD) if @$recs != 1;
    return $recs;
}

sub line_format_record {
    my ($table, $delim, $mode) = @_;
    my $d = _delim($delim);
    invalid(undef, '1 行ではありません', HikariKit::Csv::ErrorCodes::NOT_ONE_ROW) if @$table != 1;
    return join $d, map { _quote($_, $d, $mode) } @{ $table->[0] };
}

sub sheet_parse { my ($text, $delim, $bom) = @_; return _sheet_parse($text, $delim, $bom) }

sub sheet_format {
    my ($table, $delim, $newline, $mode, $flags) = @_;
    my $d = _delim($delim);
    invalid(undef, '改行の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) if $newline < 0 || $newline > 2;
    invalid(undef, 'flags が不正です', HikariKit::Csv::ErrorCodes::BAD_FLAGS) if $flags < 0 || $flags > 3;
    my $nl = $NEWLINES[$newline];
    my $body = join $nl, map { my $row = $_; join $d, map { _quote($_, $d, $mode) } @$row } @$table;
    $body .= $nl if $flags & 2 && @$table;
    return ($flags & 1 ? $BOM : '') . $body;
}

sub sheet_detect_delimiter {
    my ($text) = @_;
    $text = substr($text, 1) if substr($text, 0, 1) eq $BOM;
    my @t = split //, $text;
    my @counts = (0, 0, 0, 0);
    my $inq = 0;
    my $i = 0;
    while ($i < @t) {
        my $c = $t[$i];
        if ($c eq '"') {
            if ($inq && $i + 1 < @t && $t[$i + 1] eq '"') { $i += 2; next }
            $inq = !$inq;
        } elsif (!$inq) {
            if ($c eq "\r" || $c eq "\n") {
                last if grep { $_ } @counts;
            } else {
                for my $k (0 .. 3) { $counts[$k]++ if $c eq $DELIMS[$k] }
            }
        }
        $i++;
    }
    my ($best, $bc) = (0, $counts[0]);
    for my $k (1 .. 3) { if ($counts[$k] > $bc) { ($best, $bc) = ($k, $counts[$k]) } }
    return $best;
}

sub sheet_record_count { my ($text, $delim) = @_; return scalar @{ _sheet_parse($text, $delim, 1) } }

sub sheet_column_counts { my ($text, $delim) = @_; return [ map { scalar @$_ } @{ _sheet_parse($text, $delim, 1) } ] }

sub sheet_check_columns {
    my ($text, $delim, $expected) = @_;
    invalid(undef, '項目の数が負です', HikariKit::Csv::ErrorCodes::NEGATIVE_COLUMN_COUNT) if $expected < 0;
    my $counts = sheet_column_counts($text, $delim);
    return 0 unless @$counts;
    my $want = $expected == 0 ? $counts->[0] : $expected;
    for my $i (0 .. $#$counts) { return $i + 1 if $counts->[$i] != $want }
    return 0;
}

sub sheet_get_cell {
    my ($text, $delim, $row, $col) = @_;
    invalid(undef, '行・列は 1 以上です', HikariKit::Csv::ErrorCodes::ROW_COL_TOO_SMALL) if $row < 1 || $col < 1;
    my $recs = _sheet_parse($text, $delim, 1);
    return undef if $row > @$recs || $col > @{ $recs->[ $row - 1 ] };
    return $recs->[ $row - 1 ][ $col - 1 ];
}

# ---- Excel の列名・セル番地

sub _col_num {
    my ($letters) = @_;
    my $v = 0;
    for my $c (split //, $letters) {
        $v = $v * 26 + (ord(uc $c) - 64);
        range_error('列が XFD を超えています', HikariKit::Csv::ErrorCodes::COLUMN_BEYOND_XFD) if $v > MAX_COL;
    }
    return $v;
}

sub _is_letters { return $_[0] =~ /\A[A-Za-z]+\z/ ? 1 : 0 }

sub _col_name {
    my ($n) = @_;
    invalid(undef, '列番号は 1 以上です', HikariKit::Csv::ErrorCodes::COLUMN_NUMBER_TOO_SMALL) if $n < 1;
    range_error('列番号が 16384 を超えています', HikariKit::Csv::ErrorCodes::COLUMN_BEYOND_XFD) if $n > MAX_COL;
    my @out;
    while ($n > 0) {
        my $r = ($n - 1) % 26;
        $n = int(($n - 1) / 26);
        unshift @out, chr(65 + $r);
    }
    return join '', @out;
}

sub _parse_ref {
    my ($s) = @_;
    my $i = substr($s, 0, 1) eq '$' ? 1 : 0;
    my $j = $i;
    my $len = length $s;
    $j++ while $j < $len && substr($s, $j, 1) =~ /\A[A-Za-z]\z/;
    my $letters = substr($s, $i, $j - $i);
    invalid(undef, '列の英字がありません', HikariKit::Csv::ErrorCodes::BAD_COLUMN_NAME) if $letters eq '';
    $j++ if substr($s, $j, 1) eq '$';
    my $digits = substr($s, $j);
    invalid(undef, '行番号が不正です', HikariKit::Csv::ErrorCodes::BAD_ROW_NUMBER) if $digits eq '' || $digits !~ /\A[0-9]+\z/ || substr($digits, 0, 1) eq '0';
    my $col = _col_num($letters);
    range_error('行が 1048576 を超えています', HikariKit::Csv::ErrorCodes::ROW_BEYOND_LIMIT) if length($digits) > 7 || $digits > MAX_ROW;
    return ($col, 0 + $digits);
}

sub cell_column_to_number {
    my ($letters) = @_;
    invalid(undef, '列名ではありません', HikariKit::Csv::ErrorCodes::BAD_COLUMN_NAME) unless _is_letters($letters);
    return _col_num($letters);
}

sub cell_number_to_column { return _col_name($_[0]) }

sub cell_parse_ref { return [ _parse_ref($_[0]) ] }

sub cell_format_ref {
    my ($col, $row, $absolute) = @_;
    invalid(undef, '絶対参照の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) if $absolute < 0 || $absolute > 3;
    my $name = _col_name($col);
    invalid(undef, '行番号は 1 以上です', HikariKit::Csv::ErrorCodes::BAD_ROW_NUMBER) if $row < 1;
    range_error('行が 1048576 を超えています', HikariKit::Csv::ErrorCodes::ROW_BEYOND_LIMIT) if $row > MAX_ROW;
    my $ca = ($absolute == 1 || $absolute == 2) ? '$' : '';
    my $ra = ($absolute == 1 || $absolute == 3) ? '$' : '';
    return sprintf('%s%s%s%d', $ca, $name, $ra, $row);
}

sub cell_parse_range {
    my ($ref) = @_;
    invalid(undef, '範囲の書き方が不正です', HikariKit::Csv::ErrorCodes::BAD_RANGE) if ($ref =~ tr/://) > 1;
    my ($a, $b);
    if (index($ref, ':') >= 0) { ($a, $b) = split /:/, $ref, -1 }
    else { $a = $b = $ref }
    $a = '' unless defined $a;
    $b = '' unless defined $b;
    my ($c1, $r1) = _parse_ref($a);
    my ($c2, $r2) = _parse_ref($b);
    return [ ($c1 < $c2 ? $c1 : $c2), ($r1 < $r2 ? $r1 : $r2), ($c1 > $c2 ? $c1 : $c2), ($r1 > $r2 ? $r1 : $r2) ];
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Csv',
    cell_column_to_number => [HikariKit::Csv::ErrorCodes::LOOK_CELL_COLUMN_TO_NUMBER, HikariKit::Csv::ErrorCodes::LOOK_CELL_COLUMN_TO_NUMBER_T],
    cell_format_ref => [HikariKit::Csv::ErrorCodes::LOOK_CELL_FORMAT_REF, HikariKit::Csv::ErrorCodes::LOOK_CELL_FORMAT_REF_T],
    cell_number_to_column => [HikariKit::Csv::ErrorCodes::LOOK_CELL_NUMBER_TO_COLUMN, HikariKit::Csv::ErrorCodes::LOOK_CELL_NUMBER_TO_COLUMN_T],
    cell_parse_range => [HikariKit::Csv::ErrorCodes::LOOK_CELL_PARSE_RANGE, HikariKit::Csv::ErrorCodes::LOOK_CELL_PARSE_RANGE_T],
    cell_parse_ref => [HikariKit::Csv::ErrorCodes::LOOK_CELL_PARSE_REF, HikariKit::Csv::ErrorCodes::LOOK_CELL_PARSE_REF_T],
    line_format_record => [HikariKit::Csv::ErrorCodes::LOOK_LINE_FORMAT_RECORD, HikariKit::Csv::ErrorCodes::LOOK_LINE_FORMAT_RECORD_T],
    line_parse_record => [HikariKit::Csv::ErrorCodes::LOOK_LINE_PARSE_RECORD, HikariKit::Csv::ErrorCodes::LOOK_LINE_PARSE_RECORD_T],
    line_quote_field => [HikariKit::Csv::ErrorCodes::LOOK_LINE_QUOTE_FIELD, HikariKit::Csv::ErrorCodes::LOOK_LINE_QUOTE_FIELD_T],
    sheet_check_columns => [HikariKit::Csv::ErrorCodes::LOOK_SHEET_CHECK_COLUMNS, HikariKit::Csv::ErrorCodes::LOOK_SHEET_CHECK_COLUMNS_T],
    sheet_column_counts => [HikariKit::Csv::ErrorCodes::LOOK_SHEET_COLUMN_COUNTS, HikariKit::Csv::ErrorCodes::LOOK_SHEET_COLUMN_COUNTS_T],
    sheet_format => [HikariKit::Csv::ErrorCodes::LOOK_SHEET_FORMAT, HikariKit::Csv::ErrorCodes::LOOK_SHEET_FORMAT_T],
    sheet_get_cell => [HikariKit::Csv::ErrorCodes::LOOK_SHEET_GET_CELL, HikariKit::Csv::ErrorCodes::LOOK_SHEET_GET_CELL_T],
    sheet_parse => [HikariKit::Csv::ErrorCodes::LOOK_SHEET_PARSE, HikariKit::Csv::ErrorCodes::LOOK_SHEET_PARSE_T],
    sheet_record_count => [HikariKit::Csv::ErrorCodes::LOOK_SHEET_RECORD_COUNT, HikariKit::Csv::ErrorCodes::LOOK_SHEET_RECORD_COUNT_T],
);

1;
