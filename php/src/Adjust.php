<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates;

use MileageTechno\HikariKit\ComErrorCodes;

/** 休みの日を営業日に寄せる方法（C 版の番号と同じ） */
final class Adjust
{
    /** 寄せない */
    const NONE = 0;
    /** 翌営業日 */
    const FOLLOWING = 1;
    /** 前営業日 */
    const PRECEDING = 2;
    /** 翌営業日。ただし月をまたぐなら前営業日 */
    const MODIFIED_FOLLOWING = 3;
    /** 前営業日。ただし月をまたぐなら翌営業日 */
    const MODIFIED_PRECEDING = 4;

    private function __construct()
    {
    }

    /** C 版などの番号（0〜4）を検査して返す。範囲外は INVALID */
    public static function ofCode(int $code): int
    {
        if ($code < self::NONE || $code > self::MODIFIED_PRECEDING) {
            throw new HikariKitDateException(HikariKitDateException::INVALID, '寄せ方の番号が不正です: ' . $code, ComErrorCodes::BAD_ENUM);
        }
        return $code;
    }
}
