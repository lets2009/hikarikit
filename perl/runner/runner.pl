#!/usr/bin/env perl
# JP Hikari Kit Perl 版の実行役（ランナー）。取り決めは docs/runner-protocol.md。
#
# 標準入力から 1 行ずつ「関数の id<TAB>引数…」を受け取り、1 行ずつ「OK<TAB>値」か
# 「ERR<TAB>!エラー<TAB>メッセージ」を返す。コアモジュールだけ・Perl 5.16 以上。
# hikarikit に無いモジュール（組み立てで外されたもの）の関数は表に入れず、!PROTOCOL で断る。
#
# 使い方: perl runner/runner.pl          （perl/ フォルダの中から。どこからでも可）
use strict;
use warnings;
no warnings 'recursion';    # 子の系統は 100 世代まで（再帰が 100 段を超えても警告しない）
use utf8;
use Encode ();
use File::Spec;
use FindBin;
use Scalar::Util ();

BEGIN {
    # 実行役は perl/runner/ にあり、モジュールは perl/lib/ にある。
    unshift @INC, File::Spec->catdir($FindBin::Bin, File::Spec->updir, 'lib');
}

my $VERSION_TEXT = '1.0.0';
my $NULL = '!NULL';

# ---------------------------------------------------------------------------
# 例外
# ---------------------------------------------------------------------------

# 実行役が自分で返すエラー（!PROTOCOL: 取り決めの誤り / それ以外: 表記 code を持つ）
{
    package Runner::Protocol;
    sub new { my ($c, $m) = @_; return bless { message => $m }, $c }
    sub message { $_[0]->{message} }
}

sub protocol { die Runner::Protocol->new($_[0]) }

sub invalid {    # その言語の「不正な引数」と同じ（!INVALID）。第 2 引数はエラー番号
    require HikariKit::Error;
    HikariKit::Error->throw(kind => 'INVALID', message => $_[0], error_code => $_[1]);
}

# ---------------------------------------------------------------------------
# 値の読み書き（docs/runner-protocol.md「値の書き方」）
# ---------------------------------------------------------------------------

sub unescape {    # 文字列の \t \n \r \\ をもどす（ほかの「\」はそのまま）
    my ($s) = @_;
    return $s unless index($s, '\\') >= 0;
    my %m = (t => "\t", n => "\n", r => "\r", '\\' => '\\');
    $s =~ s/\\([tnr\\])/$m{$1}/g;
    return $s;
}

sub escape {
    my ($s) = @_;
    $s =~ s/\\/\\\\/g;
    $s =~ s/\t/\\t/g;
    $s =~ s/\n/\\n/g;
    $s =~ s/\r/\\r/g;
    return $s;
}

# 表・リスト用: 「\」で始まる 2 文字（\; \| \\）を 1 つとして区切る。要素の「\」はまだ外さない。
sub split_unescaped {
    my ($s, $sep) = @_;
    my (@parts, $cur);
    $cur = '';
    my $i = 0;
    my $n = length $s;
    while ($i < $n) {
        my $c = substr($s, $i, 1);
        if ($c eq '\\' && $i + 1 < $n) {
            $cur .= substr($s, $i, 2);
            $i += 2;
        } elsif ($c eq $sep) {
            push @parts, $cur;
            $cur = '';
            $i++;
        } else {
            $cur .= $c;
            $i++;
        }
    }
    push @parts, $cur;
    return @parts;
}

sub cell_unescape {
    my ($s) = @_;
    my %m = (';' => ';', '|' => '|', '\\' => '\\', t => "\t", n => "\n", r => "\r");
    $s =~ s/\\([;|\\tnr])/$m{$1}/g;
    return $s;
}

sub cell_escape {
    my ($s) = @_;
    $s =~ s/\\/\\\\/g;
    $s =~ s/;/\\;/g;
    $s =~ s/\|/\\|/g;
    $s =~ s/\t/\\t/g;
    $s =~ s/\n/\\n/g;
    $s =~ s/\r/\\r/g;
    return $s;
}

sub parse_table {
    my ($s) = @_;
    return [] if $s eq '';
    return [ map { [ map { cell_unescape($_) } split_unescaped($_, '|') ] } split_unescaped($s, ';') ];
}

sub format_table {
    my ($rows) = @_;
    return join ';', map { my $r = $_; join '|', map { cell_escape(defined $_ ? $_ : '') } @$r } @$rows;
}

sub valid_date {
    my ($s) = @_;
    return 0 unless $s =~ /\A([0-9]{4})-([0-9]{2})-([0-9]{2})\z/;
    my ($y, $m, $d) = ($1 + 0, $2 + 0, $3 + 0);
    return 0 if $y < 1 || $m < 1 || $m > 12 || $d < 1;
    my @dim = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31);
    my $leap = ($y % 4 == 0 && $y % 100 != 0) || $y % 400 == 0;
    my $max = $m == 2 && $leap ? 29 : $dim[$m - 1];
    return $d <= $max;
}

