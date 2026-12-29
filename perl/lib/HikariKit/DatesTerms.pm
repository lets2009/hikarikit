package HikariKit::DatesTerms;
# 締め・支払い・契約モジュール（拡充）。締め日と月度・支払日・手形のサイト・契約の満了日と更新・通知の期限・日割り・繰り返しの予定。
# Python 版 hikarikit/dates_terms の Perl 版。仕様は docs/dates-terms.md・docs/dates-terms-design.md。
# 日付は 'YYYY-MM-DD' の文字列で受け渡し、中では 0001-01-01 を 1 とする通日（整数）で計算する。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Bizcore::ErrorCodes;
use HikariKit::ComErrorCodes;
use HikariKit::Dates::ErrorCodes;
use HikariKit::DatesCalc::ErrorCodes;
use HikariKit::DatesCalendar::ErrorCodes;
use HikariKit::DatesTerms::ErrorCodes;
use utf8;

use HikariKit::Bizcore qw(invalid parse_error range_error parse_spec spec_int round_div fdiv fmod is_ascii_digits
    fullwidth_ascii_to_half imul);
use HikariKit::DatesCalc::Core qw(MIN_ORD MAX_ORD LIST_LIMIT chk dim from_ord to_ord ym_add ord_of date_of fmt_ym parse_ym iso_wd);
use HikariKit::DatesCalc ();
use HikariKit::DatesCalendar ();

use constant {
    MONTH_LIMIT      => 1200,
    RENEW_LIMIT      => 10000,
    TERM_MONTHS_MAX  => 12000,
    TERM_DAYS_MAX    => 3660000,
    SITE_DAYS_MAX    => 3650,
    SITE_MONTHS_MAX  => 120,
    AMOUNT_MAX       => 1_000_000_000_000,
    REC_BD_BUDGET    => 300000,
};

# ---- 内部の部品

sub _sw { my ($s, $w, $i) = @_; return substr($s, $i, length $w) eq $w }

sub squash {
    my ($text) = @_;
    my $s = fullwidth_ascii_to_half($text);
    $s =~ tr/ \t\r\n//d;
    return $s;
}

# s の i から ASCII の数字を読む → (値, 次の位置)。数字が無い・maxlen 桁を超えるときは PARSE
sub digits_at {
    my ($s, $i, $maxlen) = @_;
    my $j = $i;
    my $n = length $s;
    $j++ while $j < $n && substr($s, $j, 1) =~ /\A[0-9]\z/;
    parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) if $j == $i || $j - $i > $maxlen;
    return (0 + substr($s, $i, $j - $i), $j);
}

sub close_of {
    my ($y, $m, $c) = @_;
    my $dm = dim($y, $m);
    return to_ord($y, $m, ($c == 0 || $c >= $dm) ? $dm : $c);
}

sub closing_ord {
    my ($n, $c) = @_;
    my ($y, $m) = from_ord($n);
    my $e = close_of($y, $m, $c);
    return $e if $n <= $e;
    my ($y2, $m2) = ym_add($y, $m, 1);
    return close_of($y2, $m2, $c);
}

sub need_enum {
    my ($v, @allowed) = @_;
    invalid(undef, '番号が不正です', HikariKit::ComErrorCodes::BAD_ENUM) unless grep { $_ == $v } @allowed;
}

sub adjust_day {
    my ($cal, $n, $mode) = @_;
    return $n if $mode == 0 || HikariKit::DatesCalendar::_is_bd($cal, $n);
    return HikariKit::DatesCalendar::_step($cal, $n, 1) if $mode == 1;
    return HikariKit::DatesCalendar::_step($cal, $n, -1) if $mode == 2;
    my @ym = (from_ord($n))[0, 1];
    if ($mode == 3) {
        my $f = HikariKit::DatesCalendar::_step($cal, $n, 1);
        my @fy = (from_ord($f))[0, 1];
        return ($fy[0] == $ym[0] && $fy[1] == $ym[1]) ? $f : HikariKit::DatesCalendar::_step($cal, $n, -1);
    }
    my $p = HikariKit::DatesCalendar::_step($cal, $n, -1);
    my @py = (from_ord($p))[0, 1];
    return ($py[0] == $ym[0] && $py[1] == $ym[1]) ? $p : HikariKit::DatesCalendar::_step($cal, $n, 1);
}

sub parse_calendar { return HikariKit::DatesCalendar::_parse_calendar($_[0]) }

# ---- 締めと支払いの書き方

sub _day31 { return $_[0] == 31 ? 0 : $_[0] }

sub _terms { my %t = @_; return \%t }

sub _t_spec {
    my ($t) = @_;
    return sprintf('close=%d;days=%d', $t->{close}, $t->{days}) if defined $t->{days};
    return sprintf('close=%d;after=%d;pay=%d', $t->{close}, $t->{after}, $t->{pay});
}

