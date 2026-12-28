<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Bizcore;

use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;

/** 表（行 × 文字列の列）・一覧の引数の確かめと、文字の小さな部品。 */
final class Table
{
    private function __construct()
    {
    }

    /**
     * 表の各行の列の数が ncols（整数か、受ける数の配列）でなければ、表の形の誤り（実行役では !PROTOCOL。§2.1）。行を上から順に確かめる。rows を返す。
     *
     * @param array<int, array<int, string>> $rows
     * @param int|int[] $ncols
     * @return array<int, array<int, string>>
     */
    public static function needColumns(array $rows, $ncols): array
    {
        $ok = is_int($ncols) ? [$ncols] : $ncols;
        foreach ($rows as $r) {
            if (!in_array(count($r), $ok, true)) {
                throw Err::shape('表の列の数が ' . implode('・', $ok) . ' ではありません');
            }
        }
        return $rows;
    }

    /**
     * 一覧・表の件数が limit を超えたら !RANGE。items を返す。
     *
     * @param array<int, mixed> $items
     * @return array<int, mixed>
     */
    public static function needCount(array $items, int $limit): array
    {
        if (count($items) > $limit) {
            throw Err::range('件数が多すぎます（' . $limit . ' 件まで）', BizcoreErrorCodes::TOO_MANY_ITEMS);
        }
        return $items;
    }

    /**
     * 表の行数を確かめる（limit を超えたら !RANGE）。needCount は一覧の件数（TOO_MANY_ITEMS）、こちらは表の行数（TOO_MANY_ROWS）。
     *
     * @param array<int, mixed> $rows
     * @return array<int, mixed>
     */
    public static function needRows(array $rows, int $limit): array
    {
        if (count($rows) > $limit) {
            throw Err::range('行が多すぎます', BizcoreErrorCodes::TOO_MANY_ROWS);
        }
        return $rows;
    }

    /** 全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする（Unicode の正規化 NFKC は使わない） */
    public static function fullwidthAsciiToHalf(string $s): string
    {
        $out = '';
        foreach (Utf8::cps($s) as $o) {
            if ($o >= 0xFF01 && $o <= 0xFF5E) {
                $out .= chr($o - 0xFEE0);
            } elseif ($o === 0x3000) {
                $out .= ' ';
            } else {
                $out .= Utf8::encode($o);
            }
        }
        return $out;
    }
}
