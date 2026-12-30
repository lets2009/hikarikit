package HikariKit::Validate;
# 値の検査（クレンジング）モジュール（拡充）: 値の形・検査の定義による表の検査・重複・参照・列の間・合計の照合。
# Python 版 hikarikit/validate の Perl 版（説明書_入力の検査モジュール.md）。依存: HikariKit::Migrate（数のゆれの読み取りなどの部品）・DatesText・DatesCalc::Core・
# 既存の Number（検査数字・電話番号）。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Validate::ErrorCodes;
use utf8;

use HikariKit::Bizcore qw(invalid range_error shape_error);
use HikariKit::DatesCalc::Core ();
use HikariKit::DatesText ();
use HikariKit::Migrate qw(MAX_COLS MAX_LEN at cell check_table dec_cmp fmt_dec fold_key is_blank isdig opt_int parse_bool parse_opts
    read_number strip sum_scaled text_length try_hk data_rows split_c);

# ---- 値 1 つの形の検査（validate.value.*）

sub _date_parts {
    my ($t, $sep) = @_;
    my ($y, $m, $d);
    if ($sep ne '') {
        return undef if length($t) != 10 || substr($t, 4, 1) ne $sep || substr($t, 7, 1) ne $sep;
        ($y, $m, $d) = (substr($t, 0, 4), substr($t, 5, 2), substr($t, 8));
    } else {
        return undef if length($t) != 8;
        ($y, $m, $d) = (substr($t, 0, 4), substr($t, 4, 2), substr($t, 6));
    }
    return undef unless isdig($y) && isdig($m) && isdig($d);
    ($y, $m, $d) = (0 + $y, 0 + $m, 0 + $d);
    return undef if $y < 1 || $m < 1 || $m > 12 || $d < 1 || $d > HikariKit::DatesCalc::Core::dim($y, $m);
    return [ $y, $m, $d ];
}

my %ATEXT = map { $_ => 1 } split //, q{ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+/=?^_`{|}~.-};
my %ALNUM = map { $_ => 1 } split //, 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';

my @CLASSES = (
    [1, sub { $_[0] >= 0x30 && $_[0] <= 0x39 }],
    [2, sub { $_[0] >= 0x41 && $_[0] <= 0x5A }],
    [4, sub { $_[0] >= 0x61 && $_[0] <= 0x7A }],
    [8, sub { $_[0] >= 0x21 && $_[0] <= 0x7E && !(($_[0] >= 0x30 && $_[0] <= 0x39) || ($_[0] >= 0x41 && $_[0] <= 0x5A) || ($_[0] >= 0x61 && $_[0] <= 0x7A)) }],
    [16, sub { $_[0] == 0x20 }],
    [32, sub { ($_[0] >= 0x30A1 && $_[0] <= 0x30F6) || $_[0] == 0x30FB || $_[0] == 0x30FC }],
    [64, sub { ($_[0] >= 0x3041 && $_[0] <= 0x3096) || $_[0] == 0x30FC }],
    [128, sub { $_[0] >= 0xFF61 && $_[0] <= 0xFF9F }],
    [256, sub { $_[0] == 0x3000 }],
    [512, sub { ($_[0] >= 0xFF10 && $_[0] <= 0xFF19) || ($_[0] >= 0xFF21 && $_[0] <= 0xFF3A) || ($_[0] >= 0xFF41 && $_[0] <= 0xFF5A) }],
    [1024, sub { ($_[0] >= 0x4E00 && $_[0] <= 0x9FFF) || ($_[0] >= 0x3400 && $_[0] <= 0x4DBF) || $_[0] == 0x3005 || $_[0] == 0x3006 }],
);

# マスクを [[種類, 文字], ...] にする（種類は lit か cls）
sub _mask_parse {
    my ($mask) = @_;
    my @c = split //, $mask;
    my @out;
    my $i = 0;
    while ($i < @c) {
        my $ch = $c[$i];
        if ($ch eq '\\') {
            invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_MASK) if $i + 1 >= @c;
            push @out, [ 'lit', $c[ $i + 1 ] ];
            $i += 2;
        } else {
            push @out, [ index('9AaZN*K', $ch) >= 0 ? 'cls' : 'lit', $ch ];
            $i++;
        }
    }
    return \@out;
}

