<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Encoding;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Encoding\ErrorCodes as EncodingErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Encoding\ErrorCodes as LookCodes;

/** UTF-8。 */
final class Utf8
{
    private function __construct()
    {
    }

    /** 厳密な UTF-8（最短形のみ・サロゲート・U+10FFFF 超は不可）。誤りは !INVALID@不正な並びの先頭のバイト位置。 */
    private static function decodeStrict(string $d): string
    {
        $i = 0;
        $n = strlen($d);
        while ($i < $n) {
            $b = ord($d[$i]);
            if ($b < 0x80) {
                $i++;
                continue;
            }
            if ($b >= 0xC2 && $b <= 0xDF) {
                $need = 1;
                $lo = 0x80;
                $hi = 0xBF;
            } elseif ($b === 0xE0) {
                $need = 2;
                $lo = 0xA0;
                $hi = 0xBF;
            } elseif (($b >= 0xE1 && $b <= 0xEC) || $b === 0xEE || $b === 0xEF) {
                $need = 2;
                $lo = 0x80;
                $hi = 0xBF;
            } elseif ($b === 0xED) {
                $need = 2;
                $lo = 0x80;
                $hi = 0x9F;
            } elseif ($b === 0xF0) {
                $need = 3;
                $lo = 0x90;
                $hi = 0xBF;
            } elseif ($b >= 0xF1 && $b <= 0xF3) {
                $need = 3;
                $lo = 0x80;
                $hi = 0xBF;
            } elseif ($b === 0xF4) {
                $need = 3;
                $lo = 0x80;
                $hi = 0x8F;
            } else {
                throw Err::invalid((string) $i, '不正な値です', EncodingErrorCodes::BAD_UTF8);
            }
            if ($i + $need >= $n) {
                throw Err::invalid((string) $i, '不正な値です', EncodingErrorCodes::BAD_UTF8);
            }
            $b1 = ord($d[$i + 1]);
            if (!($b1 >= $lo && $b1 <= $hi)) {
                throw Err::invalid((string) $i, '不正な値です', EncodingErrorCodes::BAD_UTF8);
            }
            for ($k = 2; $k <= $need; $k++) {
                $bk = ord($d[$i + $k]);
                if (!($bk >= 0x80 && $bk <= 0xBF)) {
                    throw Err::invalid((string) $i, '不正な値です', EncodingErrorCodes::BAD_UTF8);
                }
            }
            $i += $need + 1;
        }
        return $d;   // 正しい UTF-8 ならそのまま文字列
    }

    /** 文字列 → UTF-8 のバイト列（BOM は付けない）。文字列は PHP では UTF-8 のバイト列なので、そのまま返す。 */
    public static function encode(string $s): string
    {
        return $s;
    }

    /** UTF-8 のバイト列 → 文字列。最短形でない・サロゲート・U+10FFFF 超は !INVALID@不正な並びの先頭のバイト位置。BOM は残す。 */
    public static function decode(string $data): string
    {
        try {
            return self::decodeStrict($data);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_UTF8_DECODE, [ComErrorDetail::bytes($data)]);
        }
    }

    /** UTF-8 として正しいか。 */
    public static function isValid(string $data): bool
    {
        try {
            self::decodeStrict($data);
            return true;
        } catch (HikariKitError $e) {
            return false;
        }
    }
}
