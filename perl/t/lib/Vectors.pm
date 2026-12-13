package Vectors;
# 全言語共通の正解表（tests/vectors）を読む。場所は環境変数 HIKARIKIT_VECTORS、無ければ ../tests/vectors。
use strict;
use warnings;
use utf8;
use File::Spec;
use FindBin;

sub dir {
    return $ENV{HIKARIKIT_VECTORS} if defined $ENV{HIKARIKIT_VECTORS} && length $ENV{HIKARIKIT_VECTORS};
    return File::Spec->catdir($FindBin::Bin, '..', '..', 'tests', 'vectors');
}

# 見出しとコメントを除いた行。各行は列の配列リファレンス（末尾の空の列も残す）。
# $sep は ',' か "\t"。$skip_empty は CSV 用（空行を飛ばす。TSV は空の行も 1 行）。
sub read_rows {
    my ($name, $sep) = @_;
    my $path = File::Spec->catfile(dir(), $name);
    # 厳密な UTF-8 は U+FFFF・U+10FFFF などの非文字を U+FFFD に替えるので、ゆるい utf8 で読む（実行役と同じ）
    open my $fh, '<:utf8', $path or die "正解表を開けません: $path: $!";
    my @rows;
    my $header = 1;
    while (my $line = <$fh>) {
        $line =~ s/\r?\n\z//;
        next if $sep eq ',' && $line eq '';
        next if $line =~ /\A#/;
        if ($header) { $header = 0; next }
        push @rows, [ split /\Q$sep\E/, $line, -1 ];
    }
    close $fh;
    return \@rows;
}

sub csv { return read_rows($_[0], ',') }
sub tsv { return read_rows($_[0], "\t") }

# ---- 日付の拡充・旧暦（DatesCalc・DatesText・DatesCalendar・Koyomi）の正解表を、関数ごとに引く補助

# 正解表（見出し fn・a〜e・expected の tsv）の名前の並びから、関数 $fn の行 [a, b, c, d, e, expected] を返す。
sub fn_rows {
    my ($names, $fn) = @_;
    my @out;
    for my $name (@$names) {
        for my $r (@{ tsv($name) }) {
            next unless defined $r->[0] && $r->[0] eq $fn;
            my @c = @$r;
            push @c, '' while @c < 7;
            push @out, [ @c[1 .. 6] ];
        }
    }
    return \@out;
}

# 正解表の日付の引数。形は YYYY-MM-DD だが存在しない日・0000 年は INVALID（実行役の取り決めと同じ）
sub date_arg {
    my ($s) = @_;
    require HikariKit::Error;
    my ($y, $m, $d) = $s =~ /\A([0-9]{4})-([0-9]{2})-([0-9]{2})\z/ or die "日付の形ではありません: $s";
    my @dim = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31);
    my $leap = ($y % 4 == 0 && $y % 100 != 0) || $y % 400 == 0;
    my $max = $m == 2 && $leap ? 29 : ($m >= 1 && $m <= 12 ? $dim[$m - 1] : 0);
    HikariKit::Error->throw(kind => 'INVALID', message => "存在しない日付です: $s") if $y < 1 || $m < 1 || $m > 12 || $d < 1 || $d > $max;
    return $s;
}

sub _cell_escape {
    my ($s) = @_;
    $s =~ s/\\/\\\\/g;
    $s =~ s/;/\;/g;
    $s =~ s/\|/\\|/g;
    $s =~ s/\t/\\t/g;
    $s =~ s/\n/\\n/g;
    return $s;
}

# 戻り値を、実行役の取り決めと同じ書き方の文字列にする。型 $type は bool・date・int・string・list（要素は |）・table（行は ; 列は |）。
# undef は !NULL。
sub wire {
    my ($type, $v) = @_;
    return '!NULL' unless defined $v;
    return $v ? 'true' : 'false' if $type eq 'bool';
    return join '|', @$v if $type eq 'list';
    return join ';', map { my $r = $_; join '|', map { _cell_escape($_) } @$r } @$v if $type eq 'table';
    return "$v";
}

# $code を呼んで wire() の書き方で返す。HikariKit::Error は !RANGE・!INVALID・!PARSE（場所つきは !INVALID@場所）
sub outcome {
    my ($type, $code) = @_;
    my $v;
    return wire($type, $v) if eval { $v = $code->(); 1 };
    my $e = $@;
    die $e unless ref $e && $e->isa('HikariKit::Error');
    my $where = $e->where;
    return '!' . $e->kind . (defined $where ? '@' . $where : '');
}

# $fns（関数 id => [型, 引数の文字列 a〜e を受ける関数]）を、正解表 $names の行で全件照合する。
# どの関数にも 1 行以上あること、不一致が無いことを確かめる。照合した件数を返す。
sub check_functions {
    my ($names, $fns) = @_;
    my $count = 0;
    for my $fid (sort keys %$fns) {
        my ($type, $call) = @{ $fns->{$fid} };
        my $rows = fn_rows($names, $fid);
        Test::More::ok(scalar(@$rows) > 0, "正解表に行がある: $fid");
        my @ng;
        for my $r (@$rows) {
            my @args = @$r[0 .. 4];
            my $got = outcome($type, sub { $call->(@args) });
            push @ng, "$fid [@args]\n  期待=[$r->[5]]\n  結果=[$got]" if $got ne $r->[5];
        }
        Test::More::is(scalar(@ng), 0, "$fid: " . scalar(@$rows) . ' 件を照合') or Test::More::diag(join "\n", @ng[0 .. ($#ng < 9 ? $#ng : 9)]);
        $count += @$rows;
    }
    return $count;
}

1;