sub _t_japanese {
    my ($t) = @_;
    my $c = $t->{close} == 0 ? '月末' : sprintf('%d日', $t->{close});
    return sprintf('%s締め%d日後払い', $c, $t->{days}) if defined $t->{days};
    my $p = $t->{pay} == 0 ? '末' : sprintf('%d日', $t->{pay});
    my $a = $t->{after} <= 2 ? ('当月', '翌月', '翌々月')[$t->{after}] : sprintf('%dか月後の', $t->{after});
    return sprintf('%s締め%s%s払い', $c, $a, $p);
}

sub _spec_terms {
    my ($text) = @_;
    my $spec = parse_spec($text, [qw(close after pay days)]);
    my $close = spec_int($spec, 'close', 0, 31);
    if (exists $spec->{days}) {
        for my $k (qw(after pay)) { invalid($k, undef, HikariKit::DatesTerms::ErrorCodes::SPEC_KEY_NOT_ALLOWED) if exists $spec->{$k} }
        return _terms(close => _day31($close), days => spec_int($spec, 'days', 1, SITE_DAYS_MAX));
    }
    my $after = spec_int($spec, 'after', 0, 120);
    my $pay = spec_int($spec, 'pay', 0, 31);
    return _terms(close => _day31($close), after => $after, pay => _day31($pay));
}

my $KA = 'かヶケカヵ箇';
my @PAY_SUFFIX = ('お支払い', 'お支払', '支払い', '支払', '払い', '払', '振込み', '振込');

# 「月末日」「月末」「末日」「末」「N日」を読む → (日・0 は月末, 次の位置)。読めなければ空のリスト
sub _day_at {
    my ($s, $i) = @_;
    for my $w ('月末日', '月末', '末日', '末') {
        return (0, $i + length $w) if _sw($s, $w, $i);
    }
    if ($i < length($s) && substr($s, $i, 1) =~ /\A[0-9]\z/) {
        my ($n, $j) = digits_at($s, $i, 3);
        if ($j < length($s) && substr($s, $j, 1) eq '日') {
            invalid(undef, '日は 1〜31 です', HikariKit::DatesTerms::ErrorCodes::BAD_CLOSING_DAY) if $n < 1 || $n > 31;
            return (_day31($n), $j + 1);
        }
    }
    return ();
}

sub _ok_suffix {
    my ($rest) = @_;
    return 1 if $rest eq '';
    for my $w (@PAY_SUFFIX) { return 1 if $rest eq $w }
    return 0;
}

sub _phrase_pay {
    my ($s, $i, $close, $after) = @_;
    my @got = _day_at($s, $i);
    parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) unless @got;
    my ($pay, $j) = @got;
    parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) unless _ok_suffix(substr($s, $j));
    return _terms(close => $close, after => $after, pay => $pay);
}

sub _phrase_terms {
    my ($text) = @_;
    my $s = squash($text);
    $s =~ s/〆/締め/g;
    $s = substr($s, 2) if _sw($s, '毎月', 0);
    my @got = _day_at($s, 0);
    parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) unless @got;
    my ($close, $i) = @got;
    if (_sw($s, '締め', $i)) { $i += 2 }
    elsif (_sw($s, '締', $i)) { $i += 1 }
    else { parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) }
    my $len = length $s;
    if ($i < $len && substr($s, $i, 1) =~ /\A[0-9]\z/) {
        my ($n, $j) = digits_at($s, $i, 4);
        if ($j < $len && substr($s, $j, 1) eq '日' && (_sw($s, '後', $j + 1) || _sw($s, 'サイト', $j + 1))) {
            invalid(undef, '日数は 1〜3650 です', HikariKit::DatesTerms::ErrorCodes::BAD_TERM_LENGTH) if $n < 1 || $n > SITE_DAYS_MAX;
            $j = _sw($s, '後', $j + 1) ? $j + 2 : $j + 4;
            parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) unless _ok_suffix(substr($s, $j));
            return _terms(close => $close, days => $n);
        }
        if ($j < $len && index($KA, substr($s, $j, 1)) >= 0 && _sw($s, '月後', $j + 1)) {
            invalid(undef, '月数は 1〜120 です', HikariKit::DatesTerms::ErrorCodes::BAD_TERM_LENGTH) if $n < 1 || $n > 120;
            my $after = $n;
            $i = $j + 3;
            $i += 1 if _sw($s, 'の', $i);
            return _phrase_pay($s, $i, $close, $after);
        }
    }
    for my $p (['翌々月', 2], ['翌翌月', 2], ['翌月', 1], ['当月', 0]) {
        return _phrase_pay($s, $i + length $p->[0], $close, $p->[1]) if _sw($s, $p->[0], $i);
    }
    parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE);
}

sub read_terms {
    my ($text) = @_;
    return index($text, '=') >= 0 ? _spec_terms($text) : _phrase_terms($text);
}

