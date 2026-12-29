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
 * 改ページ（report.page.*。改ページの行・ページ番号・ページごとの繰越）。
 *
 * 手本は Python 版 hikarikit/report/report.py の Page。仕様は docs/report.md・docs/report-design.md。
 */
final class Page
{
    const PAGE_KNOWN = ['head', 'keep', 'newpage'];

    private function __construct()
    {
    }

    /**
     * 行の種類（D 明細・S1〜S8 小計・G 合計）の検査。
     *
     * @param string[] $ks
     * @return string[]
     */
    private static function kinds(array $ks): array
    {
        foreach ($ks as $k) {
            $ok = $k === 'D' || $k === 'G'
                || (strlen($k) === 2 && $k[0] === 'S' && ord($k[1]) >= 0x31 && ord($k[1]) <= 0x38);
            if (!$ok) {
                throw Err::invalid(null, '行の種類が不正です', ReportErrorCodes::BAD_ROW_KIND);
            }
        }
        return array_values($ks);
    }

    /**
     * 各ページの先頭の行（0 始まり）。
     *
     * @param string[] $kinds
     * @param array<string, string> $sp
     * @return int[]
     */
    private static function pageStarts(array $kinds, int $perPage, array $sp): array
    {
        $head = Spec::int($sp, 'head', 0, Util::PER_PAGE_MAX, 0);
        $keep = Spec::int($sp, 'keep', 0, 1, 1);
        $newpage = Spec::int($sp, 'newpage', 0, Util::KEY_MAX, 0);
        $cap = $perPage - $head;
        if ($cap < 1) {
            throw Err::invalid('head', '見出しの行数が 1 ページの行数以上です', ReportErrorCodes::HEAD_TOO_LARGE);
        }
        $n = count($kinds);
        $starts = [];
        if ($n === 0) {
            return $starts;
        }
        $pageStart = 0;
        $starts[] = 0;
        $forced = false;
        for ($i = 0; $i < $n; $i++) {
            if ($i > $pageStart) {
                $cnt = $i - $pageStart;
                $newp = false;
                $j = $i;
                if ($forced) {
                    $newp = true;
                    $j = $i;
                } elseif ($cnt >= $cap) {
                    $newp = true;
                    $j = $i;
                    if ($keep === 1 && $kinds[$i] !== 'D') {
                        $t = $i;
                        while ($t > $pageStart + 1 && $kinds[$t] !== 'D') {
                            $t--;
                        }
                        if ($kinds[$t] === 'D') {
                            $j = $t;
                        }
                    }
                }
                if ($newp) {
                    $starts[] = $j;
                    $pageStart = $j;
                }
            }
            $k = $kinds[$i];
            $forced = ($newpage > 0 && $k[0] === 'S' && (int) $k[1] <= $newpage);
        }
        return $starts;
    }

    private static function perPage(int $v): int
    {
        if ($v < 1) {
            throw Err::invalid(null, '1 ページの行数は 1 以上です', ReportErrorCodes::PER_PAGE_TOO_SMALL);
        }
        if ($v > Util::PER_PAGE_MAX) {
            throw Err::range('1 ページの行数は 1000 までです', ReportErrorCodes::PER_PAGE_TOO_LARGE);
        }
        return $v;
    }

    /**
     * 改ページの行（各ページの先頭の行の番号。1 始まり）。
     *
     * @param string[] $kinds
     * @return int[]
     */
    public static function breaks(array $kinds, int $perPage, string $spec): array
    {
        try {
            $ks = self::kinds(Scaled::needList($kinds));
            $pp = self::perPage($perPage);
            $sp = Spec::parse($spec, self::PAGE_KNOWN);
            $out = [];
            foreach (self::pageStarts($ks, $pp, $sp) as $s) {
                $out[] = $s + 1;
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PAGE_BREAKS, [$kinds, $perPage, $spec]);
        }
    }

    /**
     * 行ごとのページ番号（1 始まり）。
     *
     * @param string[] $kinds
     * @return int[]
     */
    public static function numbers(array $kinds, int $perPage, string $spec): array
    {
        try {
            $ks = self::kinds(Scaled::needList($kinds));
            $pp = self::perPage($perPage);
            $sp = Spec::parse($spec, self::PAGE_KNOWN);
            $starts = self::pageStarts($ks, $pp, $sp);
            $out = [];
            $pg = 0;
            $nxt = 0;
            $n = count($ks);
            for ($i = 0; $i < $n; $i++) {
                while ($nxt < count($starts) && $starts[$nxt] <= $i) {
                    $pg++;
                    $nxt++;
                }
                $out[] = $pg;
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PAGE_NUMBERS, [$kinds, $perPage, $spec]);
        }
    }

    /**
     * ページごとの繰越。`ページ|前ページから|このページ|次ページへ`。
     *
     * @param string[] $amounts
     * @param int[] $pages
     * @return array<int, array<int, string>>
     */
    public static function carry(array $amounts, array $pages): array
    {
        try {
            $items = array_values(Scaled::needList($amounts));
            $ps = array_values(Scaled::needList($pages));
            if (count($items) !== count($ps)) {
                throw Err::invalid(null, '件数が違います', ReportErrorCodes::COUNT_MISMATCH);
            }
            if (count($ps) === 0) {
                return [];
            }
            $bad = $ps[0] !== 1;
            for ($i = 1; $i < count($ps) && !$bad; $i++) {
                $d = $ps[$i] - $ps[$i - 1];
                if ($d !== 0 && $d !== 1) {
                    $bad = true;
                }
            }
            if ($bad) {
                throw Err::invalid(null, 'ページ番号は 1 から 0 か 1 ずつ増えます', ReportErrorCodes::BAD_PAGE_NUMBERS);
            }
            $parsed = [];
            $S = 0;
            foreach ($items as $a) {
                if ($a !== '') {
                    $p = Scaled::parseDec($a);
                    $parsed[] = $p;
                    $S = max($S, $p[1]);
                } else {
                    $parsed[] = null;
                }
            }
            $npage = $ps[count($ps) - 1];
            $tot = array_fill(0, $npage + 1, 0);
            foreach ($ps as $i => $p) {
                $pr = $parsed[$i];
                $x = $pr !== null ? Scaled::rescale($pr[0], $pr[1], $S) : 0;
                $tot[$p] = N::add($tot[$p], $x);
            }
            $out = [];
            $cin = 0;
            for ($p = 1; $p <= $npage; $p++) {
                $cout = N::add($cin, $tot[$p]);
                $out[] = [(string) $p, Scaled::fmtAns($cin, $S), Scaled::fmtAns($tot[$p], $S), Scaled::fmtAns($cout, $S)];
                $cin = $cout;
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PAGE_CARRY, [$amounts, $pages]);
        }
    }
}