sub parse_value {    # 型 t（int long string bool date enum bytes table list:型）の文字列を値にする
    my ($t, $s) = @_;
    if ($t =~ /\Alist:(.+)\z/) {
        my $item = $1;
        return [] if $s eq '';
        return [ map { parse_value($item, cell_unescape($_)) } split_unescaped($s, '|') ];
    }
    if ($t eq 'int' || $t eq 'long' || $t eq 'enum') {
        protocol("整数ではありません: $s") unless $s =~ /\A-?[0-9]+\z/;
        my ($sign, $digits) = $s =~ /\A(-?)0*([0-9]+?)\z/;
        $digits = '0' if $digits eq '';
        $sign = '' if $digits eq '0';
        # int・enum は 32 ビット、long は 64 ビットに入る値だけ（外は !PROTOCOL）。桁と文字列で比べる（浮動小数点にしない）
        my $lim = $t eq 'long' ? ($sign eq '-' ? '9223372036854775808' : '9223372036854775807')
                               : ($sign eq '-' ? '2147483648' : '2147483647');
        protocol("整数の範囲を超えています: $s")
            if length($digits) > length($lim) || (length($digits) == length($lim) && $digits gt $lim);
        return $sign . $digits;
    }
    return unescape($s) if $t eq 'string';
    if ($t eq 'bool') {
        protocol("true / false ではありません: $s") unless $s eq 'true' || $s eq 'false';
        return $s eq 'true' ? 1 : 0;
    }
    if ($t eq 'date') {
        protocol("日付（YYYY-MM-DD）ではありません: $s") unless $s =~ /\A[0-9]{4}-[0-9]{2}-[0-9]{2}\z/;
        # 形（YYYY-MM-DD）は合うが存在しない日（2100-02-29・0000-01-01 など）は、取り決めどおり !INVALID（!PROTOCOL ではない）
        invalid("存在しない日付です: $s", 'HK-COM-0002') unless valid_date($s);
        return $s;
    }
    if ($t eq 'bytes') {
        protocol('16 進（小文字・偶数桁）ではありません') unless $s =~ /\A(?:[0-9a-f]{2})*\z/;
        return pack 'H*', $s;
    }
    return parse_table($s) if $t eq 'table';
    protocol("知らない型: $t");
}

sub format_value {
    my ($t, $v) = @_;
    return $NULL unless defined $v;
    if ($t =~ /\Alist:(.+)\z/) {
        my $item = $1;
        return join '|', map { format_value($item, $_) } @$v;
    }
    return "$v" if $t eq 'int' || $t eq 'long' || $t eq 'enum';
    return escape("$v") if $t eq 'string';
    return $v ? 'true' : 'false' if $t eq 'bool';
    return "$v" if $t eq 'date';
    return unpack('H*', $v) if $t eq 'bytes';
    return format_table($v) if $t eq 'table';
    protocol("知らない型: $t");
}

# ---------------------------------------------------------------------------
# 関数の表: id => [引数の型の並び, 戻り値の型, 関数]。型の末尾 ? は省略可。
# ---------------------------------------------------------------------------

# 列挙: 番号 => 値 の表から探す。無ければ INVALID。
sub enum_of {
    my ($table, $code) = @_;
    return $table->{$code} if exists $table->{$code};
    invalid("列挙の番号が不正です: $code", 'HK-COM-0001');
}

sub try_require {
    for my $m (@_) {
        (my $f = "$m.pm") =~ s{::}{/}g;
        return 0 unless eval { require $f; 1 };
    }
    return 1;
}

sub load_dates {
    my %styles = (0 => 'kanji', 1 => 'kanji_num', 2 => 'alpha', 3 => 'alpha_pad');
    my $cal = sub {
        return HikariKit::Dates::BusinessCalendar->new(flags => $_[0], closed_days => $_[1]);
    };
    my $adjust = sub { return HikariKit::Dates::adjust_of_code($_[0]) };
    return {
        'dates.wareki.format' => ['date enum', 'string', sub { HikariKit::Dates::wareki_format($_[0], enum_of(\%styles, $_[1])) }],
        'dates.wareki.parse' => ['string', 'date', sub { HikariKit::Dates::wareki_parse($_[0]) }],
        'dates.holidays.name_of' => ['date', 'string', sub { HikariKit::Dates::holiday_name($_[0]) }],
        'dates.holidays.is_holiday' => ['date', 'bool', sub { HikariKit::Dates::is_holiday($_[0]) }],
        'dates.business_calendar.is_business_day' => ['date int list:date', 'bool',
            sub { $cal->($_[1], $_[2])->is_business_day($_[0]) }],
        'dates.business_calendar.add_business_days' => ['date int int list:date', 'date',
            sub { $cal->($_[2], $_[3])->add_business_days($_[0], $_[1]) }],
        'dates.business_calendar.adjust' => ['date enum int list:date', 'date',
            sub { $cal->($_[2], $_[3])->adjust($_[0], $adjust->($_[1])) }],
        'dates.business_calendar.count_business_days' => ['date date int list:date', 'int',
            sub { $cal->($_[2], $_[3])->count_business_days($_[0], $_[1]) }],
        'dates.business_calendar.payment_date' => ['date int int int enum int list:date', 'date',
            sub { $cal->($_[5], $_[6])->payment_date($_[0], $_[1], $_[2], $_[3], $adjust->($_[4])) }],
        'dates.business_calendar.nth_business_day_of_month' => ['int int int int list:date', 'date',
            sub { $cal->($_[3], $_[4])->nth_business_day_of_month($_[0], $_[1], $_[2]) }],
        'dates.ages.age' => ['date date', 'int', sub { HikariKit::Dates::age($_[0], $_[1]) }],
        'dates.ages.school_entry_year' => ['date', 'int', sub { HikariKit::Dates::school_entry_year($_[0]) }],
    };
}

