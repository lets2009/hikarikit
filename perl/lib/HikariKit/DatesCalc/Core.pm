package HikariKit::DatesCalc::Core;
# 日付の拡充（DatesCalc・DatesText・DatesCalendar・Koyomi）の共通の部品。内部用。
#
# 日付は 0001-01-01 を 1 とする通日（整数）で計算する（先発グレゴリオ暦。浮動小数点には頼らない）。
# 公開の関数は 'YYYY-MM-DD' の文字列（か [年, 月, 日]）で受け渡し、境目（ord_of・date_of）だけで通日と変換する。
# 例外は日付モジュールと同じ HikariKit::Error（kind が RANGE / INVALID / PARSE）。64 ビット整数の Perl が前提。
use strict;
use warnings;
use HikariKit::ComErrorCodes;
use HikariKit::DatesCalc::ErrorCodes;
use utf8;
use Exporter 'import';

use HikariKit::Error;
use HikariKit::Dates::ErrorCodes;
use HikariKit::Dates;

our @EXPORT_OK = qw(
    LIST_LIMIT HOL_MIN HOL_MAX WAREKI_MIN_YEAR WAREKI_MAX_YEAR MIN_ORD MAX_ORD JDN_OFFSET
    $WAREKI_MIN_ORD $WAREKI_MAX_ORD @ERAS $WD_KANJI @WD_EN3 @WD_EN
    range_error invalid parse_error is_leap dim to_ord from_ord iso_wd chk ord_of date_of fmt_date isdig
    parse_iso parse_ym fmt_ym ym_add need_year need_month fdiv idiv holiday_name era_of_ord era_parts
);

use constant {
    LIST_LIMIT      => 3700,       # 一覧の要素・営業日を探す日数の上限
    HOL_MIN         => 1955,       # 祝日の範囲（年）
    HOL_MAX         => 2099,
    WAREKI_MIN_YEAR => 1873,       # 和暦の範囲（年）
    WAREKI_MAX_YEAR => 2099,
    MIN_ORD         => 1,
    MAX_ORD         => 3652059,    # 9999-12-31
    JDN_OFFSET      => 1721425,    # 通日 + JDN_OFFSET = ユリウス通日
    EPOCH_ORD       => 719163,     # 1970-01-01 の通日（既存の日付モジュールは 1970-01-01 からの日数）
};

my @CUM = (0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334);

# ---- 例外（投げる）
# 第 2 引数 $code はエラー番号。省くと番号なし。
sub range_error {
    my ($m, $code) = @_;
    # 番号を省くと「日付が範囲外」（手本 dates_calc/_core.py の range_error の省略時の値）
    HikariKit::Error->throw(kind => 'RANGE', message => defined $m ? $m : '日付が範囲外です', error_code => defined $code ? $code : HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE);
}

sub invalid {
    my ($m, $code) = @_;
    HikariKit::Error->throw(kind => 'INVALID', message => defined $m ? $m : '不正な値です', error_code => $code);
}

sub parse_error {
    my ($m, $code) = @_;
    HikariKit::Error->throw(kind => 'PARSE', message => defined $m ? $m : '読み取れません', error_code => $code);
}

# ---- 整数の割り算（浮動小数点を使わない）。割る数は正
# 負でない数の商
sub idiv { use integer; return $_[0] / $_[1] }

# 切り下げの商
sub fdiv {
    my ($a, $b) = @_;
    use integer;
    my $q = $a / $b;
    $q -= 1 if $a % $b < 0;
    return $q;
}

sub is_leap {
    my ($y) = @_;
    return (($y % 4 == 0 && $y % 100 != 0) || $y % 400 == 0) ? 1 : 0;
}

sub dim {
    my ($y, $m) = @_;
    return is_leap($y) ? 29 : 28 if $m == 2;
    return 30 if $m == 4 || $m == 6 || $m == 9 || $m == 11;
    return 31;
}

# 年月日 → 通日（0001-01-01 = 1）
sub to_ord {
    my ($y, $m, $d) = @_;
    my $y1 = $y - 1;
    return $y1 * 365 + fdiv($y1, 4) - fdiv($y1, 100) + fdiv($y1, 400) + $CUM[$m - 1]
        + ($m > 2 && is_leap($y) ? 1 : 0) + $d;
}

# 通日 → (年, 月, 日)
sub from_ord {
    my ($n) = @_;
    my $n0 = $n - 1;
    my $q400 = fdiv($n0, 146097);
    my $r = $n0 - $q400 * 146097;
    my $q100 = idiv($r, 36524);
    $q100 = 3 if $q100 > 3;
    $r -= $q100 * 36524;
    my $q4 = idiv($r, 1461);
    $r -= $q4 * 1461;
    my $q1 = idiv($r, 365);
    $q1 = 3 if $q1 > 3;
    $r -= $q1 * 365;
    my $y = $q400 * 400 + $q100 * 100 + $q4 * 4 + $q1 + 1;
    my $m = 1;
    while ($r >= dim($y, $m)) {
        $r -= dim($y, $m);
        $m++;
    }
    return ($y, $m, $r + 1);
}

# ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜
sub iso_wd { return ($_[0] - 1) % 7 + 1 }

# 通日が 0001-01-01〜9999-12-31 の中か確かめる（外なら RANGE）
sub chk {
    my ($n) = @_;
    range_error() if $n < MIN_ORD || $n > MAX_ORD;
    return $n;
}

