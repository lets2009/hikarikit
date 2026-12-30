<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Csv;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Csv\ErrorCodes as CsvErrorCodes;

/**
 * CSV・TSV・Excel のセル番地の内部の部品（説明書_CSVモジュール.md）。標準ライブラリの csv 関数（fgetcsv など）も浮動小数点も使わない。
 * 表は「行 × 文字列の列」の配列。区切り delim: 0 `,`・1 タブ・2 `;`・3 `|`。
 * 区切り・引用符・改行はすべて ASCII なので、UTF-8 の文字列をバイトのまま扱ってよい（文字の途中で切れない）。
 *
 * @internal
 */
final class Util
{
    const DELIMS = [0 => ',', 1 => "\t", 2 => ';', 3 => '|'];
    const MAX_COL = 16384;          // Excel の列の数（XFD）
    const MAX_ROW = 1048576;        // Excel の行の数
    const MAX_RECORDS = 1000000;
    const NEWLINES = [0 => "\r\n", 1 => "\n", 2 => "\r"];
    const BOM = "\u{FEFF}";

    private function __construct()
    {
    }

    public static function delim(int $d): string
    {
        if (!array_key_exists($d, self::DELIMS)) {
            throw Err::invalid(null, '区切りの番号が不正です', ComErrorCodes::BAD_ENUM);
        }
        return self::DELIMS[$d];
    }

    public static function digits(string $t): bool
    {
        return $t !== '' && preg_match('/\A[0-9]+\z/', $t) === 1;
    }

    public static function isPlainNumber(string $s): bool
    {
        $t = Str::sub($s, 0, 1) === '-' ? Str::sub($s, 1) : $s;
        if ($t === '') {
            return false;
        }
        $dot = strpos($t, '.');
        if ($dot !== false) {
            return self::digits(substr($t, 0, $dot)) && self::digits(Str::sub($t, $dot + 1));
        }
        return self::digits($t);
    }

    public static function quote(string $s, string $d, int $mode): string
    {
        if ($mode !== 0 && $mode !== 1 && $mode !== 2) {
            throw Err::invalid(null, '引用の番号が不正です', ComErrorCodes::BAD_ENUM);
        }
        $need = strpos($s, $d) !== false || strpos($s, '"') !== false || strpos($s, "\r") !== false || strpos($s, "\n") !== false;
        if ($mode === 1) {
            $need = true;
        } elseif ($mode === 2) {
            $need = $need || !($s === '' || self::isPlainNumber($s));
        }
        return $need ? '"' . str_replace('"', '""', $s) . '"' : $s;
    }

    /**
     * text → [[項目…]…]。!PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字。
     *
     * @return array<int, string[]>
     */
    public static function parseRecords(string $text, string $d): array
    {
        $recs = [];
        // 空行（項目 1 つの空文字）は同じ配列を使い回す（PHP の配列は書くまで共有されるので、100 万行でもメモリを食わない）
        $emptyRow = [''];
        $i = 0;
        $n = strlen($text);
        while ($i < $n) {
            $row = [];
            while (true) {
                if ($i < $n && $text[$i] === '"') {
                    $i++;
                    $buf = '';
                    while (true) {
                        if ($i >= $n) {
                            throw Err::parse('引用符が閉じていません', null, CsvErrorCodes::UNCLOSED_QUOTE);
                        }
                        $q = strpos($text, '"', $i);
                        if ($q === false) {
                            throw Err::parse('引用符が閉じていません', null, CsvErrorCodes::UNCLOSED_QUOTE);
                        }
                        $buf .= substr($text, $i, $q - $i);
                        $i = $q;
                        if ($i + 1 < $n && $text[$i + 1] === '"') {
                            $buf .= '"';
                            $i += 2;
                            continue;
                        }
                        $i++;
                        break;
                    }
                    $row[] = $buf;
                    if ($i < $n && $text[$i] !== $d && $text[$i] !== "\r" && $text[$i] !== "\n") {
                        throw Err::parse('閉じ引用符のあとに余計な文字があります', null, CsvErrorCodes::TEXT_AFTER_QUOTE);
                    }
                } else {
                    $j = $i;
                    while ($j < $n && $text[$j] !== $d && $text[$j] !== "\r" && $text[$j] !== "\n") {
                        $j++;
                    }
                    $row[] = substr($text, $i, $j - $i);
                    $i = $j;
                }
                if ($i < $n && $text[$i] === $d) {
                    $i++;
                    if ($i >= $n) {
                        $row[] = '';
                        break;
                    }
                    continue;
                }
                break;
            }
            $recs[] = ($row === $emptyRow) ? $emptyRow : $row;
            if (count($recs) > self::MAX_RECORDS) {
                throw Err::range('行が多すぎます', CsvErrorCodes::TOO_MANY_RECORDS);
            }
            if ($i < $n) {
                if ($text[$i] === "\r") {
                    $i += ($i + 1 < $n && $text[$i + 1] === "\n") ? 2 : 1;
                } else {
                    $i++;
                }
            }
        }
        return $recs;
    }

    /** @return array<int, string[]> */
    public static function sheetParse(string $text, int $delim, bool $bom): array
    {
        $d = self::delim($delim);
        if ($bom && Str::startsWith($text, self::BOM)) {
            $text = Str::sub($text, 3);
        }
        return self::parseRecords($text, $d);
    }
}
