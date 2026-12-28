<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Report;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Utf8;
use MileageTechno\HikariKit\Report\ErrorCodes as ReportErrorCodes;

/**
 * 帳票の組み立て（report）が使う内部の小さな部品（列番号の読み取り・表の形の検査・切れ目の段・文字の幅）。
 *
 * @internal
 */
final class Util
{
    const KEY_MAX = 8;
    const PER_PAGE_MAX = 1000;

    private function __construct()
    {
    }

    /** ASCII の数字だけで 1 文字以上か */
    public static function digits(string $s): bool
    {
        return $s !== '' && preg_match('/\A[0-9]+\z/', $s) === 1;
    }

    /**
     * `1,2,3`（1 始まりの列番号）→ 配列。重複・0・形の誤りは !INVALID@what。
     *
     * @return int[]
     */
    public static function cols(string $s, string $what): array
    {
        if ($s === '') {
            return [];
        }
        $out = [];
        foreach (explode(',', $s) as $p) {
            if (!self::digits($p) || strlen($p) > 4 || (int) $p < 1) {
                throw Err::invalid($what, '列番号が不正です', ReportErrorCodes::BAD_COLUMN_LIST);
            }
            $v = (int) $p;
            if (in_array($v, $out, true)) {
                throw Err::invalid($what, '列番号が重複しています', ReportErrorCodes::BAD_COLUMN_LIST);
            }
            $out[] = $v;
        }
        return $out;
    }

    /**
     * 全部の行の列数が同じであること（列数を返す）。
     *
     * @param array<int, array<int, string>> $rows
     */
    public static function rect(array $rows, int $minw = 1): int
    {
        if (count($rows) === 0) {
            return 0;
        }
        $w = count($rows[0]);
        foreach ($rows as $r) {
            if (count($r) !== $w) {
                throw Err::invalid(null, '行の列数がそろっていません', ReportErrorCodes::RAGGED_ROWS);
            }
        }
        if ($w < $minw) {
            throw Err::invalid(null, '列がありません', ReportErrorCodes::NO_COLUMNS);
        }
        return $w;
    }

    /**
     * 各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0。
     *
     * @param array<int, array<int, string>> $rows
     * @param int[] $keys
     * @return int[]
     */
    public static function levels(array $rows, array $keys): array
    {
        $out = [];
        $n = count($rows);
        for ($i = 0; $i < $n; $i++) {
            $lv = 0;
            if ($i > 0) {
                foreach ($keys as $j => $k) {
                    if ($rows[$i][$k - 1] !== $rows[$i - 1][$k - 1]) {
                        $lv = $j + 1;
                        break;
                    }
                }
            }
            $out[] = $lv;
        }
        return $out;
    }

    /** コードポイント 1 つの表示の幅（半角・半角カナは 1、それ以外は 2。制御文字は !INVALID） */
    public static function cpWidth(int $o): int
    {
        if ($o < 0x20 || $o === 0x7F) {
            throw Err::invalid(null, '制御文字は幅を決められません', ReportErrorCodes::CONTROL_CHAR);
        }
        if (($o <= 0x7E) || ($o >= 0xFF61 && $o <= 0xFF9F)) {
            return 1;
        }
        return 2;
    }

    /** 文字列の表示の幅 */
    public static function width(string $s): int
    {
        $t = 0;
        foreach (Utf8::cps($s) as $o) {
            $t += self::cpWidth($o);
        }
        return $t;
    }
}
