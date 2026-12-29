<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Csv;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Csv\ErrorCodes as CsvErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Csv\ErrorCodes as LookCodes;

/** CSV 全体の読み書き。 */
final class Sheet
{
    private function __construct()
    {
    }

    /**
     * CSV 全体 → 表。bom が true なら先頭の BOM を読み飛ばす。閉じていない引用符などは !PARSE。
     *
     * @return array<int, string[]>
     */
    public static function parse(string $text, int $delim, bool $bom): array
    {
        try {
            return Util::sheetParse($text, $delim, $bom);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SHEET_PARSE, [$text, $delim, $bom]);
        }
    }

    /**
     * 表 → CSV 全体。newline 0 CRLF・1 LF・2 CR。flags 1 先頭に BOM・2 最後の行にも改行（0〜3）。
     *
     * @param array<int, string[]> $table
     */
    public static function format(array $table, int $delim, int $newline, int $mode, int $flags): string
    {
        try {
            $d = Util::delim($delim);
            if (!array_key_exists($newline, Util::NEWLINES)) {
                throw Err::invalid(null, '改行の番号が不正です', ComErrorCodes::BAD_ENUM);
            }
            if ($flags < 0 || $flags > 3) {
                throw Err::invalid(null, 'flags が不正です', CsvErrorCodes::BAD_FLAGS);
            }
            $nl = Util::NEWLINES[$newline];
            $lines = [];
            foreach ($table as $row) {
                $cells = [];
                foreach ($row as $c) {
                    $cells[] = Util::quote($c, $d, $mode);
                }
                $lines[] = implode($d, $cells);
            }
            $body = implode($nl, $lines);
            if (($flags & 2) !== 0 && count($table) > 0) {
                $body .= $nl;
            }
            return (($flags & 1) !== 0 ? Util::BOM : '') . $body;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SHEET_FORMAT, [$table, $delim, $newline, $mode, $flags]);
        }
    }

    /** 区切り（0〜3）を推定する（引用符の外の、最初の行で数えた個数が最大のもの。同数は番号の小さい方）。 */
    public static function detectDelimiter(string $text): int
    {
        if (Str::startsWith($text, Util::BOM)) {
            $text = Str::sub($text, 3);
        }
        $counts = [0 => 0, 1 => 0, 2 => 0, 3 => 0];
        $inq = false;
        $i = 0;
        $n = strlen($text);
        while ($i < $n) {
            $c = $text[$i];
            if ($c === '"') {
                if ($inq && $i + 1 < $n && $text[$i + 1] === '"') {
                    $i += 2;
                    continue;
                }
                $inq = !$inq;
            } elseif (!$inq) {
                if ($c === "\r" || $c === "\n") {
                    if ($counts[0] + $counts[1] + $counts[2] + $counts[3] > 0) {
                        break;
                    }
                } else {
                    foreach (Util::DELIMS as $k => $dc) {
                        if ($c === $dc) {
                            $counts[$k]++;
                        }
                    }
                }
            }
            $i++;
        }
        $best = 0;
        $bc = $counts[0];
        foreach ([1, 2, 3] as $k) {
            if ($counts[$k] > $bc) {
                $best = $k;
                $bc = $counts[$k];
            }
        }
        return $best;
    }

    /** 件数（BOM は読み飛ばす）。 */
    public static function recordCount(string $text, int $delim): int
    {
        try {
            return count(Util::sheetParse($text, $delim, true));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SHEET_RECORD_COUNT, [$text, $delim]);
        }
    }

    /**
     * 各行の項目の数。
     *
     * @return int[]
     */
    public static function columnCounts(string $text, int $delim): array
    {
        try {
            $out = [];
            foreach (Util::sheetParse($text, $delim, true) as $r) {
                $out[] = count($r);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SHEET_COLUMN_COUNTS, [$text, $delim]);
        }
    }

    /** 項目の数が違う最初の行（1 始まり）。全部同じなら 0。expected 0 は 1 行目に合わせる。負は !INVALID。 */
    public static function checkColumns(string $text, int $delim, int $expected): int
    {
        try {
            if ($expected < 0) {
                throw Err::invalid(null, '項目の数が負です', CsvErrorCodes::NEGATIVE_COLUMN_COUNT);
            }
            $counts = self::columnCounts($text, $delim);
            if (count($counts) === 0) {
                return 0;
            }
            $want = $expected === 0 ? $counts[0] : $expected;
            foreach ($counts as $i => $c) {
                if ($c !== $want) {
                    return $i + 1;
                }
            }
            return 0;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SHEET_CHECK_COLUMNS, [$text, $delim, $expected]);
        }
    }

    /** row 行目（1 始まり）・col 列目の項目。範囲の外は null。row・col が 1 未満は !INVALID。 */
    public static function getCell(string $text, int $delim, int $row, int $col): ?string
    {
        try {
            if ($row < 1 || $col < 1) {
                throw Err::invalid(null, '行・列は 1 以上です', CsvErrorCodes::ROW_COL_TOO_SMALL);
            }
            $recs = Util::sheetParse($text, $delim, true);
            if ($row > count($recs) || $col > count($recs[$row - 1])) {
                return null;
            }
            return $recs[$row - 1][$col - 1];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SHEET_GET_CELL, [$text, $delim, $row, $col]);
        }
    }
}
