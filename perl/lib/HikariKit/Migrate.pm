package HikariKit::Migrate;
# データ移行・変換モジュール（拡充）: 項目の値の変換（空・真偽・数のゆれ・桁数・文字数）と、定義の表による一括変換。
# Python 版 hikarikit/migrate の Perl 版（説明書_データ移行モジュール.md）。codemap・reconcile_totals・delta・validate が使う内部の部品（_core）も
# このファイルに置く（EXPORT_OK）。依存: HikariKit::Bizcore・DatesText（日付の読み書き）・既存の Text・Nayose・Number・Dates。
# 数は「整数 ＋ 小数点以下の桁数」の組で持ち、途中の値は 64 ビットを超えるので Bizcore の imul・iadd・round_div（BigInt）を通す。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Migrate::ErrorCodes;
use utf8;
use Exporter 'import';
use Scalar::Util ();

use HikariKit::Bizcore qw(invalid parse_error range_error shape_error round_div parse_spec spec_int fullwidth_ascii_to_half
    imul iadd pow10 divmod norm big);
use HikariKit::DatesText ();

our @EXPORT_OK = qw(MAX_ROWS MAX_COLS MAX_LEN MAX_DIGITS MAX_SCALE_SUM MAX_LIST WS
    code_of at try_hk fold_width parse_opts opt_int opt_cols isdig strip ascii_lower fold_key parse_cols check_table cell width
    need_col read_number fmt_dec rescale ndigits dec_cmp is_blank parse_bool char_len text_length surrogate_free sum_scaled
    data_rows split_c str_of);

use constant {
    MAX_ROWS => 2000000, MAX_COLS => 1000, MAX_LEN => 1000000, MAX_DIGITS => 38, MAX_SCALE_SUM => 9, MAX_LIST => 1000000,
    I63 => 9223372036854775807,
};
use constant WS => " \t\r\n\x{3000}";

# ---- エラーの補助

# コードを実行して (1, 結果) か、HikariKit::Error なら (0, エラー) を返す（ほかの例外は投げ直す）
sub try_hk {
    my ($code) = @_;
    my @r = eval { $code->() };
    return (1, @r) unless $@;
    my $e = $@;
    die $e unless Scalar::Util::blessed($e) && $e->isa('HikariKit::Error');
    return (0, $e);
}

sub code_of {
    my ($e) = @_;
    my $w = $e->where;
    return '!' . $e->kind . (defined $w ? '@' . $w : '');
}

# 表の where 番目（行:列）で起きたエラー e を、場所つきのエラーにする（RANGE は場所なし・PARSE は INVALID）
sub at {
    my ($e, $where) = @_;
    my $kind = $e->kind;
    my $code = $e->error_code;
    HikariKit::Error->throw(kind => 'RANGE', message => '', error_code => $code) if $kind eq 'RANGE';
    if ($kind eq 'PARSE') {
        # 種類が INVALID に変わるので、元の番号（PARSE の番号）は引き継げない（番号の種類は 1 つ）
        $kind = 'INVALID';
        $code = HikariKit::Migrate::ErrorCodes::CELL_UNREADABLE;
    }
    HikariKit::Error->throw(kind => $kind, message => '', where => $where, error_code => $code);
}

# 既存のモジュール（text・nayose・number）の例外は INVALID（場所・位置は付けない）にする
sub lib_call {
    my ($code) = @_;
    my ($ok, @r) = try_hk($code);
    invalid(undef, undef, $r[0]->error_code) unless $ok;
    return wantarray ? @r : $r[0];
}

sub fold_width { return fullwidth_ascii_to_half($_[0]) }

sub parse_opts { my ($spec, $allowed, $required) = @_; return parse_spec($spec, $allowed, $required) }
sub opt_int { my ($o, $name, $lo, $hi, $default) = @_; return spec_int($o, $name, $lo, $hi, [$default]) }

sub isdig { return (defined $_[0] && $_[0] =~ /\A[0-9]+\z/) ? 1 : 0 }

sub split_c { my ($s, $sep) = @_; return $s eq '' ? ('') : split(/\Q$sep\E/, $s, -1) }

sub _in_ws { return index(WS, $_[0]) >= 0 }

sub strip {
    my ($s) = @_;
    my ($a, $b) = (0, length $s);
    $a++ while $a < $b && _in_ws(substr($s, $a, 1));
    $b-- while $b > $a && _in_ws(substr($s, $b - 1, 1));
    return substr($s, $a, $b - $a);
}

sub ascii_lower { my ($s) = @_; $s =~ tr/A-Z/a-z/; return $s }

sub fold_key {
    my ($s, $flags) = @_;
    $s = fold_width($s) if $flags & 2;
    $s = strip($s) if $flags & 1;
    $s = ascii_lower($s) if $flags & 4;
    return $s;
}

