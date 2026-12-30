package HikariKit::Encoding;
# 文字コードの変換（拡充）: UTF-8・UTF-16・BOM・CP932・EBCDIC（日本語）・利用者の表・外字の置き換え表。
# Python 版 hikarikit/encoding の Perl 版。仕様は 説明書_文字コードモジュール.md。
# 文字列は Perl の文字列（コードポイントの並び）、バイト列は 0〜255 の文字だけの文字列（pack 'C*' で作ったもの）。
# CP932・EBCDIC の表は HikariKit::Encoding::Cp932Data・EbcdicData（tools/embed_encoding.py の生成物）。実行時に data/ は読まない。
# 言語・OS の変換機能（Encode・iconv）は使わない。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Encoding::ErrorCodes;
no warnings "once";
use utf8;
use Scalar::Util ();

use HikariKit::Bizcore qw(invalid range_error);

use constant {
    MAX_MAP    => 10000,
    MAX_TABLE  => 100000,
    SUBCHAR    => 0x3F,
};
my $FFFD = "\x{FFFD}";

sub _hexok { return defined $_[0] && $_[0] =~ /\A[0-9a-fA-F]+\z/ ? 1 : 0 }

# コードの中で HikariKit::Error（!INVALID など）が出たら 1、出なければ 0（ほかの例外は投げ直す）
sub _fails {
    my ($code) = @_;
    return 0 if eval { $code->(); 1 };
    my $e = $@;
    die $e unless Scalar::Util::blessed($e) && $e->isa('HikariKit::Error');
    return 1;
}

sub _bytes { return [ unpack 'C*', $_[0] ] }

# ================================================================ 外字の置き換え表（U+XXXX=U+YYYY,U+ZZZZ;…）

sub _parse_u {
    my ($tok) = @_;
    return undef unless substr($tok, 0, 2) eq 'U+';
    my $h = substr($tok, 2);
    return undef if length($h) < 4 || length($h) > 6 || !_hexok($h);
    my $v = hex $h;
    return undef if $v > 0x10FFFF || ($v >= 0xD800 && $v <= 0xDFFF);
    return $v;
}

# 置き換え表 → { 元の 1 文字 => 置き換えの文字列 }。誤りは !INVALID@map:何番目（1 始まり）
sub _parse_map {
    my ($m) = @_;
    my %out;
    return \%out if $m eq '';
    my @items = split /;/, $m, -1;
    range_error('置き換え表の項目が多すぎます', HikariKit::Encoding::ErrorCodes::TABLE_TOO_LARGE) if @items > MAX_MAP;
    my $n = 0;
    for my $item (@items) {
        $n++;
        my $where = "map:$n";
        my $eq = index($item, '=');
        invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_REPLACE_TABLE) if $eq < 0;
        my ($left, $right) = (substr($item, 0, $eq), substr($item, $eq + 1));
        my $src = _parse_u($left);
        invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_REPLACE_TABLE) unless defined $src;
        my @dst;
        if ($right ne '') {
            for my $tok (split /,/, $right, -1) {
                my $v = _parse_u($tok);
                invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_REPLACE_TABLE) unless defined $v;
                push @dst, $v;
            }
        }
        invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_REPLACE_TABLE) if @dst > 8 || exists $out{ chr $src };
        $out{ chr $src } = join '', map { chr } @dst;
    }
    return \%out;
}

sub convert_apply_replace_table {
    my ($s, $replace_map) = @_;
    my $mp = _parse_map($replace_map);
    return join '', map { exists $mp->{$_} ? $mp->{$_} : $_ } split //, $s;
}

# ================================================================ UTF-8

