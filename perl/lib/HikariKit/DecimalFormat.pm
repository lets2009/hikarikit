package HikariKit::DecimalFormat;
# 10 進数の形式（拡充）: パック 10 進（COMP-3）・ゾーン 10 進・バイナリ（COMP）。Python 版 hikarikit/decimal_format の Perl 版（docs/decimal_format.md）。
# COBOL・汎用機のデータとの変換。値は 64 ビットの整数で、小数点の位置（V）は持たない。バイト列は 0〜255 の文字だけの文字列。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Bizcore::ErrorCodes;
use HikariKit::ComErrorCodes;
use HikariKit::DecimalFormat::ErrorCodes;
use utf8;
use Math::BigInt;
use Scalar::Util ();

use HikariKit::Bizcore qw(check_long_arg invalid parse_error range_error big norm pow10);

use constant { MAX_DIGITS => 18, MAX_PACKED_BYTES => 16, MAX_ZONED_BYTES => 31 };

sub _check_digits { invalid(undef, '桁数が 1〜18 の外です', HikariKit::DecimalFormat::ErrorCodes::BAD_DIGIT_COUNT) if $_[0] < 1 || $_[0] > MAX_DIGITS }
sub _check_enum { invalid(undef, '番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) if $_[0] < 0 || $_[0] >= $_[1] }

# 書き込む値 → (絶対値, 負か)
sub _store_magnitude {
    my ($value, $digits, $signed, $overflow) = @_;
    invalid(undef, 'あふれの扱いの番号が不正です') unless $overflow == 0 || $overflow == 1;
    my $lim = pow10($digits);
    my $neg = $value < 0 ? 1 : 0;
    my $a = abs($value);
    if ($overflow == 0) {
        range_error('桁があふれます', HikariKit::DecimalFormat::ErrorCodes::DIGITS_OVERFLOW) if $a >= $lim || ($neg && !$signed);
        return ($a, $neg);
    }
    $a = $a % $lim;
    $neg = 0 unless $signed;
    $neg = 0 if $a == 0;
    return ($a, $neg);
}

# 先頭の 0 を除いた数字の文字列が 18 桁以内なら整数、超えたら RANGE
sub _digits_value {
    my ($digits) = @_;
    (my $t = $digits) =~ s/\A0+//;
    range_error('18 桁を超えます', HikariKit::DecimalFormat::ErrorCodes::VALUE_TOO_MANY_DIGITS) if length($t) > 18;
    return $t eq '' ? 0 : 0 + $t;
}

# ---- パック 10 進（COMP-3）

sub _packed_sign {
    my ($sign, $style, $signed) = @_;
    return $sign == 0xD ? 1 : 0 if $style == 2;
    if (!$signed) { return $sign == 0xF ? 0 : undef }
    if ($style == 0) {
        return 0 if $sign == 0xC || $sign == 0xF;
        return 1 if $sign == 0xD;
        return undef;
    }
    return 0 if $sign == 0xA || $sign == 0xC || $sign == 0xE || $sign == 0xF;
    return 1 if $sign == 0xB || $sign == 0xD;
    return undef;
}

# (絶対値の桁の文字列, 負か)。形が読めなければ PARSE
sub _packed_read {
    my ($h, $style, $signed) = @_;
    parse_error('空です', undef, HikariKit::DecimalFormat::ErrorCodes::EMPTY_DATA) if $h eq '';
    my @nib = map { hex } split //, $h;
    for my $i (0 .. $#nib - 1) { parse_error('桁に 0〜9 以外があります', undef, HikariKit::DecimalFormat::ErrorCodes::BAD_DIGIT_BYTE) if $nib[$i] > 9 }
    my $neg = _packed_sign($nib[-1], $style, $signed);
    parse_error('符号の半バイトが不正です', undef, HikariKit::DecimalFormat::ErrorCodes::BAD_SIGN) unless defined $neg;
    return (join('', @nib[ 0 .. $#nib - 1 ]), $neg);
}

sub packed_encode {
    my ($value, $digits, $signed, $positive_sign, $overflow) = @_;
    _check_enum($positive_sign, 2);
    _check_enum($overflow, 2);
    check_long_arg($value);
    _check_digits($digits);
    my ($a, $neg) = _store_magnitude($value, $digits, $signed, $overflow);
    my $sign;
    if (!$signed) { $sign = 0xF }
    elsif ($neg) { $sign = 0xD }
    else { $sign = $positive_sign == 0 ? 0xC : 0xF }
    my $nibbles = ('0' x ($digits - length "$a")) . "$a";
    $nibbles = "0$nibbles" if $digits % 2 == 0;
    return pack 'H*', $nibbles . sprintf('%x', $sign);
}

sub packed_decode {
    my ($data, $style, $signed) = @_;
    _check_enum($style, 3);
    my $h = unpack 'H*', $data;
    my ($digits, $neg) = _packed_read($h, $style, $signed);
    range_error('バイト数が多すぎます', HikariKit::DecimalFormat::ErrorCodes::TOO_MANY_BYTES) if length($h) / 2 > MAX_PACKED_BYTES;
    my $v = _digits_value($digits);
    return $neg ? -$v : $v;
}

# PARSE の誤りだけ偽にする（ほかの誤りは投げ直す）
sub _valid {
    my ($code) = @_;
    return 1 if eval { $code->(); 1 };
    my $e = $@;
    die $e unless Scalar::Util::blessed($e) && $e->isa('HikariKit::Error');
    return 0 if $e->kind eq 'PARSE';
    die $e;
}

sub packed_is_valid {
    my ($data, $style, $signed) = @_;
    _check_enum($style, 3);
    return _valid(sub { _packed_read(unpack('H*', $data), $style, $signed) });
}

# ---- ゾーン 10 進

my $POS_LETTERS = '{ABCDEFGHI';
my $NEG_LETTERS = '}JKLMNOPQR';

sub _zoned_read {
    my ($h, $style, $signed) = @_;
    parse_error('空です', undef, HikariKit::DecimalFormat::ErrorCodes::EMPTY_DATA) if $h eq '';
    my @bs = map { hex substr($h, $_, 2) } map { $_ * 2 } 0 .. length($h) / 2 - 1;
    my @digs;
    my $neg = 0;
    for my $i (0 .. $#bs) {
        my $b = $bs[$i];
        my $last = $i == $#bs;
        my $d;
        if ($style == 0 || $style == 1) {
            my ($z, $dd) = ($b >> 4, $b & 15);
            parse_error('桁に 0〜9 以外があります', undef, HikariKit::DecimalFormat::ErrorCodes::BAD_DIGIT_BYTE) if $dd > 9;
            $d = $dd;
            if (!$last || !$signed) {
                parse_error('ゾーンが F ではありません', undef, HikariKit::DecimalFormat::ErrorCodes::BAD_DIGIT_BYTE) if $z != 0xF;
            } else {
                my %allowed = $style == 0 ? (0xC => 0, 0xD => 1, 0xF => 0)
                    : (0xA => 0, 0xB => 1, 0xC => 0, 0xD => 1, 0xE => 0, 0xF => 0);
                parse_error('符号のゾーンが不正です', undef, HikariKit::DecimalFormat::ErrorCodes::BAD_SIGN) unless exists $allowed{$z};
                $neg = $allowed{$z};
            }
        } elsif ($style == 2) {
            if ($b >= 0x30 && $b <= 0x39) { $d = $b - 0x30 }
            elsif ($last && $signed && $b >= 0x70 && $b <= 0x79) { ($d, $neg) = ($b - 0x70, 1) }
            else { parse_error('桁が不正です', undef, HikariKit::DecimalFormat::ErrorCodes::BAD_DIGIT_BYTE) }
        } else {
            if ($last && $signed) {
                my $ch = $b < 128 ? chr($b) : '';
                if ($ch ne '' && index($POS_LETTERS, $ch) >= 0) { $d = index($POS_LETTERS, $ch) }
                elsif ($ch ne '' && index($NEG_LETTERS, $ch) >= 0) { ($d, $neg) = (index($NEG_LETTERS, $ch), 1) }
                else { parse_error('符号の文字が不正です', undef, HikariKit::DecimalFormat::ErrorCodes::BAD_SIGN) }
            } elsif ($b >= 0x30 && $b <= 0x39) { $d = $b - 0x30 }
            else { parse_error('桁が不正です', undef, HikariKit::DecimalFormat::ErrorCodes::BAD_DIGIT_BYTE) }
        }
        push @digs, $d;
    }
    return (join('', @digs), $neg);
}

sub zoned_encode {
    my ($value, $digits, $signed, $style, $positive_sign, $overflow) = @_;
    _check_enum($style, 4);
    _check_enum($positive_sign, 2);
    _check_enum($overflow, 2);
    check_long_arg($value);
    _check_digits($digits);
    my ($a, $neg) = _store_magnitude($value, $digits, $signed, $overflow);
    my @ds = split //, ('0' x ($digits - length "$a")) . "$a";
    my @out;
    my $ebcdic = $style == 0 || $style == 1;
    for my $i (0 .. $#ds) {
        my $d = $ds[$i];
        my $last = $i == $digits - 1;
        if ($ebcdic) {
            my $zone = 0xF;
            $zone = $neg ? 0xD : ($positive_sign == 0 ? 0xC : 0xF) if $last && $signed;
            push @out, $zone * 16 + $d;
        } elsif ($style == 2) {
            push @out, (($last && $signed && $neg) ? 0x70 : 0x30) + $d;
        } else {
            if ($last && $signed) { push @out, ord substr($neg ? $NEG_LETTERS : $POS_LETTERS, $d, 1) }
            else { push @out, 0x30 + $d }
        }
    }
    return pack 'C*', @out;
}

sub zoned_decode {
    my ($data, $style, $signed) = @_;
    _check_enum($style, 4);
    my $h = unpack 'H*', $data;
    my ($digits, $neg) = _zoned_read($h, $style, $signed);
    range_error('バイト数が多すぎます', HikariKit::DecimalFormat::ErrorCodes::TOO_MANY_BYTES) if length($h) / 2 > MAX_ZONED_BYTES;
    my $v = _digits_value($digits);
    return $neg ? -$v : $v;
}

sub zoned_is_valid {
    my ($data, $style, $signed) = @_;
    _check_enum($style, 4);
    return _valid(sub { _zoned_read(unpack('H*', $data), $style, $signed) });
}

# ---- バイナリ（COMP）

sub _bin_size {
    my ($digits, $table) = @_;
    if ($table == 0) { return $digits <= 4 ? 2 : ($digits <= 9 ? 4 : 8) }
    return $digits <= 2 ? 1 : ($digits <= 4 ? 2 : ($digits <= 9 ? 4 : 8));
}

sub binary_size {
    my ($digits, $table) = @_;
    _check_enum($table, 2);
    _check_digits($digits);
    return _bin_size($digits, $table);
}

sub binary_encode {
    my ($value, $digits, $signed, $endian, $table, $overflow) = @_;
    _check_enum($endian, 2);
    _check_enum($table, 2);
    _check_enum($overflow, 3);
    check_long_arg($value);
    _check_digits($digits);
    my $size = _bin_size($digits, $table);
    my $bits = $size * 8;
    my $mod = Math::BigInt->new(2)->bpow($bits);
    my $v;
    if ($overflow == 2) { $v = big($value) % $mod }
    else {
        my ($a, $neg) = _store_magnitude($value, $digits, $signed, $overflow);
        $v = big($neg ? -$a : $a) % $mod;
    }
    my $hex = substr($v->as_hex, 2);
    $hex = ('0' x ($size * 2 - length $hex)) . $hex;
    my $bytes = pack 'H*', $hex;
    return $endian == 0 ? $bytes : scalar reverse $bytes;
}

sub binary_decode {
    my ($data, $digits, $signed, $endian, $table, $check) = @_;
    _check_enum($endian, 2);
    _check_enum($table, 2);
    _check_digits($digits);
    my $size = _bin_size($digits, $table);
    parse_error('バイト数が合いません', undef, HikariKit::DecimalFormat::ErrorCodes::BYTE_LENGTH_MISMATCH) if length($data) != $size;
    my $raw = $endian == 0 ? $data : scalar reverse $data;
    my $v = Math::BigInt->from_hex('0x' . unpack('H*', $raw));
    my $bits = $size * 8;
    if ($signed && $v >= Math::BigInt->new(2)->bpow($bits - 1)) { $v -= Math::BigInt->new(2)->bpow($bits) }
    range_error('64 ビットに入りません', HikariKit::Bizcore::ErrorCodes::INT64_OVERFLOW) if abs($v) > Math::BigInt->new('9223372036854775807');
    $v = norm($v);
    range_error('PICTURE の桁数に収まりません', HikariKit::DecimalFormat::ErrorCodes::PICTURE_OVERFLOW) if $check && abs($v) >= pow10($digits);
    return $v;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::DecimalFormat',
    binary_decode => [HikariKit::DecimalFormat::ErrorCodes::LOOK_BINARY_DECODE, HikariKit::DecimalFormat::ErrorCodes::LOOK_BINARY_DECODE_T],
    binary_encode => [HikariKit::DecimalFormat::ErrorCodes::LOOK_BINARY_ENCODE, HikariKit::DecimalFormat::ErrorCodes::LOOK_BINARY_ENCODE_T],
    binary_size => [HikariKit::DecimalFormat::ErrorCodes::LOOK_BINARY_SIZE, HikariKit::DecimalFormat::ErrorCodes::LOOK_BINARY_SIZE_T],
    packed_decode => [HikariKit::DecimalFormat::ErrorCodes::LOOK_PACKED_DECODE, HikariKit::DecimalFormat::ErrorCodes::LOOK_PACKED_DECODE_T],
    packed_encode => [HikariKit::DecimalFormat::ErrorCodes::LOOK_PACKED_ENCODE, HikariKit::DecimalFormat::ErrorCodes::LOOK_PACKED_ENCODE_T],
    packed_is_valid => [HikariKit::DecimalFormat::ErrorCodes::LOOK_PACKED_IS_VALID, HikariKit::DecimalFormat::ErrorCodes::LOOK_PACKED_IS_VALID_T],
    zoned_decode => [HikariKit::DecimalFormat::ErrorCodes::LOOK_ZONED_DECODE, HikariKit::DecimalFormat::ErrorCodes::LOOK_ZONED_DECODE_T],
    zoned_encode => [HikariKit::DecimalFormat::ErrorCodes::LOOK_ZONED_ENCODE, HikariKit::DecimalFormat::ErrorCodes::LOOK_ZONED_ENCODE_T],
    zoned_is_valid => [HikariKit::DecimalFormat::ErrorCodes::LOOK_ZONED_IS_VALID, HikariKit::DecimalFormat::ErrorCodes::LOOK_ZONED_IS_VALID_T],
);

1;