sub _need_close {
    invalid(undef, '締め日は 0〜31 です（0 と 31 は月末）', HikariKit::DatesTerms::ErrorCodes::BAD_CLOSING_DAY) if $_[0] < 0 || $_[0] > 31;
}

# y 年 m 月の締めの期間の初日（前の月の締め日の翌日）
sub _prev_close_next_day {
    my ($y, $m, $c) = @_;
    if ($y == 1 && $m == 1) {
        return 1 if $c == 0 || $c >= 31;
        range_error('0001-01 より前の締め日は扱えません', HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE);
    }
    my ($py, $pm) = ym_add($y, $m, -1);
    return close_of($py, $pm, $c) + 1;
}

sub _pay_ord {
    my ($n, $t) = @_;
    my $e = closing_ord($n, $t->{close});
    return chk($e + $t->{days}) if defined $t->{days};
    my ($y, $m) = from_ord($e);
    my ($y2, $m2) = ym_add($y, $m, $t->{after});
    return close_of($y2, $m2, $t->{pay});
}

sub _need_naming { my ($c, $naming) = @_; invalid(undef, '期間の始まりの月で名づけるのは締め日 0〜28 だけです', HikariKit::DatesTerms::ErrorCodes::NAMING_CLOSING_DAY) if $naming == 1 && $c > 28 }

sub terms_parse { return _t_spec(read_terms($_[0])) }
sub terms_format { return _t_japanese(read_terms($_[0])) }

sub terms_closing_date {
    my ($date, $c) = @_;
    _need_close($c);
    return date_of(closing_ord(ord_of($date), $c));
}

sub terms_closing_period {
    my ($date, $c) = @_;
    _need_close($c);
    my $e = closing_ord(ord_of($date), $c);
    my ($y, $m) = from_ord($e);
    return [ date_of(_prev_close_next_day($y, $m, $c)), date_of($e) ];
}

sub terms_closing_dates {
    my ($from_ym, $to_ym, $c) = @_;
    my ($ya, $ma) = parse_ym($from_ym);
    my ($yb, $mb) = parse_ym($to_ym);
    _need_close($c);
    my $cnt = ($yb * 12 + $mb) - ($ya * 12 + $ma) + 1;
    range_error('月の一覧は 1200 か月までです', HikariKit::DatesTerms::ErrorCodes::TOO_MANY_MONTHS) if $cnt > MONTH_LIMIT;
    my @out;
    for my $k (0 .. $cnt - 1) {
        my ($y, $m) = ym_add($ya, $ma, $k);
        push @out, date_of(close_of($y, $m, $c));
    }
    return \@out;
}

sub terms_fiscal_month {
    my ($date, $c, $naming) = @_;
    need_enum($naming, 0, 1);
    _need_close($c);
    _need_naming($c, $naming);
    my ($y, $m) = from_ord(closing_ord(ord_of($date), $c));
    ($y, $m) = ym_add($y, $m, -1) if $naming == 1 && $c != 0;
    return fmt_ym($y, $m);
}

sub terms_fiscal_month_range {
    my ($ym, $c, $naming) = @_;
    need_enum($naming, 0, 1);
    my ($y, $m) = parse_ym($ym);
    _need_close($c);
    _need_naming($c, $naming);
    if ($naming == 1 && $c != 0) {
        my ($y2, $m2) = ym_add($y, $m, 1);
        return [ date_of(close_of($y, $m, $c) + 1), date_of(close_of($y2, $m2, $c)) ];
    }
    return [ date_of(_prev_close_next_day($y, $m, $c)), date_of(close_of($y, $m, $c)) ];
}

sub terms_payment_date {
    my ($date, $terms, $calendar, $adjust) = @_;
    need_enum($adjust, 0 .. 4);
    my $t = read_terms($terms);
    my $cal = parse_calendar($calendar);
    return date_of(adjust_day($cal, _pay_ord(ord_of($date), $t), $adjust));
}

sub terms_payment_dates {
    my ($from_ym, $to_ym, $terms, $calendar, $adjust) = @_;
    need_enum($adjust, 0 .. 4);
    my ($ya, $ma) = parse_ym($from_ym);
    my ($yb, $mb) = parse_ym($to_ym);
    my $t = read_terms($terms);
    my $cal = parse_calendar($calendar);
    my $cnt = ($yb * 12 + $mb) - ($ya * 12 + $ma) + 1;
    range_error('月の一覧は 1200 か月までです', HikariKit::DatesTerms::ErrorCodes::TOO_MANY_MONTHS) if $cnt > MONTH_LIMIT;
    my @out;
    for my $k (0 .. $cnt - 1) {
        my ($y, $m) = ym_add($ya, $ma, $k);
        push @out, date_of(adjust_day($cal, _pay_ord(close_of($y, $m, $t->{close}), $t), $adjust));
    }
    return \@out;
}