sub _utf8_decode {
    my ($d) = @_;    # バイトの配列リファレンス
    my @out;
    my ($i, $n) = (0, scalar @$d);
    while ($i < $n) {
        my $b = $d->[$i];
        if ($b < 0x80) { push @out, $b; $i++; next }
        my ($need, $lo, $hi);
        if ($b >= 0xC2 && $b <= 0xDF) { ($need, $lo, $hi) = (1, 0x80, 0xBF) }
        elsif ($b == 0xE0) { ($need, $lo, $hi) = (2, 0xA0, 0xBF) }
        elsif (($b >= 0xE1 && $b <= 0xEC) || $b == 0xEE || $b == 0xEF) { ($need, $lo, $hi) = (2, 0x80, 0xBF) }
        elsif ($b == 0xED) { ($need, $lo, $hi) = (2, 0x80, 0x9F) }
        elsif ($b == 0xF0) { ($need, $lo, $hi) = (3, 0x90, 0xBF) }
        elsif ($b >= 0xF1 && $b <= 0xF3) { ($need, $lo, $hi) = (3, 0x80, 0xBF) }
        elsif ($b == 0xF4) { ($need, $lo, $hi) = (3, 0x80, 0x8F) }
        else { invalid("$i", undef, HikariKit::Encoding::ErrorCodes::BAD_UTF8) }
        invalid("$i", undef, HikariKit::Encoding::ErrorCodes::BAD_UTF8) if $i + $need >= $n;
        invalid("$i", undef, HikariKit::Encoding::ErrorCodes::BAD_UTF8) unless $d->[$i + 1] >= $lo && $d->[$i + 1] <= $hi;
        for my $k (2 .. $need) {
            invalid("$i", undef, HikariKit::Encoding::ErrorCodes::BAD_UTF8) unless $d->[$i + $k] >= 0x80 && $d->[$i + $k] <= 0xBF;
        }
        my $o;
        if ($need == 1) { $o = ($b & 0x1F) << 6 | ($d->[$i + 1] & 0x3F) }
        elsif ($need == 2) { $o = ($b & 0x0F) << 12 | ($d->[$i + 1] & 0x3F) << 6 | ($d->[$i + 2] & 0x3F) }
        else { $o = ($b & 0x07) << 18 | ($d->[$i + 1] & 0x3F) << 12 | ($d->[$i + 2] & 0x3F) << 6 | ($d->[$i + 3] & 0x3F) }
        push @out, $o;
        $i += $need + 1;
    }
    return join '', map { chr } @out;
}

sub utf8_encode {
    my ($s) = @_;
    my @out;
    for my $c (split //, $s) {
        my $o = ord $c;
        if ($o < 0x80) { push @out, $o }
        elsif ($o < 0x800) { push @out, 0xC0 | $o >> 6, 0x80 | $o & 0x3F }
        elsif ($o < 0x10000) { push @out, 0xE0 | $o >> 12, 0x80 | ($o >> 6) & 0x3F, 0x80 | $o & 0x3F }
        else { push @out, 0xF0 | $o >> 18, 0x80 | ($o >> 12) & 0x3F, 0x80 | ($o >> 6) & 0x3F, 0x80 | $o & 0x3F }
    }
    return pack 'C*', @out;
}

sub utf8_decode { return _utf8_decode(_bytes($_[0])) }

sub utf8_is_valid { my ($d) = @_; return _fails(sub { _utf8_decode(_bytes($d)) }) ? 0 : 1 }

# ================================================================ UTF-16