# 日付（'YYYY-MM-DD' か [年, 月, 日]）→ 通日。形の誤り・存在しない日は INVALID、年が 1〜9999 の外は RANGE（既存の日付モジュールと同じ）
sub ord_of { return HikariKit::Dates::to_days($_[0]) + EPOCH_ORD }

# 通日 → 'YYYY-MM-DD'（範囲外は RANGE）
sub date_of {
    my ($n) = @_;
    chk($n);
    return fmt_date($n);
}

sub fmt_date {
    my ($y, $m, $d) = from_ord($_[0]);
    return sprintf('%04d-%02d-%02d', $y, $m, $d);
}

# 半角の数字だけの空でない文字列か
sub isdig { return defined $_[0] && $_[0] =~ /\A[0-9]+\z/ ? 1 : 0 }

# YYYY-MM-DD（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID。
sub parse_iso {
    my ($s) = @_;
    invalid('YYYY-MM-DD の形ではありません', HikariKit::DatesCalc::ErrorCodes::DATE_FORMAT) unless defined $s && !ref $s && $s =~ /\A([0-9]{4})-([0-9]{2})-([0-9]{2})\z/;
    my ($y, $m, $d) = ($1 + 0, $2 + 0, $3 + 0);
    invalid('存在しない日付です', HikariKit::ComErrorCodes::NO_SUCH_DATE) if $y < 1 || $m < 1 || $m > 12 || $d < 1 || $d > dim($y, $m);
    return to_ord($y, $m, $d);
}

# YYYY-MM → (年, 月)。形の誤り・月が 1〜12 以外は INVALID、0000 年は RANGE。
sub parse_ym {
    my ($s) = @_;
    invalid('YYYY-MM の形ではありません', HikariKit::DatesCalc::ErrorCodes::YEAR_MONTH_FORMAT) unless defined $s && !ref $s && $s =~ /\A([0-9]{4})-([0-9]{2})\z/;
    my ($y, $m) = ($1 + 0, $2 + 0);
    invalid('月は 1〜12 です', HikariKit::DatesCalc::ErrorCodes::BAD_MONTH) if $m < 1 || $m > 12;
    range_error() if $y < 1;
    return ($y, $m);
}

sub fmt_ym { return sprintf('%04d-%02d', $_[0], $_[1]) }

# 年月に k か月を足す → (年, 月)
sub ym_add {
    my ($y, $m, $k) = @_;
    range_error() if $k > 200000 || $k < -200000;    # 年が 1〜9999 に入らないことが明らかな大きさ
    my $t = $y * 12 + ($m - 1) + $k;
    my $y2 = fdiv($t, 12);
    my $m2 = $t - $y2 * 12 + 1;
    range_error() if $y2 < 1 || $y2 > 9999;
    return ($y2, $m2);
}

sub need_year {
    range_error('年は 1〜9999 です', HikariKit::Dates::ErrorCodes::YEAR_OUT_OF_RANGE) if $_[0] < 1 || $_[0] > 9999;
}

sub need_month {
    invalid('月は 1〜12 です', HikariKit::DatesCalc::ErrorCodes::BAD_MONTH) if $_[0] < 1 || $_[0] > 12;
}

# ---- 曜日の名前
our $WD_KANJI = '月火水木金土日';
our @WD_EN3 = qw(Mon Tue Wed Thu Fri Sat Sun);
our @WD_EN = qw(Monday Tuesday Wednesday Thursday Friday Saturday Sunday);

# ---- 元号 [名前, 略記の英字, 1 文字, 初日, 末日 または undef]
our @ERAS = (
    ['明治', 'M', '明', to_ord(1868, 1, 25), to_ord(1912, 7, 29)],
    ['大正', 'T', '大', to_ord(1912, 7, 30), to_ord(1926, 12, 24)],
    ['昭和', 'S', '昭', to_ord(1926, 12, 25), to_ord(1989, 1, 7)],
    ['平成', 'H', '平', to_ord(1989, 1, 8), to_ord(2019, 4, 30)],
    ['令和', 'R', '令', to_ord(2019, 5, 1), undef],
);
our $WAREKI_MIN_ORD = to_ord(WAREKI_MIN_YEAR, 1, 1);
our $WAREKI_MAX_ORD = to_ord(WAREKI_MAX_YEAR, 12, 31);

# 通日の元号の行（1873-01-01〜2099-12-31 の外は RANGE）
sub era_of_ord {
    my ($n) = @_;
    range_error('和暦は 1873-01-01〜2099-12-31 だけです', HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if $n < $WAREKI_MIN_ORD || $n > $WAREKI_MAX_ORD;
    for my $e (reverse @ERAS) {
        return $e if $n >= $e->[3];
    }
    die '到達しない';
}

# (元号の行, 元号の年)
sub era_parts {
    my ($n) = @_;
    my $e = era_of_ord($n);
    return ($e, (from_ord($n))[0] - (from_ord($e->[3]))[0] + 1);
}

# ---- 祝日（既存の日付モジュールの表。範囲外は RANGE）
my %HOL_CACHE;

# 祝日の名前。祝日でなければ undef。1955〜2099 年の外は RANGE。
sub holiday_name {
    my ($n) = @_;
    return $HOL_CACHE{$n} if exists $HOL_CACHE{$n};
    my ($y) = from_ord($n);
    range_error('祝日は 1955〜2099 年だけです', HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE) if $y < HOL_MIN || $y > HOL_MAX;
    %HOL_CACHE = () if keys(%HOL_CACHE) > 20000;
    return $HOL_CACHE{$n} = HikariKit::Dates::holiday_name_of_days($n - EPOCH_ORD);
}

1;
