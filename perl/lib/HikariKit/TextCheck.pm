package HikariKit::TextCheck;
# 文字の検査・文字の整え（拡充）。既存の HikariKit::Text とは別のモジュール。Python 版 hikarikit/text_check の Perl 版（docs/text-check.md）。
# 文字の位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）。言語の文字クラス・地域設定・浮動小数点は使わない。
# 依存: HikariKit::Encoding（CP932 の表。検査の 3 関数だけ）。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::TextCheck::ErrorCodes;
use utf8;

use HikariKit::Bizcore qw(invalid);
use HikariKit::Encoding ();

use constant { SPACE_FULL => 0x3000, SPACE_HALF => 0x20 };
my $BOM_CHAR = "\x{FEFF}";

my %WS_SPACES = map { $_ => 1 } (0x20, 0x3000, 0xA0, 0x09);
my %WS_ALL = map { $_ => 1 } (0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0x2000 .. 0x200A);
my %INVISIBLE = map { $_ => 1 } (0xAD, 0x061C, 0x180E, 0xFEFF, 0x200B .. 0x200F, 0x202A .. 0x202E, 0x2060 .. 0x2064, 0x2066 .. 0x206F);

sub _zkana { return (($_[0] >= 0x30A1 && $_[0] <= 0x30FA) || ($_[0] >= 0x30FC && $_[0] <= 0x30FE)) ? 1 : 0 }
sub _hkana { return ($_[0] >= 0xFF66 && $_[0] <= 0xFF9F) ? 1 : 0 }
sub _hira { return (($_[0] >= 0x3041 && $_[0] <= 0x3096) || $_[0] == 0x309D || $_[0] == 0x309E || $_[0] == 0x30FC) ? 1 : 0 }

sub _flags_ok { invalid(undef, 'flags が不正です', HikariKit::TextCheck::ErrorCodes::BAD_FLAGS) if $_[0] < 0 || $_[0] > $_[1] }

