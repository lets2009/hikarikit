<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Ratio;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Ratio\ErrorCodes as RatioErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Ratio\ErrorCodes as LookCodes;

/**
 * 時系列（ratio.series.*。移動平均・累計・累計構成比・指数）。手本は Python 版 hikarikit/ratio/rate.py の Series。仕様は docs/analytics.md。
 */
final class Series
{
    private function __construct()
    {
    }

    /**
     * 移動平均。partial 0 は窓がそろうまで空の文字列、1 は足りない分で平均。
     *
     * @param string[] $values
     * @return string[]
     */
    public static function movingAverage(array $values, int $window, int $partial, int $digits, int $mode): array
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            if ($window < 1 || $window > Scaled::N_MAX) {
                throw Err::invalid(null, '窓は 1〜100000 です', RatioErrorCodes::BAD_WINDOW);
            }
            $pt = Util::needFlag($partial);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            $pre = [0];
            foreach ($xs as $x) {
                $pre[] = N::add($pre[count($pre) - 1], $x);
            }
            $out = [];
            $n = count($xs);
            for ($i = 0; $i < $n; $i++) {
                $lo = max(0, $i - $window + 1);
                $cnt = $i - $lo + 1;
                if ($cnt < $window && $pt === 0) {
                    $out[] = '';
                } else {
                    $out[] = Scaled::fmtDec(Scaled::divRound(N::sub($pre[$i + 1], $pre[$lo]), $cnt, $d - $S, $m), $d);
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SERIES_MOVING_AVERAGE, [$values, $window, $partial, $digits, $mode]);
        }
    }

    /**
     * 累計。
     *
     * @param string[] $values
     * @return string[]
     */
    public static function cumulative(array $values): array
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            $out = [];
            $t = 0;
            foreach ($xs as $x) {
                $t = N::add($t, $x);
                $out[] = Scaled::fmtAns($t, $S);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SERIES_CUMULATIVE, [$values]);
        }
    }

    /**
     * 累計構成比（累計 ÷ 合計 × 100）。合計が 0 なら null。
     *
     * @param string[] $values
     * @return string[]|null
     */
    public static function cumulativeShare(array $values, int $digits, int $mode): ?array
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if (count($xs) === 0) {
                return [];
            }
            $total = N::sum($xs);
            if (N::sign($total) === 0) {
                return null;
            }
            $out = [];
            $t = 0;
            foreach ($xs as $x) {
                $t = N::add($t, $x);
                $out[] = Scaled::fmtDec(Util::decRatio($t, $S, $total, $S, 100, $d, $m), $d);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SERIES_CUMULATIVE_SHARE, [$values, $digits, $mode]);
        }
    }

    /**
     * 指数（基準の位置の値を 100 とした各値）。基準の値が 0 なら null。
     *
     * @param string[] $values
     * @return string[]|null
     */
    public static function index(array $values, int $basePos, int $digits, int $mode): ?array
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            if ($basePos < 1) {
                throw Err::invalid(null, '基準の位置は 1 以上です', RatioErrorCodes::BAD_BASE_POSITION);
            }
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if ($basePos > count($xs)) {
                throw Err::invalid(null, '基準の位置が件数を超えています', RatioErrorCodes::BAD_BASE_POSITION);
            }
            $base = $xs[$basePos - 1];
            if ($base === 0) {
                return null;
            }
            $out = [];
            foreach ($xs as $x) {
                $out[] = Scaled::fmtDec(Util::decRatio($x, $S, $base, $S, 100, $d, $m), $d);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SERIES_INDEX, [$values, $basePos, $digits, $mode]);
        }
    }
}