sub _mask_ok {
    my ($kind, $ch, $c) = @_;
    my $o = ord $c;
    return $c eq $ch ? 1 : 0 if $kind eq 'lit';
    return ($o >= 0x30 && $o <= 0x39) ? 1 : 0 if $ch eq '9';
    return ($o >= 0x41 && $o <= 0x5A) ? 1 : 0 if $ch eq 'A';
    return ($o >= 0x61 && $o <= 0x7A) ? 1 : 0 if $ch eq 'a';
    return (($o >= 0x41 && $o <= 0x5A) || ($o >= 0x61 && $o <= 0x7A)) ? 1 : 0 if $ch eq 'Z';
    return (($o >= 0x30 && $o <= 0x39) || ($o >= 0x41 && $o <= 0x5A) || ($o >= 0x61 && $o <= 0x7A)) ? 1 : 0 if $ch eq 'N';
    return 1 if $ch eq '*';
    return (($o >= 0x30A1 && $o <= 0x30F6) || $o == 0x30FB || $o == 0x30FC) ? 1 : 0;    # K
}

sub _date_ok {
    my ($t) = @_;
    my ($ok) = try_hk(sub { HikariKit::DatesText::parse_date($t) });
    return $ok ? 1 : 0;
}

sub _sign_body { my ($t) = @_; my $c = substr($t, 0, 1); return ($c eq '+' || $c eq '-') ? substr($t, 1) : $t }

sub value_is_integer {
    my $body = _sign_body($_[0]);
    return (isdig($body) && length($body) <= 38) ? 1 : 0;
}

sub value_is_decimal {
    my ($t, $prec, $scale) = @_;
    invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_DECIMAL_SPEC) if $prec < 1 || $prec > 38 || $scale < 0 || $scale > $prec;
    my $body = _sign_body($t);
    my $dot = index($body, '.');
    my ($ip, $fp) = $dot >= 0 ? (substr($body, 0, $dot), substr($body, $dot + 1)) : ($body, '');
    return 0 if !isdig($ip) || ($dot >= 0 && !isdig($fp));
    $ip =~ s/\A0+//;
    return (length($fp) <= $scale && length($ip) <= $prec - $scale) ? 1 : 0;
}

sub value_is_date {
    my ($t, $mode) = @_;
    invalid(undef, undef, HikariKit::ComErrorCodes::BAD_ENUM) unless $mode == 0 || $mode == 1 || $mode == 2;
    return _date_ok($t) if $mode == 2;
    return 1 if _date_parts($t, '-');
    return ($mode == 1 && (_date_parts($t, '/') || _date_parts($t, ''))) ? 1 : 0;
}

sub value_is_time {
    my ($t, $mode) = @_;
    invalid(undef, undef, HikariKit::ComErrorCodes::BAD_ENUM) unless $mode == 0 || $mode == 1 || $mode == 2;
    my $n = $mode == 2 ? 8 : 5;
    return 0 if length($t) != $n || substr($t, 2, 1) ne ':' || ($mode == 2 && substr($t, 5, 1) ne ':');
    my ($hh, $mm) = (substr($t, 0, 2), substr($t, 3, 2));
    my $ss = $mode == 2 ? substr($t, 6) : '00';
    return 0 unless isdig($hh) && isdig($mm) && isdig($ss);
    my ($h, $m, $s) = (0 + $hh, 0 + $mm, 0 + $ss);
    return $m == 0 ? 1 : 0 if $mode == 1 && $h == 24;
    return ($h <= 23 && $m <= 59 && $s <= 59) ? 1 : 0;
}

sub value_is_year_month {
    my ($t) = @_;
    return 0 if length($t) != 7 || substr($t, 4, 1) ne '-' || !isdig(substr($t, 0, 4)) || !isdig(substr($t, 5));
    return (substr($t, 0, 4) >= 1 && substr($t, 5) >= 1 && substr($t, 5) <= 12) ? 1 : 0;
}

sub value_is_postal {
    my ($t, $mode) = @_;
    invalid(undef, undef, HikariKit::ComErrorCodes::BAD_ENUM) unless $mode == 0 || $mode == 1;
    if (length($t) == 8 && substr($t, 3, 1) eq '-') { return (isdig(substr($t, 0, 3)) && isdig(substr($t, 4))) ? 1 : 0 }
    return ($mode == 1 && length($t) == 7 && isdig($t)) ? 1 : 0;
}