sub utf16_encode {
    my ($s, $endian, $bom) = @_;
    invalid(undef, 'バイト順が不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $endian == 0 || $endian == 1;
    my @units = $bom ? (0xFEFF) : ();
    for my $c (split //, $s) {
        my $o = ord $c;
        if ($o >= 0x10000) {
            $o -= 0x10000;
            push @units, 0xD800 | $o >> 10, 0xDC00 | $o & 0x3FF;
        } else {
            push @units, $o;
        }
    }
    my @out;
    for my $u (@units) { push @out, $endian == 0 ? ($u >> 8, $u & 0xFF) : ($u & 0xFF, $u >> 8) }
    return pack 'C*', @out;
}

sub utf16_decode {
    my ($data, $endian) = @_;
    invalid(undef, 'バイト順が不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $endian == 0 || $endian == 1 || $endian == 2;
    my $d = _bytes($data);
    my $start = 0;
    if ($endian == 2) {
        if (@$d >= 2 && $d->[0] == 0xFE && $d->[1] == 0xFF) { $endian = 0 }
        elsif (@$d >= 2 && $d->[0] == 0xFF && $d->[1] == 0xFE) { $endian = 1 }
        else { invalid('0', undef, HikariKit::Encoding::ErrorCodes::NO_BOM) }
        $start = 2;
    }
    my @out;
    my ($i, $n) = ($start, scalar @$d);
    my $unit = sub { return $endian == 0 ? ($d->[$_[0]] << 8 | $d->[$_[0] + 1]) : ($d->[$_[0] + 1] << 8 | $d->[$_[0]]) };
    while ($i < $n) {
        invalid("$i", undef, HikariKit::Encoding::ErrorCodes::BAD_UTF16) if $i + 1 >= $n;
        my $u = $unit->($i);
        if ($u >= 0xD800 && $u <= 0xDBFF) {
            invalid("$i", undef, HikariKit::Encoding::ErrorCodes::BAD_UTF16) if $i + 3 >= $n;
            my $v = $unit->($i + 2);
            invalid("$i", undef, HikariKit::Encoding::ErrorCodes::BAD_UTF16) unless $v >= 0xDC00 && $v <= 0xDFFF;
            push @out, 0x10000 + (($u - 0xD800) << 10) + ($v - 0xDC00);
            $i += 4;
        } elsif ($u >= 0xDC00 && $u <= 0xDFFF) {
            invalid("$i", undef, HikariKit::Encoding::ErrorCodes::BAD_UTF16);
        } else {
            push @out, $u;
            $i += 2;
        }
    }
    return join '', map { chr } @out;
}

# ================================================================ BOM

sub _bom_kind {
    my ($d) = @_;
    my $h = unpack('H*', substr($d, 0, 4));
    return ('utf8', 3) if substr($h, 0, 6) eq 'efbbbf';
    return ('utf32le', 4) if $h eq 'fffe0000';
    return ('utf32be', 4) if $h eq '0000feff';
    return ('utf16le', 2) if substr($h, 0, 4) eq 'fffe';
    return ('utf16be', 2) if substr($h, 0, 4) eq 'feff';
    return ('none', 0);
}

sub bom_detect { return (_bom_kind($_[0]))[0] }

sub bom_strip {
    my ($d) = @_;
    return substr($d, (_bom_kind($d))[1]);
}

# ================================================================ CP932

my (%CP_DEC, %CP_ENC, $CP_LOADED);

sub _cp_rank {
    my ($code) = @_;
    my $a = $code >> 8;
    return 1 if $a == 0x87;
    return 2 if $a >= 0xFA && $a <= 0xFC;
    return 3 if $a == 0xED || $a == 0xEE;
    return 0;
}

sub _cp_load {
    return if $CP_LOADED;
    require HikariKit::Encoding::Cp932Data;
    for my $line (split /\n/, $HikariKit::Encoding::Cp932Data::TEXT) {
        next if $line eq '' || substr($line, 0, 1) eq '#';
        my ($a, $b, $n) = split ' ', $line;
        my ($code, $uni) = (hex $a, hex $b);
        $CP_DEC{ $code + $_ } = $uni + $_ for 0 .. $n - 1;
    }
    # 順位の大きい・コードの大きいものから代入するので、最後に残るのは「順位が小さい・コードが小さい」もの
    for my $code (sort { _cp_rank($b) <=> _cp_rank($a) || $b <=> $a } keys %CP_DEC) {
        $CP_ENC{ $CP_DEC{$code} } = $code;
    }
    $CP_LOADED = 1;
}

# 1 文字 → バイト列（表せなければ undef）
sub cp932_encode_char {
    my ($c) = @_;
    my $o = ord $c;
    return chr($o) if $o < 0x80;
    return chr($o - 0xFF61 + 0xA1) if $o >= 0xFF61 && $o <= 0xFF9F;
    _cp_load();
    my $code = $CP_ENC{$o};
    return undef unless defined $code;
    return chr($code >> 8) . chr($code & 0xFF);
}

# CP932 のバイト数（1 か 2）。表せない文字は undef
sub cp932_char_width {
    my ($c) = @_;
    my $o = ord $c;
    return 1 if $o < 0x80 || ($o >= 0xFF61 && $o <= 0xFF9F);
    _cp_load();
    return exists $CP_ENC{$o} ? 2 : undef;
}

sub _is_lead { return ($_[0] >= 0x81 && $_[0] <= 0x9F) || ($_[0] >= 0xE0 && $_[0] <= 0xFC) }
sub _is_trail { return ($_[0] >= 0x40 && $_[0] <= 0x7E) || ($_[0] >= 0x80 && $_[0] <= 0xFC) }

# data（バイト列）の index から 1 文字読む。戻りは (文字 か undef, 使うバイト数)
sub cp932_decode_at {
    my ($data, $i) = @_;
    my $b = ord substr($data, $i, 1);
    return (chr($b), 1) if $b < 0x80;
    return (chr($b - 0xA1 + 0xFF61), 1) if $b >= 0xA1 && $b <= 0xDF;
    if (_is_lead($b)) {
        return (undef, 1) if $i + 1 >= length $data;
        my $t = ord substr($data, $i + 1, 1);
        return (undef, 1) unless _is_trail($t);
        _cp_load();
        my $u = $CP_DEC{ ($b << 8) | $t };
        return (undef, 2) unless defined $u;
        return (chr($u), 2);
    }
    return (undef, 1);
}

# (元の位置, 置き換えたあとの文字) の並び
sub _cp932_pieces {
    my ($s, $mp) = @_;
    my @out;
    my $i = 0;
    for my $c (split //, $s) {
        if (exists $mp->{$c}) { push @out, [ $i, $_ ] for split //, $mp->{$c} }
        else { push @out, [ $i, $c ] }
        $i++;
    }
    return \@out;
}

sub cp932_encode {
    my ($s, $on_error, $replace_map) = @_;
    $replace_map = '' unless defined $replace_map;
    invalid(undef, '変換できない文字の扱いが不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $on_error == 0 || $on_error == 1 || $on_error == 2 || $on_error == 3;
    my $mp = _parse_map($replace_map);
    my $out = '';
    for my $p (@{ _cp932_pieces($s, $mp) }) {
        my ($i, $c) = @$p;
        my $b = cp932_encode_char($c);
        if (!defined $b) {
            invalid("$i", undef, HikariKit::Encoding::ErrorCodes::CHAR_NOT_CONVERTIBLE) if $on_error == 0;
            if ($on_error == 1) { $b = '?' }
            elsif ($on_error == 2) { $b = cp932_encode_char("\x{3013}") }
            else { next }
        }
        $out .= $b;
    }
    return $out;
}

sub cp932_find_unconvertible {
    my ($s, $replace_map) = @_;
    $replace_map = '' unless defined $replace_map;
    my $mp = _parse_map($replace_map);
    for my $p (@{ _cp932_pieces($s, $mp) }) {
        return $p->[0] unless defined cp932_encode_char($p->[1]);
    }
    return -1;
}

sub cp932_decode {
    my ($data, $on_error) = @_;
    invalid(undef, '読めないバイトの扱いが不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $on_error == 0 || $on_error == 1 || $on_error == 2;
    my $out = '';
    my $i = 0;
    my $n = length $data;
    while ($i < $n) {
        my ($c, $len) = cp932_decode_at($data, $i);
        if (!defined $c) {
            invalid("$i", undef, HikariKit::Encoding::ErrorCodes::BAD_BYTES) if $on_error == 0;
            $out .= $FFFD if $on_error == 1;
        } else {
            $out .= $c;
        }
        $i += $len;
    }
    return $out;
}

# ================================================================ 表で変換する部品（EBCDIC と利用者の変換表で共通）
# 印は 0 往復・1 Unicode→バイトだけ・3 バイト→Unicode だけ。so・si は undef（シフトなし）か 1 バイト。

sub _put {
    my ($enc, $key, $code, $flag) = @_;
    my $old = $enc->{$key};
    if (!defined $old || ($flag == 0 && $old->[1] != 0) || ($flag == $old->[1] && $code < $old->[0])) {
        $enc->{$key} = [ $code, $flag ];
    }
}

# sentries: [ [バイト, [コードポイント...], 印], ... ]、dentries: [ [2 バイトのコード, [コードポイント...], 印], ... ]
sub _codec {
    my ($sentries, $dentries, $so, $si) = @_;
    my $c = { so => $so, si => $si, stateful => defined $so ? 1 : 0, sdec => {}, senc => {}, ddec => {}, denc => {} };
    for my $e (@$sentries) {
        my ($b, $cps, $flag) = @$e;
        my $key = join ',', @$cps;
        $c->{sdec}{$b} = $cps if ($flag == 0 || $flag == 3) && !exists $c->{sdec}{$b};
        _put($c->{senc}, $key, $b, $flag) if $flag == 0 || $flag == 1;
    }
    for my $e (@$dentries) {
        my ($code, $cps, $flag) = @$e;
        my $key = join ',', @$cps;
        $c->{ddec}{$code} = $cps if ($flag == 0 || $flag == 3) && !exists $c->{ddec}{$code};
        _put($c->{denc}, $key, $code, $flag) if $flag == 0 || $flag == 1;
    }
    my $max = 1;
    for my $k (keys %{ $c->{senc} }, keys %{ $c->{denc} }) {
        my $len = 1 + ($k =~ tr/,//);
        $max = $len if $len > $max;
    }
    $c->{maxseq} = $max;
    $c->{leads} = { map { ($_ >> 8) => 1 } keys %{ $c->{ddec} } };
    return $c;
}

# s の i から変換できる最長の並び → (長さ, 'S' か 'D', コード)。無ければ空のリスト。cps は s のコードポイントの配列
sub _find {
    my ($c, $cps, $i) = @_;
    for my $len ($c->{maxseq} >= 2 ? (2, 1) : (1)) {
        next unless $i + $len <= @$cps;
        my $key = join ',', @$cps[ $i .. $i + $len - 1 ];
        my $v = $c->{senc}{$key};
        return ($len, 'S', $v->[0]) if defined $v;
        $v = $c->{denc}{$key};
        return ($len, 'D', $v->[0]) if defined $v;
    }
    return ();
}

sub _codec_encode {
    my ($c, $s, $on_error) = @_;
    my $cps = [ map { ord } split //, $s ];
    my @out;
    my $shifted = 0;
    my $i = 0;
    while ($i < @$cps) {
        my @r = _find($c, $cps, $i);
        if (!@r) {
            invalid("$i", undef, HikariKit::Encoding::ErrorCodes::CHAR_NOT_CONVERTIBLE) if $on_error == 0;
            if ($on_error == 1) {
                if ($shifted) { push @out, $c->{si}; $shifted = 0 }
                push @out, SUBCHAR;
            }
            $i++;
            next;
        }
        my ($len, $kind, $code) = @r;
        if ($kind eq 'S') {
            if ($shifted) { push @out, $c->{si}; $shifted = 0 }
            push @out, $code;
        } else {
            if ($c->{stateful} && !$shifted) { push @out, $c->{so}; $shifted = 1 }
            push @out, $code >> 8, $code & 0xFF;
        }
        $i += $len;
    }
    push @out, $c->{si} if $shifted;
    return pack 'C*', @out;
}

sub _codec_decode {
    my ($c, $data, $on_error) = @_;
    my $d = _bytes($data);
    my $out = '';
    my $shifted = 0;
    my ($i, $n) = (0, scalar @$d);
    my $bad = sub {
        my ($pos, $len) = @_;
        invalid("$pos", undef, HikariKit::Encoding::ErrorCodes::BAD_BYTES) if $on_error == 0;
        $out .= $FFFD if $on_error == 1;
        return $len;
    };
    while ($i < $n) {
        my $b = $d->[$i];
        if ($c->{stateful}) {
            if (!$shifted && $b == $c->{so}) { $shifted = 1; $i++; next }
            if ($b == $c->{si}) { $shifted = 0; $i++; next }
        }
        if ($shifted || (!$c->{stateful} && $c->{leads}{$b} && !exists $c->{sdec}{$b})) {
            if ($i + 1 >= $n) { $i += $bad->($i, 1); next }
            my $cps = $c->{ddec}{ $b << 8 | $d->[$i + 1] };
            if (!defined $cps) { $i += $bad->($i, 2) }
            else { $out .= join '', map { chr } @$cps; $i += 2 }
            next;
        }
        my $cps = $c->{sdec}{$b};
        if (!defined $cps) { $i += $bad->($i, 1) }
        else { $out .= join '', map { chr } @$cps; $i++ }
    }
    invalid("$n", undef, HikariKit::Encoding::ErrorCodes::BAD_BYTES) if $shifted && $on_error == 0;
    return $out;
}

# ================================================================ EBCDIC の表（Ebcdic Data）

sub _parse_cps { return [ map { hex } split /\+/, $_[0] ] }

sub _build_ebcdic {
    require HikariKit::Encoding::EbcdicData;
    my (%sb, %db, %cc);
    my ($kind, $num);
    my %delta_seen;
    for my $line (split /\n/, $HikariKit::Encoding::EbcdicData::TEXT) {
        next if $line eq '' || substr($line, 0, 1) eq '#';
        if (substr($line, 0, 1) eq '[') {
            my $close = index($line, ']');
            my @head = split ' ', substr($line, 1, $close - 1);
            ($kind, $num) = ($head[0], 0 + $head[1]);
            my @rest = split ' ', substr($line, $close + 1);
            if ($kind eq 'sbcs') { $sb{$num} = [] }
            elsif ($kind eq 'dbcs') {
                if ($num == 930) { $db{930} = {} }
                else {
                    $db{1390} = { map { $_ => [ @{ $db{930}{$_} } ] } keys %{ $db{930} } };
                    %delta_seen = ();
                }
            } else {
                $cc{$num} = { map { split /=/, $_, 2 } @rest };
            }
            next;
        }
        if ($kind eq 'sbcs') {
            my ($a, $b, $f) = split ' ', $line;
            push @{ $sb{$num} }, [ hex $a, _parse_cps($b), 0 + $f ];
            next;
        }
        my $m = $db{$num};
        if (substr($line, 0, 1) eq '-') {
            delete $m->{ hex substr($line, 1) };
            next;
        }
        my ($a, $b, $n, $f) = split ' ', $line;
        my ($code, $cps) = (hex $a, _parse_cps($b));
        ($n, $f) = (0 + $n, 0 + $f);
        for my $k (0 .. $n - 1) {
            my $c = $code + $k;
            if ($num == 1390 && !$delta_seen{$c}) {
                $delta_seen{$c} = 1;
                $m->{$c} = [];
            }
            push @{ $m->{$c} }, [ [ map { $_ + $k } @$cps ], $f ];
        }
    }
    return (\%sb, \%db, \%cc);
}

my @EB;
my %CODECS;
my %CCSIDS = map { $_ => 1 } (37, 290, 930, 939, 1390, 1399);

sub ebcdic_codec {
    my ($ccsid) = @_;
    invalid(undef, 'CCSID が不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $CCSIDS{$ccsid};
    my $c = $CODECS{$ccsid};
    if (!defined $c) {
        @EB = _build_ebcdic() unless @EB;
        my ($sb, $db, $cc) = @EB;
        my $spec = $cc->{$ccsid};
        my $dn = $spec->{dbcs};
        my @dent;
        if ($dn ne '-') {
            for my $code (keys %{ $db->{ 0 + $dn } }) {
                for my $e (@{ $db->{ 0 + $dn }{$code} }) { push @dent, [ $code, $e->[0], $e->[1] ] }
            }
        }
        $c = _codec($sb->{ $spec->{sbcs} }, \@dent, $dn ne '-' ? 0x0E : undef, $dn ne '-' ? 0x0F : undef);
        $CODECS{$ccsid} = $c;
    }
    return $c;
}

sub ebcdic_encode {
    my ($s, $ccsid, $on_error) = @_;
    my $c = ebcdic_codec($ccsid);
    invalid(undef, '変換できない文字の扱いが不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $on_error == 0 || $on_error == 1 || $on_error == 2;
    return _codec_encode($c, $s, $on_error);
}

sub ebcdic_decode {
    my ($data, $ccsid, $on_error) = @_;
    my $c = ebcdic_codec($ccsid);
    invalid(undef, '読めないバイトの扱いが不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $on_error == 0 || $on_error == 1 || $on_error == 2;
    return _codec_decode($c, $data, $on_error);
}

sub ebcdic_find_unconvertible {
    my ($s, $ccsid) = @_;
    my $c = ebcdic_codec($ccsid);
    my $cps = [ map { ord } split //, $s ];
    my $i = 0;
    while ($i < @$cps) {
        my @r = _find($c, $cps, $i);
        return $i unless @r;
        $i += $r[0];
    }
    return -1;
}

sub ebcdic_is_valid {
    my ($data, $ccsid) = @_;
    my $c = ebcdic_codec($ccsid);
    return _fails(sub { _codec_decode($c, $data, 0) }) ? 0 : 1;
}

# ================================================================ 利用者の表

sub _hexn { my ($tok, $n) = @_; return undef if length($tok) != $n || !_hexok($tok); return hex $tok }

my %CUSTOM_CACHE;

sub _parse_custom_cached {
    my ($table) = @_;
    my $c = $CUSTOM_CACHE{$table};
    if (!defined $c) {
        $c = _parse_custom($table);
        %CUSTOM_CACHE = () if keys(%CUSTOM_CACHE) > 16;
        $CUSTOM_CACHE{$table} = $c;
    }
    return $c;
}

sub _parse_custom {
    my ($table) = @_;
    my @items = $table ne '' ? split(/;/, $table, -1) : ();
    range_error('変換表の項目が多すぎます', HikariKit::Encoding::ErrorCodes::TABLE_TOO_LARGE) if @items > MAX_TABLE;
    my ($so, $si);
    my (@sent, @dent, %seen_s, %seen_d);
    my $n = 0;
    for my $item (@items) {
        $n++;
        my $where = "table:$n";
        my $pre = substr($item, 0, 3);
        if ($pre eq 'so=' || $pre eq 'si=') {
            my $v = _hexn(substr($item, 3), 2);
            invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_CONVERSION_TABLE) unless defined $v;
            if (substr($item, 0, 2) eq 'so') { invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_CONVERSION_TABLE) if defined $so; $so = $v }
            else { invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_CONVERSION_TABLE) if defined $si; $si = $v }
            next;
        }
        invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_CONVERSION_TABLE) if length($item) < 3 || substr($item, 1, 1) ne ':' || index('sd', substr($item, 0, 1)) < 0 || index($item, '=') < 0;
        my $kind = substr($item, 0, 1);
        my $rest = substr($item, 2);
        my $eq = index($rest, '=');
        my ($left, $right) = (substr($rest, 0, $eq), substr($rest, $eq + 1));
        my $flag = 0;
        my $bar = index($right, '|');
        if ($bar >= 0) {
            my $fl = substr($right, $bar + 1);
            $right = substr($right, 0, $bar);
            invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_CONVERSION_TABLE) unless $fl eq '0' || $fl eq '1' || $fl eq '3';
            $flag = 0 + $fl;
        }
        my $code = _hexn($left, $kind eq 's' ? 2 : 4);
        invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_CONVERSION_TABLE) if !defined $code || substr($right, 0, 2) ne 'U+';
        my @cps;
        my $hexes = substr($right, 2);
        for my $h ($hexes eq '' ? ('') : split(/\+/, $hexes, -1)) {
            my $v = (length($h) >= 4 && length($h) <= 6) ? _hexn($h, length $h) : undef;
            invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_CONVERSION_TABLE) if !defined $v || $v > 0x10FFFF || ($v >= 0xD800 && $v <= 0xDFFF);
            push @cps, $v;
        }
        invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_CONVERSION_TABLE) if @cps > 2;
        my $seen = $kind eq 's' ? \%seen_s : \%seen_d;
        if ($flag == 0 || $flag == 3) {
            invalid($where, undef, HikariKit::Encoding::ErrorCodes::BAD_CONVERSION_TABLE) if $seen->{$code};
            $seen->{$code} = 1;
        }
        push @{ $kind eq 's' ? \@sent : \@dent }, [ $code, \@cps, $flag ];
    }
    invalid('table:so', undef, HikariKit::Encoding::ErrorCodes::BAD_CONVERSION_TABLE) if (defined $so) != (defined $si) || (defined $so && $so == $si);
    my %sbytes = map { $_->[0] => 1 } @sent;
    invalid('table:so', undef, HikariKit::Encoding::ErrorCodes::BAD_CONVERSION_TABLE) if defined $so && ($sbytes{$so} || $sbytes{$si});
    if (!defined $so) {
        for my $e (@dent) { invalid('table:lead', undef, HikariKit::Encoding::ErrorCodes::BAD_CONVERSION_TABLE) if $sbytes{ $e->[0] >> 8 } }
    }
    return _codec(\@sent, \@dent, $so, $si);
}

sub custom_check_table {
    my ($table) = @_;
    _parse_custom_cached($table);
    my $cnt = 0;
    for my $it ($table ne '' ? split(/;/, $table, -1) : ()) {
        my $p = substr($it, 0, 3);
        $cnt++ unless $p eq 'so=' || $p eq 'si=';
    }
    return $cnt;
}

sub custom_encode {
    my ($s, $table, $on_error) = @_;
    my $c = _parse_custom_cached($table);
    invalid(undef, '変換できない文字の扱いが不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $on_error == 0 || $on_error == 1 || $on_error == 2;
    return _codec_encode($c, $s, $on_error);
}

sub custom_decode {
    my ($data, $table, $on_error) = @_;
    my $c = _parse_custom_cached($table);
    invalid(undef, '読めないバイトの扱いが不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $on_error == 0 || $on_error == 1 || $on_error == 2;
    return _codec_decode($c, $data, $on_error);
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Encoding',
    convert_apply_replace_table => [HikariKit::Encoding::ErrorCodes::LOOK_CONVERT_APPLY_REPLACE_TABLE, HikariKit::Encoding::ErrorCodes::LOOK_CONVERT_APPLY_REPLACE_TABLE_T],
    cp932_decode => [HikariKit::Encoding::ErrorCodes::LOOK_CP932_DECODE, HikariKit::Encoding::ErrorCodes::LOOK_CP932_DECODE_T],
    cp932_encode => [HikariKit::Encoding::ErrorCodes::LOOK_CP932_ENCODE, HikariKit::Encoding::ErrorCodes::LOOK_CP932_ENCODE_T],
    cp932_find_unconvertible => [HikariKit::Encoding::ErrorCodes::LOOK_CP932_FIND_UNCONVERTIBLE, HikariKit::Encoding::ErrorCodes::LOOK_CP932_FIND_UNCONVERTIBLE_T],
    custom_check_table => [HikariKit::Encoding::ErrorCodes::LOOK_CUSTOM_CHECK_TABLE, HikariKit::Encoding::ErrorCodes::LOOK_CUSTOM_CHECK_TABLE_T],
    custom_decode => [HikariKit::Encoding::ErrorCodes::LOOK_CUSTOM_DECODE, HikariKit::Encoding::ErrorCodes::LOOK_CUSTOM_DECODE_T],
    custom_encode => [HikariKit::Encoding::ErrorCodes::LOOK_CUSTOM_ENCODE, HikariKit::Encoding::ErrorCodes::LOOK_CUSTOM_ENCODE_T],
    ebcdic_decode => [HikariKit::Encoding::ErrorCodes::LOOK_EBCDIC_DECODE, HikariKit::Encoding::ErrorCodes::LOOK_EBCDIC_DECODE_T],
    ebcdic_encode => [HikariKit::Encoding::ErrorCodes::LOOK_EBCDIC_ENCODE, HikariKit::Encoding::ErrorCodes::LOOK_EBCDIC_ENCODE_T],
    ebcdic_find_unconvertible => [HikariKit::Encoding::ErrorCodes::LOOK_EBCDIC_FIND_UNCONVERTIBLE, HikariKit::Encoding::ErrorCodes::LOOK_EBCDIC_FIND_UNCONVERTIBLE_T],
    ebcdic_is_valid => [HikariKit::Encoding::ErrorCodes::LOOK_EBCDIC_IS_VALID, HikariKit::Encoding::ErrorCodes::LOOK_EBCDIC_IS_VALID_T],
    utf16_decode => [HikariKit::Encoding::ErrorCodes::LOOK_UTF16_DECODE, HikariKit::Encoding::ErrorCodes::LOOK_UTF16_DECODE_T],
    utf16_encode => [HikariKit::Encoding::ErrorCodes::LOOK_UTF16_ENCODE, HikariKit::Encoding::ErrorCodes::LOOK_UTF16_ENCODE_T],
    utf8_decode => [HikariKit::Encoding::ErrorCodes::LOOK_UTF8_DECODE, HikariKit::Encoding::ErrorCodes::LOOK_UTF8_DECODE_T],
);

1;