sub terms_bill_due_date {
    my ($date, $site, $calendar, $adjust) = @_;
    need_enum($adjust, 0 .. 4);
    my $s = squash($site);
    parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) if $s eq '';
    my ($v, $j) = digits_at($s, 0, 6);
    my $rest = substr($s, $j);
    my $kind;
    if (grep { $rest eq $_ } '日', 'd', '日間') { $kind = 'd' }
    elsif (grep { $rest eq $_ } 'm', 'か月', 'ヶ月', 'ケ月', 'カ月', 'ヵ月', '箇月', '月') { $kind = 'm' }
    else { parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) }
    invalid(undef, 'サイトは 1 以上です', HikariKit::DatesTerms::ErrorCodes::BAD_TERM_LENGTH) if $v < 1;
    my $cal = parse_calendar($calendar);
    my $base = ord_of($date);
    my $d;
    if ($kind eq 'd') {
        range_error('日数は 3650 までです', HikariKit::DatesTerms::ErrorCodes::TERM_TOO_LONG) if $v > SITE_DAYS_MAX;
        $d = chk($base + $v);
    } else {
        range_error('月数は 120 までです', HikariKit::DatesTerms::ErrorCodes::TERM_TOO_LONG) if $v > SITE_MONTHS_MAX;
        $d = HikariKit::DatesCalc::_add_months_ord($base, $v, 0);
    }
    return date_of(adjust_day($cal, $d, $adjust));
}

# ---- 契約の期間・保証・更新・通知の期限