sub parse_cols {
    my ($v, $where, $maxn) = @_;
    $maxn = 100 unless defined $maxn;
    my @parts = split_c($v, ',');
    invalid($where, undef, HikariKit::Migrate::ErrorCodes::BAD_COLUMN_LIST) if @parts > $maxn;
    my (@out, %seen);
    for my $p (@parts) {
        invalid($where, undef, HikariKit::Migrate::ErrorCodes::BAD_COLUMN_LIST) if !isdig($p) || length($p) > 4 || substr($p, 0, 1) eq '0';
        my $n = 0 + $p;
        invalid($where, undef, HikariKit::Migrate::ErrorCodes::BAD_COLUMN_LIST) if $n < 1 || $n > MAX_COLS || $seen{$n};
        $seen{$n} = 1;
        push @out, $n;
    }
    return \@out;
}

sub opt_cols {
    my ($o, $name, $maxn) = @_;
    return undef unless exists $o->{$name};
    return parse_cols($o->{$name}, $name, $maxn);
}

sub check_table { range_error(undef, HikariKit::Migrate::ErrorCodes::TOO_MANY_ROWS) if @{ $_[0] } > MAX_ROWS }

sub cell { my ($row, $c) = @_; return $c <= @$row ? $row->[ $c - 1 ] : '' }

sub width { my $m = 0; for my $r (@{ $_[0] }) { $m = @$r if @$r > $m } return $m }

sub need_col {
    my ($c) = @_;
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_COLUMN_NUMBER) if $c < 1;
    range_error(undef, HikariKit::Migrate::ErrorCodes::COLUMN_TOO_LARGE) if $c > MAX_COLS;
    return $c;
}

# [[行番号, 行], ...]（header ならば 1 行目を除く）
sub data_rows {
    my ($table, $header) = @_;
    check_table($table);
    my @out;
    for my $i (1 .. @$table) {
        next if $header && $i == 1;
        push @out, [ $i, $table->[ $i - 1 ] ];
    }
    return \@out;
}

# ---- 10 進数（[整数, 小数点以下の桁数]）

# 数字の文字列（先頭の 0 は消す）→ 整数（18 桁を超えれば BigInt）
sub _int_of {
    my ($d) = @_;
    $d =~ s/\A0+//;
    return 0 if $d eq '';
    return length($d) <= 18 ? 0 + $d : norm(Math::BigInt->new($d));
}