sub load_text {
    return {
        'text.kana.to_hankaku' => ['string int', 'string', sub { HikariKit::Text::to_hankaku($_[0], $_[1]) }],
        'text.kana.to_zenkaku' => ['string int', 'string', sub { HikariKit::Text::to_zenkaku($_[0], $_[1]) }],
        'text.kana.hiragana_to_katakana' => ['string', 'string', sub { HikariKit::Text::hiragana_to_katakana($_[0]) }],
        'text.kana.katakana_to_hiragana' => ['string', 'string', sub { HikariKit::Text::katakana_to_hiragana($_[0]) }],
        'text.zengin.to_zengin' => ['string bool', 'string', sub { HikariKit::Text::to_zengin($_[0], $_[1]) }],
        'text.zengin.to_zengin_bytes' => ['string bool', 'bytes', sub { HikariKit::Text::to_zengin_bytes($_[0], $_[1]) }],
        'text.zengin.account_name' => ['string bool', 'string', sub { HikariKit::Text::account_name($_[0], $_[1]) }],
        'text.cp932.find_non_cp932' => ['string', 'int', sub { HikariKit::Text::find_non_cp932($_[0]) }],
        'text.cp932.is_cp932' => ['string', 'bool', sub { HikariKit::Text::is_cp932($_[0]) }],
        'text.cp932.to_cp932_safe' => ['string', 'string', sub { HikariKit::Text::to_cp932_safe($_[0]) }],
    };
}

sub load_number {
    my %t;
    my @s_bool = qw(is_valid_my_number is_valid_corporate_number is_valid_invoice_number is_valid_gtin is_valid_luhn);
    my @s_int = qw(my_number_check_digit corporate_number_check_digit gtin_check_digit luhn_check_digit);
    for my $n (@s_bool) {
        no strict 'refs';
        my $f = \&{"HikariKit::Number::$n"};
        $t{"number.check_digits.$n"} = ['string', 'bool', sub { $f->($_[0]) }];
    }
    for my $n (@s_int) {
        no strict 'refs';
        my $f = \&{"HikariKit::Number::$n"};
        $t{"number.check_digits.$n"} = ['string', 'int', sub { $f->($_[0]) }];
    }
    $t{'number.check_digits.normalize'} = ['string', 'string', sub { HikariKit::Number::normalize($_[0]) }];
    $t{'number.phone_numbers.format_phone'} = ['string', 'string', sub { HikariKit::Number::format_phone($_[0]) }];
    $t{'number.phone_numbers.is_valid_phone'} = ['string', 'bool', sub { HikariKit::Number::is_valid_phone($_[0]) }];
    $t{'number.phone_numbers.format_postal_code'} = ['string', 'string', sub { HikariKit::Number::format_postal_code($_[0]) }];
    $t{'number.public_codes.prefecture_name'} = ['string', 'string', sub { HikariKit::Number::prefecture_name($_[0]) }];
    $t{'number.public_codes.is_valid_local_government_code'} = ['string', 'bool',
        sub { HikariKit::Number::is_valid_local_government_code($_[0]) }];
    $t{'number.public_codes.local_government_code_check_digit'} = ['string', 'int',
        sub { HikariKit::Number::local_government_code_check_digit($_[0]) }];
    $t{'number.public_codes.is_valid_school_code'} = ['string bool', 'bool',
        sub { HikariKit::Number::is_valid_school_code($_[0], $_[1]) }];
    $t{'number.public_codes.school_code_check_digit'} = ['string', 'int',
        sub { HikariKit::Number::school_code_check_digit($_[0]) }];
    $t{'number.public_codes.is_valid_insurer_number'} = ['string', 'bool',
        sub { HikariKit::Number::is_valid_insurer_number($_[0]) }];
    $t{'number.public_codes.insurer_number_check_digit'} = ['string', 'int',
        sub { HikariKit::Number::insurer_number_check_digit($_[0]) }];
    return \%t;
}

