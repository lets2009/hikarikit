<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Numtext;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Numtext\ErrorCodes as NumtextErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Numtext\ErrorCodes as LookCodes;

/** 固定小数。 */
final class Fixed
{
    private function __construct()
    {
    }

    /** 固定小数の桁数を変える。桁を減らすときだけ端数処理。|value|・結果が 10^18 以上は !RANGE。 */
    public static function rescale(int $value, int $fromScale, int $toScale, int $rounding): int
    {
        try {
            Util::checkMode($rounding);
            Arith::checkLongArg($value);
            if ($fromScale < 0 || $fromScale > 18 || $toScale < 0 || $toScale > 18) {
                throw Err::invalid(null, '小数点以下の桁数が 0〜18 の外です', NumtextErrorCodes::SCALE_OUT_OF_RANGE);
            }
            if (N::cmp(N::abs($value), Util::FIXED_LIMIT) >= 0) {
                throw Err::range('値が範囲の外です', NumtextErrorCodes::VALUE_OUT_OF_RANGE);
            }
            if ($toScale >= $fromScale) {
                $v = N::mul($value, N::pow10($toScale - $fromScale));
            } else {
                $v = N::roundDiv($value, N::pow10($fromScale - $toScale), $rounding);
            }
            if (N::cmp(N::abs($v), Util::FIXED_LIMIT) >= 0) {
                throw Err::range('結果が範囲の外です', NumtextErrorCodes::VALUE_OUT_OF_RANGE);
            }
            return (int) $v;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_FIXED_RESCALE, [$value, $fromScale, $toScale, $rounding]);
        }
    }
}
