<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Tsugo;

use MileageTechno\HikariKit\Tsugo\ErrorCodes as TsugoErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Tsugo\ErrorCodes as LookCodes;

/** 合算が合う組み合わせの探索（まとめ払いの消込など）。仕様は 説明書_突合モジュール.md。 */
final class Combination
{
    private const AMOUNT_MAX = 1000000000000000;

    private function __construct()
    {
    }

    /**
     * amounts（金額の並び）から、合計が target（± tol）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）を返す。
     * 見つからなければ空の配列。
     *
     * @param int[] $amounts
     * @return int[]
     * @throws HikariKitTsugoException spec が不正、金額が 0〜10^15 の外のとき
     */
    public static function find(array $amounts, int $target, string $spec = ''): array
    {
        $lookAmounts = $amounts;
        try {
            $mx = 5;
            $tol = 0;
            $limit = 1000000;
            if ($spec !== '') {
                $seen = [];
                foreach (explode(';', $spec) as $part) {
                    $i = strpos($part, '=');
                    if ($i === false) {
                        throw new HikariKitTsugoException('spec は 名前=値 を ; でつなぐ', TsugoErrorCodes::SPEC_SYNTAX);
                    }
                    $name = substr($part, 0, $i);
                    $v = substr($part, $i + 1);
                    if ($name === 'max' && !isset($seen[$name]) && preg_match('/^[1-9][0-9]{0,2}$/D', $v)) {
                        $mx = (int) $v;
                    } elseif ($name === 'tol' && !isset($seen[$name]) && preg_match('/^(0|[1-9][0-9]{0,14})$/D', $v)) {
                        $tol = (int) $v;
                    } elseif ($name === 'limit' && !isset($seen[$name]) && preg_match('/^[1-9][0-9]{0,11}$/D', $v)) {
                        $limit = (int) $v;
                    } else {
                        throw new HikariKitTsugoException('spec が不正です: ' . $part, TsugoErrorCodes::BAD_FIND_SPEC);
                    }
                    $seen[$name] = true;
                }
                if ($mx > 100) {
                    throw new HikariKitTsugoException('max は 1〜100', TsugoErrorCodes::MAX_TOO_LARGE);
                }
            }
            if ($target < 0 || $target > self::AMOUNT_MAX) {
                throw new HikariKitTsugoException('金額は 0〜10^15', TsugoErrorCodes::AMOUNT_OUT_OF_RANGE);
            }
            $amounts = array_values($amounts);
            foreach ($amounts as $a) {
                if ($a < 0 || $a > self::AMOUNT_MAX) {
                    throw new HikariKitTsugoException('金額は 0〜10^15', TsugoErrorCodes::AMOUNT_OUT_OF_RANGE);
                }
            }
            $n = count($amounts);
            $examined = 0;
            $top = min($mx, $n);
            for ($k = 1; $k <= $top; $k++) {
                $idx = range(0, $k - 1);
                while (true) {
                    $examined++;
                    $total = 0;
                    foreach ($idx as $i) {
                        $total += $amounts[$i];
                    }
                    if (abs($total - $target) <= $tol) {
                        return array_map(function ($i) {
                            return $i + 1;
                        }, $idx);
                    }
                    if ($examined >= $limit) {
                        return [];
                    }
                    $p = $k - 1;
                    while ($p >= 0 && $idx[$p] === $n - $k + $p) {
                        $p--;
                    }
                    if ($p < 0) {
                        break;
                    }
                    $idx[$p]++;
                    for ($q = $p + 1; $q < $k; $q++) {
                        $idx[$q] = $idx[$q - 1] + 1;
                    }
                }
            }
            return [];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_COMBINATION_FIND, [$lookAmounts, $target, $spec]);
        }
    }
}
