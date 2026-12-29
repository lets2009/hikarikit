<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Report;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Bizcore\Spec;
use MileageTechno\HikariKit\Report\ErrorCodes as ReportErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Report\ErrorCodes as LookCodes;

/**
 * キーが変わる所（report.break.*。小計・合計の行の差し込み・切れ目の段・累計）。
 *
 * 手本は Python 版 hikarikit/report/report.py の Break（PHP では break が予約語なので LineBreak）。仕様は docs/report.md・docs/report-design.md。
 * 積み上げの途中は 64 ビットを超えてよい（N）。出力する小計・合計・累計だけ答えとして 64 ビットに入るか確かめる。
 */
final class LineBreak
{
    const BREAK_KNOWN = ['keys', 'sum', 'grand', 'labelcol', 'single', 'detail', 'g', 's1', 's2', 's3', 's4', 's5', 's6', 's7', 's8'];
    const RUN_KNOWN = ['keys', 'sum'];

    private function __construct()
    {
    }

    /**
     * キーが変わる所に小計の行、最後に合計の行を差し込む。行の先頭に種類（D 明細・S1〜S8 小計・G 合計）を付ける。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function insertTotals(array $table, string $spec): array
    {
        try {
            $rows = Scaled::needRows($table);
            $sp = Spec::parse($spec, self::BREAK_KNOWN);
            $keys = Util::cols($sp['keys'] ?? '', 'keys');
            $sums = Util::cols($sp['sum'] ?? '', 'sum');
            $grand = Spec::int($sp, 'grand', 0, 1, 1);
            $single = Spec::int($sp, 'single', 0, 1, 1);
            $detail = Spec::int($sp, 'detail', 0, 1, 1);
            $labelcol = null;
            if (array_key_exists('labelcol', $sp)) {
                $lcs = Util::cols($sp['labelcol'], 'labelcol');
                if (count($lcs) !== 1) {
                    throw Err::invalid('labelcol', 'labelcol は列 1 つです', ReportErrorCodes::BAD_LABEL_COLUMN);
                }
                $labelcol = $lcs[0];
            }
            if (count($keys) > Util::KEY_MAX) {
                throw Err::invalid('keys', 'キーは 8 つまでです', ReportErrorCodes::TOO_MANY_KEYS);
            }
            foreach ($keys as $k) {
                if (in_array($k, $sums, true)) {
                    throw Err::invalid('sum', 'キーの列は合計できません', ReportErrorCodes::SUM_KEY_OVERLAP);
                }
            }
            if ($labelcol !== null && (in_array($labelcol, $keys, true) || in_array($labelcol, $sums, true))) {
                throw Err::invalid('labelcol', '見出しの列がキー・合計の列と重なっています', ReportErrorCodes::BAD_LABEL_COLUMN);
            }
            $nKeys = count($keys);
            $labels = [];
            for ($j = 1; $j <= $nKeys; $j++) {
                $labels[$j] = $sp['s' . $j] ?? '小計';
            }
            $glabel = $sp['g'] ?? '合計';
            foreach ($sp as $name => $_) {
                $name = (string) $name;
                if ($name[0] === 's' && Util::digits(substr($name, 1)) && (int) substr($name, 1) > $nKeys) {
                    throw Err::invalid($name, 'キーの数より大きい段の見出しです', ReportErrorCodes::BAD_LEVEL_LABEL);
                }
            }
            $w = Util::rect($rows);
            $cs = array_merge($keys, $sums, $labelcol !== null ? [$labelcol] : []);
            foreach ($cs as $c) {
                if ($c > $w) {
                    throw Err::invalid(null, '列番号が列数を超えています', ReportErrorCodes::COLUMN_OUT_OF_TABLE);
                }
            }
            if (count($rows) === 0) {
                return [];
            }
            // 合計する列ごとの桁数
            $sc = [];
            $xs = [];
            foreach ($sums as $c) {
                $ps = [];
                foreach ($rows as $r) {
                    $ps[] = Scaled::parseDec($r[$c - 1]);
                }
                $S = 0;
                foreach ($ps as $p) {
                    $S = max($S, $p[1]);
                }
                $sc[$c] = $S;
                $col = [];
                foreach ($ps as $p) {
                    $col[] = Scaled::rescale($p[0], $p[1], $S);
                }
                $xs[$c] = $col;
            }
            $lv = Util::levels($rows, $keys);
            $n = count($rows);
            $out = [];
            // 段ごとの小計の積み上げ（0 番目は全体の合計）。積み上げは 64 ビットを超えてよい
            $acc = [];
            for ($lev = 0; $lev <= $nKeys; $lev++) {
                $acc[$lev] = array_fill_keys($sums, 0);
            }
            /** @var array<int, int> $cnt 段ごとの積み上げ件数 */
            $cnt = array_fill(0, $nKeys + 1, 0);

