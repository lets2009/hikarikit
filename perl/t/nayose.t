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
    my @ng;
    my $rows = Vectors::tsv($name);
    for my $r (@$rows) {
        my $m = $code->($r);
        push @ng, $m if defined $m;
    }
    is(scalar @ng, 0, "$title (" . @$rows . ' 件)') or diag join "\n", @ng[0 .. ($#ng < 9 ? $#ng : 9)];
}

sub cmp_one {
    my ($expect, $got, $label) = @_;
    return $expect eq $got ? undef : "$label\n  期待=[$expect]\n  結果=[$got]";
}

use constant N => 'HikariKit::Nayose';

check_rows('nayose_text.tsv', 'normalize_text', sub {
    my ($r) = @_;
    return cmp_one($r->[2], run { HikariKit::Nayose::normalize_text($r->[0], $r->[1]) }, "text [$r->[0]] flags=$r->[1]");
});
check_rows('nayose_text_table.tsv', 'normalize_text（幅・互換の表の全件）', sub {
    my ($r) = @_;
    return cmp_one($r->[2], run { HikariKit::Nayose::normalize_text($r->[0], $r->[1]) }, "table [$r->[0]] flags=$r->[1]");
});
check_rows('nayose_kanji.tsv', 'standard_kanji', sub {
    my ($r) = @_;
    return cmp_one($r->[1], run { HikariKit::Nayose::standard_kanji($r->[0]) }, "kanji [$r->[0]]");
});
check_rows('nayose_company.tsv', 'normalize_company', sub {
    my ($r) = @_;
    return cmp_one($r->[3], run { HikariKit::Nayose::normalize_company($r->[0], $r->[1], $r->[2]) },
        "company [$r->[0]] flags=$r->[1] mode=$r->[2]");
});
check_rows('nayose_company_parts.tsv', 'company_parts', sub {
    my ($r) = @_;
    my $p = HikariKit::Nayose::company_parts($r->[0]);
    return cmp_one(join('|', @$r[1 .. 3]), join('|', $p->{type}, $p->{position}, $p->{body}), "parts [$r->[0]]");
});
check_rows('nayose_person.tsv', 'normalize_person', sub {
    my ($r) = @_;
    return cmp_one($r->[2], run { HikariKit::Nayose::normalize_person($r->[0], $r->[1]) }, "person [$r->[0]] flags=$r->[1]");
});
check_rows('nayose_kana.tsv', 'normalize_kana', sub {
    my ($r) = @_;
    return cmp_one($r->[2], run { HikariKit::Nayose::normalize_kana($r->[0], $r->[1]) }, "kana [$r->[0]] flags=$r->[1]");
});
check_rows('nayose_address.tsv', 'normalize_address', sub {
    my ($r) = @_;
    return cmp_one($r->[2], run { HikariKit::Nayose::normalize_address($r->[0], $r->[1]) }, "address [$r->[0]] flags=$r->[1]");
});

# その他
is(HikariKit::Nayose::STANDARD, 63, 'STANDARD');
is(HikariKit::Nayose::LOOSE, 255, 'LOOSE');
is(HikariKit::Nayose::normalize_text('𠮷ＡＢ', HikariKit::Nayose::WIDTH), '𠮷AB', '4 バイトの文字は 1 文字（そのまま）');
is(HikariKit::Nayose::standard_kanji('𠮷野'), '吉野', '𠮷 → 吉');
is(run { HikariKit::Nayose::normalize_text('', 255) }, '', '空文字');
is(run { HikariKit::Nayose::normalize_company('', 255, 2) }, '', '空文字（会社）');
is(run { HikariKit::Nayose::normalize_text('a', 256) }, '!INVALID', 'flags 範囲外');
is(run { HikariKit::Nayose::normalize_text('a', 'x') }, '!INVALID', 'flags 数字でない');
is(run { HikariKit::Nayose::normalize_company('a', 0, 3) }, '!INVALID', 'corp_mode 範囲外');
my $p = HikariKit::Nayose::company_parts('㈱サンプル');
is_deeply($p, { type => 1, position => 1, body => 'サンプル' }, 'company_parts');

done_testing;
