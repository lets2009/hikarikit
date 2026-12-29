<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Csv;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Csv\ErrorCodes as CsvErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Csv\ErrorCodes as LookCodes;

/** 項目と 1 件（1 行）の読み書き。quote の mode: 0 必要なときだけ囲む（Excel と同じ）・1 すべて囲む・2 数字だけと空の項目以外を囲む。 */
final class Line
{
    private function __construct()
    {
    }

    /** 項目を書く（区切り・`"`・CR・LF を含むときは `"` で囲み、中の `"` は 2 つにする）。 */
    public static function quoteField(string $s, int $delim, int $mode): string
    {
        try {
            return Util::quote($s, Util::delim($delim), $mode);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_LINE_QUOTE_FIELD, [$s, $delim, $mode]);
        }
    }

    /** 表計算で式として実行されうる先頭（`= + - @` タブ CR）の前に `'` を付ける。allowNumbers なら `-12.5` のような数はそのまま。 */
    public static function neutralizeFormula(string $s, bool $allowNumbers): string
    {
        if ($s !== '' && strpos("=+-@\t\r", $s[0]) !== false) {
            if ($allowNumbers && Util::isPlainNumber($s)) {
                return $s;
            }
            return "'" . $s;
        }
        return $s;
    }

    /**
     * 1 件の CSV 文字列 → 1 行だけの表。ちょうど 1 件でなければ !PARSE。
     *
     * @return array<int, string[]>
     */
    public static function parseRecord(string $text, int $delim): array
    {
        try {
            $d = Util::delim($delim);
            $recs = Util::parseRecords($text, $d);
            if (count($recs) !== 1) {
                throw Err::parse('1 件ではありません', null, CsvErrorCodes::NOT_ONE_RECORD);
            }
            return $recs;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_LINE_PARSE_RECORD, [$text, $delim]);
        }
    }

    /**
     * 1 行だけの表 → 1 件の CSV 文字列（行が 1 つでなければ !INVALID）。
     *
     * @param array<int, string[]> $table
     */
    public static function formatRecord(array $table, int $delim, int $mode): string
    {
        try {
            $d = Util::delim($delim);
            if (count($table) !== 1) {
                throw Err::invalid(null, '1 行ではありません', CsvErrorCodes::NOT_ONE_ROW);
            }
            $cells = [];
            foreach ($table[0] as $c) {
                $cells[] = Util::quote($c, $d, $mode);
            }
            return implode($d, $cells);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_LINE_FORMAT_RECORD, [$table, $delim, $mode]);
        }
    }
}