sub invoice_cell {
    my ($v) = @_;
    require HikariKit::Money::ErrorCodes;
    my $code = HikariKit::Money::ErrorCodes::CELL_NOT_INTEGER();
    invalid("税率・金額が整数ではありません: $v", $code) unless $v =~ /\A-?[0-9]+\z/;
    my ($sign, $digits) = $v =~ /\A(-?)0*([0-9]+?)\z/;
    $digits = '0' if $digits eq '';
    $sign = '' if $digits eq '0';
    my $lim = $sign eq '-' ? '9223372036854775808' : '9223372036854775807';
    invalid("税率・金額が 64 ビットに入りません: $v", $code)
        if length($digits) > 19 || (length($digits) == 19 && $digits gt $lim);
    return $sign . $digits;
}

sub load_money {
    my %modes = map { $_ => $_ } 0 .. 3;
    my $mode = sub { enum_of(\%modes, $_[0]) };
    my $invoice = sub {
        my ($rows, $inclusive, $m) = @_;
        my $md = $mode->($m);    # 列挙の番号が先（docs/boundary-rules.md の 4）
        # 行の順に: 列の数（!PROTOCOL）→ 欄の中身（!INVALID）。欄は引数の long と同じ書き方（ASCII の -?[0-9]+・64 ビット）
        my @lines;
        for my $r (@$rows) {
            protocol('行は 税率|金額 の 2 列です') unless @$r == 2;
            push @lines, [ map { invoice_cell($_) } @$r ];
        }
        my $out = HikariKit::Money::invoice(\@lines, $inclusive, $md);
        return [ map { [ @$_{qw(rate net tax gross)} ] } @$out ];
    };
    return {
        'money.tax.round' => ['long long enum', 'long', sub { HikariKit::Money::round($_[0], $_[1], $mode->($_[2])) }],
        'money.tax.tax_of_net' => ['long int enum', 'long', sub { HikariKit::Money::tax_of_net($_[0], $_[1], $mode->($_[2])) }],
        'money.tax.gross_of_net' => ['long int enum', 'long', sub { HikariKit::Money::gross_of_net($_[0], $_[1], $mode->($_[2])) }],
        'money.tax.tax_in_gross' => ['long int enum', 'long', sub { HikariKit::Money::tax_in_gross($_[0], $_[1], $mode->($_[2])) }],
        'money.tax.net_of_gross' => ['long int enum', 'long', sub { HikariKit::Money::net_of_gross($_[0], $_[1], $mode->($_[2])) }],
        'money.tax.invoice' => ['table bool enum', 'table', $invoice],
        'money.kanji_numbers.to_kanji' => ['long', 'string', sub { HikariKit::Money::to_kanji($_[0]) }],
        'money.kanji_numbers.to_daiji' => ['long', 'string', sub { HikariKit::Money::to_daiji($_[0]) }],
        'money.kanji_numbers.receipt_amount' => ['long', 'string', sub { HikariKit::Money::receipt_amount($_[0]) }],
        'money.kanji_numbers.with_commas' => ['long', 'string', sub { HikariKit::Money::with_commas($_[0]) }],
    };
}

sub load_nayose {
    return {
        'nayose.nayose.normalize_text' => ['string int', 'string', sub { HikariKit::Nayose::normalize_text($_[0], $_[1]) }],
        'nayose.nayose.normalize_company' => ['string int enum', 'string',
            sub { HikariKit::Nayose::normalize_company($_[0], $_[1], $_[2]) }],
        'nayose.nayose.company_parts' => ['string', 'table', sub {
            my $p = HikariKit::Nayose::company_parts($_[0]);
            return [ [ $p->{type}, $p->{position}, $p->{body} ] ];
        }],
        'nayose.nayose.normalize_person' => ['string int', 'string', sub { HikariKit::Nayose::normalize_person($_[0], $_[1]) }],
        'nayose.nayose.normalize_kana' => ['string int', 'string', sub { HikariKit::Nayose::normalize_kana($_[0], $_[1]) }],
        'nayose.nayose.normalize_address' => ['string int', 'string', sub { HikariKit::Nayose::normalize_address($_[0], $_[1]) }],
        'nayose.nayose.standard_kanji' => ['string', 'string', sub { HikariKit::Nayose::standard_kanji($_[0]) }],
    };
}

sub load_doitsu {
    return {
        'doitsu.score.pair' => ['list:string list:string string', 'string',
            sub { HikariKit::Doitsu::score_to_string(HikariKit::Doitsu::score_pair($_[0], $_[1], $_[2])) }],
        'doitsu.cluster.group' => ['table string', 'table',
            sub { [ map { HikariKit::Doitsu::group_to_list($_) } @{ HikariKit::Doitsu::cluster_group($_[0], $_[1]) } ] }],
        'doitsu.cluster.pairs' => ['table string', 'table',
            sub { [ map { HikariKit::Doitsu::pair_to_list($_) } @{ HikariKit::Doitsu::cluster_pairs($_[0], $_[1]) } ] }],
    };
}

