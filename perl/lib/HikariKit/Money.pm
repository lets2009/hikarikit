package HikariKit::Money;
# JP Hikari Kit 金額モジュール（Java 版 money パッケージ: Rounding・Tax・KanjiNumbers の Perl 版）。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Money::ErrorCodes;
use utf8;

use Config ();
use HikariKit::Error;

=head1 NAME

HikariKit::Money - 消費税・端数処理・インボイス・漢数字（JP Hikari Kit 金額モジュール）

=head1 説明

計算はすべて整数（円）で行い、浮動小数点は使いません。金額の絶対値は 1,000 兆円未満（10^15 未満）、
税率は 0〜100（%）の整数です。範囲外・不正な引数は C<HikariKit::Error>（kind は C<INVALID>）を C<die> します。

=head2 扱える範囲（Perl の数値の注意）

64 ビット整数の Perl（C<$Config{ivsize} == 8>。ほぼすべての現行環境）が前提です。
金額は Perl の整数か、10 進の数字だけの文字列（C<'1234'>・C<'-5'>）で渡します。小数・指数表記（C<1e3>）・空文字は INVALID。
結果は Perl の整数（IV）です。途中の積は最大でも 10^17 程度（金額 10^15 未満 × 税率 100）で、2^63 未満に収まり、
2^53 を超えても精度を失いません（整数のまま計算し、割り算は C<use integer> で 0 方向に切り捨てる）。
浮動小数点にならないよう、金額を C<1e15> のような書き方で渡さないでください。
C<round> の分子は 64 ビット符号つき整数の範囲（-2^63 は INVALID）です。インボイスは 1 行 10^15 未満・約 9,000 行までならあふれません。

=cut