sub read_number {
    my ($text, $mode) = @_;
    $mode = 0 unless defined $mode;
    my $s = fold_width($text);
    $s =~ s/\x{FF0D}/-/g;
    $s =~ s/\x{2212}/-/g;
    $s =~ s/\x{FFE5}/\x{A5}/g;
    $s =~ s/\x{FF0C}/,/g;
    $s = strip($s);
    my $neg = 0;
    if (length($s) >= 2 && substr($s, 0, 1) eq '(' && substr($s, -1) eq ')') {
        $neg++;
        $s = strip(substr($s, 1, length($s) - 2));
    }
    my $c0 = substr($s, 0, 1);
    if ($c0 eq "\x{25B3}" || $c0 eq "\x{25B2}") { $neg++; $s = strip(substr($s, 1)) }
    $c0 = substr($s, 0, 1);
    if ($c0 eq '+' || $c0 eq '-') { $neg++ if $c0 eq '-'; $s = strip(substr($s, 1)) }
    if (substr($s, 0, 1) eq "\x{A5}") {
        $s = strip(substr($s, 1));
        $c0 = substr($s, 0, 1);
        if ($c0 eq '+' || $c0 eq '-') { $neg++ if $c0 eq '-'; $s = strip(substr($s, 1)) }
    }
    $s = strip(substr($s, 0, length($s) - 1)) if substr($s, -1) eq '円';
    if (substr($s, -1) eq '-') { $neg++; $s = strip(substr($s, 0, length($s) - 1)) }
    parse_error(undef, undef, HikariKit::Migrate::ErrorCodes::NUMBER_UNREADABLE) if $neg > 1 || $s eq '';
    my ($ip, $fp);
    my $dot = index($s, '.');
    if ($dot >= 0) {
        ($ip, $fp) = (substr($s, 0, $dot), substr($s, $dot + 1));
        parse_error(undef, undef, HikariKit::Migrate::ErrorCodes::NUMBER_UNREADABLE) unless isdig($fp);
    } else {
        ($ip, $fp) = ($s, '');
    }
    if (index($ip, ',') >= 0) {
        my @g = split /,/, $ip, -1;
        parse_error(undef, undef, HikariKit::Migrate::ErrorCodes::NUMBER_UNREADABLE) unless length($g[0]) >= 1 && length($g[0]) <= 3;
        for my $x (@g[ 1 .. $#g ]) { parse_error(undef, undef, HikariKit::Migrate::ErrorCodes::NUMBER_UNREADABLE) if length($x) != 3 }
        for my $x (@g) { parse_error(undef, undef, HikariKit::Migrate::ErrorCodes::NUMBER_UNREADABLE) unless isdig($x) }
        $ip = join '', @g;
    }
    parse_error(undef, undef, HikariKit::Migrate::ErrorCodes::NUMBER_UNREADABLE) unless isdig($ip);
    $ip =~ s/\A0+//;
    $ip = '0' if $ip eq '';
    if ($mode == 2) { $fp =~ s/0+\z// }
    elsif ($mode == 1) {
        invalid(undef, undef, HikariKit::Migrate::ErrorCodes::NOT_WHOLE_NUMBER) if $fp =~ /[^0]/;
        $fp = '';
    }
    range_error(undef, HikariKit::Migrate::ErrorCodes::NUMBER_TOO_LONG) if ($ip eq '0' ? 0 : length $ip) + length($fp) > MAX_DIGITS;
    my $v = _int_of($ip . $fp);
    $v = -$v if $neg && $v != 0;
    return ($v, length $fp);
}

# 符号つき整数・桁数 → 文字列
sub fmt_dec {
    my ($v, $scale) = @_;
    my $s = "$v";
    my $neg = ($s =~ s/\A-//) ? 1 : 0;
    $s = ('0' x ($scale + 1 - length $s)) . $s if length($s) < $scale + 1;
    my $body = $scale == 0 ? $s : substr($s, 0, length($s) - $scale) . '.' . substr($s, -$scale);
    return $neg ? "-$body" : $body;
}

sub rescale {
    my ($v, $s, $new, $mode) = @_;
    return imul($v, pow10($new - $s)) if $new >= $s;
    return round_div($v, pow10($s - $new), $mode);
}

sub ndigits { my $s = "$_[0]"; $s =~ s/\A-//; return length $s }

sub dec_cmp {
    my ($a, $b) = @_;
    my ($va, $sa) = @$a;
    my ($vb, $sb) = @$b;
    my $s = $sa > $sb ? $sa : $sb;
    my ($x, $y) = (imul($va, pow10($s - $sa)), imul($vb, pow10($s - $sb)));
    return $x <=> $y;
}

# (整数, 桁数) の並びの合計。桁数は最大にそろえる。桁数が 9 を超えると RANGE。check なら合計が ±(2^63−1) に入らないとき RANGE
sub sum_scaled {
    my ($vals, $check) = @_;
    $check = 1 unless defined $check;
    my $sc = 0;
    for my $p (@$vals) { $sc = $p->[1] if $p->[1] > $sc }
    range_error(undef, HikariKit::Migrate::ErrorCodes::SCALE_TOO_LARGE) if $sc > MAX_SCALE_SUM;
    my $total = 0;
    for my $p (@$vals) { $total = iadd($total, imul($p->[0], pow10($sc - $p->[1]))) }
    range_error(undef, HikariKit::Migrate::ErrorCodes::SUM_OUT_OF_RANGE) if $check && abs($total) > I63;
    return ($total, $sc);
}

# ---- 空・真偽のゆれ

my %BLANK = map { $_ => 1 } ('', 'null', 'nil', 'n/a', '-', '--', '\\n');
my %TRUE = map { $_ => 1 } ('1', 'y', 'yes', 'true', 't', 'on', '有', '有り', 'あり', '○', '〇', '◯', '◎', 'はい', '要', '真');
my %FALSE = map { $_ => 1 } ('0', 'n', 'no', 'false', 'f', 'off', '無', '無し', 'なし', '×', '✕', 'いいえ', '不要', '偽');

sub _tok { return ascii_lower(strip(fold_width($_[0]))) }

sub is_blank { return $BLANK{ _tok($_[0]) } ? 1 : 0 }

# 真偽。空のゆれは undef
sub parse_bool {
    my $t = _tok($_[0]);
    return undef if $BLANK{$t};
    return 1 if $TRUE{$t};
    return 0 if $FALSE{$t};
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_BOOL);
}

# ---- 長さ・文字

sub char_len {
    my ($c, $unit) = @_;
    return 1 if $unit == 0;
    my $o = ord $c;
    return ($o < 0x80 ? 1 : $o < 0x800 ? 2 : $o < 0x10000 ? 3 : 4) if $unit == 2;
    require HikariKit::Text;
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::CHAR_NOT_CP932) unless HikariKit::Text::is_cp932($c);
    return ($o <= 0x7F || ($o >= 0xFF61 && $o <= 0xFF9F)) ? 1 : 2;
}

sub text_length {
    my ($s, $unit) = @_;
    my $t = 0;
    $t += char_len($_, $unit) for split //, $s;
    return $t;
}

sub surrogate_free {
    for my $c (split //, $_[0]) { my $o = ord $c; invalid(undef, undef, HikariKit::Migrate::ErrorCodes::SURROGATE_CHAR) if $o >= 0xD800 && $o <= 0xDFFF }
}

sub str_of { return "$_[0]" }

# ================================================================ 項目の値 1 つの変換（migrate.value.*）

sub _need_mode4 { invalid(undef, undef, HikariKit::ComErrorCodes::BAD_ENUM) unless $_[0] == 0 || $_[0] == 1 || $_[0] == 2 || $_[0] == 3 }

sub value_is_blank { return is_blank($_[0]) }
sub value_parse_bool { return parse_bool($_[0]) }

sub value_parse_number {
    my ($t, $mode) = @_;
    invalid(undef, undef, HikariKit::ComErrorCodes::BAD_ENUM) unless $mode == 0 || $mode == 1 || $mode == 2;
    my ($v, $s) = read_number($t, $mode);
    return fmt_dec($v, $s);
}

sub value_set_scale {
    my ($t, $scale, $mode) = @_;
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_ARGUMENT) if $scale < 0 || $scale > 18;
    _need_mode4($mode);
    my ($v, $s) = read_number($t, 0);
    my $r = rescale($v, $s, $scale, $mode);
    range_error(undef, HikariKit::Migrate::ErrorCodes::NUMBER_TOO_LONG) if ndigits($r) > MAX_DIGITS;
    return fmt_dec($r, $scale);
}

sub value_fit_decimal {
    my ($t, $prec, $scale, $mode) = @_;
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_ARGUMENT) if $prec < 1 || $prec > MAX_DIGITS || $scale < 0 || $scale > $prec;
    _need_mode4($mode);
    my ($v, $s) = read_number($t, 0);
    my $r = rescale($v, $s, $scale, $mode);
    my $ip = (divmod(abs($r), pow10($scale)))[0];
    range_error(undef, HikariKit::Migrate::ErrorCodes::DECIMAL_OVERFLOW) if ($ip != 0 ? length("$ip") : 0) > $prec - $scale;
    return fmt_dec($r, $scale);
}

sub value_fit_int {
    my ($t, $bits, $signed) = @_;
    invalid(undef, undef, HikariKit::ComErrorCodes::BAD_ENUM) unless $bits == 8 || $bits == 16 || $bits == 32 || $bits == 64;
    my ($v) = read_number($t, 1);
    my ($lo, $hi);
    if ($signed) {
        $hi = Math::BigInt->new(2)->bpow($bits - 1)->bsub(1);
        $lo = Math::BigInt->new(2)->bpow($bits - 1)->bneg;
    } else {
        $lo = Math::BigInt->new(0);
        $hi = Math::BigInt->new(2)->bpow($bits)->bsub(1);
    }
    range_error(undef, HikariKit::Migrate::ErrorCodes::INT_OVERFLOW) if $v < $lo || $v > $hi;
    return "$v";
}

sub value_length {
    my ($t, $unit) = @_;
    invalid(undef, undef, HikariKit::ComErrorCodes::BAD_ENUM) unless $unit == 0 || $unit == 1 || $unit == 2;
    surrogate_free($t);
    return text_length($t, $unit);
}

sub value_fit_text {
    my ($t, $mx, $unit, $mode) = @_;
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_ARGUMENT) if $mx < 1;
    range_error(undef, HikariKit::Migrate::ErrorCodes::VALUE_TOO_LARGE) if $mx > MAX_LEN;
    invalid(undef, undef, HikariKit::ComErrorCodes::BAD_ENUM) if !($unit == 0 || $unit == 1 || $unit == 2) || !($mode == 0 || $mode == 1);
    surrogate_free($t);
    my @c = split //, $t;
    my @lens = map { char_len($_, $unit) } @c;
    my ($total, $k) = (0, 0);
    while ($k < @c && $total + $lens[$k] <= $mx) { $total += $lens[$k]; $k++ }
    range_error(undef, HikariKit::Migrate::ErrorCodes::TEXT_TOO_LONG) if $k < @c && $mode == 1;
    return join '', @c[ 0 .. $k - 1 ];
}

sub value_pad {
    my ($t, $w, $fill, $side) = @_;
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_ARGUMENT) if $w < 0;
    range_error(undef, HikariKit::Migrate::ErrorCodes::VALUE_TOO_LARGE) if $w > MAX_LEN;
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_ARGUMENT) if length($fill) != 1 || !($side == 0 || $side == 1);
    my $n = length $t;
    return $t if $n >= $w;
    return $side == 0 ? ($fill x ($w - $n)) . $t : $t . ($fill x ($w - $n));
}