sub _ords { return map { ord } split //, $_[0] }

sub _alnum_ch {
    my ($o, $width, $letters) = @_;
    my $half = ($o >= 0x30 && $o <= 0x39) || ($letters && (($o >= 0x41 && $o <= 0x5A) || ($o >= 0x61 && $o <= 0x7A)));
    my $full = ($o >= 0xFF10 && $o <= 0xFF19) || ($letters && (($o >= 0xFF21 && $o <= 0xFF3A) || ($o >= 0xFF41 && $o <= 0xFF5A)));
    return $half ? 1 : 0 if $width == 0;
    return $full ? 1 : 0 if $width == 1;
    return ($half || $full) ? 1 : 0;
}

# CP932 の 2 バイトのコード（無い・1 バイト文字は undef）
sub _code {
    my ($c) = @_;
    my $b = HikariKit::Encoding::cp932_encode_char($c);
    return undef if !defined $b || length($b) != 2;
    return (ord(substr($b, 0, 1)) << 8) | ord(substr($b, 1, 1));
}

sub _level {
    my ($c) = @_;
    my $o = ord $c;
    return 0 if $o < 0x80 || ($o >= 0xFF61 && $o <= 0xFF9F);
    my $code = _code($c);
    return -1 unless defined $code;
    my ($lead, $trail) = ($code >> 8, $code & 0xFF);
    my $row = ($lead - ($lead <= 0x9F ? 0x81 : 0xC1)) * 2 + 1 + ($trail >= 0x9F ? 1 : 0);
    return 1 if $row >= 1 && $row <= 8;
    return 2 if $row >= 16 && $row <= 47;
    return 3 if $row >= 48 && $row <= 84;
    return 4;
}

sub _is_ctl {
    my ($o, $flags) = @_;
    return 1 if $flags & 1 && ((($o >= 0 && $o <= 0x1F) && $o != 9 && $o != 10 && $o != 13) || $o == 0x7F || ($o >= 0x80 && $o <= 0x9F));
    return 1 if $flags & 2 && ($o == 9 || $o == 10 || $o == 13);
    return 1 if $flags & 4 && $INVISIBLE{$o};
    return 1 if $flags & 8 && (($o >= 0xE000 && $o <= 0xF8FF) || ($o >= 0xF0000 && $o <= 0xFFFFD) || ($o >= 0x100000 && $o <= 0x10FFFD));
    return 0;
}

sub _postal_digits {
    my ($s, $style) = @_;
    invalid(undef, '形の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $style == 0 || $style == 1 || $style == 2;
    my $d;
    if (length($s) == 8 && substr($s, 3, 1) eq '-' && ($style == 0 || $style == 2)) { $d = substr($s, 0, 3) . substr($s, 4) }
    elsif (length($s) == 7 && ($style == 1 || $style == 2)) { $d = $s }
    else { return undef }
    return $d =~ /\A[0-9]+\z/ ? $d : undef;
}

my %ATEXT = map { $_ => 1 } split //, q{ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+-/=?^_`{|}~};
my %LABEL = map { $_ => 1 } split //, 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-';

sub kind_is_zenkaku_kana {
    my ($s, $flags) = @_;
    _flags_ok($flags, 3);
    return 0 if $s eq '';
    for my $o (_ords($s)) {
        next if _zkana($o);
        next if $flags & 1 && ($o == SPACE_FULL || $o == SPACE_HALF);
        next if $flags & 2 && $o == 0x30FB;
        return 0;
    }
    return 1;
}

sub kind_is_hankaku_kana {
    my ($s, $flags) = @_;
    _flags_ok($flags, 7);
    return 0 if $s eq '';
    for my $o (_ords($s)) {
        next if _hkana($o);
        next if $flags & 1 && $o == SPACE_HALF;
        next if $flags & 2 && $o == 0xFF65;
        next if $flags & 4 && $o >= 0xFF61 && $o <= 0xFF64;
        return 0;
    }
    return 1;
}

sub kind_is_hiragana {
    my ($s, $flags) = @_;
    _flags_ok($flags, 3);
    return 0 if $s eq '';
    for my $o (_ords($s)) {
        next if _hira($o);
        next if $flags & 1 && ($o == SPACE_FULL || $o == SPACE_HALF);
        next if $flags & 2 && $o == 0x30FB;
        return 0;
    }
    return 1;
}

sub kind_is_alnum {
    my ($s, $width) = @_;
    invalid(undef, '幅の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $width == 0 || $width == 1 || $width == 2;
    return 0 if $s eq '';
    for my $o (_ords($s)) { return 0 unless _alnum_ch($o, $width, 1) }
    return 1;
}

sub kind_is_digits {
    my ($s, $width) = @_;
    invalid(undef, '幅の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $width == 0 || $width == 1 || $width == 2;
    return 0 if $s eq '';
    for my $o (_ords($s)) { return 0 unless _alnum_ch($o, $width, 0) }
    return 1;
}

sub kind_find_platform_dependent {
    my ($s) = @_;
    my $i = 0;
    for my $c (split //, $s) {
        my $code = _code($c);
        if (defined $code) {
            my $lead = $code >> 8;
            return $i if $lead == 0x87 || $lead == 0xFA || $lead == 0xFB || $lead == 0xFC;
        }
        $i++;
    }
    return -1;
}

sub kind_jis_level {
    my ($ch) = @_;
    invalid(undef, '1 文字ではありません', HikariKit::TextCheck::ErrorCodes::NOT_ONE_CHAR) if length($ch) != 1;
    return _level($ch);
}

sub kind_is_jis_x0208 {
    my ($s, $max_level, $single_byte) = @_;
    invalid(undef, '水準が不正です', HikariKit::TextCheck::ErrorCodes::BAD_LEVEL) unless $max_level == 1 || $max_level == 2;
    return 0 if $s eq '';
    for my $c (split //, $s) {
        my $lv = _level($c);
        if ($lv == 0) { return 0 unless $single_byte }
        elsif ($lv == 1 || $lv == 2) { }
        elsif ($lv == 3) { return 0 if $max_level < 2 }
        else { return 0 }
    }
    return 1;
}

sub kind_find_nonbmp {
    my ($s) = @_;
    my $i = 0;
    for my $o (_ords($s)) { return $i if $o >= 0x10000; $i++ }
    return -1;
}

sub kind_count_nonbmp {
    my $n = 0;
    for my $o (_ords($_[0])) { $n++ if $o >= 0x10000 }
    return $n;
}

sub kind_find_control {
    my ($s, $flags) = @_;
    _flags_ok($flags, 15);
    my $i = 0;
    for my $o (_ords($s)) { return $i if _is_ctl($o, $flags); $i++ }
    return -1;
}

sub kind_is_postal_code { return defined _postal_digits($_[0], $_[1]) ? 1 : 0 }

sub kind_format_postal_code {
    my ($s, $hyphen) = @_;
    my $d = _postal_digits($s, 2);
    invalid(undef, '郵便番号の形ではありません', HikariKit::TextCheck::ErrorCodes::BAD_POSTAL_FORMAT) unless defined $d;
    return $hyphen ? substr($d, 0, 3) . '-' . substr($d, 3) : $d;
}

sub kind_is_email {
    my ($s, $legacy) = @_;
    return 0 if ($s =~ tr/@//) != 1 || length($s) > 254;
    my ($local, $domain) = split /@/, $s, -1;
    return 0 if length($local) < 1 || length($local) > 64 || length($domain) < 1 || length($domain) > 253;
    for my $c (split //, $local) { return 0 if $c ne '.' && !$ATEXT{$c} }
    if (!$legacy && (substr($local, 0, 1) eq '.' || substr($local, -1) eq '.' || index($local, '..') >= 0)) { return 0 }
    my @labels = split /\./, $domain, -1;
    return 0 if @labels < 2;
    for my $lb (@labels) {
        return 0 if length($lb) < 1 || length($lb) > 63 || substr($lb, 0, 1) eq '-' || substr($lb, -1) eq '-';
        for my $c (split //, $lb) { return 0 unless $LABEL{$c} }
    }
    return $labels[-1] =~ /\A[0-9]+\z/ ? 0 : 1;
}

sub kind_is_kana_name {
    my ($s, $kind, $sep) = @_;
    invalid(undef, '種類・区切りの番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) if !($kind == 0 || $kind == 1 || $kind == 2) || !($sep == 0 || $sep == 1 || $sep == 2);
    my $ok = (\&_zkana, \&_hkana, \&_hira)[$kind];
    my $part = sub {
        my ($p) = @_;
        return 0 if $p eq '';
        for my $o (_ords($p)) { return 0 unless $ok->($o) }
        return 1;
    };
    my @spaces;
    my $i = 0;
    for my $o (_ords($s)) { push @spaces, $i if $o == SPACE_HALF || $o == SPACE_FULL; $i++ }
    if (!@spaces) { return ($sep == 1 || $sep == 2) && $part->($s) ? 1 : 0 }
    return 0 if @spaces != 1 || $sep == 1;
    my $k = $spaces[0];
    return ($part->(substr($s, 0, $k)) && $part->(substr($s, $k + 1))) ? 1 : 0;
}

# ---- 文字の整え

sub _ws {
    my ($scope) = @_;
    return \%WS_SPACES if $scope == 0;
    return \%WS_ALL if $scope == 1;
    invalid(undef, '空白の範囲の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM);
}

sub clean_trim {
    my ($s, $scope, $mode) = @_;
    my $ws = _ws($scope);
    invalid(undef, '取り除く側の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $mode == 0 || $mode == 1 || $mode == 2;
    my @c = split //, $s;
    my ($a, $b) = (0, scalar @c);
    if ($mode == 0 || $mode == 1) { $a++ while $a < $b && $ws->{ ord $c[$a] } }
    if ($mode == 0 || $mode == 2) { $b-- while $b > $a && $ws->{ ord $c[$b - 1] } }
    return join '', @c[ $a .. $b - 1 ];
}

sub clean_squeeze_spaces {
    my ($s, $scope, $keep) = @_;
    my $ws = _ws($scope);
    invalid(undef, '残し方の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $keep == 0 || $keep == 1;
    my @c = split //, $s;
    my $out = '';
    my $i = 0;
    while ($i < @c) {
        if ($ws->{ ord $c[$i] }) {
            my $j = $i;
            $j++ while $j < @c && $ws->{ ord $c[$j] };
            $out .= $keep == 0 ? ' ' : $c[$i];
            $i = $j;
        } else {
            $out .= $c[$i];
            $i++;
        }
    }
    return $out;
}

sub clean_normalize_newline {
    my ($s, $style) = @_;
    invalid(undef, '改行の番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless $style == 0 || $style == 1 || $style == 2;
    my $nl = ("\r\n", "\n", "\r")[$style];
    my @c = split //, $s;
    my $out = '';
    my $i = 0;
    while ($i < @c) {
        my $c = $c[$i];
        if ($c eq "\r") {
            $out .= $nl;
            $i += ($i + 1 < @c && $c[$i + 1] eq "\n") ? 2 : 1;
        } elsif ($c eq "\n") {
            $out .= $nl;
            $i++;
        } else {
            $out .= $c;
            $i++;
        }
    }
    return $out;
}

sub clean_has_bom { return substr($_[0], 0, 1) eq $BOM_CHAR ? 1 : 0 }
sub clean_strip_bom { return substr($_[0], 0, 1) eq $BOM_CHAR ? substr($_[0], 1) : $_[0] }
sub clean_add_bom { return substr($_[0], 0, 1) eq $BOM_CHAR ? $_[0] : $BOM_CHAR . $_[0] }

sub clean_remove_control {
    my ($s, $flags) = @_;
    _flags_ok($flags, 15);
    return join '', grep { !_is_ctl(ord $_, $flags) } split //, $s;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::TextCheck',
    clean_normalize_newline => [HikariKit::TextCheck::ErrorCodes::LOOK_CLEAN_NORMALIZE_NEWLINE, HikariKit::TextCheck::ErrorCodes::LOOK_CLEAN_NORMALIZE_NEWLINE_T],
    clean_remove_control => [HikariKit::TextCheck::ErrorCodes::LOOK_CLEAN_REMOVE_CONTROL, HikariKit::TextCheck::ErrorCodes::LOOK_CLEAN_REMOVE_CONTROL_T],
    clean_squeeze_spaces => [HikariKit::TextCheck::ErrorCodes::LOOK_CLEAN_SQUEEZE_SPACES, HikariKit::TextCheck::ErrorCodes::LOOK_CLEAN_SQUEEZE_SPACES_T],
    clean_trim => [HikariKit::TextCheck::ErrorCodes::LOOK_CLEAN_TRIM, HikariKit::TextCheck::ErrorCodes::LOOK_CLEAN_TRIM_T],
    kind_find_control => [HikariKit::TextCheck::ErrorCodes::LOOK_KIND_FIND_CONTROL, HikariKit::TextCheck::ErrorCodes::LOOK_KIND_FIND_CONTROL_T],
    kind_format_postal_code => [HikariKit::TextCheck::ErrorCodes::LOOK_KIND_FORMAT_POSTAL_CODE, HikariKit::TextCheck::ErrorCodes::LOOK_KIND_FORMAT_POSTAL_CODE_T],
    kind_is_alnum => [HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_ALNUM, HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_ALNUM_T],
    kind_is_digits => [HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_DIGITS, HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_DIGITS_T],
    kind_is_hankaku_kana => [HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_HANKAKU_KANA, HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_HANKAKU_KANA_T],
    kind_is_hiragana => [HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_HIRAGANA, HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_HIRAGANA_T],
    kind_is_jis_x0208 => [HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_JIS_X0208, HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_JIS_X0208_T],
    kind_is_kana_name => [HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_KANA_NAME, HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_KANA_NAME_T],
    kind_is_postal_code => [HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_POSTAL_CODE, HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_POSTAL_CODE_T],
    kind_is_zenkaku_kana => [HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_ZENKAKU_KANA, HikariKit::TextCheck::ErrorCodes::LOOK_KIND_IS_ZENKAKU_KANA_T],
    kind_jis_level => [HikariKit::TextCheck::ErrorCodes::LOOK_KIND_JIS_LEVEL, HikariKit::TextCheck::ErrorCodes::LOOK_KIND_JIS_LEVEL_T],
);

1;
