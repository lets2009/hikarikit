<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Encoding;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Utf8 as U8;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Encoding\ErrorCodes as EncodingErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Encoding\ErrorCodes as LookCodes;

/** CP932（Windows の Shift_JIS）。同じ字が複数のコードに当たるときは Windows と同じ（髙=FBFC・①=8740）。 */
final class Cp932
{
    private function __construct()
    {
    }

    /**
     * (元の位置, 置き換えたあとの文字（コードポイント）) の並び
     *
     * @param array<string, string> $mp
     * @return array<int, array{0: int, 1: int}>
     */
    private static function pieces(string $s, array $mp): array
    {
        $out = [];
        foreach (U8::chars($s) as $i => $c) {
            if (!array_key_exists($c, $mp)) {
                $out[] = [$i, U8::cps($c)[0]];
            } else {
                foreach (U8::cps($mp[$c]) as $rc) {
                    $out[] = [$i, $rc];
                }
            }
        }
        return $out;
    }

    /**
     * 文字列 → CP932 のバイト列。置き換え表を先に適用する。on_error（変換できない文字）0 エラー（!INVALID@位置）・1 ?・2 〓・3 読み飛ばす。
     */
    public static function encode(string $s, int $onError, string $replaceMap = ''): string
    {
        try {
            if ($onError < 0 || $onError > 3) {
                throw Err::invalid(null, '変換できない文字の扱いが不正です', ComErrorCodes::BAD_ENUM);
            }
            $mp = Convert::parseMap($replaceMap);
            $out = '';
            foreach (self::pieces($s, $mp) as $p) {
                list($i, $c) = $p;
                $b = Cp932Core::encodeChar($c);
                if ($b === null) {
                    if ($onError === 0) {
                        throw Err::invalid((string) $i, '不正な値です', EncodingErrorCodes::CHAR_NOT_CONVERTIBLE);
                    }
                    if ($onError === 1) {
                        $b = '?';
                    } elseif ($onError === 2) {
                        $b = (string) Cp932Core::encodeChar(0x3013);      // 〓
                    } else {
                        continue;
                    }
                }
                $out .= $b;
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CP932_ENCODE, [$s, $onError, $replaceMap]);
        }
    }

    /** CP932 に変換できない最初の文字の位置（置き換え表を適用したあと）。無ければ -1。 */
    public static function findUnconvertible(string $s, string $replaceMap = ''): int
    {
        try {
            $mp = Convert::parseMap($replaceMap);
            foreach (self::pieces($s, $mp) as $p) {
                if (Cp932Core::encodeChar($p[1]) === null) {
                    return $p[0];
                }
            }
            return -1;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CP932_FIND_UNCONVERTIBLE, [$s, $replaceMap]);
        }
    }

    /** CP932 のバイト列 → 文字列。on_error（読めないバイト）0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす。 */
    public static function decode(string $data, int $onError): string
    {
        try {
            if ($onError < 0 || $onError > 2) {
                throw Err::invalid(null, '読めないバイトの扱いが不正です', ComErrorCodes::BAD_ENUM);
            }
            $out = '';
            $i = 0;
            $n = strlen($data);
            while ($i < $n) {
                list($c, $len) = Cp932Core::decodeAt($data, $i);
                if ($c === null) {
                    if ($onError === 0) {
                        throw Err::invalid((string) $i, '不正な値です', EncodingErrorCodes::BAD_BYTES);
                    }
                    if ($onError === 1) {
                        $out .= "\u{FFFD}";
                    }
                } else {
                    $out .= U8::encode($c);
                }
                $i += $len;
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CP932_DECODE, [ComErrorDetail::bytes($data), $onError]);
        }
    }

    /** 1 文字（コードポイント）→ CP932 のバイト列（表せなければ null）。 */
    public static function encodeChar(int $codePoint): ?string
    {
        return Cp932Core::encodeChar($codePoint);
    }

    /** 1 文字（コードポイント）の CP932 のバイト数（1 か 2）。表せない文字は null。 */
    public static function charWidth(int $codePoint): ?int
    {
        return Cp932Core::width($codePoint);
    }

    /**
     * data の index の先頭の 1 文字。戻りは [コードポイントか null, 使うバイト数]。
     *
     * @return array{0: ?int, 1: int}
     */
    public static function decodeAt(string $data, int $index): array
    {
        return Cp932Core::decodeAt($data, $index);
    }
}
