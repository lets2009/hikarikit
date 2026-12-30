<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesCalendar;

use DateTimeImmutable;
use DateTimeInterface;
use MileageTechno\HikariKit\DatesCalc\Core;
use MileageTechno\HikariKit\DatesCalc\HikariKitCalcException;
use MileageTechno\HikariKit\DatesCalendar\ErrorCodes as DatesCalendarErrorCodes;
use MileageTechno\HikariKit\Dates\DateErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\DatesCalc\ErrorCodes as DatesCalcErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\DatesCalendar\ErrorCodes as LookCodes;

/**
 * 会社のカレンダー：文字で書いた定義（`base=std;weekly=wed;dates=…`）から営業日を数える・探す・動かす／営業時間で期限を求める。
 *
 * 定義の書き方・誤りの場所つきの INVALID（HikariKitCalendarException::getWhere()）は 説明書_日付の拡充モジュール.md。
 * 祝日を使う定義（`holiday=jp`・`base` が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。
 * 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
 * 最後の引数 `$calendar` が定義の文字列。関数 id は dates.calendar.*。
 */
final class CompanyCalendar
{
    /** adjust の寄せ方（既存の日付モジュールの Adjust と同じ番号） */
    const ADJUST_NONE = 0;
    const ADJUST_NEXT = 1;
    const ADJUST_PREV = 2;
    const ADJUST_NEXT_OR_PREV = 3;   // 翌営業日（月をまたぐなら前営業日）
    const ADJUST_PREV_OR_NEXT = 4;   // 前営業日（月をまたぐなら翌営業日）

    private const WS = [' ', "\t", "\r", "\n", '　'];
    private const CAL_WD = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    private const CAL_NAMES = ['base', 'weekly', 'nth', 'yearly', 'holiday', 'dates', 'work'];
    private const CAL_BASES = ['none', 'std', 'bank', 'gov'];
    private const NTH_HEADS = ['1', '2', '3', '4', '5', '-1', '-2', '-3', '-4', '-5'];

    /** @var array<string, array> */
    private static $cache = [];

    private function __construct()
    {
    }

    private static function bad(?string $where = null, ?string $errorCode = null): HikariKitCalendarException
    {
        return HikariKitCalendarException::invalidAt($where, 'カレンダーの定義が不正です', $errorCode);
    }

    /** @return string[] */
    private static function items(string $value): array
    {
        return $value !== '' ? explode(',', $value) : [];
    }

    /** `MM-DD` → 月 * 100 + 日 */
    private static function parseMd(string $t, string $name, int $idx): int
    {
        if (strlen($t) !== 5 || $t[2] !== '-' || !Core::isDig(substr($t, 0, 2)) || !Core::isDig(substr($t, 3))) {
            throw self::bad($name . ':' . $idx, DatesCalendarErrorCodes::BAD_YEARLY_ITEM);
        }
        $m = (int) substr($t, 0, 2);
        $d = (int) substr($t, 3);
        if ($m < 1 || $m > 12 || $d < 1 || $d > Core::dim(2000, $m)) {   // 2/29 は書いてよい（うるう年だけ休み）
            throw self::bad($name . ':' . $idx, DatesCalendarErrorCodes::BAD_YEARLY_ITEM);
        }
        return $m * 100 + $d;
    }

    /** @return int[] [通日の始め, 終わり] */
    private static function parseDateItem(string $t, string $name, int $idx): array
    {
        $parts = explode('..', $t);
        if (count($parts) > 2) {
            throw self::bad($name . ':' . $idx, DatesCalendarErrorCodes::BAD_DATE_ITEM);
        }
        try {
            $a = Core::parseIso($parts[0]);
            $b = count($parts) === 1 ? $a : Core::parseIso($parts[1]);
        } catch (HikariKitCalcException $e) {
            throw self::bad($name . ':' . $idx, DatesCalendarErrorCodes::BAD_DATE_ITEM);
        }
        if ($a > $b) {
            throw self::bad($name . ':' . $idx, DatesCalendarErrorCodes::BAD_DATE_ITEM);
        }
        return [$a, $b];
    }

