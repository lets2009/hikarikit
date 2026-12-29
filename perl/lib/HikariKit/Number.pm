package HikariKit::Number;
# JP Hikari Kit 番号モジュール（Java 版 number パッケージ: CheckDigits・PhoneNumbers・PublicCodes の Perl 版）。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Number::ErrorCodes;
use utf8;

use HikariKit::Error;
use HikariKit::Number::PhoneAreaTable;

=head1 NAME

HikariKit::Number - 検査用数字・電話番号・郵便番号・公的コード（JP Hikari Kit 番号モジュール）

=head1 説明

C<is_valid_*> は形式の検査だけを行い（実在する番号かどうかは分からない）、正しければ 1、そうでなければ 0 を返す。
桁数違い・数字以外を含む入力・undef は 0。入力の空白やハイフンは取り除かないので、必要なら先に C<normalize> を通す。

C<*_check_digit> は検査用数字を除いた部分から検査用数字（0〜9）を計算する。
不正な入力は C<HikariKit::Error>（kind は C<INVALID>）を C<die> する。

文字列は Perl の内部文字列（decode 済み）。

=cut

sub _invalid { HikariKit::Error->throw(kind => 'INVALID', message => $_[0], error_code => $_[1]) }
sub _s { defined $_[0] ? $_[0] : 'undef' }

# 半角数字だけで、len 桁（len < 0 なら 1 桁以上）
sub _is_digits {
    my ($s, $len) = @_;
    return 0 if !defined $s || $s eq '';
    return 0 if $len >= 0 && length($s) != $len;
    return $s =~ /\A[0-9]+\z/ ? 1 : 0;
}

sub _require_digits {
    my ($s, $len, $what) = @_;
    _invalid($what . 'は半角数字' . ($len >= 0 ? "$len 桁" : '') . 'で指定してください', HikariKit::Number::ErrorCodes::BAD_DIGITS)
        unless _is_digits($s, $len);
}

# ---- 個人番号（マイナンバー） -------------------------------------------------

=head2 my_number_check_digit($body)

個人番号の検査用数字（番号法施行令 第 8 条）。C<$body> は先頭 11 桁。

=head2 is_valid_my_number($s)

個人番号（12 桁）として正しいか。

=cut

sub my_number_check_digit {
    my ($body) = @_;
    _require_digits($body, 11, '個人番号の先頭 11 桁');
    my $sum = 0;
    for my $n (1 .. 11) {
        my $p = substr($body, 11 - $n, 1);
        my $q = $n <= 6 ? $n + 1 : $n - 5;
        $sum += $p * $q;
    }
    my $r = $sum % 11;
    return $r <= 1 ? 0 : 11 - $r;
}

sub is_valid_my_number {
    my ($s) = @_;
    return 0 unless _is_digits($s, 12);
    return my_number_check_digit(substr($s, 0, 11)) == substr($s, 11, 1) ? 1 : 0;
}

# ---- 法人番号 --------------------------------------------------------------------

=head2 corporate_number_check_digit($body)

法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。法人番号では先頭の 1 桁になる。C<$body> は基礎番号 12 桁。

=head2 is_valid_corporate_number($s)

法人番号（13 桁）として正しいか。

=head2 is_valid_invoice_number($s)

適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ。

=cut

sub corporate_number_check_digit {
    my ($body) = @_;
    _require_digits($body, 12, '法人番号の基礎番号 12 桁');
    my $sum = 0;
    for my $n (1 .. 12) {
        my $p = substr($body, 12 - $n, 1);
        $sum += $p * ($n % 2 == 1 ? 1 : 2);
    }
    return 9 - $sum % 9;
}

sub is_valid_corporate_number {
    my ($s) = @_;
    return 0 unless _is_digits($s, 13);
    return corporate_number_check_digit(substr($s, 1)) == substr($s, 0, 1) ? 1 : 0;
}

sub is_valid_invoice_number {
    my ($s) = @_;
    return 0 unless defined $s && length($s) == 14 && substr($s, 0, 1) eq 'T';
    return is_valid_corporate_number(substr($s, 1));
}

# ---- GTIN ----------------------------------------------------------------------------

=head2 gtin_check_digit($body)

GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。C<$body> は検査用数字を除いた 7・11・12・13 桁。

=head2 is_valid_gtin($s)

GTIN（8・12・13・14 桁）として正しいか。

=cut