sub load_tsugo {
    return {
        'tsugo.match.reconcile' => ['table table string', 'table',
            sub { [ map { HikariKit::Tsugo::row_to_list($_) } @{ HikariKit::Tsugo::reconcile($_[0], $_[1], $_[2]) } ] }],
        'tsugo.match.summary' => ['table', 'string', sub {
            HikariKit::Tsugo::summary([ map { { status => $_->[0], left => 0, right => 0, columns => '' } } @{ $_[0] } ])
        }],
        'tsugo.combination.find' => ['list:long long string', 'string',
            sub { join '|', @{ HikariKit::Tsugo::find($_[0], $_[1], $_[2]) } }],
    };
}

sub load_dates_calc {
    return {
        'dates.calc.weekday' => ['date enum', 'int', sub { HikariKit::DatesCalc::weekday($_[0], $_[1]) }],
        'dates.calc.weekday_name' => ['date enum', 'string', sub { HikariKit::DatesCalc::weekday_name($_[0], $_[1]) }],
        'dates.calc.is_weekend' => ['date', 'bool', sub { HikariKit::DatesCalc::is_weekend($_[0]) }],
        'dates.calc.next_weekday' => ['date enum bool', 'date', sub { HikariKit::DatesCalc::next_weekday($_[0], $_[1], $_[2]) }],
        'dates.calc.prev_weekday' => ['date enum bool', 'date', sub { HikariKit::DatesCalc::prev_weekday($_[0], $_[1], $_[2]) }],
        'dates.calc.nth_weekday' => ['int int int enum', 'date', sub { HikariKit::DatesCalc::nth_weekday($_[0], $_[1], $_[2], $_[3]) }],
        'dates.calc.add_days' => ['date int', 'date', sub { HikariKit::DatesCalc::add_days($_[0], $_[1]) }],
        'dates.calc.add_weeks' => ['date int', 'date', sub { HikariKit::DatesCalc::add_weeks($_[0], $_[1]) }],
        'dates.calc.add_months' => ['date int enum', 'date', sub { HikariKit::DatesCalc::add_months($_[0], $_[1], $_[2]) }],
        'dates.calc.add_years' => ['date int enum', 'date', sub { HikariKit::DatesCalc::add_years($_[0], $_[1], $_[2]) }],
        'dates.calc.add_ymd' => ['date int int int enum', 'date',
            sub { HikariKit::DatesCalc::add_ymd($_[0], $_[1], $_[2], $_[3], $_[4]) }],
        'dates.calc.diff_days' => ['date date', 'int', sub { HikariKit::DatesCalc::diff_days($_[0], $_[1]) }],
        'dates.calc.diff_weeks' => ['date date', 'int', sub { HikariKit::DatesCalc::diff_weeks($_[0], $_[1]) }],
        'dates.calc.diff_months' => ['date date', 'int', sub { HikariKit::DatesCalc::diff_months($_[0], $_[1]) }],
        'dates.calc.diff_years' => ['date date', 'int', sub { HikariKit::DatesCalc::diff_years($_[0], $_[1]) }],
        'dates.calc.diff_ymd' => ['date date', 'list:int', sub { HikariKit::DatesCalc::diff_ymd($_[0], $_[1]) }],
        'dates.calc.first_of_month' => ['date', 'date', sub { HikariKit::DatesCalc::first_of_month($_[0]) }],
        'dates.calc.end_of_month' => ['date', 'date', sub { HikariKit::DatesCalc::end_of_month($_[0]) }],
        'dates.calc.days_in_month' => ['int int', 'int', sub { HikariKit::DatesCalc::days_in_month($_[0], $_[1]) }],
        'dates.calc.is_leap_year' => ['int', 'bool', sub { HikariKit::DatesCalc::is_leap_year($_[0]) }],
        'dates.calc.day_of_year' => ['date', 'int', sub { HikariKit::DatesCalc::day_of_year($_[0]) }],
        'dates.calc.add_year_month' => ['string int', 'string', sub { HikariKit::DatesCalc::add_year_month($_[0], $_[1]) }],
        'dates.calc.diff_year_month' => ['string string', 'int', sub { HikariKit::DatesCalc::diff_year_month($_[0], $_[1]) }],
        'dates.calc.list_year_months' => ['string string', 'list:string',
            sub { HikariKit::DatesCalc::list_year_months($_[0], $_[1]) }],
        'dates.calc.week_start' => ['date enum', 'date', sub { HikariKit::DatesCalc::week_start($_[0], $_[1]) }],
        'dates.calc.week_end' => ['date enum', 'date', sub { HikariKit::DatesCalc::week_end($_[0], $_[1]) }],
        'dates.calc.iso_week' => ['date', 'int', sub { HikariKit::DatesCalc::iso_week($_[0]) }],
        'dates.calc.iso_week_year' => ['date', 'int', sub { HikariKit::DatesCalc::iso_week_year($_[0]) }],
        'dates.calc.week_of_month' => ['date enum', 'int', sub { HikariKit::DatesCalc::week_of_month($_[0], $_[1]) }],
        'dates.calc.fiscal_year' => ['date int', 'int', sub { HikariKit::DatesCalc::fiscal_year($_[0], $_[1]) }],
        'dates.calc.fiscal_year_start' => ['int int', 'date', sub { HikariKit::DatesCalc::fiscal_year_start($_[0], $_[1]) }],
        'dates.calc.fiscal_year_end' => ['int int', 'date', sub { HikariKit::DatesCalc::fiscal_year_end($_[0], $_[1]) }],
        'dates.calc.fiscal_quarter' => ['date int', 'int', sub { HikariKit::DatesCalc::fiscal_quarter($_[0], $_[1]) }],
        'dates.calc.quarter_start' => ['date int', 'date', sub { HikariKit::DatesCalc::quarter_start($_[0], $_[1]) }],
        'dates.calc.quarter_end' => ['date int', 'date', sub { HikariKit::DatesCalc::quarter_end($_[0], $_[1]) }],
        'dates.calc.fiscal_half' => ['date int', 'int', sub { HikariKit::DatesCalc::fiscal_half($_[0], $_[1]) }],
        'dates.calc.overlaps' => ['date date date date', 'bool', sub { HikariKit::DatesCalc::overlaps(@_[0 .. 3]) }],
        'dates.calc.overlap_days' => ['date date date date', 'int', sub { HikariKit::DatesCalc::overlap_days(@_[0 .. 3]) }],
        'dates.calc.list_days' => ['date date int', 'list:date', sub { HikariKit::DatesCalc::list_days($_[0], $_[1], $_[2]) }],
        'dates.calc.is_valid_date' => ['string', 'bool', sub { HikariKit::DatesCalc::is_valid_date($_[0]) }],
        'dates.wareki.era_of' => ['date', 'string', sub { HikariKit::DatesCalc::era_of($_[0]) }],
        'dates.wareki.era_year' => ['date', 'int', sub { HikariKit::DatesCalc::era_year($_[0]) }],
        'dates.wareki.eras' => ['', 'table', sub { HikariKit::DatesCalc::eras() }],
        'dates.wareki.to_seireki' => ['string int', 'int', sub { HikariKit::DatesCalc::to_seireki($_[0], $_[1]) }],
        'dates.wareki.year_from_code' => ['string enum', 'int', sub { HikariKit::DatesCalc::year_from_code($_[0], $_[1]) }],
        'dates.wareki.from_code' => ['string enum', 'date', sub { HikariKit::DatesCalc::from_code($_[0], $_[1]) }],
        'dates.wareki.to_code' => ['date enum', 'string', sub { HikariKit::DatesCalc::to_code($_[0], $_[1]) }],
        'dates.wareki.code_to_ymd' => ['string enum', 'string', sub { HikariKit::DatesCalc::code_to_ymd($_[0], $_[1]) }],
        'dates.wareki.ymd_to_code' => ['string enum', 'string', sub { HikariKit::DatesCalc::ymd_to_code($_[0], $_[1]) }],
        'dates.wareki.format_with_rule' => ['date enum enum', 'string', sub { HikariKit::DatesCalc::format_with_rule($_[0], $_[1], $_[2]) }],
        'dates.calc.eto_of_year' => ['int', 'string', sub { HikariKit::DatesCalc::eto_of_year($_[0]) }],
        'dates.calc.eto_of_day' => ['date', 'string', sub { HikariKit::DatesCalc::eto_of_day($_[0]) }],
        'dates.ages.school_grade' => ['date date', 'int', sub { HikariKit::DatesCalc::school_grade($_[0], $_[1]) }],
    };
}

