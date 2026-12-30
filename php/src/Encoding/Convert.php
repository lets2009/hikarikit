<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Encoding;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Bizcore\Utf8 as U8;
use MileageTechno\HikariKit\Encoding\ErrorCodes as EncodingErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Encoding\ErrorCodes as LookCodes;

/**
 * 文字コードの変換（説明書_文字コードモジュール.md）。UTF-8・UTF-16・BOM・CP932・EBCDIC（日本語）・利用者の表・外字の置き換え表。
 * 位置: 文字列の位置は「文字（コードポイント）の 0 始まり」、バイト列の位置は「バイトの 0 始まり」。
 * エラーは Bizcore の HikariKitError（getKind と getWhere）。変換できない所の位置は where（`!INVALID@位置`）。
 *
 * 外字の置き換え表の適用。
 */
final class Convert
{
    const MAX_MAP = 10000;          // 置き換え表の項目数の上限

    private function __construct()
    {
    }

    private static function parseU(string $tok): ?int
    {
        if (!Str::startsWith($tok, 'U+')) {
            return null;
        }
        $h = Str::sub($tok, 2);
        if (preg_match('/\A[0-9a-fA-F]{4,6}\z/', $h) !== 1) {
            return null;
        }
        $v = (int) hexdec($h);
        if ($v > 0x10FFFF || ($v >= 0xD800 && $v <= 0xDFFF)) {
            return null;
        }
        return $v;
    }

    /**
     * 置き換え表 → [元の 1 文字（UTF-8）=> 置き換えの文字列]。誤りは !INVALID@map:何番目（1 始まり）。
     *
     * @return array<string, string>
     */
    public static function parseMap(string $m): array
    {
        $out = [];
        if ($m === '') {
            return $out;
        }
        $items = explode(';', $m);
        if (count($items) > self::MAX_MAP) {
            throw Err::range('置き換え表の項目が多すぎます', EncodingErrorCodes::TABLE_TOO_LARGE);
        }
        foreach ($items as $idx => $item) {
            $where = 'map:' . ($idx + 1);
            $eq = strpos($item, '=');
            if ($eq === false) {
                throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_REPLACE_TABLE);
            }
            $left = substr($item, 0, $eq);
            $right = Str::sub($item, $eq + 1);
            $src = self::parseU($left);
            if ($src === null) {
                throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_REPLACE_TABLE);
            }
            $dst = [];
            if ($right !== '') {
                foreach (explode(',', $right) as $tok) {
                    $v = self::parseU($tok);
                    if ($v === null) {
                        throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_REPLACE_TABLE);
                    }
                    $dst[] = $v;
                }
            }
            $ch = U8::encode($src);
            if (count($dst) > 8 || array_key_exists($ch, $out)) {
                throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_REPLACE_TABLE);
            }
            $out[$ch] = U8::fromCps($dst);
        }
        return $out;
    }

    /** 置き換え表（`U+301C=U+FF5E` を `;` でつなぐ。右が空なら削除）を 1 回だけ適用する。誤りは !INVALID@map:何番目。 */
    public static function applyReplaceTable(string $s, string $replaceMap): string
    {
        try {
            $mp = self::parseMap($replaceMap);
            $out = '';
            foreach (U8::chars($s) as $c) {
                $out .= array_key_exists($c, $mp) ? $mp[$c] : $c;
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CONVERT_APPLY_REPLACE_TABLE, [$s, $replaceMap]);
        }
    }
}
