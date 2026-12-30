<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Tsugo;

use MileageTechno\HikariKit\Nayose\Nayose;
use MileageTechno\HikariKit\Tsugo\ErrorCodes as TsugoErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Tsugo\ErrorCodes as LookCodes;

/**
 * 2 つの表の突合。仕様は 説明書_突合モジュール.md。浮動小数点は使わない。
 * （PHP 8 では match が予約語なので、クラス名は Matcher）
 */
final class Matcher
{
    private const KINDS = ['text', 'amount', 'date', 'number'];
    private const STATUSES = ['MATCH', 'DIFF', 'LEFT', 'RIGHT', 'BAD'];

    private function __construct()
    {
    }

    /**
     * @return array{keys: array<int, int[]>, cmps: array<int, array{0: int, 1: int, 2: string, 3: int}>, norm: int, best: bool}
     */
    private static function parseSpec(string $spec): array
    {
        $seen = [];
        foreach (explode(';', $spec) as $part) {
            $i = strpos($part, '=');
            if ($i === false) {
                throw new HikariKitTsugoException('spec は 名前=値 を ; でつなぐ', TsugoErrorCodes::SPEC_SYNTAX);
            }
            $name = substr($part, 0, $i);
            if (!in_array($name, ['key', 'cmp', 'norm', 'match'], true) || isset($seen[$name])) {
                throw new HikariKitTsugoException('spec の名前が不正です: ' . $name, TsugoErrorCodes::BAD_SPEC_NAME);
            }
            $seen[$name] = substr($part, $i + 1);
        }
        if (!isset($seen['key'])) {
            throw new HikariKitTsugoException('spec に key がありません', TsugoErrorCodes::MISSING_KEY);
        }
        $colsRe = '/^([1-9][0-9]{0,8}):([1-9][0-9]{0,8})$/D';
        $keys = [];
        foreach (explode(',', $seen['key']) as $x) {
            if (!preg_match($colsRe, $x, $m)) {
                throw new HikariKitTsugoException('key の列の組が不正です', TsugoErrorCodes::BAD_KEY);
            }
            $keys[] = [(int) $m[1], (int) $m[2]];
        }
        $cmps = [];
        if (isset($seen['cmp'])) {
            foreach (explode(',', $seen['cmp']) as $x) {
                $f = explode(':', $x);
                if (count($f) !== 4 || !in_array($f[2], self::KINDS, true)
                    || !preg_match('/^(0|[1-9][0-9]{0,17})$/D', $f[3])) {
                    throw new HikariKitTsugoException('cmp の項目が不正です', TsugoErrorCodes::BAD_CMP);
                }
                if (!preg_match($colsRe, $f[0] . ':' . $f[1], $m)) {
                    throw new HikariKitTsugoException('cmp の列の組が不正です', TsugoErrorCodes::BAD_CMP);
                }
                $tol = (int) $f[3];
                if (($f[2] === 'text' || $f[2] === 'number') && $tol !== 0) {
                    throw new HikariKitTsugoException('text・number の許容は 0', TsugoErrorCodes::BAD_CMP);
                }
                $cmps[] = [(int) $m[1], (int) $m[2], $f[2], $tol];
            }
        }
        $norm = 0;
        if (isset($seen['norm'])) {
            $v = $seen['norm'];
            if (!preg_match('/^(0|[1-9][0-9]{0,2})$/D', $v) || (int) $v > 255) {
                throw new HikariKitTsugoException('norm は 0〜255', TsugoErrorCodes::BAD_NORM);
            }
            $norm = (int) $v;
        }
        $match = $seen['match'] ?? 'order';
        if ($match !== 'order' && $match !== 'best') {
            throw new HikariKitTsugoException('match は order か best', TsugoErrorCodes::BAD_MATCH_MODE);
        }
        return ['keys' => $keys, 'cmps' => $cmps, 'norm' => $norm, 'best' => $match === 'best'];
    }

    /** 整数に読めればその値、読めなければ null。 */
    private static function readInt(string $s): ?int
    {
        return preg_match('/^-?[0-9]{1,18}$/D', $s) ? (int) $s : null;
    }

