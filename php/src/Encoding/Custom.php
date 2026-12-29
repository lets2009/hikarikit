<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Encoding;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Encoding\ErrorCodes as LookCodes;

/**
 * 利用者の変換表（JEF・KEIS・JIPS などを利用者が渡す）。書き方: `so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1`
 * （s: は 1 バイト・d: は 2 バイト。`|1` は Unicode→バイトだけ・`|3` はバイト→Unicode だけ。省略は往復）。誤りは !INVALID@table:何番目。
 */
final class Custom
{
    private function __construct()
    {
    }

    /** 表を読んで検査し、変換の項目数（so・si を除く）を返す。 */
    public static function checkTable(string $table): int
    {
        try {
            Tables::parseCustom($table);
            $n = 0;
            foreach ($table !== '' ? explode(';', $table) : [] as $it) {
                if (!Str::startsWith($it, 'so=') && !Str::startsWith($it, 'si=')) {
                    $n++;
                }
            }
            return $n;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CUSTOM_CHECK_TABLE, [$table]);
        }
    }

    /** 文字列 → バイト列。on_error 0 エラー・1 代わりの文字（3F）・2 読み飛ばす。 */
    public static function encode(string $s, string $table, int $onError): string
    {
        try {
            $c = Tables::parseCustom($table);
            if ($onError < 0 || $onError > 2) {
                throw Err::invalid(null, '変換できない文字の扱いが不正です', ComErrorCodes::BAD_ENUM);
            }
            return $c->encode($s, $onError);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CUSTOM_ENCODE, [$s, $table, $onError]);
        }
    }

    /** バイト列 → 文字列。on_error 0 エラー・1 U+FFFD・2 読み飛ばす。 */
    public static function decode(string $data, string $table, int $onError): string
    {
        try {
            $c = Tables::parseCustom($table);
            if ($onError < 0 || $onError > 2) {
                throw Err::invalid(null, '読めないバイトの扱いが不正です', ComErrorCodes::BAD_ENUM);
            }
            return $c->decode($data, $onError);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CUSTOM_DECODE, [ComErrorDetail::bytes($data), $table, $onError]);
        }
    }
}