sub load_dates_text {
    return {
        'dates.text.parse_date' => ['string', 'date', sub { HikariKit::DatesText::parse_date($_[0]) }],
        'dates.text.format_date' => ['date string', 'string', sub { HikariKit::DatesText::format_date($_[0], $_[1]) }],
        'dates.text.format_range' => ['date date enum', 'string', sub { HikariKit::DatesText::format_range($_[0], $_[1], $_[2]) }],
        'dates.text.parse_year_month' => ['string', 'string', sub { HikariKit::DatesText::parse_year_month($_[0]) }],
        'dates.text.format_year_month' => ['string enum', 'string', sub { HikariKit::DatesText::format_year_month($_[0], $_[1]) }],
    };
}

sub load_dates_calendar {
    return {
        'dates.calendar.normalize' => ['string', 'string', sub { HikariKit::DatesCalendar::normalize($_[0]) }],
        'dates.calendar.is_business_day' => ['date string', 'bool', sub { HikariKit::DatesCalendar::is_business_day($_[0], $_[1]) }],
        'dates.calendar.closed_reason' => ['date string', 'string', sub { HikariKit::DatesCalendar::closed_reason($_[0], $_[1]) }],
        'dates.calendar.next_business_day' => ['date string', 'date', sub { HikariKit::DatesCalendar::next_business_day($_[0], $_[1]) }],
        'dates.calendar.prev_business_day' => ['date string', 'date', sub { HikariKit::DatesCalendar::prev_business_day($_[0], $_[1]) }],
        'dates.calendar.add_business_days' => ['date int string', 'date',
            sub { HikariKit::DatesCalendar::add_business_days($_[0], $_[1], $_[2]) }],
        'dates.calendar.adjust' => ['date enum string', 'date', sub { HikariKit::DatesCalendar::adjust($_[0], $_[1], $_[2]) }],
        'dates.calendar.count_business_days' => ['date date string', 'int',
            sub { HikariKit::DatesCalendar::count_business_days($_[0], $_[1], $_[2]) }],
        'dates.calendar.list_business_days' => ['date date string', 'list:date',
            sub { HikariKit::DatesCalendar::list_business_days($_[0], $_[1], $_[2]) }],
        'dates.calendar.list_closed_days' => ['date date string', 'table',
            sub { HikariKit::DatesCalendar::list_closed_days($_[0], $_[1], $_[2]) }],
        'dates.calendar.business_days_in_month' => ['int int string', 'int',
            sub { HikariKit::DatesCalendar::business_days_in_month($_[0], $_[1], $_[2]) }],
        'dates.calendar.nth_business_day' => ['int int int string', 'date',
            sub { HikariKit::DatesCalendar::nth_business_day($_[0], $_[1], $_[2], $_[3]) }],
        'dates.calendar.last_business_day' => ['int int string', 'date',
            sub { HikariKit::DatesCalendar::last_business_day($_[0], $_[1], $_[2]) }],
        'dates.calendar.add_business_minutes' => ['string int string string', 'string',
            sub { HikariKit::DatesCalendar::add_business_minutes($_[0], $_[1], $_[2], $_[3]) }],
        'dates.calendar.business_minutes_between' => ['string string string string', 'int',
            sub { HikariKit::DatesCalendar::business_minutes_between($_[0], $_[1], $_[2], $_[3]) }],
        'dates.holidays.list_year' => ['int', 'table', sub { HikariKit::DatesCalendar::holiday_list_year($_[0]) }],
        'dates.holidays.list_range' => ['date date', 'table', sub { HikariKit::DatesCalendar::holiday_list_range($_[0], $_[1]) }],
        'dates.holidays.next_holiday' => ['date', 'table', sub { [ HikariKit::DatesCalendar::next_holiday($_[0]) ] }],
    };
}

