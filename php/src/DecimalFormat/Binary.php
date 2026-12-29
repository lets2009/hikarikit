<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DecimalFormat;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\DecimalFormat\ErrorCodes as DecimalFormatErrorCodes;
use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\DecimalFormat\ErrorCodes as LookCodes;

/** バイナリ（COMP）。桁数でバイト数が決まる（table 0 は 2-4-8・1 は 1-2-4-8）。 */
final class Binary
{
    private function __construct()
    {
    }

    private static function binSize(int $digits, int $table): int
    {
        if ($table === 0) {                       // 2-4-8（GnuCOBOL の ibm-strict と同じ）
            return $digits <= 4 ? 2 : ($digits <= 9 ? 4 : 8);
        }
        return $digits <= 2 ? 1 : ($digits <= 4 ? 2 : ($digits <= 9 ? 4 : 8));     // 1-2-4-8（GnuCOBOL の既定）
    }

    /** 桁数 → バイト数。 */
    public static function size(int $digits, int $table): int
    {
        try {
            Util::checkEnum($table, 2);
            Util::checkDigits($digits);
            return self::binSize($digits, $table);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BINARY_SIZE, [$digits, $table]);
        }
    }

    /**
     * 値をバイナリにする。endian: 0 ビッグ・1 リトル。overflow: 0 入らなければ !RANGE・1 桁数で上位を切り捨てる・
     * 2 TRUNC(BIN)（バイト数の境界で切る・2 の補数）。
     */
    public static function encode(int $value, int $digits, bool $signed, int $endian, int $table, int $overflow): string
    {
        try {
            Util::checkEnum($endian, 2);
            Util::checkEnum($table, 2);
            Util::checkEnum($overflow, 3);
            Arith::checkLongArg($value);
            Util::checkDigits($digits);
            $size = self::binSize($digits, $table);
            if ($overflow === 2) {
                $v = $value;
            } else {
                list($a, $neg) = Util::storeMagnitude($value, $digits, $signed, $overflow);
                $v = $neg ? -$a : $a;
            }
            // v を 2 の補数の size バイトにする（PHP の int は 64 ビットの 2 の補数）
            $bytes = '';
            for ($k = $size - 1; $k >= 0; $k--) {
                $bytes .= chr(($v >> (8 * $k)) & 0xFF);
            }
            return $endian === 0 ? $bytes : strrev($bytes);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BINARY_ENCODE, [$value, $digits, $signed, $endian, $table, $overflow]);
        }
    }

    /** バイナリを読む。長さが合わなければ !PARSE。check なら PICTURE の桁数に収まらない値は !RANGE。 */
    public static function decode(string $data, int $digits, bool $signed, int $endian, int $table, bool $check): int
    {
        try {
            Util::checkEnum($endian, 2);
            Util::checkEnum($table, 2);
            Util::checkDigits($digits);
            $size = self::binSize($digits, $table);
            if (strlen($data) !== $size) {
                throw Err::parse('バイト数が合いません', null, DecimalFormatErrorCodes::BYTE_LENGTH_MISMATCH);
            }
            $raw = $endian === 0 ? $data : strrev($data);
            $v = 0;
            for ($i = 0; $i < $size; $i++) {
                $v = ($v << 8) | ord($raw[$i]);
            }
            if ($size === 8) {
                // 8 バイトは符号つきの 64 ビットとして読めている。上位ビットが立っているとき:
                if ($v < 0) {
                    if (!$signed || $v === PHP_INT_MIN) {
                        throw Err::range('64 ビットに入りません', BizcoreErrorCodes::INT64_OVERFLOW);
                    }
                }
            } elseif ($signed && $v >= (1 << ($size * 8 - 1))) {
                $v -= (1 << ($size * 8));
            }
            if ($check && ($v < 0 ? -$v : $v) >= Arith::POW10[$digits]) {
                throw Err::range('PICTURE の桁数に収まりません', DecimalFormatErrorCodes::PICTURE_OVERFLOW);
            }
            return $v;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BINARY_DECODE, [ComErrorDetail::bytes($data), $digits, $signed, $endian, $table, $check]);
        }
    }
}
