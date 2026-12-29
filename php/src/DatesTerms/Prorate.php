<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesTerms;

use DateTimeInterface;
use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\DatesCalc\Core;
use MileageTechno\HikariKit\DatesCalendar\CompanyCalendar;
use MileageTechno\HikariKit\DatesTerms\ErrorCodes as DatesTermsErrorCodes;
use MileageTechno\HikariKit\DatesCalc\ErrorCodes as DatesCalcErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\DatesTerms\ErrorCodes as LookCodes;

/**
 * 日割り（関数 id dates.terms.prorate・dates.terms.prorate_business）。金額は円の整数、期間は同じ月の中の 2 日（両端を含む）。
 * 端数処理 mode: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。
 */
final class Prorate
{
    /** 日割りの金額の上限 */
    const AMOUNT_MAX = 1000000000000;

    private function __construct()
    {
    }

    /** @return int[] [年, 月, 開始の日, 終了の日] */
    private static function args(int $amount, int $a, int $b): array
    {
        if ($amount < 0) {
            throw Err::invalid(null, '金額が負です', DatesTermsErrorCodes::NEGATIVE_AMOUNT);
        }
        if ($amount > self::AMOUNT_MAX) {
            throw Err::range('金額は 10^12 までです', DatesTermsErrorCodes::AMOUNT_TOO_LARGE);
        }
        if ($a > $b) {
            throw Err::invalid(null, '開始が終了より後です', DatesCalcErrorCodes::END_BEFORE_START);
        }
        list($ya, $ma, $da) = Core::fromOrd($a);
        list($yb, $mb, $db) = Core::fromOrd($b);
        if ($ya !== $yb || $ma !== $mb) {
            throw Err::invalid(null, '開始と終了は同じ月です', DatesTermsErrorCodes::NOT_SAME_MONTH);
        }
        return [$ya, $ma, $da, $db];
    }

    /**
     * 月額 amount を fromDate〜toDate の日数で日割りする。basis: 0 その月の日数で割る・1 30 日で割る（30 日を超えない）。
     * 月の初日から末日までなら amount そのまま。
     */
    public static function prorate(int $amount, DateTimeInterface $fromDate, DateTimeInterface $toDate, int $basis, int $mode): int
    {
        try {
            Util::needEnum($basis, [0, 1]);
            Util::needEnum($mode, [0, 1, 2, 3]);
            $a = Core::ordOf($fromDate);
            $b = Core::ordOf($toDate);
            list($y, $m, $da, $db) = self::args($amount, $a, $b);
            $dm = Core::dim($y, $m);
            if ($da === 1 && $db === $dm) {
                return $amount;
            }
            $days = $b - $a + 1;
            if ($basis === 0) {
                return Arith::roundDiv($amount * $days, $dm, $mode);
            }
            return Arith::roundDiv($amount * min($days, 30), 30, $mode);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_PRORATE, [$amount, $fromDate, $toDate, $basis, $mode]);
        }
    }

    /** 月額 amount を営業日の数で日割りする（その月の営業日のうち fromDate〜toDate にある日数 ÷ その月の営業日数）。 */
    public static function prorateBusiness(int $amount, DateTimeInterface $fromDate, DateTimeInterface $toDate, string $calendar, int $mode): int
    {
        try {
            Util::needEnum($mode, [0, 1, 2, 3]);
            $a = Core::ordOf($fromDate);
            $b = Core::ordOf($toDate);
            list($y, $m) = self::args($amount, $a, $b);
            $cal = CompanyCalendar::parse($calendar);
            $first = Core::toOrd($y, $m, 1);
            $last = Core::toOrd($y, $m, Core::dim($y, $m));
            $den = 0;
            for ($n = $first; $n <= $last; $n++) {
                if (CompanyCalendar::isBd($cal, $n)) {
                    $den++;
                }
            }
            if ($den === 0) {
                throw Err::invalid(null, 'その月に営業日がありません', DatesTermsErrorCodes::NO_BUSINESS_DAY_IN_MONTH);
            }
            $num = 0;
            for ($n = $a; $n <= $b; $n++) {
                if (CompanyCalendar::isBd($cal, $n)) {
                    $num++;
                }
            }
            return Arith::roundDiv($amount * $num, $den, $mode);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_PRORATE_BUSINESS, [$amount, $fromDate, $toDate, $calendar, $mode]);
        }
    }
}