# モジュール名, 読み込むファイル, 表を作る関数。読み込めない（hikarikit に無い）モジュールは表に入れない。
my @MODULES = (
    ['dates',   [qw(HikariKit::Dates HikariKit::Dates::BusinessCalendar)], \&load_dates],
    ['text',    [qw(HikariKit::Text)],                                  \&load_text],
    ['number',  [qw(HikariKit::Number)],                                \&load_number],
    ['money',   [qw(HikariKit::Money)],                                 \&load_money],
    ['nayose',  [qw(HikariKit::Nayose)],                                \&load_nayose],
    ['doitsu',  [qw(HikariKit::Doitsu)],                                \&load_doitsu],
    ['tsugo',   [qw(HikariKit::Tsugo)],                                 \&load_tsugo],
    ['dates_calc',     [qw(HikariKit::DatesCalc)],                      \&load_dates_calc],
    ['dates_text',     [qw(HikariKit::DatesText)],                      \&load_dates_text],
    ['dates_calendar', [qw(HikariKit::DatesCalendar)],                  \&load_dates_calendar],
);

# 拡充の新しいモジュール（docs/porting-guide-4.md）は runner/mods/<モジュール>.pl に 1 つずつ置く。
# 各ファイルは { name => 'time', requires => [読み込むモジュール], table => sub { 関数の表 } } を返す。
# long の引数の −2^63 は !INVALID にする（docs/boundary-rules.md §3.1）。
my %LONG_MIN_INVALID;

sub load_expansion {
    my ($funcs, $missing) = @_;
    my $dir = File::Spec->catdir($FindBin::Bin, 'mods');
    return unless -d $dir;
    opendir(my $dh, $dir) or return;
    my @files = sort grep { /\.pl\z/ } readdir $dh;
    closedir $dh;
    for my $f (@files) {
        my $spec = do File::Spec->catfile($dir, $f);
        next unless ref $spec eq 'HASH';
        unless (try_require(@{ $spec->{requires} })) {
            push @$missing, $spec->{name};
            next;
        }
        # funcs => [ [id, 引数の型, 戻り値の型, 'パッケージ::関数'], ... ] か table => sub { { id => [型, 戻り値, sub] } }
        my $table = $spec->{table} ? $spec->{table}->() : {};
        for my $fn (@{ $spec->{funcs} || [] }) {
            my ($id, $types, $ret, $target) = @$fn;
            no strict 'refs';
            my $code = \&{$target};
            $table->{$id} = [ $types, $ret, sub { $code->(@_) } ];
        }
        for my $id (keys %$table) {
            my ($types, $ret, $fn) = @{ $table->{$id} };
            $funcs->{$id} = [ [ split ' ', $types ], $ret, $fn ];
            $LONG_MIN_INVALID{$id} = 1;
        }
    }
}

