<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DecimalFormat;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\DecimalFormat\ErrorCodes as DecimalFormatErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\DecimalFormat\ErrorCodes as LookCodes;

/** パック 10 進（COMP-3）。1 バイトに 2 桁、最後の半バイトが符号。桁数が偶数なら先頭に 0 の半バイトを足す。 */
final class Packed
{
    private function __construct()
    {
    }

    /** 符号の半バイト → 負なら true・正なら false。有効でなければ null。 */
    private static function sign(int $sign, int $style, bool $signed): ?bool
    {
        if ($style === 2) {                                    // GnuCOBOL: D なら負、それ以外はすべて正
            return $sign === 0xD;
        }
        if (!$signed) {                                        // 符号なし: F だけ
            return $sign === 0xF ? false : null;
        }
        if ($style === 0) {                                    // IBM NOPFD: C・D・F
            $m = [0xC => false, 0xD => true, 0xF => false];
        } else {
            $m = [0xA => false, 0xB => true, 0xC => false, 0xD => true, 0xE => false, 0xF => false];   // IBM ALT: A〜F
        }
        return array_key_exists($sign, $m) ? $m[$sign] : null;
    }

    /**
     * [絶対値の桁の文字列, 負か]。形が読めなければ !PARSE。
     *
     * @return array{0: string, 1: bool}
     */
    private static function read(string $h, int $style, bool $signed): array
    {
        if ($h === '') {
            throw Err::parse('空です', null, DecimalFormatErrorCodes::EMPTY_DATA);
        }
        $n = strlen($h);
        $digits = '';
        for ($i = 0; $i < $n - 1; $i++) {
            $d = hexdec($h[$i]);
            if ($d > 9) {
                throw Err::parse('桁に 0〜9 以外があります', null, DecimalFormatErrorCodes::BAD_DIGIT_BYTE);
            }
            $digits .= $h[$i];
        }
        $neg = self::sign(hexdec($h[$n - 1]), $style, $signed);
        if ($neg === null) {
            throw Err::parse('符号の半バイトが不正です', null, DecimalFormatErrorCodes::BAD_SIGN);
        }
        return [$digits, $neg];
    }

    /**
     * 値をパック 10 進にする。positiveSign: 0 は C・1 は F（符号つきの正）。overflow: 0 は入らなければ !RANGE・1 は桁数で上位を切り捨てる。
     * 符号なしは符号の半バイトが F。
     */
    public static function encode(int $value, int $digits, bool $signed, int $positiveSign, int $overflow): string
    {
        try {
            Util::checkEnum($positiveSign, 2);
            Util::checkEnum($overflow, 2);
            Arith::checkLongArg($value);
            Util::checkDigits($digits);
            list($a, $neg) = Util::storeMagnitude($value, $digits, $signed, $overflow);
            if (!$signed) {
                $sign = 0xF;
            } elseif ($neg) {
                $sign = 0xD;
            } else {
                $sign = $positiveSign === 0 ? 0xC : 0xF;
            }
            $nibbles = str_pad((string) $a, $digits, '0', STR_PAD_LEFT);
            if ($digits % 2 === 0) {
                $nibbles = '0' . $nibbles;
            }
            return (string) hex2bin($nibbles . dechex($sign));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PACKED_ENCODE, [$value, $digits, $signed, $positiveSign, $overflow]);
        }
    }

    /**
     * パック 10 進を読む。style: 0 IBM（C・D・F）・1 IBM 拡張（A〜F）・2 GnuCOBOL（D だけ負）。
     * 読めなければ !PARSE。16 バイトを超える・18 桁を超える値は !RANGE。
     */
    public static function decode(string $data, int $style, bool $signed): int
    {
        try {
            Util::checkEnum($style, 3);
            $h = bin2hex($data);
            list($digits, $neg) = self::read($h, $style, $signed);
            if (intdiv(strlen($h), 2) > Util::MAX_PACKED_BYTES) {
                throw Err::range('バイト数が多すぎます', DecimalFormatErrorCodes::TOO_MANY_BYTES);
            }
            if (Util::tooBig($digits)) {
                throw Err::range('18 桁を超えます', DecimalFormatErrorCodes::VALUE_TOO_MANY_DIGITS);
            }
            $v = $digits === '' ? 0 : (int) ltrim($digits, '0');
            return $neg ? -$v : $v;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PACKED_DECODE, [ComErrorDetail::bytes($data), $style, $signed]);
        }
    }

    /** パック 10 進として正しいか（数値クラステスト）。形が読めなければ偽。style の番号の誤りは !INVALID。 */
    public static function isValid(string $data, int $style, bool $signed): bool
    {
        try {
            Util::checkEnum($style, 3);
            try {
                self::read(bin2hex($data), $style, $signed);
            } catch (HikariKitError $e) {
                if ($e->getKind() === HikariKitError::PARSE) {
                    return false;
                }
                throw $e;
            }
            return true;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PACKED_IS_VALID, [ComErrorDetail::bytes($data), $style, $signed]);
        }
    }
}
