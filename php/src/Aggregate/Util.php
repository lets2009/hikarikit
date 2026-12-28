<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Aggregate;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\DatesCalc\Core;
use MileageTechno\HikariKit\DatesCalc\ErrorCodes as DatesCalcErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Aggregate\ErrorCodes as AggregateErrorCodes;

/**
 * aggregate の内部の部品（日付の読み取り・表の読み取り）。Python 版 aggregate/aggregate.py の先頭の小さな関数に当たる。
 * 日付は通日（整数。0001-01-01 = 1）で持つ。
 *
 * @internal
 */
final class Util
{
    private function __construct()
    {
    }

    /** YYYY-MM-DD（ゼロ埋め・半角）→ 通日。形の誤り・存在しない日・0000 年は !INVALID。 */
    public static function pdate(string $s): int
    {
        if (preg_match('/\A([0-9]{4})-([0-9]{2})-([0-9]{2})\z/', $s, $m) !== 1) {
            throw Err::invalid(null, '日付の形が不正です', DatesCalcErrorCodes::DATE_FORMAT);
        }
        $y = (int) $m[1];
        $mo = (int) $m[2];
        $d = (int) $m[3];
        if ($y < 1 || $mo < 1 || $mo > 12 || $d < 1 || $d > Core::dim($y, $mo)) {
            throw Err::invalid(null, '存在しない日付です', ComErrorCodes::NO_SUCH_DATE);
        }
        return Core::toOrd($y, $mo, $d);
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
                throw Err::invalid(null, '行の列が足りません', AggregateErrorCodes::ROW_TOO_SHORT);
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

    /**
     * キーの並び。order が first なら出てきた順、そうでなければ昇順（コードポイント順）。
     *
     * @param string[] $keysInOrder
     * @return string[]
     */
    public static function orderKeys(array $keysInOrder, string $order): array
    {
        $keys = array_values($keysInOrder);
        if ($order !== 'first') {
            sort($keys, SORT_STRING);
        }
        return $keys;
    }
}
