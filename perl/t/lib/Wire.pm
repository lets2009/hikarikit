package Wire;
# 拡充の新しいモジュールの正解表（値は実行役の書き方のまま）を、実行役と同じ読み方で全件照合する。
# 手本は python/tests/vectors.py の wire_rows・wire_arg・wire_value・check_wire。
use strict;
use warnings;
use utf8;
use File::Spec;
use Scalar::Util ();
use Test::More ();
use Vectors;
use HikariKit::Error;

my %ESC = (t => "\t", n => "\n", r => "\r", '\\' => '\\');
my %CELL_ESC = (';' => ';', '|' => '|', '\\' => '\\', t => "\t", n => "\n", r => "\r");

sub _unescape {
    my ($s) = @_;
    $s =~ s/\\([tnr\\])/$ESC{$1}/g;
    return $s;
}

sub _split {
    my ($s, $sep) = @_;
    my (@parts, $cur);
    $cur = '';
    my ($i, $n) = (0, length $s);
    while ($i < $n) {
        my $c = substr($s, $i, 1);
        if ($c eq '\\' && $i + 1 < $n) { $cur .= substr($s, $i, 2); $i += 2 }
        elsif ($c eq $sep) { push @parts, $cur; $cur = ''; $i++ }
        else { $cur .= $c; $i++ }
    }
    push @parts, $cur;
    return @parts;
}

sub _cell {
    my ($s) = @_;
    $s =~ s/\\([;|\\tnr])/$CELL_ESC{$1}/g;
    return $s;
}

sub _cell_escape {
    my ($s) = @_;
    $s =~ s/\\/\\\\/g;
    $s =~ s/;/\\;/g;
    $s =~ s/\|/\\|/g;
    $s =~ s/\t/\\t/g;
    $s =~ s/\n/\\n/g;
    $s =~ s/\r/\\r/g;
    return $s;
}

sub _escape {
    my ($s) = @_;
    $s =~ s/\\/\\\\/g;
    $s =~ s/\t/\\t/g;
    $s =~ s/\n/\\n/g;
    $s =~ s/\r/\\r/g;
    return $s;
}

# 引数の形の誤り（!PROTOCOL）
sub _protocol { die bless({ msg => $_[0] }, 'Wire::Protocol') }

sub _valid_date {
    my ($s) = @_;
    my ($y, $m, $d) = $s =~ /\A([0-9]{4})-([0-9]{2})-([0-9]{2})\z/ or return 0;
    ($y, $m, $d) = ($y + 0, $m + 0, $d + 0);
    return 0 if $y < 1 || $m < 1 || $m > 12 || $d < 1;
    my @dim = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31);
    my $leap = ($y % 4 == 0 && $y % 100 != 0) || $y % 400 == 0;
    my $max = $m == 2 && $leap ? 29 : $dim[$m - 1];
    return $d <= $max;
}

sub parse_value {
    my ($t, $s) = @_;
    if ($t =~ /\Alist:(.+)\z/) {
        my $item = $1;
        return [] if $s eq '';
        return [ map { parse_value($item, _cell($_)) } _split($s, '|') ];
    }
    if ($t eq 'int' || $t eq 'long' || $t eq 'enum') {
        _protocol("整数ではありません: $s") unless $s =~ /\A-?[0-9]+\z/;
        my ($sign, $digits) = $s =~ /\A(-?)0*([0-9]+?)\z/;
        $digits = '0' if $digits eq '';
        $sign = '' if $digits eq '0';
        my $lim = $t eq 'long' ? ($sign eq '-' ? '9223372036854775808' : '9223372036854775807')
                               : ($sign eq '-' ? '2147483648' : '2147483647');
        _protocol("整数の範囲を超えています: $s")
            if length($digits) > length($lim) || (length($digits) == length($lim) && $digits gt $lim);
        return $sign . $digits;
    }
    return _unescape($s) if $t eq 'string';
    if ($t eq 'bool') {
        _protocol('true / false ではありません') unless $s eq 'true' || $s eq 'false';
        return $s eq 'true' ? 1 : 0;
    }
    if ($t eq 'date') {
        _protocol('日付ではありません') unless $s =~ /\A[0-9]{4}-[0-9]{2}-[0-9]{2}\z/;
        HikariKit::Error->throw(kind => 'INVALID', message => "存在しない日付です: $s") unless _valid_date($s);
        return $s;
    }
    if ($t eq 'bytes') {
        _protocol('16 進（小文字・偶数桁）ではありません') unless $s =~ /\A(?:[0-9a-f]{2})*\z/;
        return pack 'H*', $s;
    }
    if ($t eq 'table') {
        return [] if $s eq '';
        return [ map { [ map { _cell($_) } _split($_, '|') ] } _split($s, ';') ];
    }
    die "知らない型: $t";
}

sub format_value {
    my ($t, $v) = @_;
    return '!NULL' unless defined $v;
    if ($t =~ /\Alist:(.+)\z/) {
        my $item = $1;
        return join '|', map { format_value($item, $_) } @$v;
    }
    return "$v" if $t eq 'int' || $t eq 'long' || $t eq 'enum' || $t eq 'date';
    return _escape("$v") if $t eq 'string';
    return $v ? 'true' : 'false' if $t eq 'bool';
    return unpack('H*', $v) if $t eq 'bytes';
    return join ';', map { my $r = $_; join '|', map { _cell_escape(defined $_ ? "$_" : '') } @$r } @$v if $t eq 'table';
    die "知らない型: $t";
}