sub gtin_check_digit {
    my ($body) = @_;
    _require_digits($body, -1, 'GTIN');
    my $len = length $body;
    _invalid("GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）", HikariKit::Number::ErrorCodes::BAD_GTIN_LENGTH)
        unless $len == 7 || $len == 11 || $len == 12 || $len == 13;
    my $sum = 0;
    for my $n (1 .. $len) {
        my $p = substr($body, $len - $n, 1);
        $sum += $p * ($n % 2 == 1 ? 3 : 1);
    }
    return (10 - $sum % 10) % 10;
}

sub is_valid_gtin {
    my ($s) = @_;
    return 0 unless _is_digits($s, -1);
    my $len = length $s;
    return 0 unless $len == 8 || $len == 12 || $len == 13 || $len == 14;
    return gtin_check_digit(substr($s, 0, $len - 1)) == substr($s, $len - 1, 1) ? 1 : 0;
}

# ---- Luhn ------------------------------------------------------------------------------

=head2 luhn_check_digit($body)

Luhn（クレジットカード番号など）の検査用数字。C<$body> は 1 桁以上。

=head2 is_valid_luhn($s)

Luhn で正しいか（2 桁以上）。

=cut

sub luhn_check_digit {
    my ($body) = @_;
    _require_digits($body, -1, 'Luhn');
    my $len = length $body;
    my $sum = 0;
    for my $n (1 .. $len) {
        my $x = substr($body, $len - $n, 1);
        if ($n % 2 == 1) {
            $x *= 2;
            $x -= 9 if $x > 9;
        }
        $sum += $x;
    }
    return (10 - $sum % 10) % 10;
}

sub is_valid_luhn {
    my ($s) = @_;
    return 0 if !_is_digits($s, -1) || length($s) < 2;
    return luhn_check_digit(substr($s, 0, length($s) - 1)) == substr($s, -1, 1) ? 1 : 0;
}

# ---- 正規化 ------------------------------------------------------------------------------

=head2 normalize($s)

全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。undef は undef。

=cut

my %NORMALIZE_DROP = map { chr($_) => 1 } (0x20, 0x3000, 0x2D, 0x2010, 0x2212, 0x30FC, 0xFF0D, 0x2015);

sub normalize {
    my ($s) = @_;
    return undef unless defined $s;
    my $out = '';
    for my $ch (split //, $s) {
        next if $NORMALIZE_DROP{$ch};
        my $c = ord $ch;
        if (($c >= 0xFF10 && $c <= 0xFF19) || ($c >= 0xFF21 && $c <= 0xFF3A) || ($c >= 0xFF41 && $c <= 0xFF5A)) {
            $ch = chr($c - 0xFEE0);
        }
        $out .= $ch;
    }
    return $out;
}

# ---- 電話番号・郵便番号 ---------------------------------------------------------------------

my %PHONE_RULES;
for my $r (split /;/, $HikariKit::Number::PhoneAreaTable::RULES) {
    my ($k, $v) = split /=/, $r, 2;
    $PHONE_RULES{$k} = $v + 0;
}

# 数字だけにする（+81 は 0 に）。使えない文字があれば undef
sub _phone_digits {
    my ($s) = @_;
    return undef unless defined $s;
    my $d = '';
    my $skip = " \x{3000}-\x{2010}\x{2212}\x{30FC}\x{FF0D}\x{2015}()\x{FF08}\x{FF09}.";
    for my $ch (split //, $s) {
        my $c = ord $ch;
        if ($c >= 0xFF10 && $c <= 0xFF19) {
            $ch = chr($c - 0xFEE0);
        } elsif ($c == 0xFF0B) {
            $ch = '+';
        }
        if ($ch =~ /\A[0-9+]\z/) {
            $d .= $ch;
        } elsif (index($skip, $ch) < 0) {
            return undef;
        }
    }
    $d = '0' . substr($d, 3) if index($d, '+81') == 0;
    return index($d, '+') >= 0 ? undef : $d;
}

=head2 format_phone($s)

電話番号をハイフン区切りにする。

=over

=item * 受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など（空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）

=item * 固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など。市外局番の長さは総務省「電気通信番号指定状況」による。元データで決まらない番号はエラー）

=item * 携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678

=item * 0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567

=back

どれにも当たらないものは INVALID。

=head2 is_valid_phone($s)

電話番号として整形できれば 1。

=cut

