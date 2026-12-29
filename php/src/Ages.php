<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates;

use DateTimeInterface;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Dates\DateErrorCodes as LookCodes;

/** 年齢・学年 */
final class Ages
{
    private function __construct()
    {
    }

    /**
     * 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
     * 基準日が生年月日より前なら INVALID。
     */
    public static function age(DateTimeInterface $birth, DateTimeInterface $on): int
    {
        try {
            $b = DateUtil::toSerial($birth);
            $o = DateUtil::toSerial($on);
            if ($o < $b) {
                throw new HikariKitDateException(HikariKitDateException::INVALID, '基準日が生年月日より前です', DateErrorCodes::BASE_BEFORE_BIRTH);
            }
            list($by, $bm, $bd) = DateUtil::ymd($b);
            list($oy, $om, $od) = DateUtil::ymd($o);
            $age = $oy - $by;
            if ($om * 100 + $od < $bm * 100 + $bd) {
                $age--;
            }
            return $age;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_AGES_AGE, [$birth, $on]);
        }
    }

    /** 小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる */
    public static function schoolEntryYear(DateTimeInterface $birth): int
    {
        try {
            list($y, $m, $d) = DateUtil::ymd(DateUtil::toSerial($birth));
            return $m * 100 + $d <= 401 ? $y + 6 : $y + 7;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_AGES_SCHOOL_ENTRY_YEAR, [$birth]);
        }
    }
}
