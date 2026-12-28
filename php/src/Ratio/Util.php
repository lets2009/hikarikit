<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Ratio;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Ratio\ErrorCodes as RatioErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;

/**
 * ratio の内部の部品（割合の計算・表の読み取り）。Python 版 ratio/rate.py の先頭の小さな関数に当たる。
 *
 * @internal
 */
final class Util
{
    private function __construct()
    {
    }

    /**
     * (mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0。
     * 途中（mn × factor × 10^(d+sd−sn)）は 64 ビットを超えてよい（最大で約 10^36）。
     *
     * @param int|\MileageTechno\HikariKit\Bizcore\Big $mn
     * @param int|\MileageTechno\HikariKit\Bizcore\Big $md
     */
    public static function decRatio($mn, int $sn, $md, int $sd, int $factor, int $d, int $mode): int
    {
        $num = N::mul($mn, $factor);
        $den = $md;
        if (N::sign($den) < 0) {
            $num = N::neg($num);
            $den = N::neg($den);
        }
        return Scaled::divRound($num, $den, $d + $sd - $sn, $mode);
    }

    /**
     * 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID。
     *
     * @param array<int, array<int, string>> $rows
     * @return array{0: int[], 1: int}
     */
    public static function colDec(array $rows, int $c): array
    {
        $ps = [];
        foreach ($rows as $r) {
            if (count($r) <= $c) {
                throw Err::invalid(null, '行の列が足りません', RatioErrorCodes::ROW_TOO_SHORT);
            }
            $ps[] = Scaled::parseDec($r[$c]);
        }
        if (count($ps) === 0) {
            return [[], 0];
        }
        $S = 0;
        foreach ($ps as $p) {
            $S = max($S, $p[1]);
        }
        $out = [];
        foreach ($ps as $p) {
            $out[] = Scaled::rescale($p[0], $p[1], $S);
        }
        return [$out, $S];
    }

    public static function needFlag(int $v): int
    {
        if ($v < 0 || $v > 1) {
            throw Err::invalid(null, '0 か 1 です', ComErrorCodes::BAD_ENUM);
        }
        return $v;
    }
}
