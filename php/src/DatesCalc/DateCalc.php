<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesCalc;

use DateTimeImmutable;
use DateTimeInterface;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\DatesCalc\ErrorCodes as DatesCalcErrorCodes;
use MileageTechno\HikariKit\Dates\DateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\DatesCalc\ErrorCodes as LookCodes;

/**
 * 日付の計算：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
 *
 * 日付は DateTimeInterface（年月日だけを見る）で受け、DateTimeImmutable（UTC の 0 時）で返す。
 * 範囲は 0001-01-01〜9999-12-31（外は RANGE）。列挙の番号（曜日の番号・月末の扱いなど）の誤りは INVALID。
 * 例外は HikariKitCalcException（getKind() が RANGE / INVALID / PARSE）。仕様は 説明書_日付の拡充モジュール.md。
 * 関数 id は dates.calc.*・dates.wareki.era_*・dates.ages.school_grade。
 */
final class DateCalc
{
    /** 曜日の番号の付け方 */
    const WEEKDAY_ISO = 0;   // 1=月 … 7=日
    const WEEKDAY_SUN0 = 1;  // 0=日 … 6=土
    /** 曜日の名前の書式 */
    const NAME_SHORT = 0;    // 月
    const NAME_LONG = 1;     // 月曜日
    const NAME_EN3 = 2;      // Mon
    const NAME_EN = 3;       // Monday
    /** 月末の扱い */
    const END_CLAMP = 0;     // 丸める（1/31+1か月→2/28）
    const END_OVERFLOW = 1;  // あふれる（1/31+1か月→3/3）
    const END_KEEP = 2;      // 月末を保つ（2/28+1か月→3/31）
    /** 2/29 の扱い */
    const LEAP_FEB28 = 0;
    const LEAP_MAR1 = 1;
    /** 週の始まり */
    const WEEK_MON = 0;
    const WEEK_SUN = 1;