sub load_functions {
    my (%funcs, @missing);
    require HikariKit::Error;
    load_expansion(\%funcs, \@missing);
    for my $m (@MODULES) {
        my ($name, $files, $loader) = @$m;
        unless (try_require(@$files)) {
            push @missing, $name;
            next;
        }
        my $table = $loader->();
        for my $id (keys %$table) {
            my ($types, $ret, $fn) = @{ $table->{$id} };
            $funcs{$id} = [ [ split ' ', $types ], $ret, $fn ];
        }
    }
    return (\%funcs, \@missing);
}

# ---------------------------------------------------------------------------
# エラーの表記
# ---------------------------------------------------------------------------

sub error_code {
    my ($e) = @_;
    if (defined $e->record && defined $e->field) {
        return '!INVALID@' . $e->record . ':' . $e->field;    # 全銀ファイル
    }
    return '!INVALID@' . $e->index if defined $e->index;      # 文字
    return '!' . $e->kind . '@' . $e->where if defined $e->where;    # 会社のカレンダーの定義の誤り: !INVALID@yearly:2
    return '!' . $e->kind;                                    # 日付など: !RANGE !INVALID !PARSE
}

sub one_line {
    my ($s) = @_;
    $s = '' unless defined $s;
    $s =~ s/[\t\r\n]/ /g;
    return $s;
}

# ---------------------------------------------------------------------------
# 1 行の処理
# ---------------------------------------------------------------------------

sub handle {    # 返す 1 行（改行なし）。undef は終了
    my ($line, $funcs) = @_;
    return undef if $line eq '!quit';
    return join("\t", 'OK', 'hikarikit-runner', 'perl', $VERSION_TEXT, scalar(keys %$funcs)) if $line eq '!hello';
    return 'OK' . "\t" . join('|', sort keys %$funcs) if $line eq '!list';
    my @fields = split /\t/, $line, -1;
    my $fid = $fields[0];
    return "ERR\t!PROTOCOL\t" . one_line("この実行役にない関数です: $fid") unless exists $funcs->{$fid};
    my ($types, $ret, $fn) = @{ $funcs->{$fid} };
    my @raw = @fields[1 .. $#fields];
    my $required = 0;
    for my $i (0 .. $#$types) {
        $required = $i + 1 unless $types->[$i] =~ /\?\z/;
    }
    if (@raw < $required || @raw > @$types) {
        return "ERR\t!PROTOCOL\t" . one_line(sprintf '引数の数が違います（%d〜%d 個。受け取ったのは %d 個）',
            $required, scalar(@$types), scalar(@raw));
    }
    my @args;
    my $perr;
    eval {
        for my $i (0 .. $#$types) {
            my $t = $types->[$i];
            my $optional = $t =~ s/\?\z//;
            if ($i >= @raw || $raw[$i] eq $NULL) {
                protocol(sprintf '%d 番目の引数は省略できません', $i + 1) unless $optional;
                push @args, undef;
            } else {
                push @args, parse_value($t, $raw[$i]);
            }
        }
        1;
    } or do {
        my $e = $@;
        return sprintf("ERR\t%s\t%s", one_line(error_code($e)), one_line("$e")) if Scalar::Util::blessed($e) && $e->isa('HikariKit::Error');
        return "ERR\t!PROTOCOL\t" . one_line(ref $e && $e->isa('Runner::Protocol') ? $e->message : "$e");
    };
    if ($LONG_MIN_INVALID{$fid}) {
        for my $i (0 .. $#$types) {
            (my $t = $types->[$i]) =~ s/\?\z//;
            return "ERR\t!INVALID\t[HK-COM-0005] 64 ビットの最小値は受けません"
                if $t eq 'long' && defined $args[$i] && $args[$i] eq '-9223372036854775808';
        }
    }
    my $value;
    my $ok = eval { $value = $fn->(@args); 1 };
    return "OK\t" . (eval { format_value($ret, $value) } // $NULL) if $ok;
    my $e = $@;
    if (Scalar::Util::blessed($e)) {
        return "ERR\t!PROTOCOL\t" . one_line($e->message) if $e->isa('Runner::Protocol');
        return sprintf("ERR\t%s\t%s", one_line(error_code($e)), one_line("$e")) if $e->isa('HikariKit::Error');
    }
    return "ERR\t!INTERNAL\t" . one_line($e);
}

sub main {
    my ($funcs) = load_functions();
    binmode STDIN;
    binmode STDOUT;
    $| = 1;
    while (defined(my $raw = <STDIN>)) {
        $raw =~ s/\n\z//;
        # 'UTF-8'（厳密）は U+FFFF・U+10FFFF などの非文字を U+FFFD に替えてしまうので、ゆるい 'utf8' で読み書きする
        my $line = Encode::decode('utf8', $raw);
        my $out = handle($line, $funcs);
        last unless defined $out;
        print STDOUT Encode::encode('utf8', $out), "\n";
    }
}

main();