# 引数の文字列 $args を型 $types（空白区切り）で読み、$fn を呼んで、実行役の書き方の答えを返す。
sub outcome {
    my ($types, $ret, $fn, $args) = @_;
    my @ts = split ' ', $types;
    my $out;
    my $ok = eval {
        my @vals;
        for my $i (0 .. $#ts) {
            my $t = $ts[$i];
            my $opt = $t =~ s/\?\z//;
            my $s = $args->[$i];
            if ($opt && $s eq '!NULL') { push @vals, undef; next }
            push @vals, parse_value($t, $s);
        }
        for my $i (0 .. $#ts) {
            (my $t = $ts[$i]) =~ s/\?\z//;
            HikariKit::Error->throw(kind => 'INVALID', message => '64 ビットの最小値は受けません')
                if $t eq 'long' && defined $vals[$i] && $vals[$i] eq '-9223372036854775808';
        }
        $out = format_value($ret, $fn->(@vals));
        1;
    };
    return $out if $ok;
    my $e = $@;
    return '!PROTOCOL' if ref $e && $e->isa('Wire::Protocol');
    die $e unless Scalar::Util::blessed($e) && $e->isa('HikariKit::Error');
    my $where = $e->where;
    return '!' . $e->kind . (defined $where ? '@' . $where : '');
}

# 正解表 $name の行 [{fn, args, expected}]
sub wire_rows {
    my ($name) = @_;
    my $path = File::Spec->catfile(Vectors::dir(), $name);
    open my $fh, '<:utf8', $path or die "正解表を開けません: $path: $!";
    local $/;
    my $all = <$fh>;
    close $fh;
    my (@out, @header);
    for my $line (split /\n/, $all, -1) {
        $line =~ s/\r\z//;
        next if $line =~ /\A#/ || ($line eq '' && @header);
        my @cols = split /\t/, $line, -1;
        if (!@header) { @header = @cols; next }
        my %d;
        $d{ $header[$_] } = $_ < @cols ? $cols[$_] : '' for 0 .. $#header;
        push @out, { fn => $d{fn}, args => [ map { $d{$_} } grep { exists $d{$_} } qw(a b c d e f g h) ], expected => $d{expected} };
    }
    return \@out;
}

# $tables（関数 id => [型, 戻り値の型, 関数]）を、正解表 $names（名前の並び）で全件照合する。照合した行の数を返す。
sub check_wire {
    my ($names, $fns, $minimum) = @_;
    $minimum //= 1;
    my %by;
    for my $n (@$names) { push @{ $by{ $_->{fn} } }, $_ for @{ wire_rows($n) } }
    my @extra = sort grep { !exists $fns->{$_} } keys %by;
    Test::More::is_deeply(\@extra, [], '正解表にあるのに照合していない関数なし');
    my $count = 0;
    for my $fid (sort keys %$fns) {
        my ($types, $ret, $fn) = @{ $fns->{$fid} };
        my $rs = $by{$fid} || [];
        Test::More::ok(@$rs >= $minimum, "正解表に行がある: $fid") or next;
        my $nargs = scalar(my @tt = split ' ', $types);
        my @ng;
        for my $r (@$rs) {
            my @args = (@{ $r->{args} }, ('') x 8);
            @args = @args[0 .. $nargs - 1];
            my $got = outcome($types, $ret, $fn, \@args);
            push @ng, "$fid [@args]\n  期待=[$r->{expected}]\n  結果=[$got]" if $got ne $r->{expected};
        }
        Test::More::is(scalar(@ng), 0, "$fid: " . scalar(@$rs) . ' 件を照合') or Test::More::diag(join "\n", @ng[0 .. ($#ng < 4 ? $#ng : 4)]);
        $count += @$rs;
    }
    return $count;
}

# runner/mods/<name>.pl から、モジュール $name の関数の表を取り出す
sub table_of {
    my ($name) = @_;
    my $file = File::Spec->catfile($FindBin::Bin, File::Spec->updir, 'runner', 'mods', "$name.pl");
    my $spec = do $file or die "表を読めません: $file: " . ($@ || $!);
    for my $pkg (@{ $spec->{requires} }) { (my $f = "$pkg.pm") =~ s{::}{/}g; require $f }
    my %t;
    for my $fn (@{ $spec->{funcs} || [] }) {
        my ($id, $types, $ret, $target) = @$fn;
        no strict 'refs';
        my $code = \&{$target};
        $t{$id} = [ $types, $ret, sub { $code->(@_) } ];
    }
    return \%t;
}

# モジュール $name の正解表（<name>_*.tsv）の名前の並び
sub tables_for {
    my ($name) = @_;
    opendir my $dh, Vectors::dir() or die "正解表の場所を開けません";
    my @n = sort grep { /\A\Q$name\E_.*\.tsv\z/ } readdir $dh;
    closedir $dh;
    return \@n;
}

# t/<module>.t の本体: 表の関数の数・正解表の件数を確かめて全件照合
sub run_module {
    my ($name, $nfuncs, $minimum_rows) = @_;
    binmode($_, ':encoding(UTF-8)') for Test::More->builder->output, Test::More->builder->failure_output, Test::More->builder->todo_output;
    my $fns = table_of($name);
    Test::More::is(scalar(keys %$fns), $nfuncs, "$name の関数の数");
    my $c = check_wire(tables_for($name), $fns);
    Test::More::cmp_ok($c, '>', $minimum_rows, "$name: 照合した件数 $c");
    return $c;
}

1;
