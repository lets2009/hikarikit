use strict;
use warnings;
use utf8;
use FindBin;
use lib "$FindBin::Bin/lib";
use Test::More;
use Vectors;
use HikariKit;

binmode Test::More->builder->output, ':encoding(UTF-8)';
binmode Test::More->builder->failure_output, ':encoding(UTF-8)';

# 成功なら結果、HikariKit::Error なら "!KIND"
sub run(&) {
    my ($f) = @_;
    my $r = eval { $f->() };
    if (my $e = $@) {
        die $e unless ref $e && $e->isa('HikariKit::Error');
        return '!' . $e->kind;
    }
    return $r;
}

# 表の書き方（行 ; 列 |。セルの中の ; | \ は \ で逃がす）で区切る。「\」で始まる 2 文字は 1 つとして扱う。
sub split_esc {
    my ($s, $sep) = @_;
    my (@parts, $cur);
    $cur = '';
    my $i = 0;
    while ($i < length $s) {
        my $c = substr($s, $i, 1);
        if ($c eq '\\' && $i + 1 < length $s) {
            $cur .= substr($s, $i, 2);
            $i += 2;
        } elsif ($c eq $sep) {
            push @parts, $cur;
            $cur = '';
            $i++;
        } else {
            $cur .= $c;
            $i++;
        }
    }
    push @parts, $cur;
    return @parts;
}

sub unesc { my ($s) = @_; $s =~ s/\\(.)/$1/gs; return $s }

sub parse_table {
    my ($s) = @_;
    return [] if $s eq '';
    return [ map { [ map { unesc($_) } split_esc($_, '|') ] } split_esc($s, ';') ];
}

sub fmt { return join ';', map { join '|', @{ HikariKit::Tsugo::row_to_list($_) } } @{ $_[0] } }

sub check_rows {
    my ($name, $code) = @_;
    my @ng;
    my $rows = Vectors::tsv($name);
    my $n = 0;
    for my $r (@$rows) {
        my $got = $code->($r);
        push @ng, "$name #$n spec=$r->[2]\n  期待=[$r->[-1]]\n  結果=[$got]" if $got ne $r->[-1];
        $n++;
    }
    ok(scalar(@$rows) > 0, "$name を読めた（" . scalar(@$rows) . " 件）");
    is(scalar(@ng), 0, "$name 全件一致") or diag join("\n", @ng[ 0 .. ($#ng < 9 ? $#ng : 9) ]);
}

check_rows('tsugo_reconcile.tsv', sub {
    my ($r) = @_;
    return run { fmt(HikariKit::Tsugo::reconcile(parse_table($r->[0]), parse_table($r->[1]), $r->[2])) };
});

check_rows('tsugo_summary.tsv', sub {
    my ($r) = @_;
    return run { HikariKit::Tsugo::summary([ map { { status => $_->[0], left => 0, right => 0, columns => '' } } @{ parse_table($r->[0]) } ]) };
});

check_rows('tsugo_find.tsv', sub {
    my ($r) = @_;
    return run {
        my @a = $r->[0] eq '' ? () : split /\|/, $r->[0], -1;
        join '|', @{ HikariKit::Tsugo::find(\@a, $r->[1], $r->[2]) };
    };
});

my $res = HikariKit::Tsugo::reconcile([ ['A', '1'] ], [ ['A', '2'], ['B', '1'] ], 'key=1:1;cmp=2:2:amount:0');
is_deeply(HikariKit::Tsugo::row_to_list($res->[0]), [qw(DIFF 1 1 1)], '結果の行');
is($res->[1]{status}, 'RIGHT', '右だけ');

done_testing;
