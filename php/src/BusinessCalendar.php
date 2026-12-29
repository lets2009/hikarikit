<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates;

use DateTimeImmutable;
use DateTimeInterface;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Dates\DateErrorCodes as LookCodes;

/**
 * 営業日のカレンダー。作ったあとは変わらない（withClosedDays は新しいカレンダーを返す）。
 *
 *   $cal = BusinessCalendar::standard();                       // 土日祝休み
 *   $company = BusinessCalendar::government()                  // ＋年末年始
 *       ->withClosedDays([new DateTimeImmutable('2026-08-13')]); // ＋会社の休み
 *   $d = $cal->addBusinessDays(new DateTimeImmutable('2026-12-25'), 3);
 */
final class BusinessCalendar
{
    /** 土曜 */
    const OFF_SAT = 0x01;
    /** 日曜 */
    const OFF_SUN = 0x02;
    /** 祝日・休日 */
    const OFF_HOLIDAY = 0x04;
    /** 12/29〜1/3（官公庁・多くの会社） */
    const OFF_YEAREND = 0x08;
    /** 12/31〜1/3（銀行） */
    const OFF_BANK = 0x10;

    /** 休みが続きすぎる設定で止まらないための上限 */
    const MAX_CONSECUTIVE_OFF = 366;

    /** @var int */
    private $flags;
    /** @var array<int,bool> 会社独自の休み（通し番号 → true） */
    private $closedDays;

    private function __construct(int $flags, array $closedDays)
    {
        $this->flags = $flags;
        $this->closedDays = $closedDays;
    }

    /** OFF_* の組み合わせから作る */
    public static function of(int $flags): BusinessCalendar
    {
        return new BusinessCalendar($flags, []);
    }

    /** 土日祝休み */
    public static function standard(): BusinessCalendar
    {
        return self::of(self::OFF_SAT | self::OFF_SUN | self::OFF_HOLIDAY);
    }

    /** 土日祝と 12/29〜1/3 が休み */
    public static function government(): BusinessCalendar
    {
        return self::of(self::OFF_SAT | self::OFF_SUN | self::OFF_HOLIDAY | self::OFF_YEAREND);
    }

    /** 土日祝と 12/31〜1/3 が休み（銀行） */
    public static function bank(): BusinessCalendar
    {
        return self::of(self::OFF_SAT | self::OFF_SUN | self::OFF_HOLIDAY | self::OFF_BANK);
    }

    /**
     * 会社独自の休み（創立記念日・夏季休業など）を足したカレンダーを返す。
     *
     * @param iterable<mixed> $days DateTimeInterface の並び（それ以外は !INVALID）
     */
    public function withClosedDays(iterable $days): BusinessCalendar
    {
        $s = $this->closedDays;
        foreach ($days as $d) {
            if (!($d instanceof DateTimeInterface)) {
                throw new HikariKitDateException(HikariKitDateException::INVALID, '休みの日は日付で指定してください', ComErrorCodes::NO_SUCH_DATE);
            }
            $s[DateUtil::toSerial($d)] = true;
        }
        return new BusinessCalendar($this->flags, $s);
    }

    public function flags(): int
    {
        return $this->flags;
    }

