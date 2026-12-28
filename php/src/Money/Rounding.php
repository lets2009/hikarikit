<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Money;

use MileageTechno\HikariKit\ComErrorCodes;

/**
 * 端数処理の方法。数値（code）は Java 版・C 版・COBOL 版などと同じ。
 * PHP 7.4 には enum が無いので、整数の定数で表す。
 */
final class Rounding
{
    /** 切り捨て（0 に近いほうへ。-1.5 → -1） */
    public const DOWN = 0;
    /** 四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2） */
    public const HALF_UP = 1;
    /** 切り上げ（0 から遠いほうへ。-1.2 → -2） */
    public const UP = 2;
    /** 銀行型の丸め（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4） */
    public const HALF_EVEN = 3;

    private function __construct()
    {
    }

    /** 番号から端数処理を得る（0〜3 以外は HikariKitMoneyException）。戻り値は定数と同じ整数 */
    public static function ofCode(int $code): int
    {
        if ($code < self::DOWN || $code > self::HALF_EVEN) {
            throw new HikariKitMoneyException('端数処理の番号が不正です: ' . $code, ComErrorCodes::BAD_ENUM);
        }
        return $code;
    }
}