# ``90日``・``3か月``・``1年6か月``・``2週間``・``1週間3日`` など → ('m' か 'd', 数)
sub parse_period {
    my ($text) = @_;
    my $s = squash($text);
    parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) if $s eq '';
    my ($i, $months, $days) = (0, undef, undef);
    my %last_rank = (m => -1, d => -1);
    my $len = length $s;
    while ($i < $len) {
        parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) unless substr($s, $i, 1) =~ /\A[0-9]\z/;
        my ($v, $j) = digits_at($s, $i, 7);
        parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) if $j >= $len;
        my $c = substr($s, $j, 1);
        my ($grp, $rank, $mult);
        if ($c eq '年' || $c eq 'y') { ($grp, $rank, $mult, $j) = ('m', 0, 12, $j + 1) }
        elsif (index($KA, $c) >= 0 && _sw($s, '月', $j + 1)) { ($grp, $rank, $mult, $j) = ('m', 1, 1, $j + 2) }
        elsif ($c eq '月' || $c eq 'm') { ($grp, $rank, $mult, $j) = ('m', 1, 1, $j + 1) }
        elsif (_sw($s, '週間', $j)) { ($grp, $rank, $mult, $j) = ('d', 0, 7, $j + 2) }
        elsif ($c eq '週' || $c eq 'w') { ($grp, $rank, $mult, $j) = ('d', 0, 7, $j + 1) }
        elsif ($c eq '日' || $c eq 'd') { ($grp, $rank, $mult, $j) = ('d', 1, 1, $j + 1) }
        else { parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) }
        parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) if $rank <= $last_rank{$grp};
        $last_rank{$grp} = $rank;
        $j++ if $j < $len && substr($s, $j, 1) eq '間' && !($rank == 0 && $grp eq 'd');
        if ($grp eq 'm') { $months = ($months // 0) + $v * $mult }
        else { $days = ($days // 0) + $v * $mult }
        $i = $j;
    }
    parse_error(undef, undef, HikariKit::DatesTerms::ErrorCodes::UNREADABLE) if defined $months && defined $days;
    if (defined $months) {
        invalid(undef, '期間が 0 です', HikariKit::DatesTerms::ErrorCodes::BAD_TERM_LENGTH) if $months == 0;
        range_error('期間が長すぎます', HikariKit::DatesTerms::ErrorCodes::TERM_TOO_LONG) if $months > TERM_MONTHS_MAX;
        return ('m', $months);
    }
    invalid(undef, '期間が 0 です', HikariKit::DatesTerms::ErrorCodes::BAD_TERM_LENGTH) if $days == 0;
    range_error('期間が長すぎます', HikariKit::DatesTerms::ErrorCodes::TERM_TOO_LONG) if $days > TERM_DAYS_MAX;
    return ('d', $days);
}

# base 日（通日）を起算日として n か月（'m'）・n 日（'d'）の期間が満了する日（通日）
sub period_end {
    my ($base, $kind, $n) = @_;
    return chk($base + $n - 1) if $kind eq 'd';
    my ($y, $m, $d) = from_ord($base);
    my ($y2, $m2) = ym_add($y, $m, $n);
    return to_ord($y2, $m2, $d) - 1 if $d <= dim($y2, $m2);
    return to_ord($y2, $m2, dim($y2, $m2));
}

sub _first_base { my ($start, $first_day) = @_; return $first_day == 0 ? $start : chk($start + 1) }

sub contract_end {
    my ($start, $term, $first_day) = @_;
    need_enum($first_day, 0, 1);
    my ($kind, $n) = parse_period($term);
    return date_of(period_end(_first_base(ord_of($start), $first_day), $kind, $n));
}

sub contract_warranty_end {
    my ($delivery, $term) = @_;
    my ($kind, $n) = parse_period($term);
    return date_of(period_end(chk(ord_of($delivery) + 1), $kind, $n));
}

sub contract_renewal_end {
    my ($start, $term, $n, $first_day) = @_;
    need_enum($first_day, 0, 1);
    my ($kind, $k) = parse_period($term);
    invalid(undef, '更新の回数が負です', HikariKit::DatesTerms::ErrorCodes::BAD_COUNT) if $n < 0;
    range_error('更新の回数は 10000 までです', HikariKit::DatesTerms::ErrorCodes::TOO_MANY_RENEWALS) if $n > RENEW_LIMIT;
    my $e = period_end(_first_base(ord_of($start), $first_day), $kind, $k);
    for (1 .. $n) { $e = period_end(chk($e + 1), $kind, $k) }
    return date_of($e);
}

sub contract_current_term {
    my ($start, $term, $on, $first_day) = @_;
    need_enum($first_day, 0, 1);
    my ($kind, $k) = parse_period($term);
    my ($s, $o) = (ord_of($start), ord_of($on));
    my $base = _first_base($s, $first_day);
    invalid(undef, '調べる日が開始日より前です', HikariKit::DatesTerms::ErrorCodes::ON_BEFORE_START) if $o < $s;
    my ($frm, $e) = ($s, period_end($base, $kind, $k));
    my $cnt = 0;
    while ($e < $o) {
        $frm = chk($e + 1);
        $e = period_end($frm, $kind, $k);
        $cnt++;
        range_error('更新の回数が 10000 を超えます', HikariKit::DatesTerms::ErrorCodes::TOO_MANY_RENEWALS) if $cnt > RENEW_LIMIT;
    }
    return [ date_of($frm), date_of($e) ];
}

sub contract_notice_deadline {
    my ($base, $notice, $end_mode, $calendar, $adjust) = @_;
    need_enum($end_mode, 0, 1, 2);
    need_enum($adjust, 0 .. 4);
    my ($kind, $n) = parse_period($notice);
    my $cal = parse_calendar($calendar);
    my $b = ord_of($base);
    my $d = $kind eq 'd' ? chk($b - $n) : HikariKit::DatesCalc::_add_months_ord($b, -$n, $end_mode);
    return date_of(adjust_day($cal, $d, $adjust));
}

# ---- 日割り

sub _prorate_args {
    my ($amount, $a, $b) = @_;
    invalid(undef, '金額が負です', HikariKit::DatesTerms::ErrorCodes::NEGATIVE_AMOUNT) if $amount < 0;
    range_error('金額は 10^12 までです', HikariKit::DatesTerms::ErrorCodes::AMOUNT_TOO_LARGE) if $amount > AMOUNT_MAX;
    invalid(undef, '開始が終了より後です', HikariKit::DatesCalc::ErrorCodes::END_BEFORE_START) if $a > $b;
    my ($ya, $ma, $da) = from_ord($a);
    my ($yb, $mb, $db) = from_ord($b);
    invalid(undef, '開始と終了は同じ月です', HikariKit::DatesTerms::ErrorCodes::NOT_SAME_MONTH) if $ya != $yb || $ma != $mb;
    return ($ya, $ma, $da, $db);
}

sub prorate {
    my ($amount, $from, $to, $basis, $mode) = @_;
    need_enum($basis, 0, 1);
    need_enum($mode, 0 .. 3);
    my ($a, $b) = (ord_of($from), ord_of($to));
    my ($y, $m, $da, $db) = _prorate_args($amount, $a, $b);
    my $dm = dim($y, $m);
    return $amount if $da == 1 && $db == $dm;
    my $days = $b - $a + 1;
    return round_div($amount * $days, $dm, $mode) if $basis == 0;
    return round_div($amount * ($days < 30 ? $days : 30), 30, $mode);
}

sub prorate_business {
    my ($amount, $from, $to, $calendar, $mode) = @_;
    need_enum($mode, 0 .. 3);
    my ($a, $b) = (ord_of($from), ord_of($to));
    my ($y, $m) = _prorate_args($amount, $a, $b);
    my $cal = parse_calendar($calendar);
    my ($first, $last) = (to_ord($y, $m, 1), to_ord($y, $m, dim($y, $m)));
    my $den = 0;
    for my $n ($first .. $last) { $den++ if HikariKit::DatesCalendar::_is_bd($cal, $n) }
    invalid(undef, 'その月に営業日がありません', HikariKit::DatesTerms::ErrorCodes::NO_BUSINESS_DAY_IN_MONTH) if $den == 0;
    my $num = 0;
    for my $n ($a .. $b) { $num++ if HikariKit::DatesCalendar::_is_bd($cal, $n) }
    return round_div($amount * $num, $den, $mode);
}

# ---- 繰り返しの予定

my @REC_COMMON = qw(type include adjust);
my %REC_KEYS = (
    daily       => [qw(interval)],
    weekly      => [qw(interval weekday)],
    monthly_day => [qw(interval day short)],
    monthly_end => [qw(interval)],
    monthly_nth => [qw(interval nth weekday)],
    monthly_bd  => [qw(interval nth)],
    yearly      => [qw(interval month day short)],
);
my %REC_INTERVAL_MAX = (daily => 3700, weekly => 520, monthly_day => 120, monthly_end => 120,
    monthly_nth => 120, monthly_bd => 120, yearly => 100);
my @WD = qw(mon tue wed thu fri sat sun);
use constant REC_SCAN_LIMIT => 200000;
use constant REC_BACK => 62;

sub _wd_index { my ($t) = @_; for my $i (0 .. $#WD) { return $i if $WD[$i] eq $t } return -1 }

# spec の名前を書いた順に（parse_spec を通ったあとの文字列から）
sub _spec_order {
    my ($text) = @_;
    my @names;
    for my $part (split /;/, $text, -1) {
        next if $part eq '';
        my $i = index($part, '=');
        push @names, substr($part, 0, $i);
    }
    return @names;
}

sub _split_comma { return length($_[0]) ? split(/,/, $_[0], -1) : ('') }

sub _parse_rule {
    my ($rule) = @_;
    my %allowed = map { $_ => 1 } @REC_COMMON;
    for my $ks (values %REC_KEYS) { $allowed{$_} = 1 for @$ks }
    my $spec = parse_spec($rule, [ sort keys %allowed ]);
    my $typ = $spec->{type};
    invalid('type', undef, HikariKit::DatesTerms::ErrorCodes::BAD_RULE) if !defined $typ || !exists $REC_KEYS{$typ};
    my %typ_keys = map { $_ => 1 } @REC_COMMON, @{ $REC_KEYS{$typ} };
    for my $k (_spec_order($rule)) {
        invalid($k, undef, HikariKit::DatesTerms::ErrorCodes::SPEC_KEY_NOT_ALLOWED) unless $typ_keys{$k};
    }
    my %r = (type => $typ);
    $r{interval} = spec_int($spec, 'interval', 1, $REC_INTERVAL_MAX{$typ}, [1]);
    $r{include} = spec_int($spec, 'include', 0, 1, [0]);
    $r{adjust} = spec_int($spec, 'adjust', 0, 4, [0]);
    if (grep { $_ eq 'short' } @{ $REC_KEYS{$typ} }) {
        my $sh = exists $spec->{short} ? $spec->{short} : 'clip';
        invalid('short', undef, HikariKit::DatesTerms::ErrorCodes::BAD_RULE) unless $sh eq 'clip' || $sh eq 'skip';
        $r{short} = $sh;
    }
    if ($typ eq 'weekly') {
        invalid('weekday', undef, HikariKit::DatesTerms::ErrorCodes::BAD_RULE) unless exists $spec->{weekday};
        my @items = _split_comma($spec->{weekday});
        for my $t (@items) { invalid('weekday', undef, HikariKit::DatesTerms::ErrorCodes::BAD_RULE) if _wd_index($t) < 0 }
        my %seen;
        $r{weekday} = [ sort { $a <=> $b } grep { !$seen{$_}++ } map { _wd_index($_) + 1 } @items ];
    }
    if ($typ eq 'monthly_day') {
        $r{day} = spec_int($spec, 'day', 1, 31);
    }
    if ($typ eq 'monthly_nth') {
        my $nth = spec_int($spec, 'nth', -5, 5);
        invalid('nth', undef, HikariKit::DatesTerms::ErrorCodes::BAD_RULE) if $nth == 0;
        $r{nth} = $nth;
        my $wd = $spec->{weekday};
        invalid('weekday', undef, HikariKit::DatesTerms::ErrorCodes::BAD_RULE) if !defined $wd || _wd_index($wd) < 0;
        $r{weekday} = _wd_index($wd) + 1;
    }
    if ($typ eq 'monthly_bd') {
        my $nth = spec_int($spec, 'nth', -23, 23);
        invalid('nth', undef, HikariKit::DatesTerms::ErrorCodes::BAD_RULE) if $nth == 0;
        $r{nth} = $nth;
    }
    if ($typ eq 'yearly') {
        $r{month} = spec_int($spec, 'month', 1, 12);
        $r{day} = spec_int($spec, 'day', 1, 31);
        invalid('day', undef, HikariKit::DatesTerms::ErrorCodes::BAD_RULE) if $r{day} > dim(2000, $r{month});
    }
    return \%r;
}

# カレンダーを引く回数を数える入れ物（手本 tools/dates_terms_ref.py の _Budget と同じ順で数える）
sub _bd {
    my ($b, $d) = @_;
    $b->{n}++;
    range_error('カレンダーを調べる回数が多すぎます', HikariKit::DatesTerms::ErrorCodes::SEARCH_TOO_WIDE) if $b->{n} > REC_BD_BUDGET;
    return HikariKit::DatesCalendar::_is_bd($b->{cal}, $d);
}

sub _bstep {
    my ($b, $d, $direction) = @_;
    my $c = $d;
    for (1 .. LIST_LIMIT) {
        $c += $direction;
        range_error(undef, HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE) if $c < MIN_ORD || $c > MAX_ORD;
        return $c if _bd($b, $c);
    }
    range_error(undef, HikariKit::DatesCalendar::ErrorCodes::NO_BUSINESS_DAY_IN_LIMIT);
}

sub _badjust {
    my ($b, $d, $mode) = @_;
    return $d if $mode == 0 || _bd($b, $d);
    return _bstep($b, $d, 1) if $mode == 1;
    return _bstep($b, $d, -1) if $mode == 2;
    my @ym = (from_ord($d))[0, 1];
    if ($mode == 3) {
        my $f = _bstep($b, $d, 1);
        my @fy = (from_ord($f))[0, 1];
        return ($fy[0] == $ym[0] && $fy[1] == $ym[1]) ? $f : _bstep($b, $d, -1);
    }
    my $p = _bstep($b, $d, -1);
    my @py = (from_ord($p))[0, 1];
    return ($py[0] == $ym[0] && $py[1] == $ym[1]) ? $p : _bstep($b, $d, 1);
}

# 月の k 番目の営業日。無ければ undef（Python 版では INVALID を握りつぶす）
sub _bnth {
    my ($b, $y, $m, $k) = @_;
    my $first = to_ord($y, $m, 1);
    my $last = $first + dim($y, $m) - 1;
    my $c = 0;
    my $step = $k < 0 ? -1 : 1;
    for (my $n = $k < 0 ? $last : $first; $n >= $first && $n <= $last; $n += $step) {
        if (_bd($b, $n)) {
            $c++;
            return $n if $c == abs($k);
        }
    }
    return undef;
}

# anchor 以降で lo 以上の元の予定の日（寄せる前）を昇順に返す繰り返し器。尽きたら undef
sub _candidates {
    my ($r, $anchor, $lo, $b) = @_;
    my ($typ, $itv) = ($r->{type}, $r->{interval});
    my @buf;
    my $done = 0;
    my $scans = 0;
    my $k;
    if ($typ eq 'daily') {
        $k = -fdiv($anchor - $lo, $itv);
        $k = 0 if $k < 0;
        return sub {
            return shift @buf if @buf;
            return undef if $done;
            my $c = $anchor + $k * $itv;
            if ($c > MAX_ORD) { $done = 1; return undef }
            $k++;
            return $c;
        };
    }
    if ($typ eq 'weekly') {
        my $w0 = $anchor - (iso_wd($anchor) - 1);
        my $step = 7 * $itv;
        $k = fdiv($lo - $w0, $step);
        $k = 0 if $k < 0;
        return sub {
            while (!@buf) {
                return undef if $done;
                my $base = $w0 + $k * $step;
                if ($base > MAX_ORD) { $done = 1; return undef }
                for my $wd (@{ $r->{weekday} }) {
                    my $c = $base + $wd - 1;
                    if ($c >= $anchor && $c >= $lo) {
                        if ($c > MAX_ORD) { $done = 1; last }
                        push @buf, $c;
                    }
                }
                $k++;
            }
            return shift @buf;
        };
    }
    my ($ay, $am) = from_ord($anchor);
    if ($typ eq 'yearly') {
        $k = fdiv((from_ord($lo))[0] - $ay, $itv);
        $k = 0 if $k < 0;
        return sub {
            while (!@buf) {
                return undef if $done;
                my $y = $ay + $k * $itv;
                if ($y > 9999) { $done = 1; return undef }
                $scans++;
                range_error('探す範囲が広すぎます', HikariKit::DatesTerms::ErrorCodes::SEARCH_TOO_WIDE) if $scans > REC_SCAN_LIMIT;
                my ($mo, $d) = ($r->{month}, $r->{day});
                my $c;
                if ($d <= dim($y, $mo)) { $c = to_ord($y, $mo, $d) }
                elsif ($r->{short} eq 'clip') { $c = to_ord($y, $mo, dim($y, $mo)) }
                push @buf, $c if defined $c && $c >= $anchor && $c >= $lo;
                $k++;
            }
            return shift @buf;
        };
    }
    my $idx0 = $ay * 12 + $am - 1;
    my ($ly, $lm) = from_ord($lo);
    $k = fdiv($ly * 12 + $lm - 1 - $idx0, $itv);
    $k = 0 if $k < 0;
    return sub {
        while (!@buf) {
            return undef if $done;
            my $t = $idx0 + $k * $itv;
            my ($y, $m) = (fdiv($t, 12), fmod($t, 12));
            $m += 1;
            if ($y > 9999) { $done = 1; return undef }
            $scans++;
            range_error('探す範囲が広すぎます', HikariKit::DatesTerms::ErrorCodes::SEARCH_TOO_WIDE) if $scans > REC_SCAN_LIMIT;
            my $dm = dim($y, $m);
            my $c;
            if ($typ eq 'monthly_day') {
                if ($r->{day} <= $dm) { $c = to_ord($y, $m, $r->{day}) }
                elsif ($r->{short} eq 'clip') { $c = to_ord($y, $m, $dm) }
            } elsif ($typ eq 'monthly_end') {
                $c = to_ord($y, $m, $dm);
            } elsif ($typ eq 'monthly_nth') {
                my ($nth, $wd) = ($r->{nth}, $r->{weekday});
                my $day;
                if ($nth > 0) {
                    my $first = to_ord($y, $m, 1);
                    $day = 1 + fmod($wd - iso_wd($first), 7) + ($nth - 1) * 7;
                } else {
                    my $last = to_ord($y, $m, $dm);
                    $day = $dm - fmod(iso_wd($last) - $wd, 7) - (-$nth - 1) * 7;
                }
                $c = to_ord($y, $m, $day) if $day >= 1 && $day <= $dm;
            } else {
                $c = _bnth($b, $y, $m, $r->{nth});
            }
            push @buf, $c if defined $c && $c >= $anchor && $c >= $lo;
            $k++;
        }
        return shift @buf;
    };
}

sub recur_next {
    my ($rule, $anchor, $from, $n, $calendar) = @_;
    my $r = _parse_rule($rule);
    invalid(undef, '個数は 1 以上です', HikariKit::DatesTerms::ErrorCodes::BAD_COUNT) if $n < 1;
    range_error('個数は 3700 までです', HikariKit::Bizcore::ErrorCodes::TOO_MANY_ITEMS) if $n > LIST_LIMIT;
    my $b = { cal => parse_calendar($calendar), n => 0 };
    my ($a, $f) = (ord_of($anchor), ord_of($from));
    my $lo0 = $f + ($r->{include} ? 0 : 1);
    my $lo = $a > $lo0 ? $a : $lo0;
    my $raw_lo = $lo - REC_BACK;
    $raw_lo = $a if $a > $raw_lo;
    my (@out, $last);
    $last = 0;
    my $it = _candidates($r, $a, $raw_lo, $b);
    while (defined(my $c = $it->())) {
        my $adj = _badjust($b, $c, $r->{adjust});
        next if $adj <= $last;
        $last = $adj;
        if ($adj >= $lo) {
            push @out, date_of($adj);
            return \@out if @out == $n;
        }
    }
    range_error('予定が 9999-12-31 までに足りません', HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE);
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::DatesTerms',
    contract_current_term => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_CURRENT_TERM, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_CURRENT_TERM_T],
    contract_end => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_CONTRACT_END, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_CONTRACT_END_T],
    contract_notice_deadline => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_NOTICE_DEADLINE, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_NOTICE_DEADLINE_T],
    contract_renewal_end => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_RENEWAL_END, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_RENEWAL_END_T],
    contract_warranty_end => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_WARRANTY_END, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_WARRANTY_END_T],
    prorate => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_PRORATE, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_PRORATE_T],
    prorate_business => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_PRORATE_BUSINESS, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_PRORATE_BUSINESS_T],
    recur_next => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_RECUR_NEXT, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_RECUR_NEXT_T],
    terms_bill_due_date => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_BILL_DUE_DATE, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_BILL_DUE_DATE_T],
    terms_closing_date => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_CLOSING_DATE, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_CLOSING_DATE_T],
    terms_closing_dates => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_CLOSING_DATES, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_CLOSING_DATES_T],
    terms_closing_period => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_CLOSING_PERIOD, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_CLOSING_PERIOD_T],
    terms_fiscal_month => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_FISCAL_MONTH, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_FISCAL_MONTH_T],
    terms_fiscal_month_range => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_FISCAL_MONTH_RANGE, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_FISCAL_MONTH_RANGE_T],
    terms_format => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_FORMAT, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_FORMAT_T],
    terms_parse => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_PARSE, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_PARSE_T],
    terms_payment_date => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_PAYMENT_DATE, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_PAYMENT_DATE_T],
    terms_payment_dates => [HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_PAYMENT_DATES, HikariKit::DatesTerms::ErrorCodes::LOOK_TERMS_PAYMENT_DATES_T],
);

1;