    private static function fmtMd(int $v): string
    {
        return sprintf('%02d-%02d', intdiv($v, 100), $v % 100);
    }

    /**
     * @param int[][] $list
     * @return int[][]
     */
    private static function uniqSorted(array $list): array
    {
        $seen = [];
        foreach ($list as $r) {
            $seen[$r[0] . ',' . $r[1]] = $r;
        }
        $out = array_values($seen);
        usort($out, function ($x, $y) {
            return $x[0] <=> $y[0] ?: $x[1] <=> $y[1];
        });
        return $out;
    }

    /**
     * カレンダーの定義を読む。決め: 空の区切り（末尾の `;` など）は無視。`名前` だけで `=` が無いものは INVALID@名前。
     * 値が空の `weekly=` などの並びは「なし」、`base=`・`holiday=` は INVALID@名前。
     */
    private static function parseUncached(string $text): array
    {
        $cal = ['base' => 'none', 'weekly' => [], 'nth' => [], 'yearly' => [], 'holiday' => 'none', 'dates' => [],
            'work' => [], 'text' => '', 'usesHoliday' => false];
        $s = str_replace(self::WS, '', $text);
        $seen = [];
        foreach (explode(';', $s) as $seg) {
            if ($seg === '') {
                continue;
            }
            $k = strpos($seg, '=');
            $name = $k === false ? $seg : substr($seg, 0, $k);
            $value = $k === false ? '' : substr($seg, $k + 1);
            if (!in_array($name, self::CAL_NAMES, true)) {
                throw self::bad($name, DatesCalendarErrorCodes::UNKNOWN_OR_DUPLICATE_NAME);
            }
            if (isset($seen[$name])) {
                throw self::bad($name, DatesCalendarErrorCodes::UNKNOWN_OR_DUPLICATE_NAME);
            }
            $seen[$name] = true;
            if ($k === false) {
                throw self::bad($name, DatesCalendarErrorCodes::MISSING_EQUALS);
            }
            if ($name === 'base') {
                if (!in_array($value, self::CAL_BASES, true)) {
                    throw self::bad($name, DatesCalendarErrorCodes::BAD_BASE_OR_HOLIDAY);
                }
                $cal['base'] = $value;
            } elseif ($name === 'holiday') {
                if ($value !== 'jp' && $value !== 'none') {
                    throw self::bad($name, DatesCalendarErrorCodes::BAD_BASE_OR_HOLIDAY);
                }
                $cal['holiday'] = $value;
            } elseif ($name === 'weekly') {
                foreach (self::items($value) as $i => $t) {
                    $w = array_search($t, self::CAL_WD, true);
                    if ($w === false) {
                        throw self::bad('weekly:' . ($i + 1), DatesCalendarErrorCodes::BAD_WEEKLY_OR_NTH);
                    }
                    $cal['weekly'][$w + 1] = true;
                }
            } elseif ($name === 'nth') {
                $got = [];
                foreach (self::items($value) as $i => $t) {
                    $w = substr($t, -3);
                    $head = strlen($t) >= 3 ? substr($t, 0, -3) : '';
                    if (!in_array($w, self::CAL_WD, true) || !in_array($head, self::NTH_HEADS, true)) {
                        throw self::bad('nth:' . ($i + 1), DatesCalendarErrorCodes::BAD_WEEKLY_OR_NTH);
                    }
                    $e = [(int) $head, (int) array_search($w, self::CAL_WD, true) + 1];
                    $got[$e[0] . ',' . $e[1]] = $e;
                }
                $nth = array_values($got);
                usort($nth, function ($x, $y) {
                    return $x[1] <=> $y[1] ?: $x[0] <=> $y[0];
                });
                $cal['nth'] = $nth;
            } elseif ($name === 'yearly') {
                $got = [];
                foreach (self::items($value) as $i => $t) {
                    $parts = explode('..', $t);
                    if (count($parts) > 2) {
                        throw self::bad('yearly:' . ($i + 1), DatesCalendarErrorCodes::BAD_YEARLY_ITEM);
                    }
                    $a = self::parseMd($parts[0], 'yearly', $i + 1);
                    $b = count($parts) === 1 ? $a : self::parseMd($parts[1], 'yearly', $i + 1);
                    $got[] = [$a, $b];
                }
                $cal['yearly'] = self::uniqSorted($got);
            } else {   // dates / work
                $got = [];
                foreach (self::items($value) as $i => $t) {
                    $got[] = self::parseDateItem($t, $name, $i + 1);
                }
                $cal[$name] = self::uniqSorted($got);
            }
        }
        $cal['usesHoliday'] = $cal['base'] !== 'none' || $cal['holiday'] === 'jp';
        // 決まった形
        $parts = [];
        if (isset($seen['base'])) {
            $parts[] = 'base=' . $cal['base'];
        }
        if (count($cal['weekly']) > 0) {
            $ws = array_keys($cal['weekly']);
            sort($ws);
            $parts[] = 'weekly=' . implode(',', array_map(function ($w) {
                return self::CAL_WD[$w - 1];
            }, $ws));
        }
        if (count($cal['nth']) > 0) {
            $parts[] = 'nth=' . implode(',', array_map(function ($e) {
                return $e[0] . self::CAL_WD[$e[1] - 1];
            }, $cal['nth']));
        }
        if (count($cal['yearly']) > 0) {
            $parts[] = 'yearly=' . implode(',', array_map(function ($r) {
                return $r[0] === $r[1] ? self::fmtMd($r[0]) : self::fmtMd($r[0]) . '..' . self::fmtMd($r[1]);
            }, $cal['yearly']));
        }
        if (isset($seen['holiday'])) {
            $parts[] = 'holiday=' . $cal['holiday'];
        }
        foreach (['dates', 'work'] as $nm) {
            if (count($cal[$nm]) > 0) {
                $parts[] = $nm . '=' . implode(',', array_map(function ($r) {
                    return $r[0] === $r[1] ? Core::fmtDate($r[0]) : Core::fmtDate($r[0]) . '..' . Core::fmtDate($r[1]);
                }, $cal[$nm]));
            }
        }
        $cal['text'] = implode(';', $parts);
        return $cal;
    }