sub value_is_email {
    my ($t, $mode) = @_;
    invalid(undef, undef, HikariKit::ComErrorCodes::BAD_ENUM) unless $mode == 0 || $mode == 1;
    return 0 if length($t) > 254 || ($t =~ tr/@//) != 1;
    my $at = index($t, '@');
    my ($local, $domain) = (substr($t, 0, $at), substr($t, $at + 1));
    return 0 if length($local) < 1 || length($local) > 64;
    for my $c (split //, $local) { return 0 unless $ATEXT{$c} }
    return 0 if $mode == 0 && (substr($local, 0, 1) eq '.' || substr($local, -1) eq '.' || index($local, '..') >= 0);
    my @labels = split_c($domain, '.');
    return 0 if @labels < 2;
    for my $lb (@labels) {
        return 0 if length($lb) < 1 || length($lb) > 63 || substr($lb, 0, 1) eq '-' || substr($lb, -1) eq '-';
        for my $c (split //, $lb) { return 0 if !$ALNUM{$c} && $c ne '-' }
    }
    return isdig($labels[-1]) ? 0 : 1;
}

sub value_is_charset {
    my ($t, $classes) = @_;
    invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_CHARSET_CLASSES) if $classes < 1 || $classes > 2047;
    my @fs = map { $_->[1] } grep { $classes & $_->[0] } @CLASSES;
    for my $c (split //, $t) {
        my $o = ord $c;
        my $ok = 0;
        for my $f (@fs) { if ($f->($o)) { $ok = 1; last } }
        return 0 unless $ok;
    }
    return 1;
}

sub value_matches_mask {
    my ($t, $mask) = @_;
    my $m = _mask_parse($mask);
    invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_MASK) if @$m == 0;
    my @c = split //, $t;
    return 0 if @c != @$m;
    for my $i (0 .. $#c) { return 0 unless _mask_ok($m->[$i][0], $m->[$i][1], $c[$i]) }
    return 1;
}

sub value_compare_decimal {
    my ($a, $b) = @_;
    return dec_cmp([ read_number($a, 0) ], [ read_number($b, 0) ]);
}

# ---- 検査の種類（規則）と理由（validate.rule.*）

my %REASONS = (
    101 => '必須項目が空です', 111 => '整数ではありません', 112 => '小数の形（桁数・小数点以下の桁数）が違います',
    113 => '日付として読めません', 114 => '時刻として読めません', 115 => '年月として読めません', 116 => '真偽の値として読めません',
    117 => '郵便番号の形ではありません', 118 => '電話番号として読めません', 119 => 'メールアドレスの形ではありません',
    120 => '使えない文字が含まれています', 121 => 'CP932 で表せない文字が含まれています', 131 => '個人番号として正しくありません',
    132 => '法人番号として正しくありません', 133 => '適格請求書発行事業者の登録番号として正しくありません',
    134 => 'GTIN（JAN）として正しくありません', 135 => '検査数字（Luhn）が合いません', 141 => '長すぎます', 142 => '短すぎます',
    143 => '長さが決まりと違います', 151 => '最小値より小さいです', 152 => '最大値より大きいです', 153 => '日付が早すぎます',
    154 => '日付が遅すぎます', 161 => '形式（マスク）に合いません', 162 => '先頭が決まりと違います', 163 => '末尾が決まりと違います',
    171 => '選べる値にありません', 172 => '使えない値です', 181 => '前の列が後の列より大きいです', 182 => '前の列が後の列以上です',
    183 => '2 つの列が同じではありません', 184 => '2 つの列が同じです', 185 => '値を比べられません',
    186 => '合計が各列の和と合いません', 187 => '合計が積と合いません', 188 => '条件の列が決まった値のとき、必須の列が空です',
    189 => 'どの列も空です（どれか 1 つは必要）', 191 => '参照先にありません', 201 => '合計が明細の和と合いません',
    202 => '明細に対応する合計がありません', 203 => '金額として読めません',
);

sub _I { return ['int', $_[0], $_[1], $_[2]] }

sub _len_of {
    my ($v, $unit) = @_;
    my ($ok, $n) = try_hk(sub { text_length($v, $unit) });
    return $ok ? $n : undef;
}

sub _date_iso {
    my ($v) = @_;
    my ($ok, $d) = try_hk(sub { HikariKit::DatesText::parse_date(strip($v)) });
    return $ok ? $d : undef;
}

sub _bool_ok {
    my ($v) = @_;
    my ($ok, $b) = try_hk(sub { defined parse_bool($v) ? 1 : 0 });
    return $ok ? $b : 0;
}

# 数として比べる（読めなければ undef）
sub _num_cmp {
    my ($v, $bound) = @_;
    my ($ok, $c) = try_hk(sub { dec_cmp([ read_number($v, 0) ], $bound) });
    return $ok ? $c : undef;
}

sub _cd { my $n = $_[0]; require HikariKit::Number; no strict 'refs'; return \&{"HikariKit::Number::$n"} }

# 種類 => [引数の仕様, 理由の番号, 検査 f(値, 引数…)]
my %RULES = (
    required => [[], 101, undef],
    int => [[], 111, sub { value_is_integer($_[0]) }],
    decimal => [[_I(1, 38, undef), _I(0, 38, undef)], 112, sub { value_is_decimal($_[0], $_[1], $_[2]) }],
    date => [[_I(0, 2, 0)], 113, sub { value_is_date($_[0], $_[1]) }],
    time => [[_I(0, 2, 0)], 114, sub { value_is_time($_[0], $_[1]) }],
    yearmonth => [[], 115, sub { value_is_year_month($_[0]) }],
    bool => [[], 116, sub { _bool_ok($_[0]) }],
    postal => [[_I(0, 1, 0)], 117, sub { value_is_postal($_[0], $_[1]) }],
    phone => [[], 118, sub { require HikariKit::Number; HikariKit::Number::is_valid_phone($_[0]) }],
    email => [[_I(0, 1, 0)], 119, sub { value_is_email($_[0], $_[1]) }],
    charset => [[_I(1, 2047, undef)], 120, sub { value_is_charset($_[0], $_[1]) }],
    cp932 => [[], 121, sub { defined _len_of($_[0], 1) ? 1 : 0 }],
    mynumber => [[], 131, sub { _cd('is_valid_my_number')->($_[0]) }],
    corpno => [[], 132, sub { _cd('is_valid_corporate_number')->($_[0]) }],
    invoice => [[], 133, sub { _cd('is_valid_invoice_number')->($_[0]) }],
    gtin => [[], 134, sub { _cd('is_valid_gtin')->($_[0]) }],
    luhn => [[], 135, sub { _cd('is_valid_luhn')->($_[0]) }],
    maxlen => [[_I(0, MAX_LEN, undef), _I(0, 2, 0)], 141, sub { my $n = _len_of($_[0], $_[2]); defined $n && $n <= $_[1] ? 1 : 0 }],
    minlen => [[_I(0, MAX_LEN, undef), _I(0, 2, 0)], 142, sub { my $n = _len_of($_[0], $_[2]); defined $n && $n >= $_[1] ? 1 : 0 }],
    len => [[_I(0, MAX_LEN, undef), _I(0, 2, 0)], 143, sub { my $n = _len_of($_[0], $_[2]); defined $n && $n == $_[1] ? 1 : 0 }],
    min => [['dec'], 151, sub { my $c = _num_cmp($_[0], $_[1]); defined $c && $c >= 0 ? 1 : 0 }],
    max => [['dec'], 152, sub { my $c = _num_cmp($_[0], $_[1]); defined $c && $c <= 0 ? 1 : 0 }],
    datemin => [['date'], 153, sub { my $d = _date_iso($_[0]); defined $d && $d ge $_[1] ? 1 : 0 }],
    datemax => [['date'], 154, sub { my $d = _date_iso($_[0]); defined $d && $d le $_[1] ? 1 : 0 }],
    mask => [['mask'], 161, sub { value_matches_mask($_[0], $_[1]) }],
    prefix => [[['str', undef, 0]], 162, sub { substr($_[0], 0, length $_[1]) eq $_[1] ? 1 : 0 }],
    suffix => [[['str', undef, 0]], 163, sub { (length($_[0]) >= length($_[1]) && substr($_[0], length($_[0]) - length($_[1])) eq $_[1]) ? 1 : 0 }],
    in => [['list'], 171, sub { my $v = shift; (grep { $_ eq $v } @_) ? 1 : 0 }],
    notin => [['list'], 172, sub { my $v = shift; (grep { $_ eq $v } @_) ? 0 : 1 }],
);

sub _norm_rule_params {
    my ($kind, $params) = @_;
    invalid(undef, undef, HikariKit::Validate::ErrorCodes::UNKNOWN_RULE) unless exists $RULES{$kind};
    my $spec = $RULES{$kind}[0];
    if (@$spec == 1 && !ref $spec->[0] && $spec->[0] eq 'list') {
        invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_PARAM) unless @$params;
        return [@$params];
    }
    invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_PARAM) if @$params > @$spec;
    my @out;
    for my $i (0 .. $#$spec) {
        my $sp = $spec->[$i];
        if ($i >= @$params) {
            if (ref $sp && $sp->[0] eq 'int' && defined $sp->[3]) { push @out, $sp->[3]; next }
            invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_PARAM);
        }
        my $p = $params->[$i];
        if (!ref $sp && $sp eq 'dec') { push @out, [ read_number($p, 0) ] }
        elsif (!ref $sp && $sp eq 'date') { invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_PARAM) unless _date_parts($p, '-'); push @out, $p }
        elsif (!ref $sp && $sp eq 'mask') { _mask_parse($p); invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_MASK) if $p eq ''; push @out, $p }
        elsif ($sp->[0] eq 'int') {
            invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_PARAM) if !isdig($p) || length($p) > 9 || $p < $sp->[1] || $p > $sp->[2];
            push @out, 0 + $p;
        } else {
            invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_PARAM) if $p eq '' && !$sp->[2];
            push @out, $p;
        }
    }
    invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_PARAM) if $kind eq 'decimal' && $out[1] > $out[0];
    return \@out;
}