    private static function daysFromCivil(int $y, int $m, int $d): int
    {
        if ($m <= 2) {
            $y -= 1;
        }
        $era = intdiv($y, 400);
        $yoe = $y - $era * 400;
        $doy = intdiv(153 * ($m > 2 ? $m - 3 : $m + 9) + 2, 5) + $d - 1;
        $doe = $yoe * 365 + intdiv($yoe, 4) - intdiv($yoe, 100) + $doy;
        return $era * 146097 + $doe - 719468;
    }

    /** YYYY-MM-DD（暦として正しいもの。年は 0001〜9999）→ 通し日数。読めなければ null。 */
    private static function readDate(string $s): ?int
    {
        if (!preg_match('/^([0-9]{4})-([0-9]{2})-([0-9]{2})$/D', $s, $m)) {
            return null;
        }
        $y = (int) $m[1];
        $mo = (int) $m[2];
        $d = (int) $m[3];
        if ($y < 1 || $mo < 1 || $mo > 12) {
            return null;
        }
        $leap = ($y % 4 === 0 && $y % 100 !== 0) || $y % 400 === 0;
        $dim = [31, $leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
        if ($d < 1 || $d > $dim[$mo - 1]) {
            return null;
        }
        return self::daysFromCivil($y, $mo, $d);
    }

    /** @param string[] $row */
    private static function cell(array $row, int $c): string
    {
        return $c <= count($row) ? (string) $row[$c - 1] : '';
    }

    private static function nz(string $s, int $norm): string
    {
        return $norm !== 0 ? Nayose::normalizeText($s, $norm) : $s;
    }

    /**
     * @param string[] $row
     * @return string|null キー（空があれば null）
     */
    private static function keyOf(array $row, array $sp, int $side): ?string
    {
        $v = [];
        foreach ($sp['keys'] as $k) {
            $c = self::nz(self::cell($row, $k[$side]), $sp['norm']);
            if ($c === '') {
                return null;
            }
            $v[] = $c;
        }
        return serialize($v);
    }

    /**
     * 組 1 つの評価。
     *
     * @param string[] $lrow
     * @param string[] $rrow
     * @return array{status: string, cols: int[], cost: int, left: int, right: int}
     */
    private static function evaluate(array $lrow, array $rrow, array $sp, int $li, int $ri): array
    {
        $bad = [];
        $diff = [];
        $n = 0;
        foreach ($sp['cmps'] as $c) {
            $n++;
            $a = self::cell($lrow, $c[0]);
            $b = self::cell($rrow, $c[1]);
            if ($c[2] === 'text') {
                if (self::nz($a, $sp['norm']) !== self::nz($b, $sp['norm'])) {
                    $diff[] = $n;
                }
                continue;
            }
            if ($c[2] === 'date') {
                $x = self::readDate($a);
                $y = self::readDate($b);
            } else {
                $x = self::readInt($a);
                $y = self::readInt($b);
            }
            if ($x === null || $y === null) {
                $bad[] = $n;
            } elseif (abs($x - $y) > $c[3]) {
                $diff[] = $n;
            }
        }
        if ($bad) {
            return ['status' => 'BAD', 'cols' => $bad, 'cost' => count($bad) + count($diff), 'left' => $li, 'right' => $ri];
        }
        if ($diff) {
            return ['status' => 'DIFF', 'cols' => $diff, 'cost' => count($diff), 'left' => $li, 'right' => $ri];
        }
        return ['status' => 'MATCH', 'cols' => [], 'cost' => 0, 'left' => $li, 'right' => $ri];
    }

    /**
     * left・right（文字列の表）を spec に従って突き合わせる。
     *
     * @param string[][] $left
     * @param string[][] $right
     * @return MatchRow[]
     * @throws HikariKitTsugoException spec が不正、列の番号が表の幅を超えるとき
     */
    public static function reconcile(array $left, array $right, string $spec): array
    {
        $lookLeft = $left;
        $lookRight = $right;
        try {
            $sp = self::parseSpec($spec);
            $left = array_values($left);
            $right = array_values($right);
            foreach ([0 => $left, 1 => $right] as $side => $tbl) {
                if (!$tbl) {
                    continue;
                }
                $width = 0;
                foreach ($tbl as $r) {
                    $width = max($width, count($r));
                }
                foreach ($sp['keys'] as $k) {
                    if ($k[$side] > $width) {
                        throw new HikariKitTsugoException('列の番号が表の幅を超えています', TsugoErrorCodes::COLUMN_BEYOND_WIDTH);
                    }
                }
                foreach ($sp['cmps'] as $c) {
                    if ($c[$side] > $width) {
                        throw new HikariKitTsugoException('列の番号が表の幅を超えています', TsugoErrorCodes::COLUMN_BEYOND_WIDTH);
                    }
                }
            }
            $lkeys = [];
            $rkeys = [];
            $lby = [];
            $rby = [];
            foreach ($left as $i => $row) {
                $k = self::keyOf($row, $sp, 0);
                $lkeys[$i] = $k;
                if ($k !== null) {
                    $lby[$k][] = $i + 1;
                }
            }
            foreach ($right as $j => $row) {
                $k = self::keyOf($row, $sp, 1);
                $rkeys[$j] = $k;
                if ($k !== null) {
                    $rby[$k][] = $j + 1;
                }
            }
            $pairs = [];
            $usedRight = [];
            foreach ($lby as $key => $ls) {
                if (!isset($rby[$key])) {
                    continue;
                }
                $rs = $rby[$key];
                $chosen = [];
                if (!$sp['best']) {
                    $m = min(count($ls), count($rs));
                    for ($t = 0; $t < $m; $t++) {
                        $chosen[] = self::evaluate($left[$ls[$t] - 1], $right[$rs[$t] - 1], $sp, $ls[$t], $rs[$t]);
                    }
                } else {
                    $all = [];
                    foreach ($ls as $l) {
                        foreach ($rs as $r) {
                            $all[] = self::evaluate($left[$l - 1], $right[$r - 1], $sp, $l, $r);
                        }
                    }
                    usort($all, function ($a, $b) {
                        if ($a['cost'] !== $b['cost']) {
                            return $a['cost'] < $b['cost'] ? -1 : 1;
                        }
                        if ($a['left'] !== $b['left']) {
                            return $a['left'] < $b['left'] ? -1 : 1;
                        }
                        return $a['right'] <=> $b['right'];
                    });
                    $ul = [];
                    $ur = [];
                    foreach ($all as $ev) {
                        if (!isset($ul[$ev['left']]) && !isset($ur[$ev['right']])) {
                            $ul[$ev['left']] = true;
                            $ur[$ev['right']] = true;
                            $chosen[] = $ev;
                        }
                    }
                }
                foreach ($chosen as $ev) {
                    $pairs[$ev['left']] = $ev;
                    $usedRight[$ev['right']] = true;
                }
            }
            $out = [];
            for ($i = 1; $i <= count($left); $i++) {
                if ($lkeys[$i - 1] === null) {
                    $out[] = new MatchRow('BAD', $i, 0, '');
                } elseif (isset($pairs[$i])) {
                    $ev = $pairs[$i];
                    $out[] = new MatchRow($ev['status'], $i, $ev['right'], implode(',', $ev['cols']));
                } else {
                    $out[] = new MatchRow('LEFT', $i, 0, '');
                }
            }
            for ($j = 1; $j <= count($right); $j++) {
                if ($rkeys[$j - 1] === null) {
                    $out[] = new MatchRow('BAD', 0, $j, '');
                } elseif (!isset($usedRight[$j])) {
                    $out[] = new MatchRow('RIGHT', 0, $j, '');
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MATCH_RECONCILE, [$lookLeft, $lookRight, $spec]);
        }
    }

    /**
     * 結果を数えて「MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数」にする。
     *
     * @param MatchRow[] $result
     * @throws HikariKitTsugoException 知らない状態があるとき
     */
    public static function summary(array $result): string
    {
        try {
            $counts = array_fill(0, count(self::STATUSES), 0);
            foreach ($result as $r) {
                $i = array_search($r->getStatus(), self::STATUSES, true);
                if ($i === false) {
                    throw new HikariKitTsugoException('状態が不正です: ' . $r->getStatus(), TsugoErrorCodes::BAD_STATUS);
                }
                $counts[$i]++;
            }
            $parts = [];
            foreach (self::STATUSES as $i => $s) {
                $parts[] = $s . ' ' . $counts[$i];
            }
            return implode('|', $parts);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MATCH_SUMMARY, [$result]);
        }
    }
}