    /** 定義を読む（同じ定義の読み直しを避ける小さな入れ物つき）。 */
    /** @internal 内部の部品（dates_terms・kessai・tsuhan・yoyaku が使う） */
    public static function parse(string $text): array
    {
        if (!isset(self::$cache[$text])) {
            $cal = self::parseUncached($text);
            if (count(self::$cache) >= 256) {
                self::$cache = [];
            }
            self::$cache[$text] = $cal;
        }
        return self::$cache[$text];
    }

    /** @param int[][] $rs */
    private static function inRanges(int $n, array $rs): bool
    {
        foreach ($rs as $r) {
            if ($r[0] <= $n && $n <= $r[1]) {
                return true;
            }
        }
        return false;
    }

    private static function closedReasonOf(array $cal, int $n): ?string
    {
        if (self::inRanges($n, $cal['work'])) {
            return null;                       // 決め: work に当たれば祝日の範囲も見ずに営業日
        }
        list($y, $m, $d) = Core::fromOrd($n);
        if ($cal['usesHoliday'] && ($y < Core::HOL_MIN || $y > Core::HOL_MAX)) {
            throw Core::rangeError('日付が範囲外です', DateErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE);
        }
        $w = Core::isoWd($n);
        if ($cal['base'] !== 'none') {
            if ($w === 6) {
                return '土曜';
            }
            if ($w === 7) {
                return '日曜';
            }
        }
        if ($cal['usesHoliday']) {
            $h = Core::holidayName($n);
            if ($h !== null) {
                return $h;
            }
        }
        if ($cal['base'] === 'bank' && (($m === 12 && $d === 31) || ($m === 1 && $d <= 3))) {
            return '年末年始';
        }
        if ($cal['base'] === 'gov' && (($m === 12 && $d >= 29) || ($m === 1 && $d <= 3))) {
            return '年末年始';
        }
        if (isset($cal['weekly'][$w])) {
            return '毎週';
        }
        if (count($cal['nth']) > 0) {
            $k = intdiv($d - 1, 7) + 1;
            $back = intdiv(Core::dim($y, $m) - $d, 7) + 1;
            foreach ($cal['nth'] as $e) {
                $nn = $e[0];
                if ($e[1] === $w && ($k === $nn || $back === -$nn)) {
                    $wk = Core::WD_KANJI[$w - 1];
                    if ($nn > 0) {
                        return '第' . $nn . $wk . '曜';
                    }
                    if ($nn === -1) {
                        return '最終' . $wk . '曜';
                    }
                    return '後ろから第' . (-$nn) . $wk . '曜';
                }
            }
        }
        $md = $m * 100 + $d;
        foreach ($cal['yearly'] as $r) {
            if ($r[0] <= $r[1] ? ($r[0] <= $md && $md <= $r[1]) : ($md >= $r[0] || $md <= $r[1])) {
                return '毎年';
            }
        }
        if (self::inRanges($n, $cal['dates'])) {
            return '指定日';
        }
        return null;
    }

