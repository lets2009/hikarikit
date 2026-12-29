<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DecimalFormat;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\DecimalFormat\ErrorCodes as DecimalFormatErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\DecimalFormat\ErrorCodes as LookCodes;

/** ゾーン 10 進（1 バイトに 1 桁。符号は最後の桁）。 */
final class Zoned
{
    const POS_LETTERS = '{ABCDEFGHI';
    const NEG_LETTERS = '}JKLMNOPQR';

    private function __construct()
    {
    }

    /**
     * @return array{0: string, 1: bool}
     */
    private static function read(string $raw, int $style, bool $signed): array
    {
        $n = strlen($raw);
        if ($n === 0) {
            throw Err::parse('空です', null, DecimalFormatErrorCodes::EMPTY_DATA);
        }
        $digs = '';
        $neg = false;
        for ($i = 0; $i < $n; $i++) {
            $b = ord($raw[$i]);
            $last = $i === $n - 1;
            if ($style === 0 || $style === 1) {
                $z = $b >> 4;
                $d = $b & 15;
                if ($d > 9) {
                    throw Err::parse('桁に 0〜9 以外があります', null, DecimalFormatErrorCodes::BAD_DIGIT_BYTE);
                }
                if (!$last || !$signed) {
                    if ($z !== 0xF) {
                        throw Err::parse('ゾーンが F ではありません', null, DecimalFormatErrorCodes::BAD_DIGIT_BYTE);
                    }
                } else {
                    $allowed = $style === 0 ? [0xC => false, 0xD => true, 0xF => false]
                        : [0xA => false, 0xB => true, 0xC => false, 0xD => true, 0xE => false, 0xF => false];
                    if (!array_key_exists($z, $allowed)) {
                        throw Err::parse('符号のゾーンが不正です', null, DecimalFormatErrorCodes::BAD_SIGN);
                    }
                    $neg = $allowed[$z];
                }
            } elseif ($style === 2) {
                if ($b >= 0x30 && $b <= 0x39) {
                    $d = $b - 0x30;
                } elseif ($last && $signed && $b >= 0x70 && $b <= 0x79) {
                    $d = $b - 0x70;
                    $neg = true;
                } else {
                    throw Err::parse('桁が不正です', null, DecimalFormatErrorCodes::BAD_DIGIT_BYTE);
                }
            } else {
                if ($last && $signed) {
                    $ch = $b < 128 ? chr($b) : '';
                    $p = $ch === '' ? false : strpos(self::POS_LETTERS, $ch);
                    $q = $ch === '' ? false : strpos(self::NEG_LETTERS, $ch);
                    if ($p !== false) {
                        $d = $p;
                    } elseif ($q !== false) {
                        $d = $q;
                        $neg = true;
                    } else {
                        throw Err::parse('符号の文字が不正です', null, DecimalFormatErrorCodes::BAD_SIGN);
                    }
                } elseif ($b >= 0x30 && $b <= 0x39) {
                    $d = $b - 0x30;
                } else {
                    throw Err::parse('桁が不正です', null, DecimalFormatErrorCodes::BAD_DIGIT_BYTE);
                }
            }
            $digs .= (string) $d;
        }
        return [$digs, $neg];
    }

    /**
     * 値をゾーン 10 進にする。style: 0 EBCDIC（F0〜F9・符号は最後のゾーン C/D/F）・1 EBCDIC 拡張・2 ASCII（負は 0x70〜0x79）・
     * 3 ASCII の文字の符号（正 `{` A〜I・負 `}` J〜R）。positiveSign は EBCDIC だけ（0 C・1 F）。
     */
    public static function encode(int $value, int $digits, bool $signed, int $style, int $positiveSign, int $overflow): string
    {
        try {
            Util::checkEnum($style, 4);
            Util::checkEnum($positiveSign, 2);
            Util::checkEnum($overflow, 2);
            Arith::checkLongArg($value);
            Util::checkDigits($digits);
            list($a, $neg) = Util::storeMagnitude($value, $digits, $signed, $overflow);
            $ds = str_pad((string) $a, $digits, '0', STR_PAD_LEFT);
            $out = '';
            $ebcdic = $style === 0 || $style === 1;
            for ($i = 0; $i < $digits; $i++) {
                $d = (int) $ds[$i];
                $last = $i === $digits - 1;
                if ($ebcdic) {
                    $zone = 0xF;
                    if ($last && $signed) {
                        $zone = $neg ? 0xD : ($positiveSign === 0 ? 0xC : 0xF);
                    }
                    $out .= chr($zone * 16 + $d);
                } elseif ($style === 2) {
                    $out .= chr((($last && $signed && $neg) ? 0x70 : 0x30) + $d);
                } else {
                    if ($last && $signed) {
                        $out .= ($neg ? self::NEG_LETTERS : self::POS_LETTERS)[$d];
                    } else {
                        $out .= chr(0x30 + $d);
                    }
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_ZONED_ENCODE, [$value, $digits, $signed, $style, $positiveSign, $overflow]);
        }
    }

    /** ゾーン 10 進を読む。読めなければ !PARSE。31 バイトを超える・18 桁を超える値は !RANGE。 */
    public static function decode(string $data, int $style, bool $signed): int
    {
        try {
            Util::checkEnum($style, 4);
            list($digits, $neg) = self::read($data, $style, $signed);
            if (strlen($data) > Util::MAX_ZONED_BYTES) {
                throw Err::range('バイト数が多すぎます', DecimalFormatErrorCodes::TOO_MANY_BYTES);
            }
            if (Util::tooBig($digits)) {
                throw Err::range('18 桁を超えます', DecimalFormatErrorCodes::VALUE_TOO_MANY_DIGITS);
            }
            $v = (int) ltrim($digits, '0');
            return $neg ? -$v : $v;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_ZONED_DECODE, [ComErrorDetail::bytes($data), $style, $signed]);
        }
    }

    /** ゾーン 10 進として正しいか。形が読めなければ偽。style の番号の誤りは !INVALID。 */
    public static function isValid(string $data, int $style, bool $signed): bool
    {
        try {
            Util::checkEnum($style, 4);
            try {
                self::read($data, $style, $signed);
            } catch (HikariKitError $e) {
                if ($e->getKind() === HikariKitError::PARSE) {
                    return false;
                }
                throw $e;
            }
            return true;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_ZONED_IS_VALID, [ComErrorDetail::bytes($data), $style, $signed]);
        }
    }
}
