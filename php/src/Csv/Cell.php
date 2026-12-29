<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Csv;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Csv\ErrorCodes as CsvErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Csv\ErrorCodes as LookCodes;

/** Excel の列名（A〜XFD）・セル番地（`B2`・`$B$2`）・範囲（`A1:C3`）。 */
final class Cell
{
    private function __construct()
    {
    }

    private static function colNum(string $letters): int
    {
        $v = 0;
        $n = strlen($letters);
        for ($k = 0; $k < $n; $k++) {
            $v = $v * 26 + (ord(strtoupper($letters[$k])) - 64);
            if ($v > Util::MAX_COL) {
                throw Err::range('列が XFD を超えています', CsvErrorCodes::COLUMN_BEYOND_XFD);
            }
        }
        return $v;
    }

    private static function isLetters(string $s): bool
    {
        return $s !== '' && preg_match('/\A[A-Za-z]+\z/', $s) === 1;
    }

    private static function colName(int $n): string
    {
        if ($n < 1) {
            throw Err::invalid(null, '列番号は 1 以上です', CsvErrorCodes::COLUMN_NUMBER_TOO_SMALL);
        }
        if ($n > Util::MAX_COL) {
            throw Err::range('列番号が 16384 を超えています', CsvErrorCodes::COLUMN_BEYOND_XFD);
        }
        $out = '';
        while ($n > 0) {
            $r = ($n - 1) % 26;
            $n = intdiv($n - 1, 26);
            $out = chr(65 + $r) . $out;
        }
        return $out;
    }

    /** @return int[] [列, 行] */
    private static function parseRefImpl(string $s): array
    {
        $i = 0;
        if (Str::sub($s, 0, 1) === '$') {
            $i = 1;
        }
        $j = $i;
        $n = strlen($s);
        while ($j < $n && (($s[$j] >= 'A' && $s[$j] <= 'Z') || ($s[$j] >= 'a' && $s[$j] <= 'z'))) {
            $j++;
        }
        $letters = Str::sub($s, $i, $j - $i);
        if ($letters === '') {
            throw Err::invalid(null, '列の英字がありません', CsvErrorCodes::BAD_COLUMN_NAME);
        }
        if (Str::sub($s, $j, 1) === '$') {
            $j++;
        }
        $digits = Str::sub($s, $j);
        if ($digits === '' || preg_match('/\A[0-9]+\z/', $digits) !== 1 || $digits[0] === '0') {
            throw Err::invalid(null, '行番号が不正です', CsvErrorCodes::BAD_ROW_NUMBER);
        }
        $col = self::colNum($letters);
        if (strlen($digits) > 7 || (int) $digits > Util::MAX_ROW) {
            throw Err::range('行が 1048576 を超えています', CsvErrorCodes::ROW_BEYOND_LIMIT);
        }
        return [$col, (int) $digits];
    }

    /** 列名 → 列番号（A=1・XFD=16384。大文字小文字は区別しない）。英字以外は !INVALID・XFD を超えると !RANGE。 */
    public static function columnToNumber(string $letters): int
    {
        try {
            if (!self::isLetters($letters)) {
                throw Err::invalid(null, '列名ではありません', CsvErrorCodes::BAD_COLUMN_NAME);
            }
            return self::colNum($letters);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CELL_COLUMN_TO_NUMBER, [$letters]);
        }
    }

    /** 列番号 → 列名。1 未満は !INVALID・16384 超は !RANGE。 */
    public static function numberToColumn(int $n): string
    {
        try {
            return self::colName($n);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CELL_NUMBER_TO_COLUMN, [$n]);
        }
    }

    /**
     * セル番地（`B2`・`$B$2`・`$B2`・`B$2`）→ [列番号, 行番号]。
     *
     * @return int[]
     */
    public static function parseRef(string $ref): array
    {
        try {
            return self::parseRefImpl($ref);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CELL_PARSE_REF, [$ref]);
        }
    }

    /** 列番号・行番号 → セル番地。absolute 0 `B2`・1 `$B$2`・2 `$B2`・3 `B$2`。 */
    public static function formatRef(int $col, int $row, int $absolute): string
    {
        try {
            if ($absolute < 0 || $absolute > 3) {
                throw Err::invalid(null, '絶対参照の番号が不正です', ComErrorCodes::BAD_ENUM);
            }
            $name = self::colName($col);
            if ($row < 1) {
                throw Err::invalid(null, '行番号は 1 以上です', CsvErrorCodes::BAD_ROW_NUMBER);
            }
            if ($row > Util::MAX_ROW) {
                throw Err::range('行が 1048576 を超えています', CsvErrorCodes::ROW_BEYOND_LIMIT);
            }
            $ca = ($absolute === 1 || $absolute === 2) ? '$' : '';
            $ra = ($absolute === 1 || $absolute === 3) ? '$' : '';
            return $ca . $name . $ra . $row;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CELL_FORMAT_REF, [$col, $row, $absolute]);
        }
    }

    /**
     * 範囲（`A1:C3`・1 つのセルも可）→ [左の列, 上の行, 右の列, 下の行]。
     *
     * @return int[]
     */
    public static function parseRange(string $ref): array
    {
        try {
            if (substr_count($ref, ':') > 1) {
                throw Err::invalid(null, '範囲の書き方が不正です', CsvErrorCodes::BAD_RANGE);
            }
            if (strpos($ref, ':') !== false) {
                list($a, $b) = explode(':', $ref);
            } else {
                $a = $b = $ref;
            }
            list($c1, $r1) = self::parseRefImpl($a);
            list($c2, $r2) = self::parseRefImpl($b);
            return [min($c1, $c2), min($r1, $r2), max($c1, $c2), max($r1, $r2)];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CELL_PARSE_RANGE, [$ref]);
        }
    }
}