            // level 段目（1〜K）の小計、0 は全体の合計の行
            $totalRow = function (int $level, int $iLast) use ($w, $keys, $sums, $rows, &$acc, $sc, $labelcol, $labels, $glabel): array {
                $row = array_fill(0, $w, '');
                for ($j = 0; $j < $level; $j++) {
                    $row[$keys[$j] - 1] = $rows[$iLast][$keys[$j] - 1];
                }
                foreach ($sums as $c) {
                    $row[$c - 1] = Scaled::fmtAns($acc[$level][$c], $sc[$c]);
                }
                if ($labelcol !== null) {
                    $row[$labelcol - 1] = $level >= 1 ? $labels[$level] : $glabel;
                }
                return array_merge([$level >= 1 ? 'S' . $level : 'G'], $row);
            };

            // levelFrom 段から K 段までの小計を（深い段から）出して、積み上げを空にする
            $close = function (int $levelFrom, int $iLast) use (&$out, &$acc, &$cnt, $nKeys, $single, $sums, $totalRow): void {
                for ($lev = $nKeys; $lev >= $levelFrom; $lev--) {
                    if ($cnt[$lev] >= 2 || $single === 1) {
                        $out[] = $totalRow($lev, $iLast);
                    }
                    $acc[$lev] = array_fill_keys($sums, 0);
                    $cnt[$lev] = 0;
                }
            };

            for ($i = 0; $i < $n; $i++) {
                if ($i > 0 && $lv[$i] > 0) {
                    $close($lv[$i], $i - 1);
                }
                if ($detail === 1) {
                    $out[] = array_merge(['D'], $rows[$i]);
                }
                for ($lev = 0; $lev <= $nKeys; $lev++) {
                    foreach ($sums as $c) {
                        $acc[$lev][$c] = N::add($acc[$lev][$c], $xs[$c][$i]);
                    }
                    $cnt[$lev]++;
                }
            }
            $close(1, $n - 1);
            if ($grand === 1) {
                $out[] = $totalRow(0, $n - 1);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BREAK_INSERT_TOTALS, [$table, $spec]);
        }
    }

    /**
     * 各行の「ここで切れる」段。
     *
     * @param array<int, array<int, string>> $table
     * @return int[]
     */
    public static function breakLevels(array $table, string $keys): array
    {
        try {
            $rows = Scaled::needRows($table);
            $ks = Util::cols($keys, 'keys');
            if (count($ks) > Util::KEY_MAX) {
                throw Err::invalid('keys', 'キーは 8 つまでです', ReportErrorCodes::TOO_MANY_KEYS);
            }
            $w = Util::rect($rows);
            foreach ($ks as $k) {
                if ($k > $w) {
                    throw Err::invalid(null, '列番号が列数を超えています', ReportErrorCodes::COLUMN_OUT_OF_TABLE);
                }
            }
            return Util::levels($rows, $ks);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BREAK_BREAK_LEVELS, [$table, $keys]);
        }
    }

    /**
     * キーが変わるたびに 0 に戻る累計。
     *
     * @param array<int, array<int, string>> $table
     * @return string[]
     */
    public static function runningTotal(array $table, string $spec): array
    {
        try {
            $rows = Scaled::needRows($table);
            $sp = Spec::parse($spec, self::RUN_KNOWN);
            $keys = Util::cols($sp['keys'] ?? '', 'keys');
            $sc = Util::cols($sp['sum'] ?? '', 'sum');
            if (count($sc) !== 1) {
                throw Err::invalid('sum', 'sum は列 1 つです', ReportErrorCodes::BAD_SUM_COUNT);
            }
            if (count($keys) > Util::KEY_MAX) {
                throw Err::invalid('keys', 'キーは 8 つまでです', ReportErrorCodes::TOO_MANY_KEYS);
            }
            $w = Util::rect($rows);
            foreach (array_merge($keys, $sc) as $k) {
                if ($k > $w) {
                    throw Err::invalid(null, '列番号が列数を超えています', ReportErrorCodes::COLUMN_OUT_OF_TABLE);
                }
            }
            $ps = [];
            foreach ($rows as $r) {
                $ps[] = Scaled::parseDec($r[$sc[0] - 1]);
            }
            if (count($rows) === 0) {
                return [];
            }
            $S = 0;
            foreach ($ps as $p) {
                $S = max($S, $p[1]);
            }
            $lv = Util::levels($rows, $keys);
            $out = [];
            $t = 0;
            foreach ($ps as $i => $p) {
                if ($lv[$i] > 0) {
                    $t = 0;
                }
                $t = N::add($t, Scaled::rescale($p[0], $p[1], $S));
                $out[] = Scaled::fmtAns($t, $S);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BREAK_RUNNING_TOTAL, [$table, $spec]);
        }
    }
}
