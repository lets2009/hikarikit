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

# 成功なら結果、HikariKit::Error なら "!INVALID@位置"
sub run(&) {
    my ($f) = @_;
    my $r = eval { $f->() };
    if (my $e = $@) {
        die $e unless ref $e && $e->isa('HikariKit::Error');
        return '!' . $e->kind . '@' . $e->index;
    }
    return $r;
}

sub hex_of { return uc unpack 'H*', $_[0] }

sub check_rows {
    my ($name, $title, $code) = @_;
    my @ng;
    my $rows = Vectors::tsv($name);
    for my $r (@$rows) {
        push @ng, $code->($r);
    }
    @ng = grep { defined } @ng;
    is(scalar @ng, 0, "$title (" . @$rows . ' 件)') or diag join "\n", @ng;
}

sub cmp_one {
    my ($expect, $got, $label) = @_;
    return $expect eq $got ? undef : "$label\n  期待=[$expect]\n  結果=[$got]";
}

check_rows('text_hankaku.tsv', '全角から半角', sub {
    my ($r) = @_;
    return cmp_one($r->[2], HikariKit::Text::to_hankaku($r->[0], $r->[1]), "hankaku [$r->[0]] flags=$r->[1]");
});
check_rows('text_zenkaku.tsv', '半角から全角', sub {
    my ($r) = @_;
    return cmp_one($r->[2], HikariKit::Text::to_zenkaku($r->[0], $r->[1]), "zenkaku [$r->[0]] flags=$r->[1]");
});
check_rows('text_kana.tsv', 'ひらがなとカタカナ', sub {
    my ($r) = @_;
    return (
        cmp_one($r->[1], HikariKit::Text::hiragana_to_katakana($r->[0]), "hira→kata [$r->[0]]"),
        cmp_one($r->[2], HikariKit::Text::katakana_to_hiragana($r->[0]), "kata→hira [$r->[0]]"),
    );
});
check_rows('text_zengin.tsv', '全銀カナ', sub {
    my ($r) = @_;
    my $ext = $r->[1] eq '1';
    return (
        cmp_one($r->[2], run { HikariKit::Text::to_zengin($r->[0], $ext) }, "zengin [$r->[0]] ext=$r->[1]"),
        cmp_one($r->[3], run { hex_of(HikariKit::Text::to_zengin_bytes($r->[0], $ext)) }, "zenginBytes [$r->[0]]"),
    );
});
check_rows('text_zengin_name.tsv', '口座名義の略語', sub {
    my ($r) = @_;
    return cmp_one($r->[2], run { HikariKit::Text::account_name($r->[0], $r->[1] eq '1') }, "accountName [$r->[0]] ext=$r->[1]");
});
check_rows('text_cp932.tsv', 'CP932', sub {
    my ($r) = @_;
    my $safe = HikariKit::Text::to_cp932_safe($r->[0]);
    return (
        cmp_one($r->[1], HikariKit::Text::find_non_cp932($r->[0]), "find [$r->[0]]"),
        cmp_one($r->[2], $safe, "safe [$r->[0]]"),
        cmp_one($r->[3], HikariKit::Text::find_non_cp932($safe), "safe→find [$r->[0]]"),
        cmp_one($r->[1] eq '-1' ? 1 : 0, HikariKit::Text::is_cp932($r->[0]), "is [$r->[0]]"),
    );
});

# その他（タブは TSV に書けないのでここで）
is(run { HikariKit::Text::to_zengin("ﾔﾏﾀﾞ \tﾀﾛｳ", 0) }, '!INVALID@5', 'タブは位置 5');
is(HikariKit::Text::to_hankaku("𠮷ＡＢＣ", HikariKit::Text::KANA_ALL), '𠮷ABC', 'サロゲート相当の文字を壊さない');
is(run { HikariKit::Text::to_zengin('ヤマ𠮷', 0) }, '!INVALID@2', '位置はコードポイントで数える');
is(HikariKit::Text::find_non_cp932('あい𠮷う'), 2, 'CP932 の位置');
is(HikariKit::Text::find_abbreviation('株式会社')->{kana}, 'ｶ', '略語表');
is(HikariKit::Text::find_abbreviation('生命保険')->{category}, 'BUSINESS', '略語の種類');
is(HikariKit::Text::find_abbreviation('株式'), undef, '略語が無い');
is(scalar @{ HikariKit::Text::abbreviations() }, 64, '略語表は 64 件');
is(unpack('H*', HikariKit::Text::to_zengin_bytes('ヤマダ￥タロウ', 1)), 'd4cfc0de5cc0dbb3', '円記号は 0x5C');
is(HikariKit::Text::to_zenkaku('', HikariKit::Text::KANA_ALL), '', '空文字');

# CP932 の表の抜き取り（代表的な文字）
ok(HikariKit::Text::is_cp932_char(ord 'あ'), 'あ');
ok(HikariKit::Text::is_cp932_char(0xFF5E), '～');
ok(!HikariKit::Text::is_cp932_char(0x301C), '〜');
ok(!HikariKit::Text::is_cp932_char(0x2212), '−');
ok(!HikariKit::Text::is_cp932_char(0x20B9F), 'BMP の外');
ok(!HikariKit::Text::is_cp932_char($_), sprintf('サロゲート U+%04X', $_)) for 0xD800, 0xDFFF;

done_testing;
