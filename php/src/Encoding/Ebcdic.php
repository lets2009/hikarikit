<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Encoding;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Bizcore\Utf8 as U8;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Encoding\ErrorCodes as LookCodes;

/** IBM の EBCDIC。ccsid は 37・290・930・939・1390・1399（それ以外は !INVALID）。漢字混在の表はシフトコード（0E で入り 0F で戻る）。 */
final class Ebcdic
{
    private function __construct()
    {
    }

    /** 文字列 → EBCDIC のバイト列。on_error 0 エラー（!INVALID@位置）・1 代わりの文字（3F）・2 読み飛ばす。 */
    public static function encode(string $s, int $ccsid, int $onError): string
    {
        try {
            $c = Tables::ebcdicCodec($ccsid);
            if ($onError < 0 || $onError > 2) {
                throw Err::invalid(null, '変換できない文字の扱いが不正です', ComErrorCodes::BAD_ENUM);
            }
            return $c->encode($s, $onError);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_EBCDIC_ENCODE, [$s, $ccsid, $onError]);
        }
    }

    /** EBCDIC のバイト列 → 文字列。on_error 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす。 */
    public static function decode(string $data, int $ccsid, int $onError): string
    {
        try {
            $c = Tables::ebcdicCodec($ccsid);
            if ($onError < 0 || $onError > 2) {
                throw Err::invalid(null, '読めないバイトの扱いが不正です', ComErrorCodes::BAD_ENUM);
            }
            return $c->decode($data, $onError);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_EBCDIC_DECODE, [ComErrorDetail::bytes($data), $ccsid, $onError]);
        }
    }

    /** 変換できない最初の文字の位置。無ければ -1。 */
    public static function findUnconvertible(string $s, int $ccsid): int
    {
        try {
            $c = Tables::ebcdicCodec($ccsid);
            $cps = U8::cps($s);
            $i = 0;
            $n = count($cps);
            while ($i < $n) {
                $r = $c->find($cps, $i);
                if ($r === null) {
                    return $i;
                }
                $i += $r[0];
            }
            return -1;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_EBCDIC_FIND_UNCONVERTIBLE, [$s, $ccsid]);
        }
    }

    /** EBCDIC として読めるか（シフトの閉じ忘れも誤り）。 */
    public static function isValid(string $data, int $ccsid): bool
    {
        try {
            $c = Tables::ebcdicCodec($ccsid);
            try {
                $c->decode($data, 0);
                return true;
            } catch (HikariKitError $e) {
                return false;
            }
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_EBCDIC_IS_VALID, [ComErrorDetail::bytes($data), $ccsid]);
        }
    }
}
