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

sub check_rows {
    my ($name, $title, $code) = @_;
    my $rows = Vectors::tsv($name);
    my @ng = grep { defined } map { $code->($_) } @$rows;
    is(scalar @ng, 0, "$title (" . @$rows . ' 件)') or diag join "\n", @ng;
}

sub cmp_one {
    my ($expect, $got, $label) = @_;
    return $expect eq $got ? undef : "$label 期待=[$expect] 結果=[$got]";
}

check_rows('money_round.tsv', '端数処理', sub {
    my ($r) = @_;
    return map {
        my $m = $_;
        cmp_one($r->[2 + $m], run { HikariKit::Money::round($r->[0], $r->[1], $m) }, "round $r->[0]/$r->[1] mode=$m");
    } 0 .. 3;
});

check_rows('money_tax.tsv', '外税', sub {
    my ($r) = @_;
    return map {
        my $m = $_;
        my @e = (cmp_one($r->[2 + $m], run { HikariKit::Money::tax_of_net($r->[0], $r->[1], $m) }, "tax $r->[0] $r->[1]% mode=$m"));
        push @e, cmp_one($r->[0] + $r->[2 + $m], run { HikariKit::Money::gross_of_net($r->[0], $r->[1], $m) }, "gross $r->[0] mode=$m")
            unless $r->[2 + $m] =~ /\A!/;
        @e;
    } 0 .. 3;
});

check_rows('money_tax_included.tsv', '内税', sub {
    my ($r) = @_;
    return map {
        my $m = $_;
        my @e = (cmp_one($r->[2 + $m], run { HikariKit::Money::tax_in_gross($r->[0], $r->[1], $m) }, "taxIn $r->[0] $r->[1]% mode=$m"));
        push @e, cmp_one($r->[0] - $r->[2 + $m], run { HikariKit::Money::net_of_gross($r->[0], $r->[1], $m) }, "net $r->[0] mode=$m")
            unless $r->[2 + $m] =~ /\A!/;
        @e;
    } 0 .. 3;
});

check_rows('money_invoice.tsv', 'インボイス', sub {
    my ($r) = @_;
    my @lines = map { [ split /:/ ] } grep { length } split /;/, $r->[0];
    return cmp_one($r->[3], run {
        join ';', map { "$_->{rate}:$_->{net}:$_->{tax}:$_->{gross}" }
            @{ HikariKit::Money::invoice(\@lines, $r->[1] eq '1', $r->[2]) };
    }, "invoice [$r->[0]] inclusive=$r->[1] mode=$r->[2]");
});

check_rows('money_kanji.tsv', '漢数字・大字・領収書', sub {
    my ($r) = @_;
    return (
        cmp_one($r->[1], run { HikariKit::Money::to_kanji($r->[0]) }, "kanji $r->[0]"),
        cmp_one($r->[2], run { HikariKit::Money::to_daiji($r->[0]) }, "daiji $r->[0]"),
        cmp_one($r->[3], run { HikariKit::Money::receipt_amount($r->[0]) }, "receipt $r->[0]"),
    );
});

check_rows('money_commas.tsv', '3 桁区切り', sub {
    my ($r) = @_;
    return cmp_one($r->[1], run { HikariKit::Money::with_commas($r->[0]) }, "commas $r->[0]");
});

# その他
is(run { HikariKit::Money::rounding_of_code(4) }, '!INVALID', '端数処理の番号が範囲外');
is(run { HikariKit::Money::round(1, 0, 0) }, '!INVALID', '割る数がゼロ');
is(HikariKit::Money::round(-3, 2, HikariKit::Money::ROUND_HALF_UP), -2, '負の四捨五入');
is(HikariKit::Money::round('9223372036854775807', 2, HikariKit::Money::ROUND_HALF_UP), '4611686018427387904', '大きな数でも桁あふれしない');
is(run { HikariKit::Money::round('-9223372036854775808', 2, 0) }, '!INVALID', '最小値は範囲外');
is(run { HikariKit::Money::tax_of_net('1.5', 10, 0) }, '!INVALID', '小数は不正');
is(run { HikariKit::Money::tax_of_net('1e3', 10, 0) }, '!INVALID', '指数表記は不正');

done_testing;