    private const STEMS = ['甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸'];
    private const BRANCHES = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];

    private function __construct()
    {
    }

    /** 内部用: 月を足した通日 */
    public static function addMonthsOrd(int $n, int $k, int $mode): int
    {
        if ($mode !== 0 && $mode !== 1 && $mode !== 2) {
            throw Core::invalid('月末の扱いは 0・1・2 です', ComErrorCodes::BAD_ENUM);
        }
        list($y, $m, $d) = Core::fromOrd($n);
        list($y2, $m2) = Core::ymAdd($y, $m, $k);
        $dm = Core::dim($y2, $m2);
        if ($mode === 1 && $d > $dm) {
            return Core::toOrd($y2, $m2, $dm) + ($d - $dm);   // あふれた日数を翌月へ
        }
        if ($mode === 2 && $d === Core::dim($y, $m)) {
            return Core::toOrd($y2, $m2, $dm);
        }
        return Core::toOrd($y2, $m2, min($d, $dm));
    }

    private static function diffMonthsOrd(int $a, int $b): int
    {
        if ($b < $a) {
            return -self::diffMonthsOrd($b, $a);
        }
        list($fy, $fm) = Core::fromOrd($a);
        list($ty, $tm) = Core::fromOrd($b);
        $m0 = ($ty * 12 + $tm) - ($fy * 12 + $fm);
        return self::addMonthsOrd($a, $m0, 0) <= $b ? $m0 : $m0 - 1;
    }

    /** 週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり） */
    private static function weekOffset(int $n, int $start): int
    {
        if ($start === 0) {
            return Core::isoWd($n) - 1;
        }
        if ($start === 1) {
            return Core::isoWd($n) % 7;
        }
        throw Core::invalid('週の始まりは 0（月曜）か 1（日曜）です', ComErrorCodes::BAD_ENUM);
    }

    private static function needStart(int $sm): void
    {
        if ($sm < 1 || $sm > 12) {
            throw Core::invalid('年度の始まりの月は 1〜12 です', DatesCalcErrorCodes::BAD_FISCAL_START_MONTH);
        }
    }

    /** [年, 月, 年度の最初の月から何か月目か（0〜11）] */
    private static function fiscalK(int $n, int $sm): array
    {
        list($y, $m) = Core::fromOrd($n);
        return [$y, $m, Core::mod($m - $sm, 12)];
    }

    /** 元号の名前（令和・R・令）から元号の行。無ければ null（英字は ASCII だけ・大文字小文字は区別しない） */
    private static function eraByName(string $tok): ?array
    {
        foreach (Core::eras() as $e) {
            if ($tok === $e[0] || $tok === $e[2]) {
                return $e;
            }
            if (strlen($tok) === 1 && preg_match('/\A[A-Za-z]\z/', $tok) === 1 && strtoupper($tok) === $e[1]) {
                return $e;
            }
        }
        return null;
    }

    // 元号の番号（1 明治〜5 令和）は Core::eras() の並び順 + 1。

    /** 半角数字 width けたを確かめ、[元号の番号, 年] を返す */
    private static function splitCode(string $text, int $width): array
    {
        if (strlen($text) !== $width || !Core::isDig($text)) {
            throw Core::parseError('半角数字 ' . $width . ' けたで書いてください', DatesCalcErrorCodes::CODE_DIGITS);
        }
        $g = (int) $text[0];
        $yy = (int) substr($text, 1, 2);
        if ($g < 1 || $g > 5 || $yy < 1) {
            throw Core::invalid('元号の番号（1〜5）か年が不正です', DatesCalcErrorCodes::BAD_ERA_NUMBER_OR_YEAR);
        }
        return [$g, $yy];
    }

    private static function needRule(int $rule): int
    {
        if ($rule !== 0 && $rule !== 1) {
            throw Core::invalid('rule は 0（法律どおり）か 1（年度で切り替え）です', ComErrorCodes::BAD_ENUM);
        }
        return $rule;
    }

    /** 改元の日 start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年） */
    private static function fiscalFirstYear(int $start): int
    {
        list($y, $m, $d) = Core::fromOrd($start);
        return ($m * 100 + $d) <= 401 ? $y : $y + 1;
    }

    /** 元号 g の、ルールでの [最初の年, 最後の年（無ければ null）] */
    private static function eraYears(int $g, int $rule): array
    {
        $eras = Core::eras();
        $e = $eras[$g - 1];
        if ($rule === 0) {
            return [Core::fromOrd($e[3])[0], $e[4] === null ? null : Core::fromOrd($e[4])[0]];
        }
        return [self::fiscalFirstYear($e[3]), $g === count($eras) ? null : self::fiscalFirstYear($eras[$g][3])];
    }

    private static function codeYear(int $g, int $yy, int $rule): int
    {
        list($first, $last) = self::eraYears($g, $rule);
        $gy = Core::fromOrd(Core::eras()[$g - 1][3])[0] + $yy - 1;
        if ($gy < $first || ($last !== null && $gy > $last)) {
            throw Core::invalid('その元号にない年です', DatesCalcErrorCodes::NO_SUCH_ERA_YEAR);
        }
        if ($gy < Core::WAREKI_MIN_YEAR || $gy > Core::WAREKI_MAX_YEAR) {
            throw Core::rangeError('和暦は 1873〜2099 年だけです', DateErrorCodes::WAREKI_OUT_OF_RANGE);
        }
        return $gy;
    }

    /** 通日 n の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は RANGE */
    private static function eraIndex(int $n, int $rule): int
    {
        Core::eraOfOrd($n);                                   // 範囲の確かめ
        if ($rule === 1) {
            list($y, $m) = Core::fromOrd($n);
            $n = Core::toOrd($m >= 4 ? $y : $y - 1, 4, 1);    // 年度の初日
        }
        $g = 1;
        foreach (Core::eras() as $k => $e) {
            if ($n >= $e[3]) {
                $g = $k + 1;
            }
        }
        return $g;
    }

    /** [元号の番号, 元号の年] */
    private static function eraIndexYear(int $n, int $rule): array
    {
        $g = self::eraIndex($n, $rule);
        return [$g, Core::fromOrd($n)[0] - Core::fromOrd(Core::eras()[$g - 1][3])[0] + 1];
    }

    // ---------------------------------------------------------------- 曜日
    /** 曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土。 */
    public static function weekday(DateTimeInterface $date, int $style = 0): int
    {
        try {
            $w = Core::isoWd(Core::ordOf($date));
            if ($style === 0) {
                return $w;
            }
            if ($style === 1) {
                return $w % 7;
            }
            throw Core::invalid('style は 0 か 1 です', ComErrorCodes::BAD_ENUM);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_WEEKDAY, [$date, $style]);
        }
    }

    /** 曜日の名前。style 0 `月`・1 `月曜日`・2 `Mon`・3 `Monday`。 */
    public static function weekdayName(DateTimeInterface $date, int $style = 0): string
    {
        try {
            $w = Core::isoWd(Core::ordOf($date)) - 1;
            switch ($style) {
                case 0:
                    return Core::WD_KANJI[$w];
                case 1:
                    return Core::WD_KANJI[$w] . '曜日';
                case 2:
                    return Core::WD_EN3[$w];
                case 3:
                    return Core::WD_EN[$w];
            }
            throw Core::invalid('style は 0〜3 です', ComErrorCodes::BAD_ENUM);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_WEEKDAY_NAME, [$date, $style]);
        }
    }

    public static function isWeekend(DateTimeInterface $date): bool
    {
        try {
            return Core::isoWd(Core::ordOf($date)) >= 6;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_IS_WEEKEND, [$date]);
        }
    }

    /** その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める。 */
    public static function nextWeekday(DateTimeInterface $date, int $weekday, bool $include = false): DateTimeImmutable
    {
        try {
            $n = Core::ordOf($date);
            if ($weekday < 1 || $weekday > 7) {
                throw Core::invalid('曜日は 1〜7 です', ComErrorCodes::BAD_ENUM);
            }
            $delta = Core::mod($weekday - Core::isoWd($n), 7);
            if ($delta === 0 && !$include) {
                $delta = 7;
            }
            return Core::dateOf($n + $delta);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_NEXT_WEEKDAY, [$date, $weekday, $include]);
        }
    }

    public static function prevWeekday(DateTimeInterface $date, int $weekday, bool $include = false): DateTimeImmutable
    {
        try {
            $n = Core::ordOf($date);
            if ($weekday < 1 || $weekday > 7) {
                throw Core::invalid('曜日は 1〜7 です', ComErrorCodes::BAD_ENUM);
            }
            $delta = Core::mod(Core::isoWd($n) - $weekday, 7);
            if ($delta === 0 && !$include) {
                $delta = 7;
            }
            return Core::dateOf($n - $delta);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_PREV_WEEKDAY, [$date, $weekday, $include]);
        }
    }

    /** 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID。 */
    public static function nthWeekday(int $year, int $month, int $n, int $weekday): DateTimeImmutable
    {
        try {
            Core::needMonth($month);
            if ($weekday < 1 || $weekday > 7 || $n === 0 || $n > 5 || $n < -5) {
                throw Core::invalid('n か曜日が範囲外です', DatesCalcErrorCodes::BAD_NTH_OR_WEEKDAY);
            }
            Core::needYear($year);
            $first = Core::toOrd($year, $month, 1);
            $dm = Core::dim($year, $month);
            if ($n > 0) {
                $day = 1 + Core::mod($weekday - Core::isoWd($first), 7) + 7 * ($n - 1);
            } else {
                $day = $dm - Core::mod(Core::isoWd($first + $dm - 1) - $weekday, 7) - 7 * (-$n - 1);
            }
            if ($day < 1 || $day > $dm) {
                throw Core::invalid('その月に該当の日がありません', DatesCalcErrorCodes::NO_SUCH_WEEKDAY_IN_MONTH);
            }
            return Core::dateOf($first + $day - 1);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_NTH_WEEKDAY, [$year, $month, $n, $weekday]);
        }
    }

    // ---------------------------------------------------------------- 足し引き
    public static function addDays(DateTimeInterface $date, int $n): DateTimeImmutable
    {
        try {
            return Core::dateOf(Core::ordOf($date) + Core::sat($n, 5000000));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_ADD_DAYS, [$date, $n]);
        }
    }

    public static function addWeeks(DateTimeInterface $date, int $n): DateTimeImmutable
    {
        try {
            return Core::dateOf(Core::ordOf($date) + 7 * Core::sat($n, 1000000));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_ADD_WEEKS, [$date, $n]);
        }
    }

    public static function addMonths(DateTimeInterface $date, int $n, int $endMode = 0): DateTimeImmutable
    {
        try {
            return Core::dateOf(self::addMonthsOrd(Core::ordOf($date), $n, $endMode));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_ADD_MONTHS, [$date, $n, $endMode]);
        }
    }

    /** 年を足す。2/29 だけ leapMode（0: 2/28、1: 3/1）で扱う。 */
    public static function addYears(DateTimeInterface $date, int $n, int $leapMode = 0): DateTimeImmutable
    {
        try {
            if ($leapMode !== 0 && $leapMode !== 1) {
                throw Core::invalid('leap_mode は 0 か 1 です', ComErrorCodes::BAD_ENUM);
            }
            list($y, $m, $d) = Core::fromOrd(Core::ordOf($date));
            $y2 = $y + Core::sat($n, 20000);
            Core::needYear($y2);
            if ($m === 2 && $d === 29 && !Core::isLeap($y2)) {
                return Core::dateOf($leapMode === 0 ? Core::toOrd($y2, 2, 28) : Core::toOrd($y2, 3, 1));
            }
            return Core::dateOf(Core::toOrd($y2, $m, $d));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_ADD_YEARS, [$date, $n, $leapMode]);
        }
    }

    public static function addYmd(DateTimeInterface $date, int $years, int $months, int $days, int $endMode = 0): DateTimeImmutable
    {
        try {
            $total = Core::sat($years, 20000) * 12 + Core::sat($months, 400000);
            $r = self::addMonthsOrd(Core::ordOf($date), $total, $endMode);
            return Core::dateOf($r + Core::sat($days, 5000000));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_ADD_YMD, [$date, $years, $months, $days, $endMode]);
        }
    }

    // ---------------------------------------------------------------- 差
    public static function diffDays(DateTimeInterface $from, DateTimeInterface $to): int
    {
        try {
            $a = Core::ordOf($from);
            return Core::ordOf($to) - $a;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_DIFF_DAYS, [$from, $to]);
        }
    }

    public static function diffWeeks(DateTimeInterface $from, DateTimeInterface $to): int
    {
        try {
            $a = Core::ordOf($from);
            return Core::tdiv(Core::ordOf($to) - $a, 7);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_DIFF_WEEKS, [$from, $to]);
        }
    }

    /** 満の月数（addMonths(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）。 */
    public static function diffMonths(DateTimeInterface $from, DateTimeInterface $to): int
    {
        try {
            $a = Core::ordOf($from);
            return self::diffMonthsOrd($a, Core::ordOf($to));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_DIFF_MONTHS, [$from, $to]);
        }
    }

    public static function diffYears(DateTimeInterface $from, DateTimeInterface $to): int
    {
        try {
            $a = Core::ordOf($from);
            return Core::tdiv(self::diffMonthsOrd($a, Core::ordOf($to)), 12);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_DIFF_YEARS, [$from, $to]);
        }
    }

    /**
     * `[年, 月, 日]`。to が from より前なら INVALID。
     *
     * @return int[]
     */
    public static function diffYmd(DateTimeInterface $from, DateTimeInterface $to): array
    {
        try {
            $a = Core::ordOf($from);
            $b = Core::ordOf($to);
            if ($b < $a) {
                throw Core::invalid('終了日が開始日より前です', DatesCalcErrorCodes::END_BEFORE_START);
            }
            $m = self::diffMonthsOrd($a, $b);
            $base = self::addMonthsOrd($a, $m, 0);
            return [intdiv($m, 12), $m % 12, $b - $base];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_DIFF_YMD, [$from, $to]);
        }
    }

    // ---------------------------------------------------------------- 月・年
    public static function firstOfMonth(DateTimeInterface $date): DateTimeImmutable
    {
        try {
            list($y, $m) = Core::fromOrd(Core::ordOf($date));
            return Core::dateOf(Core::toOrd($y, $m, 1));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_FIRST_OF_MONTH, [$date]);
        }
    }

    public static function endOfMonth(DateTimeInterface $date): DateTimeImmutable
    {
        try {
            list($y, $m) = Core::fromOrd(Core::ordOf($date));
            return Core::dateOf(Core::toOrd($y, $m, Core::dim($y, $m)));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_END_OF_MONTH, [$date]);
        }
    }

    public static function daysInMonth(int $year, int $month): int
    {
        try {
            Core::needMonth($month);
            Core::needYear($year);
            return Core::dim($year, $month);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_DAYS_IN_MONTH, [$year, $month]);
        }
    }

    public static function isLeapYear(int $year): bool
    {
        try {
            Core::needYear($year);
            return Core::isLeap($year);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_IS_LEAP_YEAR, [$year]);
        }
    }

    public static function dayOfYear(DateTimeInterface $date): int
    {
        try {
            $n = Core::ordOf($date);
            return $n - Core::toOrd(Core::fromOrd($n)[0], 1, 1) + 1;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_DAY_OF_YEAR, [$date]);
        }
    }

    public static function addYearMonth(string $ym, int $n): string
    {
        try {
            list($y, $m) = Core::parseYm($ym);
            list($y2, $m2) = Core::ymAdd($y, $m, $n);
            return Core::fmtYm($y2, $m2);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_ADD_YEAR_MONTH, [$ym, $n]);
        }
    }

    public static function diffYearMonth(string $fromYm, string $toYm): int
    {
        try {
            list($fy, $fm) = Core::parseYm($fromYm);
            list($ty, $tm) = Core::parseYm($toYm);
            return ($ty * 12 + $tm) - ($fy * 12 + $fm);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_DIFF_YEAR_MONTH, [$fromYm, $toYm]);
        }
    }

    /**
     * 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE。
     *
     * @return string[]
     */
    public static function listYearMonths(string $fromYm, string $toYm): array
    {
        try {
            list($fy, $fm) = Core::parseYm($fromYm);
            list($ty, $tm) = Core::parseYm($toYm);
            $cnt = ($ty * 12 + $tm) - ($fy * 12 + $fm) + 1;
            if ($cnt <= 0) {
                return [];
            }
            if ($cnt > Core::LIST_LIMIT) {
                throw Core::rangeError('一覧が 3,700 個を超えます', DatesCalcErrorCodes::LIST_TOO_LONG);
            }
            $out = [];
            for ($i = 0; $i < $cnt; $i++) {
                list($y, $m) = Core::ymAdd($fy, $fm, $i);
                $out[] = Core::fmtYm($y, $m);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_LIST_YEAR_MONTHS, [$fromYm, $toYm]);
        }
    }

    // ---------------------------------------------------------------- 週
    public static function weekStart(DateTimeInterface $date, int $start = 0): DateTimeImmutable
    {
        try {
            $n = Core::ordOf($date);
            return Core::dateOf($n - self::weekOffset($n, $start));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_WEEK_START, [$date, $start]);
        }
    }

    public static function weekEnd(DateTimeInterface $date, int $start = 0): DateTimeImmutable
    {
        try {
            $n = Core::ordOf($date);
            return Core::dateOf($n - self::weekOffset($n, $start) + 6);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_WEEK_END, [$date, $start]);
        }
    }

    public static function isoWeek(DateTimeInterface $date): int
    {
        try {
            $n = Core::ordOf($date);
            $th = $n - Core::isoWd($n) + 4;          // その週の木曜日
            $y = Core::fromOrd($th)[0];
            return Core::fdiv($th - Core::toOrd($y, 1, 1), 7) + 1;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_ISO_WEEK, [$date]);
        }
    }

    public static function isoWeekYear(DateTimeInterface $date): int
    {
        try {
            $n = Core::ordOf($date);
            return Core::fromOrd($n - Core::isoWd($n) + 4)[0];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_ISO_WEEK_YEAR, [$date]);
        }
    }

    /** 1 日を含む週を第 1 週として、何週目か。 */
    public static function weekOfMonth(DateTimeInterface $date, int $start = 0): int
    {
        try {
            list($y, $m, $d) = Core::fromOrd(Core::ordOf($date));
            $off = self::weekOffset(Core::toOrd($y, $m, 1), $start);
            return Core::fdiv($off + $d - 1, 7) + 1;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_WEEK_OF_MONTH, [$date, $start]);
        }
    }

    // ---------------------------------------------------------------- 年度・期
    /** 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）。 */
    public static function fiscalYear(DateTimeInterface $date, int $startMonth = 4): int
    {
        try {
            self::needStart($startMonth);
            list($y, $m) = Core::fromOrd(Core::ordOf($date));
            return $m >= $startMonth ? $y : $y - 1;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_FISCAL_YEAR, [$date, $startMonth]);
        }
    }

    public static function fiscalYearStart(int $fiscalYear, int $startMonth = 4): DateTimeImmutable
    {
        try {
            self::needStart($startMonth);
            Core::needYear($fiscalYear);
            return Core::dateOf(Core::toOrd($fiscalYear, $startMonth, 1));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_FISCAL_YEAR_START, [$fiscalYear, $startMonth]);
        }
    }

    public static function fiscalYearEnd(int $fiscalYear, int $startMonth = 4): DateTimeImmutable
    {
        try {
            self::needStart($startMonth);
            Core::needYear($fiscalYear);
            if ($startMonth === 1) {
                return Core::dateOf(Core::toOrd($fiscalYear, 12, 31));
            }
            Core::needYear($fiscalYear + 1);
            return Core::dateOf(Core::toOrd($fiscalYear + 1, $startMonth, 1) - 1);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_FISCAL_YEAR_END, [$fiscalYear, $startMonth]);
        }
    }

    public static function fiscalQuarter(DateTimeInterface $date, int $startMonth = 4): int
    {
        try {
            self::needStart($startMonth);
            return intdiv(self::fiscalK(Core::ordOf($date), $startMonth)[2], 3) + 1;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_FISCAL_QUARTER, [$date, $startMonth]);
        }
    }

    public static function quarterStart(DateTimeInterface $date, int $startMonth = 4): DateTimeImmutable
    {
        try {
            self::needStart($startMonth);
            list($y, $m, $k) = self::fiscalK(Core::ordOf($date), $startMonth);
            list($y2, $m2) = Core::ymAdd($y, $m, -($k % 3));
            return Core::dateOf(Core::toOrd($y2, $m2, 1));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_QUARTER_START, [$date, $startMonth]);
        }
    }

    public static function quarterEnd(DateTimeInterface $date, int $startMonth = 4): DateTimeImmutable
    {
        try {
            self::needStart($startMonth);
            list($y, $m, $k) = self::fiscalK(Core::ordOf($date), $startMonth);
            list($y2, $m2) = Core::ymAdd($y, $m, 3 - ($k % 3));   // 次の四半期の最初の月
            return Core::dateOf(Core::toOrd($y2, $m2, 1) - 1);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_QUARTER_END, [$date, $startMonth]);
        }
    }

    /** 1 上期・2 下期。 */
    public static function fiscalHalf(DateTimeInterface $date, int $startMonth = 4): int
    {
        try {
            self::needStart($startMonth);
            return self::fiscalK(Core::ordOf($date), $startMonth)[2] < 6 ? 1 : 2;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_FISCAL_HALF, [$date, $startMonth]);
        }
    }

    // ---------------------------------------------------------------- 期間
    public static function overlaps(DateTimeInterface $aFrom, DateTimeInterface $aTo, DateTimeInterface $bFrom, DateTimeInterface $bTo): bool
    {
        try {
            $af = Core::ordOf($aFrom);
            $at = Core::ordOf($aTo);
            $bf = Core::ordOf($bFrom);
            $bt = Core::ordOf($bTo);
            if ($af > $at || $bf > $bt) {
                throw Core::invalid('期間の始めが終わりより後です', DatesCalcErrorCodes::PERIOD_REVERSED);
            }
            return max($af, $bf) <= min($at, $bt);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_OVERLAPS, [$aFrom, $aTo, $bFrom, $bTo]);
        }
    }

    public static function overlapDays(DateTimeInterface $aFrom, DateTimeInterface $aTo, DateTimeInterface $bFrom, DateTimeInterface $bTo): int
    {
        try {
            $af = Core::ordOf($aFrom);
            $at = Core::ordOf($aTo);
            $bf = Core::ordOf($bFrom);
            $bt = Core::ordOf($bTo);
            if ($af > $at || $bf > $bt) {
                throw Core::invalid('期間の始めが終わりより後です', DatesCalcErrorCodes::PERIOD_REVERSED);
            }
            return max(0, min($at, $bt) - max($af, $bf) + 1);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_OVERLAP_DAYS, [$aFrom, $aTo, $bFrom, $bTo]);
        }
    }

    /**
     * 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。
     *
     * @return DateTimeImmutable[]
     */
    public static function listDays(DateTimeInterface $from, DateTimeInterface $to, int $weekdays = 127): array
    {
        try {
            $f = Core::ordOf($from);
            $t = Core::ordOf($to);
            if ($weekdays < 1 || $weekdays > 127) {
                throw Core::invalid('weekdays は 1〜127 です', DatesCalcErrorCodes::BAD_WEEKDAY_MASK);
            }
            $out = [];
            for ($n = $f; $n <= $t; $n++) {
                if (($weekdays & (1 << (Core::isoWd($n) - 1))) !== 0) {
                    $out[] = Core::dateOf($n);
                    if (count($out) > Core::LIST_LIMIT) {
                        throw Core::rangeError('一覧が 3,700 個を超えます', DatesCalcErrorCodes::LIST_TOO_LONG);
                    }
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_LIST_DAYS, [$from, $to, $weekdays]);
        }
    }

    /** `YYYY-MM-DD`（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら true。 */
    public static function isValidDate(string $text): bool
    {
        try {
            Core::parseIso($text);
            return true;
        } catch (HikariKitCalcException $e) {
            return false;
        }
    }

    // ---------------------------------------------------------------- 暦の周辺
    /** 元号（令和 など）。1873-01-01〜2099-12-31 の外は RANGE。 */
    public static function eraOf(DateTimeInterface $date): string
    {
        try {
            return Core::eraOfOrd(Core::ordOf($date))[0];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_WAREKI_ERA_OF, [$date]);
        }
    }

    /** 元号の年（元年は 1）。 */
    public static function eraYear(DateTimeInterface $date): int
    {
        try {
            return Core::eraParts(Core::ordOf($date))[1];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_WAREKI_ERA_YEAR, [$date]);
        }
    }

    /**
     * 元号の表 `[[元号, 略記, 初日, 末日], ...]`（末日の無い令和は空文字）。
     *
     * @return string[][]
     */
    public static function eras(): array
    {
        $out = [];
        foreach (Core::eras() as $e) {
            $out[] = [$e[0], $e[1], Core::fmtDate($e[3]), $e[4] === null ? '' : Core::fmtDate($e[4])];
        }
        return $out;
    }

    /** 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE。 */
    public static function toSeireki(string $era, int $year): int
    {
        try {
            $e = self::eraByName($era);
            if ($e === null || $year < 1) {
                throw Core::invalid('元号か年が不正です', DatesCalcErrorCodes::BAD_ERA_NAME_OR_YEAR);
            }
            $gy = Core::fromOrd($e[3])[0] + Core::sat($year, 20000) - 1;
            if ($e[4] !== null && $gy > Core::fromOrd($e[4])[0]) {
                throw Core::invalid('その元号にない年です', DatesCalcErrorCodes::NO_SUCH_ERA_YEAR);
            }
            if ($gy < Core::WAREKI_MIN_YEAR || $gy > Core::WAREKI_MAX_YEAR) {
                throw Core::rangeError('和暦は 1873〜2099 年だけです', DateErrorCodes::WAREKI_OUT_OF_RANGE);
            }
            return $gy;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_WAREKI_TO_SEIREKI, [$era, $year]);
        }
    }

    /** 元号の切り替わりのルール: 法律どおり（改元の日に切り替える） */
    const ERA_RULE_LAW = 0;
    /** 元号の切り替わりのルール: 年度（4 月 1 日始まり）で切り替える。年度の初日の元号を使い、年の数え方はふつうの年のまま */
    const ERA_RULE_FISCAL = 1;

    /**
     * 元号の番号つきの年 `GYY`（例 `"504"` = 令和 4 年）から西暦の年。元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。
     * rule は 0 法律どおり・1 年度で切り替え（1 では平成 32 年がある・令和元年は無い）。半角数字 3 けた以外は PARSE、
     * 番号が 1〜5 の外・年が 00・その元号に無い年・rule が 0/1 以外は INVALID、1873〜2099 年の外は RANGE。
     */
    public static function yearFromCode(string $text, int $rule = 0): int
    {
        try {
            list($g, $yy) = self::splitCode($text, 3);
            return self::codeYear($g, $yy, self::needRule($rule));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_WAREKI_YEAR_FROM_CODE, [$text, $rule]);
        }
    }

    /**
     * 元号の番号つきの日付 `GYYMMDD`（例 `"5040401"` = 令和 4 年 4 月 1 日）を日付にする。年までは yearFromCode と同じ決まり。
     * 存在しない日や、そのルールでその元号にならない日（rule 0 の `"4310501"` など）は INVALID。
     */
    public static function fromCode(string $text, int $rule = 0): DateTimeImmutable
    {
        try {
            list($g, $yy) = self::splitCode($text, 7);
            $r = self::needRule($rule);
            $gy = self::codeYear($g, $yy, $r);
            $m = (int) substr($text, 3, 2);
            $d = (int) substr($text, 5, 2);
            if ($m < 1 || $m > 12 || $d < 1 || $d > Core::dim($gy, $m)) {
                throw Core::invalid('存在しない日です', ComErrorCodes::NO_SUCH_DATE);
            }
            $n = Core::toOrd($gy, $m, $d);
            if (self::eraIndex($n, $r) !== $g) {
                throw Core::invalid('その元号の期間にない日です', DateErrorCodes::OUTSIDE_ERA);
            }
            return Core::dateOf($n);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_WAREKI_FROM_CODE, [$text, $rule]);
        }
    }

    /** 日付を元号の番号つきの 7 けた `GYYMMDD` にする（例 2022-04-01 → `"5040401"`）。1873-01-01〜2099-12-31 の外は RANGE。 */
    public static function toCode(DateTimeInterface $date, int $rule = 0): string
    {
        try {
            $n = Core::ordOf($date);
            Core::eraOfOrd($n);                                   // 1873〜2099 年の外は RANGE（rule より先）
            $r = self::needRule($rule);
            list($g, $yy) = self::eraIndexYear($n, $r);
            list(, $m, $d) = Core::fromOrd($n);
            return sprintf('%d%02d%02d%02d', $g, $yy, $m, $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_WAREKI_TO_CODE, [$date, $rule]);
        }
    }

    /** 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。決まりは fromCode と同じ。 */
    public static function codeToYmd(string $text, int $rule = 0): string
    {
        try {
            list($y, $m, $d) = Core::fromOrd(Core::ordOf(self::fromCode($text, $rule)));
            return sprintf('%04d%02d%02d', $y, $m, $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_WAREKI_CODE_TO_YMD, [$text, $rule]);
        }
    }

    /**
     * 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
     * 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
     */
    public static function ymdToCode(string $text, int $rule = 0): string
    {
        try {
            if (strlen($text) !== 8 || !Core::isDig($text)) {
                throw Core::parseError('半角数字 8 けたで書いてください', DatesCalcErrorCodes::CODE_DIGITS);
            }
            $y = (int) substr($text, 0, 4);
            $m = (int) substr($text, 4, 2);
            $d = (int) substr($text, 6, 2);
            if ($y < 1 || $m < 1 || $m > 12 || $d < 1 || $d > Core::dim($y, $m)) {
                throw Core::invalid('存在しない日です', ComErrorCodes::NO_SUCH_DATE);
            }
            return self::toCode(Core::dateOf(Core::toOrd($y, $m, $d)), $rule);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_WAREKI_YMD_TO_CODE, [$text, $rule]);
        }
    }

    /**
     * 元号の切り替わりのルールを選んで和暦の文字列にする。style は Wareki::format と同じ
     * （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。rule 0 は Wareki::format と同じ答え。
     * 1 では 2020-01-15 が 平成32年1月15日、令和は 2 年 4 月 1 日から。
     * 1873-01-01〜2099-12-31 の外は RANGE、style・rule の範囲外は INVALID。
     */
    public static function formatWithRule(DateTimeInterface $date, int $style, int $rule): string
    {
        try {
            $n = Core::ordOf($date);
            Core::eraOfOrd($n);                                   // 1873〜2099 年の外は RANGE（style・rule より先）
            if ($style < 0 || $style > 3) {
                throw Core::invalid('style は 0〜3 です', ComErrorCodes::BAD_ENUM);
            }
            $r = self::needRule($rule);
            list($g, $ey) = self::eraIndexYear($n, $r);
            list(, $m, $d) = Core::fromOrd($n);
            $e = Core::eras()[$g - 1];
            if ($style === 0) {
                return sprintf('%s%s年%d月%d日', $e[0], $ey === 1 ? '元' : (string) $ey, $m, $d);
            }
            if ($style === 1) {
                return sprintf('%s%d年%d月%d日', $e[0], $ey, $m, $d);
            }
            if ($style === 2) {
                return sprintf('%s%d.%d.%d', $e[1], $ey, $m, $d);
            }
            return sprintf('%s%02d.%02d.%02d', $e[1], $ey, $m, $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_WAREKI_FORMAT_WITH_RULE, [$date, $style, $rule]);
        }
    }

    /** 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）。 */
    public static function etoOfYear(int $year): string
    {
        try {
            Core::needYear($year);
            $i = Core::mod($year - 4, 60);            // 4 年が甲子
            return self::STEMS[$i % 10] . self::BRANCHES[$i % 12];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_ETO_OF_YEAR, [$year]);
        }
    }

    /** 日の干支（60 日の周期。2000-01-01 は戊午）。 */
    public static function etoOfDay(DateTimeInterface $date): string
    {
        try {
            $n = Core::ordOf($date);
            $i = Core::mod($n + 1721425 + 49, 60);    // 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
            return self::STEMS[$i % 10] . self::BRANCHES[$i % 12];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALC_ETO_OF_DAY, [$date]);
        }
    }

    /** 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）。 */
    public static function schoolGrade(DateTimeInterface $birth, DateTimeInterface $on): int
    {
        try {
            $b = Core::ordOf($birth);
            $o = Core::ordOf($on);
            if ($o < $b) {
                throw Core::invalid('基準日が生年月日より前です', DateErrorCodes::BASE_BEFORE_BIRTH);
            }
            list($by, $bm, $bd) = Core::fromOrd($b);
            list($oy, $om) = Core::fromOrd($o);
            $schoolYear = $om >= 4 ? $oy : $oy - 1;
            $entry = ($bm < 4 || ($bm === 4 && $bd <= 1)) ? $by + 6 : $by + 7;
            $g = $schoolYear - $entry + 1;
            if ($g < 1) {
                return 0;
            }
            return $g > 12 ? 13 : $g;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_AGES_SCHOOL_GRADE, [$birth, $on]);
        }
    }
}
