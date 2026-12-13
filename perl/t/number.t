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

# 成功なら結果、HikariKit::Error なら "!INVALID"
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
    my ($name, $title, $code, $min) = @_;
    my @ng;
    my $rows = Vectors::tsv($name);
    for my $r (@$rows) {
        my @m = $code->($r);
        push @ng, grep { defined } @m;
    }
    is(scalar @ng, 0, "$title (" . @$rows . ' 件)') or diag join "\n", @ng;
    cmp_ok(scalar @$rows, '>', $min, "$title の件数") if $min;
}

sub cmp_one {
    my ($expect, $got, $label) = @_;
    return $expect eq $got ? undef : "$label 期待=[$expect] 結果=[$got]";
}

my %VALID = (
    mynumber  => \&HikariKit::Number::is_valid_my_number,
    corporate => \&HikariKit::Number::is_valid_corporate_number,
    invoice   => \&HikariKit::Number::is_valid_invoice_number,
    gtin      => \&HikariKit::Number::is_valid_gtin,
    luhn      => \&HikariKit::Number::is_valid_luhn,
);
my %CHECK = (
    mynumber  => \&HikariKit::Number::my_number_check_digit,
    corporate => \&HikariKit::Number::corporate_number_check_digit,
    gtin      => \&HikariKit::Number::gtin_check_digit,
    luhn      => \&HikariKit::Number::luhn_check_digit,
);

check_rows('number_valid.tsv', '番号の検査', sub {
    my ($r) = @_;
    return cmp_one($r->[2], $VALID{ $r->[0] }->($r->[1]), "$r->[0] [$r->[1]]");
});
check_rows('number_check.tsv', '検査用数字の計算', sub {
    my ($r) = @_;
    return cmp_one($r->[2], run { $CHECK{ $r->[0] }->($r->[1]) }, "$r->[0] [$r->[1]]");
});
check_rows('number_normalize.tsv', '正規化', sub {
    my ($r) = @_;
    return cmp_one($r->[1], HikariKit::Number::normalize($r->[0]), "[$r->[0]]");
});
check_rows('number_phone.tsv', '電話番号', sub {
    my ($r) = @_;
    my $valid = HikariKit::Number::is_valid_phone($r->[0]);
    return (
        cmp_one($r->[1], run { HikariKit::Number::format_phone($r->[0]) }, "[$r->[0]]"),
        ($valid == ($r->[1] =~ /\A!/ ? 1 : 0)) ? "is_valid_phone [$r->[0]]" : undef,
    );
}, 400);
check_rows('number_postal.tsv', '郵便番号', sub {
    my ($r) = @_;
    return cmp_one($r->[1], run { HikariKit::Number::format_postal_code($r->[0]) }, "[$r->[0]]");
});

# 公的コード
check_rows('code_lg.tsv', '地方公共団体コード', sub {
    my ($r) = @_;
    return cmp_one($r->[1], HikariKit::Number::is_valid_local_government_code($r->[0]), "lg [$r->[0]]");
}, 1900);
check_rows('code_lg_check.tsv', '地方公共団体コードの検査数字', sub {
    my ($r) = @_;
    return cmp_one($r->[1], run { HikariKit::Number::local_government_code_check_digit($r->[0]) }, "lg cd [$r->[0]]");
});
check_rows('code_school.tsv', '学校コード', sub {
    my ($r) = @_;
    return (
        cmp_one($r->[1], HikariKit::Number::is_valid_school_code($r->[0]), "school strict [$r->[0]]"),
        cmp_one($r->[2], HikariKit::Number::is_valid_school_code($r->[0], 1), "school lenient [$r->[0]]"),
    );
});
check_rows('code_school_check.tsv', '学校コードの検査数字', sub {
    my ($r) = @_;
    return cmp_one($r->[1], run { HikariKit::Number::school_code_check_digit($r->[0]) }, "school cd [$r->[0]]");
});
check_rows('code_insurer.tsv', '保険者番号', sub {
    my ($r) = @_;
    return cmp_one($r->[1], HikariKit::Number::is_valid_insurer_number($r->[0]), "insurer [$r->[0]]");
});
check_rows('code_prefecture.tsv', '都道府県コード', sub {
    my ($r) = @_;
    my $got = HikariKit::Number::prefecture_name($r->[0]);
    return cmp_one($r->[1], defined $got ? $got : '!INVALID', "pref [$r->[0]]");
});

is(run { HikariKit::Number::insurer_number_check_digit('011300') }, '!INVALID', '保険者番号の検証番号 6 桁は不正');
is(run { HikariKit::Number::insurer_number_check_digit('0113001') }, 2, '保険者番号の検証番号');

# undef は偽（例外にしない）
is(HikariKit::Number::is_valid_my_number(undef) + HikariKit::Number::is_valid_corporate_number(undef)
   + HikariKit::Number::is_valid_invoice_number(undef) + HikariKit::Number::is_valid_gtin(undef)
   + HikariKit::Number::is_valid_luhn(undef) + HikariKit::Number::is_valid_phone(undef), 0, 'undef は偽');
is(HikariKit::Number::normalize(undef), undef, 'normalize(undef)');
ok(HikariKit::Number::is_valid_invoice_number(HikariKit::Number::normalize('Ｔ７０００－０１２０－５０００２')), '登録番号の全角入力');
is(HikariKit::Number::is_valid_luhn("4111111111111111\n"), 0, '改行つきは偽');

done_testing;