sub value_substr {
    my ($t, $start, $ln) = @_;
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_ARGUMENT) if $start < 1 || $ln < 0;
    range_error(undef, HikariKit::Migrate::ErrorCodes::VALUE_TOO_LARGE) if $start > MAX_LEN || $ln > MAX_LEN;
    return '' if $start - 1 >= length $t;
    return substr($t, $start - 1, $ln);
}

sub value_split_part {
    my ($t, $delim, $idx) = @_;
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_ARGUMENT) if $delim eq '' || $idx < 1;
    range_error(undef, HikariKit::Migrate::ErrorCodes::VALUE_TOO_LARGE) if $idx > MAX_LEN;
    my @parts = split /\Q$delim\E/, $t, -1;
    return $idx <= @parts ? $parts[ $idx - 1 ] : '';
}

# ================================================================ 変換の種類と一括変換（migrate.convert.*）

# 引数の仕様: ['int', lo, hi, default] ['str', default, 空を許す] ['enum', [候補], default]
sub _I { return ['int', $_[0], $_[1], $_[2]] }
sub _S { return ['str', $_[0], 1] }
sub _SN { return ['str', $_[0], 0] }
sub _E { return ['enum', $_[0], $_[1]] }

sub _lib_kana_h { my ($t, $f) = @_; require HikariKit::Text; return lib_call(sub { HikariKit::Text::to_hankaku($t, $f) }) }
sub _lib_kana_z { my ($t, $f) = @_; require HikariKit::Text; return lib_call(sub { HikariKit::Text::to_zenkaku($t, $f) }) }

