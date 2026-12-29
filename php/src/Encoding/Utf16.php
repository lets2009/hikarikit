<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Encoding;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Bizcore\Utf8 as U8;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Encoding\ErrorCodes as EncodingErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Encoding\ErrorCodes as LookCodes;

/** UTF-16。endian 0 ビッグ・1 リトル（decode だけ 2 は先頭の BOM で判定）。 */
final class Utf16
{
    private function __construct()
    {
    }

    /** 文字列 → UTF-16 のバイト列。bom が true なら先頭に BOM（U+FEFF）を付ける。 */
    public static function encode(string $s, int $endian, bool $bom): string
    {
        try {
            if ($endian !== 0 && $endian !== 1) {
                throw Err::invalid(null, 'バイト順が不正です', ComErrorCodes::BAD_ENUM);
            }
            $units = $bom ? [0xFEFF] : [];
            foreach (U8::cps($s) as $o) {
                if ($o >= 0x10000) {
                    $o -= 0x10000;
                    $units[] = 0xD800 | ($o >> 10);
                    $units[] = 0xDC00 | ($o & 0x3FF);
                } else {
                    $units[] = $o;
                }
            }
            $out = '';
            foreach ($units as $u) {
                $out .= $endian === 0 ? chr($u >> 8) . chr($u & 0xFF) : chr($u & 0xFF) . chr($u >> 8);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_UTF16_ENCODE, [$s, $endian, $bom]);
        }
    }

    /**
     * UTF-16 のバイト列 → 文字列。対のないサロゲート・奇数の長さは !INVALID@バイト位置。
     * endian 2 は先頭の BOM で判定して取り除く（無ければ !INVALID@0）。
     */
    public static function decode(string $d, int $endian): string
    {
        $lookEndian = $endian;
        try {
            if ($endian < 0 || $endian > 2) {
                throw Err::invalid(null, 'バイト順が不正です', ComErrorCodes::BAD_ENUM);
            }
            $start = 0;
            if ($endian === 2) {
                if (Str::sub($d, 0, 2) === "\xfe\xff") {
                    $endian = 0;
                } elseif (Str::sub($d, 0, 2) === "\xff\xfe") {
                    $endian = 1;
                } else {
                    throw Err::invalid('0', '不正な値です', EncodingErrorCodes::NO_BOM);
                }
                $start = 2;
            }
            $out = '';
            $i = $start;
            $n = strlen($d);
            while ($i < $n) {
                if ($i + 1 >= $n) {
                    throw Err::invalid((string) $i, '不正な値です', EncodingErrorCodes::BAD_UTF16);
                }
                $u = $endian === 0 ? (ord($d[$i]) << 8 | ord($d[$i + 1])) : (ord($d[$i + 1]) << 8 | ord($d[$i]));
                if ($u >= 0xD800 && $u <= 0xDBFF) {
                    if ($i + 3 >= $n) {
                        throw Err::invalid((string) $i, '不正な値です', EncodingErrorCodes::BAD_UTF16);
                    }
                    $v = $endian === 0 ? (ord($d[$i + 2]) << 8 | ord($d[$i + 3])) : (ord($d[$i + 3]) << 8 | ord($d[$i + 2]));
                    if (!($v >= 0xDC00 && $v <= 0xDFFF)) {
                        throw Err::invalid((string) $i, '不正な値です', EncodingErrorCodes::BAD_UTF16);
                    }
                    $out .= U8::encode(0x10000 + (($u - 0xD800) << 10) + ($v - 0xDC00));
                    $i += 4;
                } elseif ($u >= 0xDC00 && $u <= 0xDFFF) {
                    throw Err::invalid((string) $i, '不正な値です', EncodingErrorCodes::BAD_UTF16);
                } else {
                    $out .= U8::encode($u);
                    $i += 2;
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_UTF16_DECODE, [ComErrorDetail::bytes($d), $lookEndian]);
        }
    }
}
