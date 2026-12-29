<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Aggregate;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\DatesCalc\Core;
use MileageTechno\HikariKit\Aggregate\ErrorCodes as AggregateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Aggregate\ErrorCodes as LookCodes;

/**
 * 年齢階級（aggregate.age.*。年齢の階級名・生年月日の一覧の階級別人数）。手本は Python 版 hikarikit/aggregate/aggregate.py の Age。仕様は docs/analytics.md。
 */
final class Age
{
    private const AGE_MAX = 200;

    private function __construct()
    {
    }

    /** 満年齢（基準日 on の時点。誕生日の前日までは 1 つ少ない）。通日で受ける。 */
    private static function ageOn(int $birth, int $on): int
    {
        list($by, $bm, $bd) = Core::fromOrd($birth);
        list($oy, $om, $od) = Core::fromOrd($on);
        $a = $oy - $by;
        if ($om * 100 + $od < $bm * 100 + $bd) {
            $a--;
        }
        return $a;
    }

    private static function needBand(int $width, int $openFrom): void
    {
        if ($width < 1 || $width > 100) {
            throw Err::invalid(null, '幅は 1〜100 です', AggregateErrorCodes::BAD_BAND_WIDTH);
        }
        if ($openFrom < 0 || $openFrom > self::AGE_MAX) {
            throw Err::invalid(null, 'まとめる年齢は 0〜200 です', AggregateErrorCodes::BAD_OPEN_FROM);
        }
        if ($openFrom > 0 && $openFrom % $width !== 0) {
            throw Err::invalid(null, 'まとめる年齢は幅の倍数です', AggregateErrorCodes::BAD_OPEN_FROM);
        }
    }

    /** 年齢の階級名（幅 width ごと。openFrom 以上は「N+」にまとめる。0 ならまとめない）。 */
    public static function ageBand(int $age, int $width, int $openFrom): string
    {
        try {
            if ($age < 0) {
                throw Err::invalid(null, '年齢が負です', AggregateErrorCodes::AGE_NEGATIVE);
            }
            if ($age > self::AGE_MAX) {
                throw Err::range('年齢は 200 までです', AggregateErrorCodes::AGE_TOO_LARGE);
            }
            self::needBand($width, $openFrom);
            if ($openFrom > 0 && $age >= $openFrom) {
                return $openFrom . '+';
            }
            $lo = intdiv($age, $width) * $width;
            return $lo . '-' . ($lo + $width - 1);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_AGE_AGE_BAND, [$age, $width, $openFrom]);
        }
    }

    /**
     * 生年月日の一覧（YYYY-MM-DD）を基準日 asof の年齢で階級に分けた人数。行は [階級名, 人数]（人数 0 の階級も出す）。
     *
     * @param string[] $births
     * @return array<int, array<int, string>>
     */
    public static function byAgeBand(array $births, string $asof, int $width, int $openFrom): array
    {
        try {
            $bs = Scaled::needList($births);
            $on = Util::pdate($asof);
            self::needBand($width, $openFrom);
            $ds = [];
            foreach ($bs as $b) {
                $ds[] = Util::pdate($b);
            }
            foreach ($ds as $d) {
                if ($d > $on) {
                    throw Err::invalid(null, '基準日より後の生年月日があります', AggregateErrorCodes::BIRTH_AFTER_BASE_DATE);
                }
            }
            if (count($ds) === 0) {
                return [];
            }
            $ages = [];
            foreach ($ds as $d) {
                $ages[] = self::ageOn($d, $on);
            }
            if (max($ages) > self::AGE_MAX) {
                throw Err::range('年齢は 200 までです', AggregateErrorCodes::AGE_TOO_LARGE);
            }
            $cnt = [];
            $lo = null;
            $hi = null;
            foreach ($ages as $a) {
                $k = ($openFrom > 0 && $a >= $openFrom) ? $openFrom : intdiv($a, $width) * $width;
                $cnt[$k] = ($cnt[$k] ?? 0) + 1;
                $lo = $lo === null ? $k : min($lo, $k);
                $hi = $hi === null ? $k : max($hi, $k);
            }
            $out = [];
            for ($k = $lo; $k <= $hi; $k += $width) {
                $lab = ($openFrom > 0 && $k >= $openFrom) ? $openFrom . '+' : $k . '-' . ($k + $width - 1);
                $out[] = [$lab, (string) ($cnt[$k] ?? 0)];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_AGE_BY_AGE_BAND, [$births, $asof, $width, $openFrom]);
        }
    }
}