sub _run_rule { my ($kind, $v, $p) = @_; return $RULES{$kind}[2]->($v, @$p) }

# { 列 => [[種類, 引数], ...] }
sub _prep_rules {
    my ($rules) = @_;
    range_error(undef, HikariKit::Validate::ErrorCodes::TOO_MANY_RULES) if @$rules > 10000;
    my %cols;
    my $i = 0;
    for my $r (@$rules) {
        $i++;
        my $w = "rules:$i";
        invalid($w, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_ROW) if @$r < 2 || !isdig($r->[0]) || length($r->[0]) > 4 || substr($r->[0], 0, 1) eq '0' || $r->[0] > MAX_COLS;
        my ($ok, $p) = try_hk(sub { _norm_rule_params($r->[1], [ @$r[ 2 .. $#$r ] ]) });
        # INVALID の誤りは番号を引き継ぐ。RANGE・PARSE（数の読み取り）は種類が変わるので、この行の番号にする
        invalid($w, undef, $p->kind eq 'INVALID' ? $p->error_code : HikariKit::Validate::ErrorCodes::BAD_RULE_ROW) unless $ok;
        push @{ $cols{ 0 + $r->[0] } }, [ $r->[1], $p ];
    }
    return \%cols;
}

sub rule_reasons { return [ map { [ "$_", $REASONS{$_} ] } sort { $a <=> $b } keys %REASONS ] }

sub rule_check_value {
    my ($text, $kind, $params) = @_;
    my $p = _norm_rule_params($kind, $params);
    if ($kind eq 'required') { return strip($text) eq '' ? 101 : 0 }
    return 0 if strip($text) eq '';
    my ($ok, $r) = try_hk(sub { _run_rule($kind, $text, $p) ? 1 : 0 });
    $ok = $ok && $r;
    return $ok ? 0 : $RULES{$kind}[1];
}

sub rule_check_rules {
    my ($rules) = @_;
    _prep_rules($rules);
    return scalar @$rules;
}

# ---- 表の検査（validate.table.*）

sub _opts_check {
    my ($options) = @_;
    my $o = parse_opts($options, [qw(header trim nulls all max_errors)]);
    return (opt_int($o, 'header', 0, 1, 0), opt_int($o, 'trim', 0, 1, 0), opt_int($o, 'nulls', 0, 1, 0), opt_int($o, 'all', 0, 1, 0),
        opt_int($o, 'max_errors', 1, 10000000, 1000000));
}

sub _key_cols {
    my ($cols) = @_;
    invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_KEY_COLUMNS) if !@$cols || @$cols > 20;
    my (@out, %seen);
    for my $c (@$cols) {
        invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_KEY_COLUMNS) if !isdig($c) || length($c) > 4 || substr($c, 0, 1) eq '0' || $c > MAX_COLS || $seen{ 0 + $c };
        $seen{ 0 + $c } = 1;
        push @out, 0 + $c;
    }
    return \@out;
}

sub _kjoin { return join "\0", map { length($_) . ':' . $_ } @_ }

sub table_check {
    my ($table, $rules, $options) = @_;
    my ($header, $trim, $nulls, $allf, $maxe) = _opts_check($options);
    my $cols = _prep_rules($rules);
    check_table($table);
    my @out;
    my $ri = 0;
    for my $row (@$table) {
        $ri++;
        next if $header && $ri == 1;
        for my $col (sort { $a <=> $b } keys %$cols) {
            my $raw = cell($row, $col);
            my $v = $trim ? strip($raw) : $raw;
            my $blank = $nulls ? is_blank($v) : (strip($v) eq '' ? 1 : 0);
            for my $kp (@{ $cols->{$col} }) {
                my ($kind, $p) = @$kp;
                my $code = $RULES{$kind}[1];
                my $bad;
                if ($kind eq 'required') { $bad = $blank }
                elsif ($blank) { next }
                else {
                    my ($ok, $r) = try_hk(sub { _run_rule($kind, $v, $p) ? 1 : 0 });
                    $bad = ($ok && $r) ? 0 : 1;
                }
                if ($bad) {
                    push @out, [ "$ri", "$col", "$code", $REASONS{$code}, $raw ];
                    return \@out if @out >= $maxe;
                    last if !$allf;
                    last if $kind eq 'required';
                }
            }
        }
    }
    return \@out;
}

sub _canon { my $s = $_[0]; $s =~ s/\A0+//; return $s eq '' ? '0' : $s }

sub table_summary {
    my ($errors) = @_;
    for my $r (@$errors) { shape_error() if @$r != 5 }
    my %cnt;
    for my $r (@$errors) {
        invalid(undef, undef, HikariKit::Validate::ErrorCodes::BAD_ERROR_LIST) unless isdig($r->[2]);
        $cnt{ _canon($r->[2]) }++;
    }
    return [ map { [ $_, (exists $REASONS{$_} ? $REASONS{$_} : ''), "$cnt{$_}" ] }
        sort { length($a) <=> length($b) || $a cmp $b } keys %cnt ];
}

sub table_find_duplicates {
    my ($table, $keys, $options) = @_;
    my $o = parse_opts($options, [qw(header fold skip_blank)]);
    my ($header, $fold, $skip) = (opt_int($o, 'header', 0, 1, 0), opt_int($o, 'fold', 0, 7, 0), opt_int($o, 'skip_blank', 0, 1, 0));
    my $kc = _key_cols($keys);
    my (%seen, @out);
    for my $ir (@{ data_rows($table, $header) }) {
        my ($ri, $row) = @$ir;
        my @cs = map { cell($row, $_) } @$kc;
        next if $skip && !grep { strip($_) ne '' } @cs;
        my $k = _kjoin(map { fold_key($_, $fold) } @cs);
        if (exists $seen{$k}) { push @out, [ "$ri", "$seen{$k}", @cs ] }
        else { $seen{$k} = $ri }
    }
    return \@out;
}

sub table_check_ref {
    my ($table, $cols, $ref, $refcols, $options) = @_;
    my $o = parse_opts($options, [qw(header ref_header fold skip_blank)]);
    my ($header, $rheader) = (opt_int($o, 'header', 0, 1, 0), opt_int($o, 'ref_header', 0, 1, 0));
    my ($fold, $skip) = (opt_int($o, 'fold', 0, 7, 0), opt_int($o, 'skip_blank', 0, 1, 1));
    my ($kc, $rc) = (_key_cols($cols), _key_cols($refcols));
    invalid(undef, undef, HikariKit::Validate::ErrorCodes::KEY_COLUMN_COUNT_MISMATCH) if @$kc != @$rc;
    my %keys;
    for my $ir (@{ data_rows($ref, $rheader) }) { $keys{ _kjoin(map { fold_key(cell($ir->[1], $_), $fold) } @$rc) } = 1 }
    my @out;
    for my $ir (@{ data_rows($table, $header) }) {
        my ($ri, $row) = @$ir;
        my @cs = map { cell($row, $_) } @$kc;
        next if $skip && !grep { strip($_) ne '' } @cs;
        push @out, [ "$ri", join('+', @$kc), '191', $REASONS{191}, join(',', @cs) ] unless $keys{ _kjoin(map { fold_key($_, $fold) } @cs) };
    }
    return \@out;
}

my %ROW_KINDS = map { $_ => 1 } qw(le lt eq ne sumeq prodeq reqif reqany);

sub _prep_row_rules {
    my ($rr) = @_;
    range_error(undef, HikariKit::Validate::ErrorCodes::TOO_MANY_RULES) if @$rr > 10000;
    my @out;
    my $i = 0;
    my $col = sub {
        my ($x, $w) = @_;
        invalid($w, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_ROW) if !isdig($x) || length($x) > 4 || substr($x, 0, 1) eq '0' || $x > MAX_COLS;
        return 0 + $x;
    };
    for my $r (@$rr) {
        $i++;
        my $w = "rules:$i";
        invalid($w, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_ROW) if !@$r || !$ROW_KINDS{ $r->[0] };
        my $k = $r->[0];
        if ($k eq 'le' || $k eq 'lt' || $k eq 'eq' || $k eq 'ne') {
            invalid($w, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_ROW) if (@$r != 3 && @$r != 4) || (@$r == 4 && !($r->[3] eq 'n' || $r->[3] eq 'd' || $r->[3] eq 's'));
            push @out, [ $k, [ $col->($r->[1], $w), $col->($r->[2], $w) ], @$r == 4 ? $r->[3] : 'n' ];
        } elsif ($k eq 'sumeq') {
            invalid($w, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_ROW) if @$r < 3;
            push @out, [ $k, [ map { $col->($_, $w) } @$r[ 1 .. $#$r ] ], undef ];
        } elsif ($k eq 'prodeq') {
            invalid($w, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_ROW) if @$r != 4;
            push @out, [ $k, [ map { $col->($_, $w) } @$r[ 1 .. $#$r ] ], undef ];
        } elsif ($k eq 'reqif') {
            invalid($w, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_ROW) if @$r != 4;
            push @out, [ $k, [ $col->($r->[1], $w), $col->($r->[3], $w) ], $r->[2] ];
        } else {
            invalid($w, undef, HikariKit::Validate::ErrorCodes::BAD_RULE_ROW) if @$r < 3;
            push @out, [ $k, [ map { $col->($_, $w) } @$r[ 1 .. $#$r ] ], undef ];
        }
    }
    return \@out;
}

# 比べるための値にする。n 数（[値, 桁数]）・d 日付・s 文字列。読めなければ undef
sub _read_cmp {
    my ($v, $t) = @_;
    if ($t eq 'n') {
        my ($ok, $r) = try_hk(sub { [ read_number($v, 0) ] });
        return $ok ? $r : undef;
    }
    return _date_iso($v) if $t eq 'd';
    return $v;
}

sub _cmp {
    my ($a, $b, $t) = @_;
    return dec_cmp($a, $b) if $t eq 'n';
    return $a cmp $b;
}

sub table_check_rows {
    my ($table, $rr, $options) = @_;
    my $o = parse_opts($options, [qw(header trim)]);
    my ($header, $trim) = (opt_int($o, 'header', 0, 1, 0), opt_int($o, 'trim', 0, 1, 0));
    my $rules = _prep_row_rules($rr);
    my @out;
    for my $ir (@{ data_rows($table, $header) }) {
        my ($ri, $row) = @$ir;
        for my $rule (@$rules) {
            my ($k, $cols, $extra) = @$rule;
            my @vals = map { my $v = cell($row, $_); $trim ? strip($v) : $v } @$cols;
            my $err = sub {
                my ($code) = @_;
                push @out, [ "$ri", join('+', @$cols), "$code", $REASONS{$code}, join(',', @vals) ];
            };
            if ($k eq 'le' || $k eq 'lt' || $k eq 'eq' || $k eq 'ne') {
                my ($a, $b) = @vals;
                next if strip($a) eq '' || strip($b) eq '';
                my ($x, $y) = (_read_cmp($a, $extra), _read_cmp($b, $extra));
                if (!defined $x || !defined $y) { $err->(185); next }
                my $c = _cmp($x, $y, $extra);
                my $bad = $k eq 'le' ? $c > 0 : $k eq 'lt' ? $c >= 0 : $k eq 'eq' ? $c != 0 : $c == 0;
                $err->($k eq 'le' ? 181 : $k eq 'lt' ? 182 : $k eq 'eq' ? 183 : 184) if $bad;
            } elsif ($k eq 'sumeq') {
                next if strip($vals[0]) eq '';
                my ($ok, $tot, @parts) = try_hk(sub { ([ read_number($vals[0], 0) ], map { [ read_number($_, 0) ] } grep { strip($_) ne '' } @vals[ 1 .. $#vals ]) });
                if (!$ok) { $err->(185); next }
                my ($s, $sc) = sum_scaled([ @parts, [ 0, 0 ] ], 0);
                $err->(186) if dec_cmp($tot, [ $s, $sc ]) != 0;
            } elsif ($k eq 'prodeq') {
                next if grep { strip($_) eq '' } @vals;
                my ($ok, @n) = try_hk(sub { map { [ read_number($_, 0) ] } @vals });
                if (!$ok) { $err->(185); next }
                my ($tot, $a, $b) = @n;
                $err->(187) if dec_cmp($tot, [ HikariKit::Bizcore::imul($a->[0], $b->[0]), $a->[1] + $b->[1] ]) != 0;
            } elsif ($k eq 'reqif') {
                $err->(188) if $vals[0] eq $extra && strip($vals[1]) eq '';
            } else {
                $err->(189) unless grep { strip($_) ne '' } @vals;
            }
        }
    }
    return \@out;
}

sub table_check_sum {
    my ($detail, $totals, $spec) = @_;
    my $o = parse_opts($spec, [qw(key value tkey tvalue header total_header trim)], [qw(key value tkey tvalue)]);
    my @cs;
    for my $name (qw(key value tkey tvalue)) {
        my $v = $o->{$name};
        invalid($name, undef, HikariKit::Validate::ErrorCodes::BAD_SUM_COLUMN) if !isdig($v) || length($v) > 4 || substr($v, 0, 1) eq '0' || $v > MAX_COLS;
        push @cs, 0 + $v;
    }
    my ($kcol, $vcol, $tkcol, $tvcol) = @cs;
    my ($h, $th, $trim) = (opt_int($o, 'header', 0, 1, 0), opt_int($o, 'total_header', 0, 1, 0), opt_int($o, 'trim', 0, 1, 0));
    my $key = sub { my ($r, $c) = @_; my $v = cell($r, $c); return $trim ? strip($v) : $v };
    my (%sums, @bad_rows);
    for my $ir (@{ data_rows($detail, $h) }) {
        my ($ri, $r) = @$ir;
        my $k = $key->($r, $kcol);
        my $v = cell($r, $vcol);
        if (strip($v) eq '') { $sums{$k} ||= []; next }
        my ($ok, @n) = try_hk(sub { [ read_number($v, 0) ] });
        $sums{$k} ||= [];
        if ($ok) { push @{ $sums{$k} }, $n[0] }
        else { push @bad_rows, $ri }
    }
    my @out203 = map { [ "$_", "$vcol", '203', $REASONS{203}, cell($detail->[ $_ - 1 ], $vcol) ] } @bad_rows;
    my (%tkeys, @e201, @t203);
    for my $ir (@{ data_rows($totals, $th) }) {
        my ($ri, $r) = @$ir;
        my $k = $key->($r, $tkcol);
        $tkeys{$k} = 1;
        my $tv = cell($r, $tvcol);
        next if strip($tv) eq '';
        my ($ok, @n) = try_hk(sub { [ read_number($tv, 0) ] });
        if (!$ok) { push @t203, [ "$ri", "$tvcol", '203', $REASONS{203}, $tv ]; next }
        my ($s, $sc) = sum_scaled([ @{ $sums{$k} || [] }, [ 0, 0 ] ], 0);
        push @e201, [ "$ri", "$tvcol", '201', $REASONS{201}, $tv . '/' . fmt_dec($s, $sc) ] if dec_cmp($n[0], [ $s, $sc ]) != 0;
    }
    my @e202 = map { [ "$_->[0]", "$kcol", '202', $REASONS{202}, cell($_->[1], $kcol) ] }
        grep { !$tkeys{ $key->($_->[1], $kcol) } } @{ data_rows($detail, $h) };
    return [ @e201, @e202, @out203, @t203 ];
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Validate',
    rule_check_rules => [HikariKit::Validate::ErrorCodes::LOOK_RULE_CHECK_RULES, HikariKit::Validate::ErrorCodes::LOOK_RULE_CHECK_RULES_T],
    rule_check_value => [HikariKit::Validate::ErrorCodes::LOOK_RULE_CHECK_VALUE, HikariKit::Validate::ErrorCodes::LOOK_RULE_CHECK_VALUE_T],
    table_check => [HikariKit::Validate::ErrorCodes::LOOK_TABLE_CHECK, HikariKit::Validate::ErrorCodes::LOOK_TABLE_CHECK_T],
    table_check_ref => [HikariKit::Validate::ErrorCodes::LOOK_TABLE_CHECK_REF, HikariKit::Validate::ErrorCodes::LOOK_TABLE_CHECK_REF_T],
    table_check_rows => [HikariKit::Validate::ErrorCodes::LOOK_TABLE_CHECK_ROWS, HikariKit::Validate::ErrorCodes::LOOK_TABLE_CHECK_ROWS_T],
    table_check_sum => [HikariKit::Validate::ErrorCodes::LOOK_TABLE_CHECK_SUM, HikariKit::Validate::ErrorCodes::LOOK_TABLE_CHECK_SUM_T],
    table_find_duplicates => [HikariKit::Validate::ErrorCodes::LOOK_TABLE_FIND_DUPLICATES, HikariKit::Validate::ErrorCodes::LOOK_TABLE_FIND_DUPLICATES_T],
    table_summary => [HikariKit::Validate::ErrorCodes::LOOK_TABLE_SUMMARY, HikariKit::Validate::ErrorCodes::LOOK_TABLE_SUMMARY_T],
    value_compare_decimal => [HikariKit::Validate::ErrorCodes::LOOK_VALUE_COMPARE_DECIMAL, HikariKit::Validate::ErrorCodes::LOOK_VALUE_COMPARE_DECIMAL_T],
    value_is_charset => [HikariKit::Validate::ErrorCodes::LOOK_VALUE_IS_CHARSET, HikariKit::Validate::ErrorCodes::LOOK_VALUE_IS_CHARSET_T],
    value_is_date => [HikariKit::Validate::ErrorCodes::LOOK_VALUE_IS_DATE, HikariKit::Validate::ErrorCodes::LOOK_VALUE_IS_DATE_T],
    value_is_decimal => [HikariKit::Validate::ErrorCodes::LOOK_VALUE_IS_DECIMAL, HikariKit::Validate::ErrorCodes::LOOK_VALUE_IS_DECIMAL_T],
    value_is_email => [HikariKit::Validate::ErrorCodes::LOOK_VALUE_IS_EMAIL, HikariKit::Validate::ErrorCodes::LOOK_VALUE_IS_EMAIL_T],
    value_is_postal => [HikariKit::Validate::ErrorCodes::LOOK_VALUE_IS_POSTAL, HikariKit::Validate::ErrorCodes::LOOK_VALUE_IS_POSTAL_T],
    value_is_time => [HikariKit::Validate::ErrorCodes::LOOK_VALUE_IS_TIME, HikariKit::Validate::ErrorCodes::LOOK_VALUE_IS_TIME_T],
    value_matches_mask => [HikariKit::Validate::ErrorCodes::LOOK_VALUE_MATCHES_MASK, HikariKit::Validate::ErrorCodes::LOOK_VALUE_MATCHES_MASK_T],
);

1;