sub _parse_date { return HikariKit::DatesText::parse_date(strip($_[0])) }

sub _nay {
    my ($name) = @_;
    return sub {
        my ($t, @a) = @_;
        require HikariKit::Nayose;
        no strict 'refs';
        my $f = \&{"HikariKit::Nayose::$name"};
        return lib_call(sub { $f->($t, @a) });
    };
}

my @WSTYLE = ('kanji', 'kanji_num', 'alpha', 'alpha_pad');

my %KINDS = (
    copy => [[], 0, sub { $_[0] }],
    trim => [[], 0, sub { strip($_[0]) }],
    const => [[_S(undef)], 0, sub { $_[1] }],
    default => [[_S(undef)], 0, sub { is_blank($_[0]) ? $_[1] : $_[0] }],
    blank => [[], 0, sub { is_blank($_[0]) ? '' : $_[0] }],
    upper => [[], 0, sub { my $s = $_[0]; $s =~ tr/a-z/A-Z/; $s }],
    lower => [[], 0, sub { ascii_lower($_[0]) }],
    substr => [[_I(1, MAX_LEN, undef), _I(0, MAX_LEN, undef)], 0, sub { value_substr($_[0], $_[1], $_[2]) }],
    split => [[_SN(undef), _I(1, MAX_LEN, undef)], 0, sub { value_split_part($_[0], $_[1], $_[2]) }],
    pad => [[_I(0, MAX_LEN, undef), _S('0'), _E(['L', 'R'], 'L')], 0, sub { value_pad($_[0], $_[1], $_[2], $_[3] eq 'L' ? 0 : 1) }],
    replace => [[_SN(undef), _S(undef)], 0, sub { my ($t, $a, $b) = @_; my $out = ''; my $i = 0; while ((my $j = index($t, $a, $i)) >= 0) { $out .= substr($t, $i, $j - $i) . $b; $i = $j + length $a } $out . substr($t, $i) }],
    digits => [[], 0, sub { join '', grep { /\A[0-9]\z/ } split //, fold_width($_[0]) }],
    fit => [[_I(1, MAX_LEN, undef), _E(['chars', 'cp932', 'utf8'], 'chars'), _E(['cut', 'error'], 'cut')], 0,
        sub { my %u = (chars => 0, cp932 => 1, utf8 => 2); my %m = (cut => 0, error => 1); value_fit_text($_[0], $_[1], $u{ $_[2] }, $m{ $_[3] }) }],
    bool => [[_S('true'), _S('false')], 1, sub { parse_bool($_[0]) ? $_[1] : $_[2] }],
    number => [[_I(0, 2, 0)], 1, sub { value_parse_number($_[0], $_[1]) }],
    scale => [[_I(0, 18, undef), _I(0, 3, 1)], 1, sub { value_set_scale($_[0], $_[1], $_[2]) }],
    decimal => [[_I(1, 38, undef), _I(0, 38, undef), _I(0, 3, 1)], 1, sub { value_fit_decimal($_[0], $_[1], $_[2], $_[3]) }],
    int => [[_E(['8', '16', '32', '64'], '64'), _E(['0', '1'], '1')], 1, sub { value_fit_int($_[0], 0 + $_[1], $_[2] eq '1' ? 1 : 0) }],
    date => [[], 1, sub { _parse_date($_[0]) }],
    wareki => [[], 1, sub { require HikariKit::Dates; HikariKit::Dates::wareki_parse(strip($_[0])) }],
    date_format => [[_SN(undef)], 1, sub { HikariKit::DatesText::format_date(_parse_date($_[0]), $_[1]) }],
    year_month => [[], 1, sub { HikariKit::DatesText::parse_year_month(strip($_[0])) }],
    wareki_format => [[_I(0, 3, 0)], 1, sub { require HikariKit::Dates; my $d = _parse_date($_[0]); HikariKit::Dates::wareki_format($d, $WSTYLE[ $_[1] ]) }],
    hankaku => [[_I(0, 15, 15)], 0, sub { _lib_kana_h($_[0], $_[1]) }],
    zenkaku => [[_I(0, 15, 15)], 0, sub { _lib_kana_z($_[0], $_[1]) }],
    hira2kata => [[], 0, sub { my $t = $_[0]; require HikariKit::Text; lib_call(sub { HikariKit::Text::hiragana_to_katakana($t) }) }],
    kata2hira => [[], 0, sub { my $t = $_[0]; require HikariKit::Text; lib_call(sub { HikariKit::Text::katakana_to_hiragana($t) }) }],
    nayose_text => [[_I(0, 255, 63)], 0, _nay('normalize_text')],
    nayose_company => [[_I(0, 255, 63), _I(0, 2, 0)], 0, _nay('normalize_company')],
    nayose_person => [[_I(0, 255, 63)], 0, _nay('normalize_person')],
    nayose_kana => [[_I(0, 255, 63)], 0, _nay('normalize_kana')],
    nayose_address => [[_I(0, 255, 63)], 0, _nay('normalize_address')],
    kanji => [[], 0, _nay('standard_kanji')],
    phone => [[], 1, sub { my $t = strip($_[0]); require HikariKit::Number; lib_call(sub { HikariKit::Number::format_phone($t) }) }],
    postal => [[], 1, sub { my $t = strip($_[0]); require HikariKit::Number; lib_call(sub { HikariKit::Number::format_postal_code($t) }) }],
    cp932_safe => [[], 0, sub { my $t = $_[0]; require HikariKit::Text; lib_call(sub { HikariKit::Text::to_cp932_safe($t) }) }],
    code_normalize => [[], 0, sub { my $t = $_[0]; require HikariKit::Number; lib_call(sub { HikariKit::Number::normalize($t) }) }],
    concat => [[_S('')], 0, undef],
);

sub norm_params {
    my ($kind, $params) = @_;
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_PARAM) unless exists $KINDS{$kind};
    my $spec = $KINDS{$kind}[0];
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_PARAM) if @$params > @$spec;
    my @out;
    for my $i (0 .. $#$spec) {
        my $sp = $spec->[$i];
        if ($i < @$params) {
            my $p = $params->[$i];
            if ($sp->[0] eq 'int') {
                invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_PARAM) if !isdig($p) || length($p) > 9 || $p < $sp->[1] || $p > $sp->[2];
                push @out, 0 + $p;
            } elsif ($sp->[0] eq 'enum') {
                invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_PARAM) unless grep { $_ eq $p } @{ $sp->[1] };
                push @out, $p;
            } else {
                invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_PARAM) if $p eq '' && !$sp->[2];
                push @out, $p;
            }
        } else {
            my $d = $sp->[0] eq 'int' ? $sp->[3] : ($sp->[0] eq 'enum' ? $sp->[2] : $sp->[1]);
            invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_PARAM) unless defined $d;
            push @out, $d;
        }
    }
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_PARAM) if $kind eq 'decimal' && $out[1] > $out[0];
    return \@out;
}