sub format_phone {
    my ($s) = @_;
    my $d = _phone_digits($s);
    _invalid('整形できない番号です', HikariKit::Number::ErrorCodes::CANNOT_FORMAT_PHONE) if !defined $d || index($d, '0') != 0;
    my $n = length $d;
    if ($n == 11 && index($d, '0800') == 0) {
        return substr($d, 0, 4) . '-' . substr($d, 4, 3) . '-' . substr($d, 7);
    }
    if ($n == 11) {
        my $p3 = substr($d, 0, 3);
        if ($p3 =~ /\A(?:070|080|090|060|050|020)\z/) {
            return $p3 . '-' . substr($d, 3, 4) . '-' . substr($d, 7);
        }
    }
    if ($n == 10) {
        my $p4 = substr($d, 0, 4);
        if ($p4 =~ /\A(?:0120|0570|0990|0180)\z/) {
            return $p4 . '-' . substr($d, 4, 3) . '-' . substr($d, 7);
        }
        if (substr($d, 1, 1) ne '0') {
            for my $k (reverse 2 .. 6) {
                my $len = $PHONE_RULES{ substr($d, 0, $k) };
                if (defined $len) {
                    return substr($d, 0, $len) . '-' . substr($d, $len, 6 - $len) . '-' . substr($d, 6);
                }
            }
        }
    }
    _invalid('整形できない番号です', HikariKit::Number::ErrorCodes::CANNOT_FORMAT_PHONE);
}

sub is_valid_phone {
    my ($s) = @_;
    return eval { format_phone($s); 1 } ? 1 : 0;
}

=head2 format_postal_code($s)

郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
7 桁でなければ INVALID（実在するかは確かめない）。

=cut

sub format_postal_code {
    my ($s) = @_;
    _invalid('整形できない番号です', HikariKit::Number::ErrorCodes::CANNOT_FORMAT_POSTAL) unless defined $s;
    my $t = $s;
    $t =~ s/\A[ \x{3000}]+//;
    $t =~ s/[ \x{3000}]+\z//;
    $t = substr($t, 1) if index($t, "\x{3012}") == 0;
    $t = normalize($t);
    _invalid("整形できない番号です", HikariKit::Number::ErrorCodes::CANNOT_FORMAT_POSTAL) unless $t =~ /\A[0-9]{7}\z/;
    return substr($t, 0, 3) . '-' . substr($t, 3);
}

# ---- 公的コード ---------------------------------------------------------------------------------

my @PREFECTURES = split / /,
    '北海道 青森県 岩手県 宮城県 秋田県 山形県 福島県 茨城県 栃木県 群馬県 ' .
    '埼玉県 千葉県 東京都 神奈川県 新潟県 富山県 石川県 福井県 山梨県 長野県 ' .
    '岐阜県 静岡県 愛知県 三重県 滋賀県 京都府 大阪府 兵庫県 奈良県 和歌山県 ' .
    '鳥取県 島根県 岡山県 広島県 山口県 徳島県 香川県 愛媛県 高知県 福岡県 ' .
    '佐賀県 長崎県 熊本県 大分県 宮崎県 鹿児島県 沖縄県';
my $SCHOOL_KINDS = 'A1A2B1C1C2D1D2E1F1F2G1H1H2';

=head2 prefecture_name($code)

都道府県コード（JIS X 0401。"01"〜"47"）から都道府県名。不正なら undef。

=cut

sub prefecture_name {
    my ($code) = @_;
    return undef unless _is_digits($code, 2);
    my $n = $code + 0;
    return $n >= 1 && $n <= 47 ? $PREFECTURES[$n - 1] : undef;
}

=head2 local_government_code_check_digit($body)

全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）。C<$body> は第 1〜5 桁。

=head2 is_valid_local_government_code($code)

全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか。

=cut

sub local_government_code_check_digit {
    my ($body) = @_;
    _invalid('地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください', HikariKit::Number::ErrorCodes::BAD_PUBLIC_CODE_BODY) unless _is_digits($body, 5);
    my @w = (6, 5, 4, 3, 2);
    my $sum = 0;
    $sum += substr($body, $_, 1) * $w[$_] for 0 .. 4;
    return (11 - $sum % 11) % 10;
}

sub is_valid_local_government_code {
    my ($code) = @_;
    return 0 if !_is_digits($code, 6) || !defined prefecture_name(substr($code, 0, 2));
    return local_government_code_check_digit(substr($code, 0, 5)) == substr($code, 5, 1) ? 1 : 0;
}

