<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesTerms;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Table;
use MileageTechno\HikariKit\DatesCalc\Core;
use MileageTechno\HikariKit\DatesCalendar\CompanyCalendar;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\DatesTerms\ErrorCodes as DatesTermsErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;

/**
 * 締め・支払い・契約の内部の部品。日付は 0001-01-01 を 1 とする通日（整数）で計算する。
 *
 * @internal
 */
final class Util
{
    /** 一覧の要素の上限 */
    const LIST_LIMIT = 3700;
    /** 月の一覧の上限（100 年） */
    const MONTH_LIMIT = 1200;
    /** 更新の回数の上限 */
    const RENEW_LIMIT = 10000;
    /** 期間の上限（1,000 年） */
    const TERM_MONTHS_MAX = 12000;
    const TERM_DAYS_MAX = 3660000;
    const SITE_DAYS_MAX = 3650;
    const SITE_MONTHS_MAX = 120;

    private function __construct()
    {
    }

    /** 全角英数を半角にして、空白（全角も）を全部取る。書き方（締めと支払い・期間・サイト）を読む前の整形。 */
    public static function squash(string $text): string
    {
        return str_replace([' ', "\t", "\r", "\n"], '', Table::fullwidthAsciiToHalf($text));
    }

    /**
     * s の i から ASCII の数字を読む → [値, 次の位置]。数字が無い・maxlen 桁を超えるときは !PARSE
     *
     * @return int[]
     */
    public static function digitsAt(string $s, int $i, int $maxlen): array
    {
        $n = strlen($s);
        $j = $i;
        while ($j < $n && $s[$j] >= '0' && $s[$j] <= '9') {
            $j++;
        }
        if ($j === $i || $j - $i > $maxlen) {
            throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
        }
        return [(int) Str::sub($s, $i, $j - $i), $j];
    }

    /** y 年 m 月の締め日（c=0 や月の日数以上は月末）の通日 */
    public static function closeOf(int $y, int $m, int $c): int
    {
        $dm = Core::dim($y, $m);
        return Core::toOrd($y, $m, ($c === 0 || $c >= $dm) ? $dm : $c);
    }

    /** n 日を含む締めの期間の締め日（通日） */
    public static function closingOrd(int $n, int $c): int
    {
        list($y, $m) = Core::fromOrd($n);
        $e = self::closeOf($y, $m, $c);
        if ($n <= $e) {
            return $e;
        }
        list($y2, $m2) = Core::ymAdd($y, $m, 1);
        return self::closeOf($y2, $m2, $c);
    }

    /**
     * 列挙の番号の確かめ（範囲の検査より先に行う。boundary-rules §4）
     *
     * @param int[] $allowed
     */
    public static function needEnum(int $value, array $allowed): void
    {
        if (!in_array($value, $allowed, true)) {
            throw Err::invalid(null, '番号が不正です', ComErrorCodes::BAD_ENUM);
        }
    }

    /**
     * 休みの日の寄せ方（dates.calendar.adjust と同じ。定義は読み込み済み）。0 そのまま・1 翌営業日・2 前営業日・
     * 3 翌営業日（月をまたぐなら前営業日）・4 前営業日（月をまたぐなら翌営業日）。
     *
     * @param array $cal
     */
    public static function adjustDay(array $cal, int $n, int $mode): int
    {
        if ($mode === 0 || CompanyCalendar::isBd($cal, $n)) {
            return $n;
        }
        if ($mode === 1) {
            return CompanyCalendar::step($cal, $n, 1);
        }
        if ($mode === 2) {
            return CompanyCalendar::step($cal, $n, -1);
        }
        $ym = array_slice(Core::fromOrd($n), 0, 2);
        if ($mode === 3) {
            $f = CompanyCalendar::step($cal, $n, 1);
            return array_slice(Core::fromOrd($f), 0, 2) === $ym ? $f : CompanyCalendar::step($cal, $n, -1);
        }
        $p = CompanyCalendar::step($cal, $n, -1);
        return array_slice(Core::fromOrd($p), 0, 2) === $ym ? $p : CompanyCalendar::step($cal, $n, 1);
    }

    public static function startsWith(string $s, string $p, int $offset = 0): bool
    {
        return Str::sub($s, $offset, strlen($p)) === $p;
    }
}