sub convert_value {
    my ($text, $kind, $params) = @_;
    my $p = norm_params($kind, $params);
    my $fn = $KINDS{$kind}[2];
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::CONCAT_NEEDS_TABLE) unless defined $fn;
    return '' if $KINDS{$kind}[1] && is_blank($text);
    surrogate_free($text);
    return $fn->($text, @$p);
}

# 定義の表 `新しい列の名前|元の列|種類|引数…`
sub prep_defs {
    my ($defs, $ncols) = @_;
    range_error(undef, HikariKit::Migrate::ErrorCodes::TOO_MANY_RULES) if @$defs > MAX_COLS;
    invalid('defs:0', undef, HikariKit::Migrate::ErrorCodes::EMPTY_DEFS) unless @$defs;
    my @rules;
    my $i = 0;
    for my $r (@$defs) {
        $i++;
        my $w = "defs:$i";
        invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_DEF_ROW) if @$r < 3;
        my ($name, $src, $kind) = @$r[0 .. 2];
        invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_DEF_ROW) unless exists $KINDS{$kind};
        my @srcs;
        if ($src eq '0') {
            invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_DEF_ROW) if $kind ne 'const';
        } else {
            my @parts = split_c($src, '+');
            invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_DEF_ROW) if @parts > 1 && $kind ne 'concat';
            for my $p (@parts) {
                invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_DEF_SOURCE) if !isdig($p) || length($p) > 4 || substr($p, 0, 1) eq '0' || $p > MAX_COLS;
                invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_DEF_SOURCE) if $ncols && $p > $ncols;
                push @srcs, 0 + $p;
            }
            invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_DEF_SOURCE) if @parts > MAX_LEN;
        }
        invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_DEF_ROW) if $kind eq 'const' && $src ne '0' && @srcs != 1;
        my ($ok, $params) = try_hk(sub { norm_params($kind, [ @$r[ 3 .. $#$r ] ]) });
        invalid($w, undef, $params->error_code) unless $ok;
        push @rules, [ $name, \@srcs, $kind, $params ];
    }
    return \@rules;
}

sub _apply_rule {
    my ($row, $rule) = @_;
    my ($name, $srcs, $kind, $params) = @$rule;
    if ($kind eq 'concat') {
        surrogate_free(cell($row, $_)) for @$srcs;
        return join $params->[0], map { cell($row, $_) } @$srcs;
    }
    my $text = @$srcs ? cell($row, $srcs->[0]) : '';
    my $spec = $KINDS{$kind};
    return '' if $spec->[1] && is_blank($text);
    surrogate_free($text);
    return $spec->[2]->($text, @$params);
}

sub _convert_table {
    my ($table, $rules, $header, $on_error, $errs) = @_;
    check_table($table);
    my @out;
    push @out, [ map { $_->[0] } @$rules ] if $header && @$table;
    my $ri = 0;
    for my $row (@$table) {
        $ri++;
        next if $header && $ri == 1;
        my @new;
        my $k = 0;
        for my $rule (@$rules) {
            $k++;
            my ($ok, $v) = try_hk(sub { _apply_rule($row, $rule) });
            if ($ok) { push @new, $v; next }
            my $e = $v;
            if ($errs) {
                my $src = @{ $rule->[1] } ? cell($row, $rule->[1][0]) : '';
                push @$errs, [ "$ri", "$k", $rule->[0], code_of($e), $src ];
            }
            at($e, "$ri:$k") if !$errs && $on_error == 0;
            if ($on_error == 2 && @{ $rule->[1] }) { push @new, cell($row, $rule->[1][0]) }
            else { push @new, '' }
        }
        push @out, \@new;
    }
    return \@out;
}

sub _conv_opts {
    my ($options) = @_;
    my $o = parse_opts($options, [qw(header on_error)]);
    return (opt_int($o, 'header', 0, 1, 0), opt_int($o, 'on_error', 0, 2, 0));
}

sub convert_value_fn { return convert_value(@_) }

sub convert_kinds { return [ sort keys %KINDS ] }

sub convert_apply {
    my ($table, $defs, $options) = @_;
    my ($header, $on_error) = _conv_opts($options);
    my $rules = prep_defs($defs, width($table));
    return _convert_table($table, $rules, $header, $on_error, undef);
}

sub convert_check_defs {
    my ($defs, $ncols) = @_;
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::BAD_ARGUMENT) if $ncols < 0;
    return scalar @{ prep_defs($defs, $ncols) };
}

sub convert_errors {
    my ($table, $defs, $options) = @_;
    my ($header) = _conv_opts($options);
    my $rules = prep_defs($defs, width($table));
    my @errs;
    _convert_table($table, $rules, $header, 1, \@errs);
    return \@errs;
}

sub convert_apply_column {
    my ($table, $col, $kind, $params, $options) = @_;
    my ($header, $on_error) = _conv_opts($options);
    need_col($col);
    norm_params($kind, $params);
    invalid(undef, undef, HikariKit::Migrate::ErrorCodes::CONCAT_NEEDS_TABLE) unless defined $KINDS{$kind}[2];
    check_table($table);
    my @out;
    my $ri = 0;
    for my $r (@$table) {
        $ri++;
        my @row = @$r;
        if (!($header && $ri == 1)) {
            my $text = cell(\@row, $col);
            my ($ok, $v) = try_hk(sub { convert_value($text, $kind, $params) });
            if (!$ok) {
                at($v, "$ri:$col") if $on_error == 0;
                $v = $on_error == 2 ? $text : '';
            }
            push @row, ('') x ($col - @row) if $col > @row;
            $row[ $col - 1 ] = $v;
        }
        push @out, \@row;
    }
    return \@out;
}

my %LIMIT_KINDS = (chars => 1, cp932 => 1, utf8 => 1, decimal => 2, int => 2);

sub _prep_limits {
    my ($limits) = @_;
    range_error(undef, HikariKit::Migrate::ErrorCodes::TOO_MANY_RULES) if @$limits > MAX_COLS;
    my @out;
    my $i = 0;
    for my $r (@$limits) {
        $i++;
        my $w = "limits:$i";
        invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_LIMIT_ROW) if @$r < 3 || !isdig($r->[0]) || length($r->[0]) > 4 || substr($r->[0], 0, 1) eq '0' || $r->[0] > MAX_COLS;
        my $k = $r->[1];
        invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_LIMIT_ROW) if !exists $LIMIT_KINDS{$k} || @$r != 2 + $LIMIT_KINDS{$k};
        for my $x (@$r[ 2 .. $#$r ]) { invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_LIMIT_ROW) if !isdig($x) || length($x) > 9 }
        my @a = map { 0 + $_ } @$r[ 2 .. $#$r ];
        invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_LIMIT_ROW) if ($k eq 'chars' || $k eq 'cp932' || $k eq 'utf8') && !($a[0] >= 1 && $a[0] <= MAX_LEN);
        invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_LIMIT_ROW) if $k eq 'decimal' && !($a[0] >= 1 && $a[0] <= 38 && $a[1] >= 0 && $a[1] <= $a[0]);
        invalid($w, undef, HikariKit::Migrate::ErrorCodes::BAD_LIMIT_ROW) if $k eq 'int' && !(($a[0] == 8 || $a[0] == 16 || $a[0] == 32 || $a[0] == 64) && ($a[1] == 0 || $a[1] == 1));
        push @out, [ 0 + $r->[0], $k, \@a ];
    }
    return \@out;
}

sub convert_find_overflow {
    my ($table, $limits, $options) = @_;
    my $o = parse_opts($options, ['header']);
    my $header = opt_int($o, 'header', 0, 1, 0);
    my $lim = _prep_limits($limits);
    check_table($table);
    my @out;
    my $ri = 0;
    my %unit = (chars => 0, cp932 => 1, utf8 => 2);
    for my $row (@$table) {
        $ri++;
        next if $header && $ri == 1;
        for my $l (@$lim) {
            my ($col, $k, $a) = @$l;
            my $t = cell($row, $col);
            next if is_blank($t) && ($k eq 'decimal' || $k eq 'int');
            next if $t eq '' && ($k eq 'chars' || $k eq 'cp932' || $k eq 'utf8');
            if ($k eq 'chars' || $k eq 'cp932' || $k eq 'utf8') {
                my ($ok, $n) = try_hk(sub { text_length($t, $unit{$k}) });
                if (!$ok) { push @out, [ "$ri", "$col", $k, '-', "$a->[0]" ]; next }
                push @out, [ "$ri", "$col", $k, "$n", "$a->[0]" ] if $n > $a->[0];
            } elsif ($k eq 'decimal') {
                my ($ok) = try_hk(sub { value_fit_decimal($t, $a->[0], $a->[1], 0) });
                push @out, [ "$ri", "$col", $k, $t, "$a->[0],$a->[1]" ] unless $ok;
            } else {
                my ($ok) = try_hk(sub { value_fit_int($t, $a->[0], $a->[1] == 1 ? 1 : 0) });
                push @out, [ "$ri", "$col", $k, $t, ($a->[1] ? 's' : 'u') . $a->[0] ] unless $ok;
            }
        }
    }
    return \@out;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Migrate',
    convert_apply => [HikariKit::Migrate::ErrorCodes::LOOK_CONVERT_APPLY, HikariKit::Migrate::ErrorCodes::LOOK_CONVERT_APPLY_T],
    convert_apply_column => [HikariKit::Migrate::ErrorCodes::LOOK_CONVERT_APPLY_COLUMN, HikariKit::Migrate::ErrorCodes::LOOK_CONVERT_APPLY_COLUMN_T],
    convert_check_defs => [HikariKit::Migrate::ErrorCodes::LOOK_CONVERT_CHECK_DEFS, HikariKit::Migrate::ErrorCodes::LOOK_CONVERT_CHECK_DEFS_T],
    convert_errors => [HikariKit::Migrate::ErrorCodes::LOOK_CONVERT_ERRORS, HikariKit::Migrate::ErrorCodes::LOOK_CONVERT_ERRORS_T],
    convert_find_overflow => [HikariKit::Migrate::ErrorCodes::LOOK_CONVERT_FIND_OVERFLOW, HikariKit::Migrate::ErrorCodes::LOOK_CONVERT_FIND_OVERFLOW_T],
    convert_value => [HikariKit::Migrate::ErrorCodes::LOOK_CONVERT_VALUE, HikariKit::Migrate::ErrorCodes::LOOK_CONVERT_VALUE_T],
    value_fit_decimal => [HikariKit::Migrate::ErrorCodes::LOOK_VALUE_FIT_DECIMAL, HikariKit::Migrate::ErrorCodes::LOOK_VALUE_FIT_DECIMAL_T],
    value_fit_int => [HikariKit::Migrate::ErrorCodes::LOOK_VALUE_FIT_INT, HikariKit::Migrate::ErrorCodes::LOOK_VALUE_FIT_INT_T],
    value_fit_text => [HikariKit::Migrate::ErrorCodes::LOOK_VALUE_FIT_TEXT, HikariKit::Migrate::ErrorCodes::LOOK_VALUE_FIT_TEXT_T],
    value_length => [HikariKit::Migrate::ErrorCodes::LOOK_VALUE_LENGTH, HikariKit::Migrate::ErrorCodes::LOOK_VALUE_LENGTH_T],
    value_pad => [HikariKit::Migrate::ErrorCodes::LOOK_VALUE_PAD, HikariKit::Migrate::ErrorCodes::LOOK_VALUE_PAD_T],
    value_parse_bool => [HikariKit::Migrate::ErrorCodes::LOOK_VALUE_PARSE_BOOL, HikariKit::Migrate::ErrorCodes::LOOK_VALUE_PARSE_BOOL_T],
    value_parse_number => [HikariKit::Migrate::ErrorCodes::LOOK_VALUE_PARSE_NUMBER, HikariKit::Migrate::ErrorCodes::LOOK_VALUE_PARSE_NUMBER_T],
    value_set_scale => [HikariKit::Migrate::ErrorCodes::LOOK_VALUE_SET_SCALE, HikariKit::Migrate::ErrorCodes::LOOK_VALUE_SET_SCALE_T],
    value_split_part => [HikariKit::Migrate::ErrorCodes::LOOK_VALUE_SPLIT_PART, HikariKit::Migrate::ErrorCodes::LOOK_VALUE_SPLIT_PART_T],
    value_substr => [HikariKit::Migrate::ErrorCodes::LOOK_VALUE_SUBSTR, HikariKit::Migrate::ErrorCodes::LOOK_VALUE_SUBSTR_T],
);

1;
