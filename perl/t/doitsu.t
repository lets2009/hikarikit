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

sub parse_list { return [ map { unesc($_) } split_esc($_[0], '|') ] }

sub parse_table {
    my ($s) = @_;
    return [] if $s eq '';
    return [ map { parse_list($_) } split_esc($s, ';') ];
}

sub fmt { return join ';', map { join '|', @$_ } @{ $_[0] } }

sub check_rows {
    my ($name, $code) = @_;
    my @ng;
    my $rows = Vectors::tsv($name);
    my $n = 0;
    for my $r (@$rows) {
        my $got = $code->($r);
        push @ng, "$name #$n spec=$r->[-2]\n  期待=[$r->[-1]]\n  結果=[$got]" if $got ne $r->[-1];
        $n++;
    }
    ok(scalar(@$rows) > 0, "$name を読めた（" . scalar(@$rows) . " 件）");
    is(scalar(@ng), 0, "$name 全件一致") or diag join("\n", @ng[ 0 .. ($#ng < 9 ? $#ng : 9) ]);
}

check_rows('doitsu_score_pair.tsv', sub {
    my ($r) = @_;
    return run { HikariKit::Doitsu::score_to_string(HikariKit::Doitsu::score_pair(parse_list($r->[0]), parse_list($r->[1]), $r->[2])) };
});

check_rows('doitsu_cluster_group.tsv', sub {
    my ($r) = @_;
    return run { fmt([ map { HikariKit::Doitsu::group_to_list($_) } @{ HikariKit::Doitsu::cluster_group(parse_table($r->[0]), $r->[1]) } ]) };
});

check_rows('doitsu_cluster_pairs.tsv', sub {
    my ($r) = @_;
    return run { fmt([ map { HikariKit::Doitsu::pair_to_list($_) } @{ HikariKit::Doitsu::cluster_pairs(parse_table($r->[0]), $r->[1]) } ]) };
});

my $g = HikariKit::Doitsu::cluster_group([ ['a', '1'], ['a', '1'] ], 'fields=1:exact:1');
is_deeply(HikariKit::Doitsu::group_to_list($g->[1]), [qw(2 1 1 100 1 100)], '束ねの行');
my $p = HikariKit::Doitsu::cluster_pairs([ ['a'], ['a'] ], 'fields=1:exact:1');
is_deeply(HikariKit::Doitsu::pair_to_list($p->[0]), [qw(1 2 100 1:100)], '組の行');

done_testing;