BEGIN {
    die "HikariKit::Money は 64 ビット整数の Perl が必要です\n" unless ($Config::Config{ivsize} // 0) >= 8;
}

use constant {
    ROUND_DOWN      => 0,   # 切り捨て（0 に近いほうへ。-1.5 → -1）
    ROUND_HALF_UP   => 1,   # 四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2）
    ROUND_UP        => 2,   # 切り上げ（0 から遠いほうへ。-1.2 → -2）
    ROUND_HALF_EVEN => 3,   # 銀行型の丸め（0.5 は偶数のほうへ）
};

# 扱う金額の絶対値の上限（この値未満）
use constant LIMIT => 1_000_000_000_000_000;

sub _invalid { HikariKit::Error->throw(kind => 'INVALID', message => $_[0], error_code => $_[1]) }

# 整数（数字だけの文字列も可）を検査して整数にする。64 ビット符号つきの範囲外は undef
sub _int {
    my ($v, $name) = @_;
    _invalid("$name が整数ではありません: " . ($v // 'undef')) unless defined $v && !ref $v && $v =~ /\A-?[0-9]+\z/;
    my ($neg, $digits) = $v =~ /\A(-?)0*([0-9]*)\z/;
    $digits = '0' if $digits eq '';
    my $max = $neg ? '9223372036854775808' : '9223372036854775807';
    _invalid("$name が範囲外です")
        if length $digits > 19 || (length $digits == 19 && $digits gt $max);
    # 文字列に単項マイナスをかけると、古い Perl（5.16）は浮動小数点で否定して桁が丸まるので、数にしてから否定する
    return $neg ? -($digits + 0) : $digits + 0;
}

sub _check_amount {
    my ($a) = @_;
    $a = _int($a, '金額');
    _invalid("金額が範囲外です（絶対値 1,000 兆円未満）", HikariKit::Money::ErrorCodes::AMOUNT_OUT_OF_RANGE) if $a <= -(LIMIT) || $a >= LIMIT;
    return $a;
}

sub _check_rate {
    my ($r) = @_;
    $r = _int($r, '税率');
    _invalid("税率が範囲外です（0〜100）", HikariKit::Money::ErrorCodes::RATE_OUT_OF_RANGE) if $r < 0 || $r > 100;
    return $r;
}

=head1 関数

=head2 round($numerator, $denominator, $mode)

分子 ÷ 分母（分母は正）を端数処理して整数にする。C<$mode> は C<ROUND_DOWN>(0)・C<ROUND_HALF_UP>(1)・C<ROUND_UP>(2)・C<ROUND_HALF_EVEN>(3)。
負の数は 0 を中心に対称に扱う（-1.5 の切り捨ては -1）。

=cut

sub round {
    my ($num, $den, $mode) = @_;
    $num = _int($num, '分子');
    $den = _int($den, '分母');
    _invalid("割る数は正にしてください", HikariKit::Money::ErrorCodes::DENOMINATOR_NOT_POSITIVE) if $den <= 0;
    _invalid('範囲外です', HikariKit::ComErrorCodes::INT64_MIN) if $num == -9223372036854775807 - 1;
    $mode = rounding_of_code($mode);
    my ($q, $r);
    {
        use integer;
        my $a = $num < 0 ? -$num : $num;
        $q = $a / $den;
        $r = $a % $den;
    }
    my $up;
    if    ($mode == ROUND_DOWN)    { $up = 0 }
    elsif ($mode == ROUND_UP)      { $up = $r > 0 }
    elsif ($mode == ROUND_HALF_UP) { $up = $r >= $den - $r }   # 2r >= d（桁あふれしない書き方）
    else                           { $up = $r > $den - $r || ($r == $den - $r && $q % 2 == 1) }
    my $v = $up ? $q + 1 : $q;
    return $num < 0 ? -$v : $v;
}

=head2 rounding_of_code($code)

端数処理の番号（0〜3）を検査して返す。範囲外は INVALID。

=cut

sub rounding_of_code {
    my ($code) = @_;
    _invalid('端数処理の番号が不正です: ' . ($code // 'undef'), HikariKit::ComErrorCodes::BAD_ENUM) unless defined $code && $code =~ /\A[0-3]\z/;
    return $code + 0;
}

=head2 tax_of_net($net, $rate, $mode) / gross_of_net

税抜金額の消費税（外税）。C<gross_of_net> は税込（税抜 ＋ 消費税）。

=cut

sub tax_of_net {
    my ($net, $rate, $mode) = @_;
    $net = _check_amount($net);
    $rate = _check_rate($rate);
    return round($net * $rate, 100, $mode);
}

sub gross_of_net {
    my ($net, $rate, $mode) = @_;
    return _int($net, '金額') + tax_of_net($net, $rate, $mode);
}

=head2 tax_in_gross($gross, $rate, $mode) / net_of_gross

税込金額に含まれる消費税（内税。gross × rate ÷ (100 + rate)）。C<net_of_gross> は税抜（税込 − 消費税）。

=cut

sub tax_in_gross {
    my ($gross, $rate, $mode) = @_;
    $gross = _check_amount($gross);
    $rate = _check_rate($rate);
    return round($gross * $rate, 100 + $rate, $mode);
}

sub net_of_gross {
    my ($gross, $rate, $mode) = @_;
    return _int($gross, '金額') - tax_in_gross($gross, $rate, $mode);
}

=head2 invoice(\@lines, $inclusive, $mode)

インボイス（適格請求書）の消費税。明細 C<[税率, 金額]> の配列リファレンスを税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
C<$inclusive> が真なら明細の金額は税込、偽なら税抜。戻り値は税率の大きい順（10% → 8% → …）のハッシュリファレンスの配列
C<{ rate, net, tax, gross }>。

=cut

sub invoice {
    my ($lines, $inclusive, $mode) = @_;
    _invalid('明細が配列ではありません') unless ref $lines eq 'ARRAY';
    my %totals;
    for my $l (@$lines) {
        _invalid('明細は [税率, 金額] で指定してください') unless ref $l eq 'ARRAY' && @$l == 2;
        my $amount = _check_amount($l->[1]);
        my $rate = _check_rate($l->[0]);
        $totals{$rate} += $amount;    # 1 行 10^15 未満なので 9,000 行まではあふれない
    }
    my @out;
    for my $rate (sort { $b <=> $a } keys %totals) {
        my $t = $totals{$rate};
        if ($inclusive) {
            my $tax = tax_in_gross($t, $rate, $mode);
            push @out, { rate => $rate + 0, net => $t - $tax, tax => $tax, gross => $t };
        } else {
            my $tax = tax_of_net($t, $rate, $mode);
            push @out, { rate => $rate + 0, net => $t, tax => $tax, gross => $t + $tax };
        }
    }
    return \@out;
}

# ---- 漢数字・大字・3 桁区切り ----------------------------------------------

my @DIGITS = split //, '〇一二三四五六七八九';
my @GROUP_UNITS = ('', '万', '億', '兆');
use constant KANJI_MAX => 10_000_000_000_000_000;   # 1 京

=head2 to_kanji($n) / to_daiji($n) / receipt_amount($n) / with_commas($n)

C<to_kanji>: 漢数字（12345 → 一万二千三百四十五。十・百・千の前の 一 は書かない。0 は 零）。
C<to_daiji>: 大字（壱万弐千参百四拾五。壱 弐 参 拾 を使い、十・百・千の前の 1 も書く）。範囲は 0 以上 1 京未満。
C<receipt_amount>: 領収書の金額欄（金壱万弐千参百四拾五円也。1 以上 1 京未満）。
C<with_commas>: 3 桁区切り（-1234567 → -1,234,567）。

=cut

sub to_kanji { return _build($_[0], 0) }
sub to_daiji { return _build($_[0], 1) }

sub receipt_amount {
    my $n = _int($_[0], '金額');
    _invalid("金額が範囲外です（1 以上 1 京未満）", HikariKit::Money::ErrorCodes::RECEIPT_AMOUNT_OUT_OF_RANGE) if $n <= 0 || $n >= KANJI_MAX;
    return '金' . to_daiji($n) . '円也';
}

sub with_commas {
    my $n = _int($_[0], '金額');
    _invalid('範囲外です', HikariKit::ComErrorCodes::INT64_MIN) if $n == -9223372036854775807 - 1;
    my $s = $n < 0 ? -$n : $n;
    1 while $s =~ s/\A([0-9]+)([0-9]{3})/$1,$2/;
    return ($n < 0 ? '-' : '') . $s;
}

sub _digit {
    my ($d, $daiji) = @_;
    if ($daiji) {
        return '壱' if $d == 1;
        return '弐' if $d == 2;
        return '参' if $d == 3;
    }
    return $DIGITS[$d];
}

sub _build {
    my ($n, $daiji) = @_;
    $n = _int($n, '数');
    _invalid("範囲外です（0 以上 1 京未満）", HikariKit::Money::ErrorCodes::KANJI_OUT_OF_RANGE) if $n < 0 || $n >= KANJI_MAX;
    return '零' if $n == 0;
    my @pow = (1, 10_000, 100_000_000, 1_000_000_000_000);
    my @vals = (1000, 100, 10, 1);
    my @units = ('千', '百', '十', '');
    my $out = '';
    use integer;
    for my $gi (reverse 0 .. 3) {
        my $g = $n / $pow[$gi] % 10000;
        next if $g == 0;
        for my $k (0 .. 3) {
            my $d = $g / $vals[$k] % 10;
            next if $d == 0;
            $out .= _digit($d, $daiji) unless $d == 1 && $k < 3 && !$daiji;
            $out .= ($daiji && $k == 2) ? '拾' : $units[$k];
        }
        $out .= $GROUP_UNITS[$gi];
    }
    return $out;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Money',
    gross_of_net => [HikariKit::Money::ErrorCodes::LOOK_TAX_GROSS_OF_NET, HikariKit::Money::ErrorCodes::LOOK_TAX_GROSS_OF_NET_T],
    invoice => [HikariKit::Money::ErrorCodes::LOOK_TAX_INVOICE, HikariKit::Money::ErrorCodes::LOOK_TAX_INVOICE_T],
    net_of_gross => [HikariKit::Money::ErrorCodes::LOOK_TAX_NET_OF_GROSS, HikariKit::Money::ErrorCodes::LOOK_TAX_NET_OF_GROSS_T],
    receipt_amount => [HikariKit::Money::ErrorCodes::LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT, HikariKit::Money::ErrorCodes::LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT_T],
    round => [HikariKit::Money::ErrorCodes::LOOK_TAX_ROUND, HikariKit::Money::ErrorCodes::LOOK_TAX_ROUND_T],
    tax_in_gross => [HikariKit::Money::ErrorCodes::LOOK_TAX_TAX_IN_GROSS, HikariKit::Money::ErrorCodes::LOOK_TAX_TAX_IN_GROSS_T],
    tax_of_net => [HikariKit::Money::ErrorCodes::LOOK_TAX_TAX_OF_NET, HikariKit::Money::ErrorCodes::LOOK_TAX_TAX_OF_NET_T],
    to_daiji => [HikariKit::Money::ErrorCodes::LOOK_KANJI_NUMBERS_TO_DAIJI, HikariKit::Money::ErrorCodes::LOOK_KANJI_NUMBERS_TO_DAIJI_T],
    to_kanji => [HikariKit::Money::ErrorCodes::LOOK_KANJI_NUMBERS_TO_KANJI, HikariKit::Money::ErrorCodes::LOOK_KANJI_NUMBERS_TO_KANJI_T],
    with_commas => [HikariKit::Money::ErrorCodes::LOOK_KANJI_NUMBERS_WITH_COMMAS, HikariKit::Money::ErrorCodes::LOOK_KANJI_NUMBERS_WITH_COMMAS_T],
);

1;
