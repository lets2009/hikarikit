package HikariKit::Fixed;
# 固定長（拡充）。位置・長さは CP932 のバイトで数える（全角＝2・半角＝1）。Python 版 hikarikit/fixed の Perl 版（説明書_固定長モジュール.md）。
# 依存: HikariKit::Encoding（CP932 の表）。項目の定義（spec）は ``名前:位置:長さ:種類`` を ``,`` でつなぐ
# （種類 X 半角・M 全角・C 混在・9 数字・S 符号つき数字。名前が ``_`` で始まる項目は読み飛ばす）。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Fixed::ErrorCodes;
use utf8;
use Scalar::Util ();

use HikariKit::Bizcore qw(invalid range_error parse_error need_columns);
use HikariKit::Encoding ();

use constant { MAX_WIDTH => 100000, MAX_FIELDS => 1000 };

sub _w {
    my ($c, $other, $pos) = @_;
    my $w = HikariKit::Encoding::cp932_char_width($c);
    if (!defined $w) {
        invalid("$pos", undef, HikariKit::Fixed::ErrorCodes::CHAR_NOT_IN_CP932) if $other == 0;
        return $other;
    }
    return $w;
}

sub _other_ok { invalid(undef, 'CP932 に無い文字の扱いが不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $_[0] == 0 || $_[0] == 1 || $_[0] == 2 }

sub _width_arg {
    invalid(undef, '幅が負です', HikariKit::Fixed::ErrorCodes::BAD_WIDTH) if $_[0] < 0;
    range_error('幅が大きすぎます', HikariKit::Fixed::ErrorCodes::WIDTH_TOO_LARGE) if $_[0] > MAX_WIDTH;
}

sub _byte_length {
    my ($s, $other) = @_;
    my ($t, $i) = (0, 0);
    for my $c (split //, $s) { $t += _w($c, $other, $i); $i++ }
    return $t;
}

sub _truncate {
    my ($s, $width, $other) = @_;
    my ($tot, $i) = (0, 0);
    my @c = split //, $s;
    for my $c (@c) {
        my $w = _w($c, $other, $i);
        return join '', @c[ 0 .. $i - 1 ] if $tot + $w > $width;
        $tot += $w;
        $i++;
    }
    return $s;
}

sub width_byte_length { my ($s, $other) = @_; _other_ok($other); return _byte_length($s, $other) }

sub width_fits {
    my ($s, $width, $other) = @_;
    _other_ok($other);
    _width_arg($width);
    return _byte_length($s, $other) <= $width ? 1 : 0;
}

sub width_truncate {
    my ($s, $width, $other) = @_;
    _other_ok($other);
    _width_arg($width);
    return _truncate($s, $width, $other);
}

sub _fill_width {
    my ($fill) = @_;
    invalid(undef, '埋め文字は 1 文字です', HikariKit::Fixed::ErrorCodes::BAD_FILL_LENGTH) if length($fill) != 1;
    my $w = HikariKit::Encoding::cp932_char_width($fill);
    invalid(undef, '埋め文字が CP932 に無い文字です', HikariKit::Fixed::ErrorCodes::FILL_NOT_IN_CP932) unless defined $w;
    return $w;
}

sub _pad {
    my ($s, $width, $fill, $overflow, $other, $left) = @_;
    _other_ok($other);
    _width_arg($width);
    invalid(undef, 'あふれたときの扱いが不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $overflow == 0 || $overflow == 1;
    my $fw = _fill_width($fill);
    my $n = _byte_length($s, $other);
    if ($n > $width) {
        range_error('幅を超えています', HikariKit::Fixed::ErrorCodes::VALUE_TOO_LONG) if $overflow == 0;
        $s = _truncate($s, $width, $other);
        $n = _byte_length($s, $other);
    }
    my $rem = $width - $n;
    my $pad = $fill x int($rem / $fw);
    $pad .= ' ' if $rem % $fw;
    return $left ? $pad . $s : $s . $pad;
}

sub pad_ljust { my ($s, $w, $f, $o, $ot) = @_; return _pad($s, $w, $f, $o, $ot, 0) }
sub pad_rjust { my ($s, $w, $f, $o, $ot) = @_; return _pad($s, $w, $f, $o, $ot, 1) }

sub pad_zero_pad {
    my ($n, $width, $sign) = @_;
    _width_arg($width);
    invalid(undef, '符号の扱いが不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $sign == 0 || $sign == 1;
    invalid(undef, '幅は 1 以上です', HikariKit::Fixed::ErrorCodes::BAD_WIDTH) if $width < 1;
    if ($n < 0) {
        invalid(undef, '負の数です', HikariKit::Fixed::ErrorCodes::NEGATIVE_NOT_ALLOWED) if $sign == 0;
        my $d = substr("$n", 1);
        range_error('桁があふれます', HikariKit::Fixed::ErrorCodes::DIGITS_OVERFLOW) if length($d) + 1 > $width;
        return '-' . ('0' x ($width - 1 - length $d)) . $d;
    }
    my $d = "$n";
    range_error('桁があふれます', HikariKit::Fixed::ErrorCodes::DIGITS_OVERFLOW) if length($d) > $width;
    return ('0' x ($width - length $d)) . $d;
}

# ---- 項目の定義

my %KINDS = map { $_ => 1 } qw(X M C 9 S);

sub _al { return $_[0] =~ /\A[A-Za-z]\z/ ? 1 : 0 }

sub _isname {
    my ($n) = @_;
    return 0 if $n eq '';
    my @c = split //, $n;
    return 0 unless _al($c[0]) || $c[0] eq '_';
    for my $c (@c) { return 0 unless _al($c) || $c =~ /\A[0-9]\z/ || $c eq '_' }
    return 1;
}

# → [[名前, 位置(1 始まり), 長さ, 種類], ...]
sub _parse_spec {
    my ($spec) = @_;
    invalid('1', undef, HikariKit::Fixed::ErrorCodes::SPEC_EMPTY) if $spec eq '';
    my @items = split /,/, $spec, -1;
    range_error('項目が多すぎます', HikariKit::Fixed::ErrorCodes::TOO_MANY_FIELDS) if @items > MAX_FIELDS;
    my @out;
    my %names;
    my $n = 0;
    for my $it (@items) {
        $n++;
        my @p = split /:/, $it, -1;
        invalid("$n", undef, HikariKit::Fixed::ErrorCodes::BAD_FIELD_DEFINITION) if @p != 4 || !_isname($p[0]) || !$KINDS{ $p[3] };
        for my $x ($p[1], $p[2]) {
            invalid("$n", undef, HikariKit::Fixed::ErrorCodes::BAD_FIELD_DEFINITION) if $x !~ /\A[0-9]+\z/ || length($x) > 9;
        }
        my ($pos, $ln) = (0 + $p[1], 0 + $p[2]);
        invalid("$n", undef, HikariKit::Fixed::ErrorCodes::BAD_FIELD_DEFINITION) if $pos < 1 || $ln < 1;
        range_error('レコードが長すぎます', HikariKit::Fixed::ErrorCodes::RECORD_TOO_LONG) if $pos + $ln - 1 > MAX_WIDTH;
        invalid("$n", undef, HikariKit::Fixed::ErrorCodes::BAD_FIELD_DEFINITION) if $p[3] eq 'M' && $ln % 2;
        if (substr($p[0], 0, 1) ne '_') {
            invalid("$n", undef, HikariKit::Fixed::ErrorCodes::BAD_FIELD_DEFINITION) if $names{ $p[0] };
            $names{ $p[0] } = 1;
        }
        push @out, [ $p[0], $pos, $ln, $p[3] ];
    }
    my @spans = sort { $a->[0] <=> $b->[0] || $a->[1] <=> $b->[1] || $a->[2] <=> $b->[2] }
        map { [ $out[$_]->[1], $out[$_]->[1] + $out[$_]->[2] - 1, $_ + 1 ] } 0 .. $#out;
    for my $i (0 .. $#spans - 1) {
        my ($a, $b) = ($spans[$i], $spans[ $i + 1 ]);
        if ($b->[0] <= $a->[1]) { invalid('' . ($a->[2] > $b->[2] ? $a->[2] : $b->[2]), undef, HikariKit::Fixed::ErrorCodes::BAD_FIELD_DEFINITION) }
    }
    return \@out;
}

sub _reclen {
    my ($fields) = @_;
    my $m = 0;
    for my $f (@$fields) { my $e = $f->[1] + $f->[2] - 1; $m = $e if $e > $m }
    return $m;
}

# バイト列 → 値。形が合わなければ PARSE
sub _decode_field {
    my ($raw, $kind) = @_;
    my @chars;
    my $i = 0;
    while ($i < length $raw) {
        my ($c, $n) = HikariKit::Encoding::cp932_decode_at($raw, $i);
        parse_error('CP932 として読めません', undef, HikariKit::Fixed::ErrorCodes::BAD_CP932_BYTES) unless defined $c;
        push @chars, [ $c, $n ];
        $i += $n;
    }
    if ($kind eq 'X') {
        for my $c (@chars) { parse_error('半角の項目に全角があります', undef, HikariKit::Fixed::ErrorCodes::FIELD_KIND_MISMATCH) if $c->[1] != 1 }
        my $t = join '', map { $_->[0] } @chars;
        $t =~ s/ +\z//;
        return $t;
    }
    if ($kind eq 'M') {
        for my $c (@chars) { parse_error('全角の項目に半角があります', undef, HikariKit::Fixed::ErrorCodes::FIELD_KIND_MISMATCH) if $c->[1] != 2 }
        my $t = join '', map { $_->[0] } @chars;
        # 正規表現（s/\x{3000}+\z//）は、先頭が U+3000 の文字列で Perl 5.34 が取りこぼすので、末尾から 1 文字ずつ見る
        my $n = length $t;
        $n-- while $n > 0 && substr($t, $n - 1, 1) eq "\x{3000}";
        $t = substr($t, 0, $n);
        return $t;
    }
    if ($kind eq 'C') {
        my $t = join '', map { $_->[0] } @chars;
        $t =~ s/ +\z//;
        return $t;
    }
    for my $b (unpack 'C*', $raw) { parse_error('数字の項目に半角英数以外があります', undef, HikariKit::Fixed::ErrorCodes::NOT_A_NUMBER) if $b >= 0x80 }
    my $t = $raw;
    (my $stripped = $t) =~ s/\A +//;
    $stripped =~ s/ +\z//;
    return '' if $stripped eq '';
    my $neg = 0;
    if ($kind eq 'S' && (substr($t, 0, 1) eq '-' || substr($t, 0, 1) eq '+')) {
        $neg = substr($t, 0, 1) eq '-' ? 1 : 0;
        $t = substr($t, 1);
    }
    parse_error('数字の項目が数字ではありません', undef, HikariKit::Fixed::ErrorCodes::NOT_A_NUMBER) if $t eq '' || $t !~ /\A[0-9]+\z/;
    $t =~ s/\A0+//;
    $t = '0' if $t eq '';
    return ($neg && $t ne '0') ? "-$t" : $t;
}

sub _split_bytes {
    my ($data, $spec) = @_;
    my $fields = _parse_spec($spec);
    parse_error('レコードの長さが定義と違います', undef, HikariKit::Fixed::ErrorCodes::RECORD_LENGTH_MISMATCH) if length($data) != _reclen($fields);
    my @out;
    for my $f (@$fields) {
        my ($name, $pos, $ln, $kind) = @$f;
        next if substr($name, 0, 1) eq '_';
        push @out, [ $name, _decode_field(substr($data, $pos - 1, $ln), $kind) ];
    }
    return \@out;
}

sub _line_bytes {
    my ($line) = @_;
    my $out = '';
    my $i = 0;
    for my $c (split //, $line) {
        my $b = HikariKit::Encoding::cp932_encode_char($c);
        invalid("$i", undef, HikariKit::Fixed::ErrorCodes::CHAR_NOT_IN_CP932) unless defined $b;
        $out .= $b;
        $i++;
    }
    return $out;
}

# 値 → ちょうど ln バイト
sub _encode_field {
    my ($name, $value, $ln, $kind) = @_;
    my $b = eval { _line_bytes($value) };
    if (!defined $b) {
        my $e = $@;
        die $e unless Scalar::Util::blessed($e) && $e->isa('HikariKit::Error');
        invalid($name, undef, $e->error_code);
    }
    my $pad;
    if ($kind eq 'X') {
        for my $x (unpack 'C*', $b) { invalid($name, undef, HikariKit::Fixed::ErrorCodes::VALUE_KIND_MISMATCH) if $x >= 0x80 && !($x >= 0xA1 && $x <= 0xDF) }
        invalid($name, undef, HikariKit::Fixed::ErrorCodes::VALUE_KIND_MISMATCH) if length($b) != length($value);
        $pad = ' ';
    } elsif ($kind eq 'M') {
        invalid($name, undef, HikariKit::Fixed::ErrorCodes::VALUE_KIND_MISMATCH) if length($b) != 2 * length($value);
        $pad = HikariKit::Encoding::cp932_encode_char("\x{3000}");
    } elsif ($kind eq 'C') {
        $pad = ' ';
    } else {
        if ($value eq '') {
            $b = ' ' x $ln;
        } else {
            my $t = $value;
            my $neg = 0;
            if ($kind eq 'S' && substr($t, 0, 1) eq '-') { $neg = 1; $t = substr($t, 1) }
            invalid($name, undef, HikariKit::Fixed::ErrorCodes::VALUE_NOT_A_NUMBER) if $t eq '' || $t !~ /\A[0-9]+\z/;
            $t =~ s/\A0+//;
            $t = '0' if $t eq '';
            $neg = 0 if $t eq '0';
            my $digits = ($neg ? '-' : '') . $t;
            range_error('桁があふれます', HikariKit::Fixed::ErrorCodes::DIGITS_OVERFLOW) if length($digits) > $ln;
            $b = $neg ? '-' . ('0' x ($ln - length $digits)) . $t : ('0' x ($ln - length $digits)) . $t;
        }
        return $b;
    }
    range_error('項目の長さを超えています', HikariKit::Fixed::ErrorCodes::VALUE_TOO_LONG) if length($b) > $ln;
    return $b . ($pad x int(($ln - length($b)) / length($pad)));
}

sub _join_bytes {
    my ($spec, $table) = @_;
    need_columns($table, 2);
    my $fields = _parse_spec($spec);
    my %vals;
    for my $row (@$table) {
        invalid($row->[0], undef, HikariKit::Fixed::ErrorCodes::FIELD_NAME_MISMATCH) if exists $vals{ $row->[0] };
        $vals{ $row->[0] } = $row->[1];
    }
    my %names = map { $_->[0] => 1 } grep { substr($_->[0], 0, 1) ne '_' } @$fields;
    for my $row (@$table) { invalid($row->[0], undef, HikariKit::Fixed::ErrorCodes::FIELD_NAME_MISMATCH) unless $names{ $row->[0] } }    # 表に書いた順（Python の dict の順）
    my $buf = ' ' x _reclen($fields);
    for my $f (@$fields) {
        my ($name, $pos, $ln, $kind) = @$f;
        next if substr($name, 0, 1) eq '_';
        invalid($name, undef, HikariKit::Fixed::ErrorCodes::FIELD_NAME_MISMATCH) unless exists $vals{$name};
        substr($buf, $pos - 1, $ln) = _encode_field($name, $vals{$name}, $ln, $kind);
    }
    return $buf;
}

sub record_record_length { return _reclen(_parse_spec($_[0])) }

sub record_split {
    my ($line, $spec) = @_;
    _parse_spec($spec);
    return _split_bytes(_line_bytes($line), $spec);
}

sub record_split_hex { my ($data, $spec) = @_; return _split_bytes($data, $spec) }

sub record_join_hex { my ($spec, $table) = @_; return _join_bytes($spec, $table) }

sub record_join {
    my ($spec, $table) = @_;
    my $b = _join_bytes($spec, $table);
    my $out = '';
    my $i = 0;
    while ($i < length $b) {
        my ($c, $n) = HikariKit::Encoding::cp932_decode_at($b, $i);
        $out .= $c;
        $i += $n;
    }
    return $out;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Fixed',
    pad_ljust => [HikariKit::Fixed::ErrorCodes::LOOK_PAD_LJUST, HikariKit::Fixed::ErrorCodes::LOOK_PAD_LJUST_T],
    pad_rjust => [HikariKit::Fixed::ErrorCodes::LOOK_PAD_RJUST, HikariKit::Fixed::ErrorCodes::LOOK_PAD_RJUST_T],
    pad_zero_pad => [HikariKit::Fixed::ErrorCodes::LOOK_PAD_ZERO_PAD, HikariKit::Fixed::ErrorCodes::LOOK_PAD_ZERO_PAD_T],
    record_join => [HikariKit::Fixed::ErrorCodes::LOOK_RECORD_JOIN, HikariKit::Fixed::ErrorCodes::LOOK_RECORD_JOIN_T],
    record_join_hex => [HikariKit::Fixed::ErrorCodes::LOOK_RECORD_JOIN_HEX, HikariKit::Fixed::ErrorCodes::LOOK_RECORD_JOIN_HEX_T],
    record_record_length => [HikariKit::Fixed::ErrorCodes::LOOK_RECORD_RECORD_LENGTH, HikariKit::Fixed::ErrorCodes::LOOK_RECORD_RECORD_LENGTH_T],
    record_split => [HikariKit::Fixed::ErrorCodes::LOOK_RECORD_SPLIT, HikariKit::Fixed::ErrorCodes::LOOK_RECORD_SPLIT_T],
    record_split_hex => [HikariKit::Fixed::ErrorCodes::LOOK_RECORD_SPLIT_HEX, HikariKit::Fixed::ErrorCodes::LOOK_RECORD_SPLIT_HEX_T],
    width_byte_length => [HikariKit::Fixed::ErrorCodes::LOOK_WIDTH_BYTE_LENGTH, HikariKit::Fixed::ErrorCodes::LOOK_WIDTH_BYTE_LENGTH_T],
    width_fits => [HikariKit::Fixed::ErrorCodes::LOOK_WIDTH_FITS, HikariKit::Fixed::ErrorCodes::LOOK_WIDTH_FITS_T],
    width_truncate => [HikariKit::Fixed::ErrorCodes::LOOK_WIDTH_TRUNCATE, HikariKit::Fixed::ErrorCodes::LOOK_WIDTH_TRUNCATE_T],
);

1;