# 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）
sub _school_body_ok {
    my ($b) = @_;
    return 0 if !defined $b || length($b) != 12;
    my $k = index($SCHOOL_KINDS, substr($b, 0, 2));
    return 0 if $k < 0 || $k % 2 != 0;
    return 0 unless defined prefecture_name(substr($b, 2, 2));
    my $div = substr($b, 4, 1);
    return 0 if $div lt '1' || $div gt '3';
    return 0 unless _is_digits(substr($b, 5, 7), 7);
    return substr($b, 5, 1) ne '0' ? 1 : 0;
}

sub _school_cd {
    my ($code, $split) = @_;
    my $digits = sprintf('%02d', ord(substr($code, 0, 1)) - ord('A') + 1) . substr($code, 1, 11);
    my $sum = 0;
    for my $i (0 .. length($digits) - 1) {
        my $p = substr($digits, $i, 1) * ($i % 2 == 0 ? 1 : 2);
        $sum += $split ? int($p / 10) + $p % 10 : $p;
    }
    return (10 - $sum % 10) % 10;
}

=head2 school_code_check_digit($body)

学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。
計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけ。C<$body> は先頭 12 桁（例 "B14821234567"）。

=head2 is_valid_school_code($code, $lenient)

学校コード（13 桁）として正しいか。C<$lenient> が真なら「積の桁を足さない計算」の検査数字も正しいとする
（文部科学省の学校コード一覧には、この計算で付けられたとみられる番号が約 200 件ある）。

=cut

sub school_code_check_digit {
    my ($body) = @_;
    _invalid('学校コードの先頭 12 桁が不正です', HikariKit::Number::ErrorCodes::BAD_PUBLIC_CODE_BODY)
        unless defined $body && $body =~ /\A[A-H][0-9]{11}\z/;
    return _school_cd($body, 1);
}

sub is_valid_school_code {
    my ($code, $lenient) = @_;
    return 0 if !defined $code || length($code) != 13 || !_school_body_ok(substr($code, 0, 12));
    my $c = substr($code, 12, 1);
    return 0 unless $c =~ /\A[0-9]\z/;
    return 1 if $c == _school_cd($code, 1);
    return ($lenient && $c == _school_cd($code, 0)) ? 1 : 0;
}

=head2 insurer_number_check_digit($body)

保険者番号の検証番号。C<$body> は検証番号を除いた 7 桁（国民健康保険は 5 桁）。

=head2 is_valid_insurer_number($code)

保険者番号（8 桁。国民健康保険は 6 桁）として正しいか。

=cut

sub insurer_number_check_digit {
    my ($body) = @_;
    _invalid('保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください', HikariKit::Number::ErrorCodes::BAD_PUBLIC_CODE_BODY)
        unless _is_digits($body, 7) || _is_digits($body, 5);
    my $sum = 0;
    my $len = length $body;
    for my $n (1 .. $len) {
        my $p = substr($body, $len - $n, 1) * ($n % 2 == 1 ? 2 : 1);
        $sum += int($p / 10) + $p % 10;
    }
    return (10 - $sum % 10) % 10;
}

sub is_valid_insurer_number {
    my ($code) = @_;
    return 0 unless _is_digits($code, 8) || _is_digits($code, 6);
    return insurer_number_check_digit(substr($code, 0, length($code) - 1)) == substr($code, -1, 1) ? 1 : 0;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Number',
    corporate_number_check_digit => [HikariKit::Number::ErrorCodes::LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT, HikariKit::Number::ErrorCodes::LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT_T],
    format_phone => [HikariKit::Number::ErrorCodes::LOOK_PHONE_NUMBERS_FORMAT_PHONE, HikariKit::Number::ErrorCodes::LOOK_PHONE_NUMBERS_FORMAT_PHONE_T],
    format_postal_code => [HikariKit::Number::ErrorCodes::LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE, HikariKit::Number::ErrorCodes::LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE_T],
    gtin_check_digit => [HikariKit::Number::ErrorCodes::LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT, HikariKit::Number::ErrorCodes::LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT_T],
    insurer_number_check_digit => [HikariKit::Number::ErrorCodes::LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT, HikariKit::Number::ErrorCodes::LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT_T],
    local_government_code_check_digit => [HikariKit::Number::ErrorCodes::LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT, HikariKit::Number::ErrorCodes::LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT_T],
    luhn_check_digit => [HikariKit::Number::ErrorCodes::LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT, HikariKit::Number::ErrorCodes::LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT_T],
    my_number_check_digit => [HikariKit::Number::ErrorCodes::LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT, HikariKit::Number::ErrorCodes::LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT_T],
    school_code_check_digit => [HikariKit::Number::ErrorCodes::LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT, HikariKit::Number::ErrorCodes::LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT_T],
);

1;