    /** @internal 内部の部品（dates_terms・kessai・tsuhan・yoyaku が使う） */
    public static function isBd(array $cal, int $n): bool
    {
        return self::closedReasonOf($cal, $n) === null;
    }

    /** n の次（direction=1）か前（-1）の営業日。LIST_LIMIT 日探して無ければ RANGE */
    /** @internal 内部の部品（dates_terms・kessai・tsuhan・yoyaku が使う） */
    public static function step(array $cal, int $n, int $direction): int
    {
        $c = $n;
        for ($i = 0; $i < Core::LIST_LIMIT; $i++) {
            $c += $direction;
            if ($c < Core::MIN_ORD || $c > Core::MAX_ORD) {
                throw Core::rangeError('日付が範囲外です', DateErrorCodes::DATE_OUT_OF_RANGE);
            }
            if (self::isBd($cal, $c)) {
                return $c;
            }
        }
        throw Core::rangeError('日付が範囲外です', DatesCalendarErrorCodes::NO_BUSINESS_DAY_IN_LIMIT);
    }

    // ---------------------------------------------------------------- 公開の関数
    /** 定義を検査して決まった形に並べ直す。誤りは HikariKitCalendarException（getWhere() に場所）。 */
    public static function normalize(string $calendar): string
    {
        try {
            return self::parse($calendar)['text'];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_NORMALIZE, [$calendar]);
        }
    }

    public static function isBusinessDay(DateTimeInterface $date, string $calendar): bool
    {
        try {
            $n = Core::ordOf($date);
            return self::isBd(self::parse($calendar), $n);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_IS_BUSINESS_DAY, [$date, $calendar]);
        }
    }

    /** 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら null。 */
    public static function closedReason(DateTimeInterface $date, string $calendar): ?string
    {
        try {
            $n = Core::ordOf($date);
            return self::closedReasonOf(self::parse($calendar), $n);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_CLOSED_REASON, [$date, $calendar]);
        }
    }

    public static function nextBusinessDay(DateTimeInterface $date, string $calendar): DateTimeImmutable
    {
        try {
            $n = Core::ordOf($date);
            return Core::dateOf(self::step(self::parse($calendar), $n, 1));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_NEXT_BUSINESS_DAY, [$date, $calendar]);
        }
    }

    public static function prevBusinessDay(DateTimeInterface $date, string $calendar): DateTimeImmutable
    {
        try {
            $n = Core::ordOf($date);
            return Core::dateOf(self::step(self::parse($calendar), $n, -1));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_PREV_BUSINESS_DAY, [$date, $calendar]);
        }
    }

    /** n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）。 */
    public static function addBusinessDays(DateTimeInterface $date, int $n, string $calendar): DateTimeImmutable
    {
        try {
            $cur = Core::ordOf($date);
            $cal = self::parse($calendar);
            $s = $n >= 0 ? 1 : -1;
            $cnt = $n === PHP_INT_MIN ? PHP_INT_MAX : abs($n);
            for ($i = 0; $i < $cnt; $i++) {
                $cur = self::step($cal, $cur, $s);
            }
            return Core::dateOf($cur);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_ADD_BUSINESS_DAYS, [$date, $n, $calendar]);
        }
    }

    public static function adjust(DateTimeInterface $date, int $mode, string $calendar): DateTimeImmutable
    {
        try {
            $n = Core::ordOf($date);
            if ($mode < 0 || $mode > 4) {
                throw self::bad(null, ComErrorCodes::BAD_ENUM);                 // 列挙の番号の誤りは、定義の誤りより先
            }
            $cal = self::parse($calendar);
            if ($mode === 0 || self::isBd($cal, $n)) {
                return Core::dateOf($n);
            }
            if ($mode === 1) {
                return Core::dateOf(self::step($cal, $n, 1));
            }
            if ($mode === 2) {
                return Core::dateOf(self::step($cal, $n, -1));
            }
            $ym = array_slice(Core::fromOrd($n), 0, 2);
            if ($mode === 3) {
                $f = self::step($cal, $n, 1);
                return Core::dateOf(array_slice(Core::fromOrd($f), 0, 2) === $ym ? $f : self::step($cal, $n, -1));
            }
            $p = self::step($cal, $n, -1);
            return Core::dateOf(array_slice(Core::fromOrd($p), 0, 2) === $ym ? $p : self::step($cal, $n, 1));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_ADJUST, [$date, $mode, $calendar]);
        }
    }

    /** 両端を含む営業日数。from が後なら負。 */
    public static function countBusinessDays(DateTimeInterface $from, DateTimeInterface $to, string $calendar): int
    {
        try {
            $a = Core::ordOf($from);
            $b = Core::ordOf($to);
            $cal = self::parse($calendar);
            $sign = 1;
            if ($a > $b) {
                list($a, $b) = [$b, $a];
                $sign = -1;
            }
            $c = 0;
            for ($n = $a; $n <= $b; $n++) {
                if (self::isBd($cal, $n)) {
                    $c++;
                }
            }
            return $c * $sign;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_COUNT_BUSINESS_DAYS, [$from, $to, $calendar]);
        }
    }

    /** @return DateTimeImmutable[] */
    public static function listBusinessDays(DateTimeInterface $from, DateTimeInterface $to, string $calendar): array
    {
        try {
            $a = Core::ordOf($from);
            $b = Core::ordOf($to);
            $cal = self::parse($calendar);
            $out = [];
            for ($n = $a; $n <= $b; $n++) {
                if (self::isBd($cal, $n)) {
                    $out[] = Core::dateOf($n);
                    if (count($out) > Core::LIST_LIMIT) {
                        throw Core::rangeError('日付が範囲外です', DatesCalcErrorCodes::LIST_TOO_LONG);
                    }
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_LIST_BUSINESS_DAYS, [$from, $to, $calendar]);
        }
    }

    /**
     * 休みの日と理由の表 `[[YYYY-MM-DD, 理由], ...]`。
     *
     * @return string[][]
     */
    public static function listClosedDays(DateTimeInterface $from, DateTimeInterface $to, string $calendar): array
    {
        try {
            $a = Core::ordOf($from);
            $b = Core::ordOf($to);
            $cal = self::parse($calendar);
            $out = [];
            for ($n = $a; $n <= $b; $n++) {
                $r = self::closedReasonOf($cal, $n);
                if ($r !== null) {
                    $out[] = [Core::fmtDate($n), $r];
                    if (count($out) > Core::LIST_LIMIT) {
                        throw Core::rangeError('日付が範囲外です', DatesCalcErrorCodes::LIST_TOO_LONG);
                    }
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_LIST_CLOSED_DAYS, [$from, $to, $calendar]);
        }
    }

    /** @return int[] [月の最初の日の通日, 翌月の最初の日の通日] */
    /** @internal 内部の部品（dates_terms・kessai・tsuhan・yoyaku が使う） */
    public static function monthRange(int $y, int $m): array
    {
        Core::needMonth($m);
        Core::needYear($y);
        $first = Core::toOrd($y, $m, 1);
        return [$first, $first + Core::dim($y, $m)];
    }

    public static function businessDaysInMonth(int $year, int $month, string $calendar): int
    {
        try {
            $cal = self::parse($calendar);
            list($lo, $hi) = self::monthRange($year, $month);
            $c = 0;
            for ($n = $lo; $n < $hi; $n++) {
                if (self::isBd($cal, $n)) {
                    $c++;
                }
            }
            return $c;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH, [$year, $month, $calendar]);
        }
    }

    private static function nthBd(array $cal, int $y, int $m, int $k): int
    {
        if ($k === 0) {
            throw self::bad(null, DateErrorCodes::BAD_NTH_OR_MONTH);
        }
        list($lo, $hi) = self::monthRange($y, $m);
        $c = 0;
        if ($k > 0) {
            for ($n = $lo; $n < $hi; $n++) {
                if (self::isBd($cal, $n)) {
                    $c++;
                    if ($c === $k) {
                        return $n;
                    }
                }
            }
        } else {
            for ($n = $hi - 1; $n >= $lo; $n--) {
                if (self::isBd($cal, $n)) {
                    $c++;
                    if ($c === -$k) {
                        return $n;
                    }
                }
            }
        }
        throw self::bad(null, DateErrorCodes::NOT_ENOUGH_BUSINESS_DAYS);
    }

    /** 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID。 */
    public static function nthBusinessDay(int $year, int $month, int $n, string $calendar): DateTimeImmutable
    {
        try {
            return Core::dateOf(self::nthBd(self::parse($calendar), $year, $month, $n));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_NTH_BUSINESS_DAY, [$year, $month, $n, $calendar]);
        }
    }

    public static function lastBusinessDay(int $year, int $month, string $calendar): DateTimeImmutable
    {
        try {
            return Core::dateOf(self::nthBd(self::parse($calendar), $year, $month, -1));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_LAST_BUSINESS_DAY, [$year, $month, $calendar]);
        }
    }

    // ---------------------------------------------------------------- 営業時間
    /** @internal 内部の部品（dates_terms・kessai・tsuhan・yoyaku が使う） */
    public static function hm(string $t, bool $allow24, string $errorCode): int
    {
        if (strlen($t) !== 5 || $t[2] !== ':' || !Core::isDig(substr($t, 0, 2)) || !Core::isDig(substr($t, 3))) {
            throw self::bad(null, $errorCode);
        }
        $h = (int) substr($t, 0, 2);
        $mi = (int) substr($t, 3);
        if ($mi > 59 || $h > 24 || ($h === 24 && ($mi !== 0 || !$allow24))) {
            throw self::bad(null, $errorCode);
        }
        return $h * 60 + $mi;
    }

    /**
     * 営業時間の定義 `09:00-12:00,13:00-18:00` → [[開始の分, 終了の分], …]。誤りは INVALID。
     * 決め: 空白は許さない（空白があれば INVALID）。時間帯が接している（09:00-12:00,12:00-13:00）のは可。
     *
     * @return int[][]
     */
    /** @internal 内部の部品（dates_terms・kessai・tsuhan・yoyaku が使う） */
    public static function parseHours(string $text): array
    {
        if ($text === '') {
            throw self::bad(null, DatesCalendarErrorCodes::BAD_HOURS);
        }
        $out = [];
        foreach (explode(',', $text) as $part) {
            if (strlen($part) !== 11 || $part[5] !== '-') {
                throw self::bad(null, DatesCalendarErrorCodes::BAD_HOURS);
            }
            $a = self::hm(substr($part, 0, 5), false, DatesCalendarErrorCodes::BAD_HOURS);
            $b = self::hm(substr($part, 6), true, DatesCalendarErrorCodes::BAD_HOURS);
            if ($a >= $b || (count($out) > 0 && $a < $out[count($out) - 1][1])) {
                throw self::bad(null, DatesCalendarErrorCodes::BAD_HOURS);
            }
            $out[] = [$a, $b];
        }
        return $out;
    }

    /** `YYYY-MM-DD HH:MM` → [通日, 0 時からの分]。形の誤りは INVALID */
    /** @internal 内部の部品（dates_terms・kessai・tsuhan・yoyaku が使う） */
    public static function parseDt(string $s): array
    {
        $s = Core::cpFold($s);
        if (strlen($s) !== 16 || $s[10] !== ' ') {
            throw self::bad(null, DatesCalendarErrorCodes::BAD_DATETIME);
        }
        $n = Core::parseIso(substr($s, 0, 10));
        return [$n, self::hm(substr($s, 11), false, DatesCalendarErrorCodes::BAD_DATETIME)];
    }

    /** @internal 内部の部品（dates_terms・kessai・tsuhan・yoyaku が使う） */
    public static function fmtDt(int $n, int $t): string
    {
        if ($t >= 1440) {
            $n += 1;
            $t -= 1440;
            Core::chk($n);
        }
        return sprintf('%s %02d:%02d', Core::fmtDate($n), intdiv($t, 60), $t % 60);
    }

    /** 営業時間だけを数えて minutes 分後の日時（`YYYY-MM-DD HH:MM`）。hours は `09:00-12:00,13:00-18:00` の形。 */
    public static function addBusinessMinutes(string $datetime, int $minutes, string $hours, string $calendar): string
    {
        try {
            list($n, $t) = self::parseDt($datetime);
            if ($minutes < 0) {
                throw self::bad(null, DatesCalendarErrorCodes::NEGATIVE_MINUTES);
            }
            $periods = self::parseHours($hours);
            $cal = self::parse($calendar);
            $day = $n;
            if (!self::isBd($cal, $day)) {
                $day = self::step($cal, $day, 1);
                $t = 0;
            }
            $remaining = $minutes;
            while (true) {
                foreach ($periods as $p) {
                    $s = $p[0];
                    $e = $p[1];
                    if ($e <= $t) {
                        continue;                  // もう終わった時間帯
                    }
                    $start = max($s, $t);
                    if ($remaining <= $e - $start) {
                        return self::fmtDt($day, $start + $remaining);
                    }
                    $remaining -= $e - $start;
                }
                $day = self::step($cal, $day, 1);
                $t = 0;
            }
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_ADD_BUSINESS_MINUTES, [$datetime, $minutes, $hours, $calendar]);
        }
    }

    /** 2 つの日時の間の営業時間（分）。from が後なら負。 */
    public static function businessMinutesBetween(string $fromDatetime, string $toDatetime, string $hours, string $calendar): int
    {
        try {
            $a = self::parseDt($fromDatetime);
            $b = self::parseDt($toDatetime);
            $periods = self::parseHours($hours);
            $cal = self::parse($calendar);
            $sign = 1;
            if ($a[0] > $b[0] || ($a[0] === $b[0] && $a[1] > $b[1])) {
                list($a, $b) = [$b, $a];
                $sign = -1;
            }
            $total = 0;
            for ($n = $a[0]; $n <= $b[0]; $n++) {
                if (!self::isBd($cal, $n)) {
                    continue;
                }
                $lo = $n === $a[0] ? $a[1] : 0;
                $hi = $n === $b[0] ? $b[1] : 1440;
                foreach ($periods as $p) {
                    $total += max(0, min($p[1], $hi) - max($p[0], $lo));
                }
            }
            return $total * $sign;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN, [$fromDatetime, $toDatetime, $hours, $calendar]);
        }
    }
}
