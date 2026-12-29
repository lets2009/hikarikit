<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Fixed;

use MileageTechno\HikariKit\Encoding\Cp932;
use MileageTechno\HikariKit\Bizcore\Utf8 as U8;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Fixed\ErrorCodes as LookCodes;

/** 固定長のレコード。spec は `名前:位置:長さ:種類` を `,` でつなぐ。 */
final class Record
{
    private function __construct()
    {
    }

    /** レコードの長さ（バイト）。 */
    public static function recordLength(string $spec): int
    {
        try {
            return Util::reclen(Util::parseSpec($spec));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RECORD_RECORD_LENGTH, [$spec]);
        }
    }

    /**
     * 1 行（文字列）を項目に切る → [[名前, 値], …]（名前が `_` で始まる項目は含めない）。CP932 に無い文字は !INVALID@位置・長さの違いは !PARSE。
     *
     * @return array<int, string[]>
     */
    public static function split(string $line, string $spec): array
    {
        try {
            Util::parseSpec($spec);
            return Util::splitBytes(Util::lineBytes($line), $spec);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RECORD_SPLIT, [$line, $spec]);
        }
    }

    /**
     * 1 レコード（CP932 のバイト列）を項目に切る。
     *
     * @return array<int, string[]>
     */
    public static function splitHex(string $data, string $spec): array
    {
        try {
            return Util::splitBytes($data, $spec);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RECORD_SPLIT_HEX, [ComErrorDetail::bytes($data), $spec]);
        }
    }

    /**
     * 項目の表（[[名前, 値], …]）からレコードのバイト列を作る。足りない項目・知らない名前・重複は !INVALID@名前。
     *
     * @param array<int, string[]> $table
     */
    public static function joinHex(string $spec, array $table): string
    {
        try {
            return Util::joinBytes($spec, $table);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RECORD_JOIN_HEX, [$spec, $table]);
        }
    }

    /**
     * 項目の表からレコードの文字列を作る（CP932 で読み戻した文字列）。
     *
     * @param array<int, string[]> $table
     */
    public static function join(string $spec, array $table): string
    {
        try {
            $b = Util::joinBytes($spec, $table);
            $cps = [];
            $i = 0;
            $n = strlen($b);
            while ($i < $n) {
                list($c, $len) = Cp932::decodeAt($b, $i);
                $cps[] = (int) $c;
                $i += $len;
            }
            return U8::fromCps($cps);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RECORD_JOIN, [$spec, $table]);
        }
    }
}