    /** 営業日なら true。祝日を見る設定で範囲外の年は HikariKitDateException（RANGE） */
    public function isBusinessDay(DateTimeInterface $date): bool
    {
        try {
            return $this->isBusinessSerial(DateUtil::toSerial($date), $date);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY, [$date]);
        }
    }

    /** @param DateTimeInterface|null $orig 祝日判定に渡す元の日付（なければ通し番号から作る） */
    private function isBusinessSerial(int $z, ?DateTimeInterface $orig = null): bool
    {
        $w = DateUtil::dow($z);
        list(, $m, $d) = DateUtil::ymd($z);
        $f = $this->flags;
        if (($f & self::OFF_SAT) !== 0 && $w === 6) {
            return false;
        }
        if (($f & self::OFF_SUN) !== 0 && $w === 0) {
            return false;
        }
        if (($f & self::OFF_YEAREND) !== 0 && (($m === 12 && $d >= 29) || ($m === 1 && $d <= 3))) {
            return false;
        }
        if (($f & self::OFF_BANK) !== 0 && (($m === 12 && $d === 31) || ($m === 1 && $d <= 3))) {
            return false;
        }
        if (($f & self::OFF_HOLIDAY) !== 0 && Holidays::isHoliday($orig !== null ? $orig : DateUtil::fromSerial($z))) {
            return false;
        }
        return !isset($this->closedDays[$z]);
    }

    private function step(int $z, int $step): int
    {
        for ($i = 0; $i < self::MAX_CONSECUTIVE_OFF; $i++) {
            $z += $step;
            $y = DateUtil::ymd($z)[0];
            if ($y < 1 || $y > 9999) {
                throw new HikariKitDateException(HikariKitDateException::RANGE, '日付が範囲外になりました', DateErrorCodes::DATE_OUT_OF_RANGE);
            }
            if ($this->isBusinessSerial($z)) {
                return $z;
            }
        }
        throw new HikariKitDateException(HikariKitDateException::INVALID, '営業日が見つかりません（休みが続きすぎます）', DateErrorCodes::NO_BUSINESS_DAY);
    }

    /** n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ） */
    public function addBusinessDays(DateTimeInterface $date, int $n): DateTimeImmutable
    {
        try {
            $z = DateUtil::toSerial($date);
            $s = $n >= 0 ? 1 : -1;
            for ($i = 0, $cnt = abs($n); $i < $cnt; $i++) {
                $z = $this->step($z, $s);
            }
            return DateUtil::fromSerial($z);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS, [$date, $n]);
        }
    }

    /** 休みの日を営業日に寄せる（mode は Adjust::*）。営業日ならそのまま */
    public function adjust(DateTimeInterface $date, int $mode): DateTimeImmutable
    {
        try {
            Adjust::ofCode($mode);
            return DateUtil::fromSerial($this->adjustSerial(DateUtil::toSerial($date), $mode));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BUSINESS_CALENDAR_ADJUST, [$date, $mode]);
        }
    }

    private function adjustSerial(int $z, int $mode): int
    {
        if ($mode === Adjust::NONE || $this->isBusinessSerial($z)) {
            return $z;
        }
        $month = DateUtil::ymd($z)[1];
        switch ($mode) {
            case Adjust::FOLLOWING:
                return $this->step($z, 1);
            case Adjust::PRECEDING:
                return $this->step($z, -1);
            case Adjust::MODIFIED_FOLLOWING:
                $f = $this->step($z, 1);
                return DateUtil::ymd($f)[1] === $month ? $f : $this->step($z, -1);
            default: // MODIFIED_PRECEDING
                $p = $this->step($z, -1);
                return DateUtil::ymd($p)[1] === $month ? $p : $this->step($z, 1);
        }
    }

    /** from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ） */
    public function countBusinessDays(DateTimeInterface $from, DateTimeInterface $to): int
    {
        try {
            $a = DateUtil::toSerial($from);
            $b = DateUtil::toSerial($to);
            $sign = 1;
            if ($a > $b) {
                $t = $a;
                $a = $b;
                $b = $t;
                $sign = -1;
            }
            $c = 0;
            for ($z = $a; $z <= $b; $z++) {
                if ($this->isBusinessSerial($z)) {
                    $c++;
                }
            }
            return $c * $sign;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS, [$from, $to]);
        }
    }

    /**
     * 締め日・支払日の計算（例: 20日締め翌月10日払い）。
     *
     * @param DateTimeInterface $date        取引日（納品日・請求日など）
     * @param int               $closingDay  締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
     * @param int               $monthsAfter 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）
     * @param int               $payDay      支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
     * @param int               $mode        支払日が休みのときの寄せ方（Adjust::*）
     */
    public function paymentDate(DateTimeInterface $date, int $closingDay, int $monthsAfter, int $payDay, int $mode): DateTimeImmutable
    {
        try {
            if ($closingDay < 0 || ($closingDay > 31 && $closingDay !== 99) || $payDay < 0 || ($payDay > 31 && $payDay !== 99) || $monthsAfter < 0 || $monthsAfter > 120) {
                throw new HikariKitDateException(HikariKitDateException::INVALID, '締め日・支払日の指定が不正です', DateErrorCodes::BAD_PAYMENT_TERMS);
            }
            Adjust::ofCode($mode);
            list($y, $m, $d) = DateUtil::ymd(DateUtil::toSerial($date));
            $len = DateUtil::daysInMonth($y, $m);
            $close = ($closingDay === 0 || $closingDay > $len) ? $len : $closingDay;
            $idx = $y * 12 + ($m - 1);
            if ($d > $close) {
                $idx++;
            }
            $idx += $monthsAfter;
            $py = intdiv($idx, 12);
            $pm = $idx % 12 + 1;
            if ($py > 9999) {
                throw new HikariKitDateException(HikariKitDateException::RANGE, '日付が範囲外になりました', DateErrorCodes::DATE_OUT_OF_RANGE);
            }
            $plen = DateUtil::daysInMonth($py, $pm);
            $pd = ($payDay === 0 || $payDay > $plen) ? $plen : $payDay;
            return DateUtil::fromSerial($this->adjustSerial(DateUtil::serial($py, $pm, $pd), $mode));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BUSINESS_CALENDAR_PAYMENT_DATE, [$date, $closingDay, $monthsAfter, $payDay, $mode]);
        }
    }

    /**
     * その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
     * n=0 や、その月の営業日の数を超える n は HikariKitDateException（INVALID）。
     */
    public function nthBusinessDayOfMonth(int $year, int $month, int $n): DateTimeImmutable
    {
        try {
            if ($n === 0 || $month < 1 || $month > 12) {
                throw new HikariKitDateException(HikariKitDateException::INVALID, 'n または月が不正です', DateErrorCodes::BAD_NTH_OR_MONTH);
            }
            if ($year < 1 || $year > 9999) {
                throw new HikariKitDateException(HikariKitDateException::RANGE, '年が範囲外です', DateErrorCodes::YEAR_OUT_OF_RANGE);
            }
            $dim = DateUtil::daysInMonth($year, $month);
            $count = 0;
            $target = abs($n);
            for ($i = 1; $i <= $dim; $i++) {
                $z = DateUtil::serial($year, $month, $n > 0 ? $i : $dim + 1 - $i);
                if ($this->isBusinessSerial($z) && ++$count === $target) {
                    return DateUtil::fromSerial($z);
                }
            }
            throw new HikariKitDateException(HikariKitDateException::INVALID,
                $year . '年' . $month . '月の営業日は ' . $count . ' 日しかありません', DateErrorCodes::NOT_ENOUGH_BUSINESS_DAYS);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH, [$year, $month, $n]);
        }
    }

    /** その月の最初の営業日 */
    public function firstBusinessDayOfMonth(int $year, int $month): DateTimeImmutable
    {
        return $this->nthBusinessDayOfMonth($year, $month, 1);
    }

    /** その月の最後の営業日（月末の営業日） */
    public function lastBusinessDayOfMonth(int $year, int $month): DateTimeImmutable
    {
        return $this->nthBusinessDayOfMonth($year, $month, -1);
    }
}
