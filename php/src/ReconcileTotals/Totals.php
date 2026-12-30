<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\ReconcileTotals;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Migrate\Core;
use MileageTechno\HikariKit\ReconcileTotals\ErrorCodes as ReconcileTotalsErrorCodes;
use MileageTechno\HikariKit\Migrate\ErrorCodes as MigrateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\ReconcileTotals\ErrorCodes as LookCodes;

/**
 * 移行の照合: 列・行・表のハッシュ（SHA-256 ベース）、合計（小数も正確に）、コントロールトータル、前後の突き合わせ
 * （関数 id `reconcile_totals.total.*`。Python 版 reconcile_totals/totals.py の移植。仕様は 説明書_データ移行モジュール.md）。
 */
final class Totals
{
    const CT_KINDS = ['sum', 'hash', 'ordhash', 'nonblank', 'blank', 'distinct'];

    private function __construct()
    {
    }

    // ================================================================ ダイジェスト・ハッシュの部品
    /** @internal */
    private static function enc(string $c): string
    {
        return strlen($c) . ':' . $c;
    }

    /** 列のセル 1 つのダイジェスト（32 バイト）。 @internal */
    public static function cellDigest(string $c): string
    {
        return hash('sha256', 'C' . self::enc($c), true);
    }

    /**
     * 1 行のダイジェスト（32 バイト）。 @internal
     *
     * @param string[] $cells
     */
    public static function rowDigest(array $cells): string
    {
        $b = 'R' . count($cells) . ';';
        foreach ($cells as $c) {
            $b .= strlen($c) . ':' . $c;
        }
        return hash('sha256', $b, true);
    }

    /**
     * 順序によらないハッシュ: 各ダイジェストの先頭 16 バイト（ビッグエンディアン）を 128 ビットの整数として足し、
     * 2^128 で割った余りを 32 桁の 16 進にする。足し込む箱は 32 ビットずつ 4 つ。 @internal
     */
    private static function newSet(): array
    {
        return [0, 0, 0, 0];
    }

    /** @param array<int|float> $acc */
    private static function setAdd(array &$acc, string $digest): void
    {
        $w = unpack('N4', $digest);
        $acc[0] += $w[1];
        $acc[1] += $w[2];
        $acc[2] += $w[3];
        $acc[3] += $w[4];
    }

    /** @param int[] $acc */
    private static function setFinish(array $acc): string
    {
        $carry = 0;
        $out = [0, 0, 0, 0];
        for ($i = 3; $i >= 0; $i--) {
            $t = $acc[$i] + $carry;
            $out[$i] = $t & 0xFFFFFFFF;
            $carry = $t >> 32;
        }
        return sprintf('%08x%08x%08x%08x', $out[0], $out[1], $out[2], $out[3]);
    }


    // ================================================================ セルの整え
    private static function normCell(string $c, bool $trim, bool $num): string
    {
        if ($trim) {
            $c = Core::strip($c);
        }
        if ($num) {
            if (Core::strip($c) === '') {
                return '';
            }
            list($v, $s) = Core::readNumber($c, 2);
            return Core::fmtDec($v, $s);
        }
        return $c;
    }

    /**
     * @param array<int, array{0: int, 1: string[]}> $rows
     * @return \Generator<string>
     */
    private static function colNorm(array $rows, int $col, bool $trim, bool $num): \Generator
    {
        foreach ($rows as $ir) {
            try {
                yield self::normCell(Core::cell($ir[1], $col), $trim, $num);
            } catch (\Throwable $e) {
                if (Core::isCatch($e)) {
                    throw Core::at($e, (string) $ir[0]);
                }
                throw $e;
            }
        }
    }

    /** @return array{0: bool, 1: bool, 2: bool} */
    private static function colOpts(string $options): array
    {
        $o = Core::parseOpts($options, ['header', 'trim', 'num']);
        return [Core::optInt($o, 'header', 0, 1, 0) === 1, Core::optInt($o, 'trim', 0, 1, 0) === 1, Core::optInt($o, 'num', 0, 1, 0) === 1];
    }

    /**
     * @param string[] $allowed
     * @return array{0: bool, 1: bool, 2: int[], 3: int[]|null}
     */
    private static function rowOpts(string $options, array $allowed = ['header', 'trim', 'num', 'cols']): array
    {
        $o = Core::parseOpts($options, $allowed);
        $h = Core::optInt($o, 'header', 0, 1, 0) === 1;
        $t = Core::optInt($o, 'trim', 0, 1, 0) === 1;
        $num = Core::optCols($o, 'num', Core::MAX_COLS);
        $cols = Core::optCols($o, 'cols', Core::MAX_COLS);
        return [$h, $t, $num ?? [], $cols];
    }

    /**
     * 選んだ列（無ければ全列。幅は表の最大の幅）のセルを整える。num は選んだ列の何番目か。
     *
     * @param string[] $row
     * @param int[] $cs 列番号の並び
     * @param array<int, bool> $numSet
     * @return string[]
     */
    private static function rowCells(array $row, array $cs, bool $trim, array $numSet, int $ri): array
    {
        $out = [];
        $p = 0;
        foreach ($cs as $c) {
            $p++;
            try {
                $out[] = self::normCell(Core::cell($row, $c), $trim, isset($numSet[$p]));
            } catch (\Throwable $e) {
                if (Core::isCatch($e)) {
                    throw Core::at($e, $ri . ':' . $c);
                }
                throw $e;
            }
        }
        return $out;
    }

    /**
     * @param int[] $num
     * @return array<int, bool>
     */
    private static function numSet(array $num): array
    {
        $s = [];
        foreach ($num as $n) {
            $s[$n] = true;
        }
        return $s;
    }

    /**
     * @param int[]|null $cols
     * @return int[]
     */
    private static function colList(?array $cols, int $w): array
    {
        if ($cols !== null) {
            return $cols;
        }
        return $w > 0 ? range(1, $w) : [];
    }

    /**
     * 行のダイジェスト（生の 32 バイト）を行ごとに作る。
     *
     * @param array<int, string[]> $table
     * @param int[] $num
     * @param int[]|null $cols
     * @return \Generator<int, string>
     */
    private static function digests(array $table, bool $h, bool $t, array $num, ?array $cols): \Generator
    {
        $rows = Core::dataRows($table, $h);
        $cs = self::colList($cols, Core::width($table));
        $ns = self::numSet($num);
        foreach ($rows as $ir) {
            yield self::rowDigest(self::rowCells($ir[1], $cs, $t, $ns, $ir[0]));
        }
    }

    /**
     * 列の数を読む（合計用）。値は桁数ごとの和 [桁数 => 和] にたたむ。
     *
     * @param array<int, array{0: int, 1: string[]}> $rows
     * @return array<int, int|\MileageTechno\HikariKit\Bizcore\Big>
     */
    private static function readColSums(array $rows, int $col, int $blankMode): array
    {
        $acc = [];
        foreach ($rows as $ir) {
            $c = Core::cell($ir[1], $col);
            if (Core::strip($c) === '') {
                if ($blankMode === 1) {
                    throw Err::invalid((string) $ir[0], '不正な値です', ReconcileTotalsErrorCodes::BLANK_NUMBER);
                }
                continue;
            }
            try {
                list($v, $s) = Core::readNumber($c, 0);
            } catch (\Throwable $e) {
                if (Core::isCatch($e)) {
                    throw Core::at($e, (string) $ir[0]);
                }
                throw $e;
            }
            self::accAdd($acc, $v, $s);
        }
        return $acc;
    }

    /**
     * @param array<int, mixed> $acc
     * @param mixed $v
     */
    private static function accAdd(array &$acc, $v, int $s): void
    {
        $acc[$s] = isset($acc[$s]) ? \MileageTechno\HikariKit\Bizcore\N::add($acc[$s], $v) : $v;
    }

    /**
     * 桁数ごとの和から合計（[和, 桁数]）を出す（Core::sumScaled と同じ。check あり）。
     *
     * @param array<int, mixed> $acc
     * @return array{0: int|\MileageTechno\HikariKit\Bizcore\Big, 1: int}
     */
    private static function sumOf(array $acc, bool $check = true): array
    {
        $pairs = [];
        foreach ($acc as $s => $v) {
            $pairs[] = [$v, (int) $s];
        }
        return Core::sumScaled($pairs, $check);
    }

    // ================================================================ 公開の関数
    /** SHA-256 を 16 進で出す（UTF-8） */
    public static function sha256Hex(string $t): string
    {
        Core::surrogateFree($t);
        return hash('sha256', $t);
    }

    /** 列のハッシュ（行の順によらない） */
    public static function columnHash(array $table, int $col, string $options): string
    {
        try {
            Core::needCol($col);
            list($h, $t, $n) = self::colOpts($options);
            $acc = self::newSet();
            foreach (self::colNorm(Core::dataRows($table, $h), $col, $t, $n) as $v) {
                self::setAdd($acc, self::cellDigest($v));
            }
            return self::setFinish($acc);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TOTAL_COLUMN_HASH, [$table, $col, $options]);
        }
    }

    /** 列のハッシュ（行の順を含む） */
    public static function columnHashOrdered(array $table, int $col, string $options): string
    {
        try {
            Core::needCol($col);
            list($h, $t, $n) = self::colOpts($options);
            $ctx = hash_init('sha256');
            foreach (self::colNorm(Core::dataRows($table, $h), $col, $t, $n) as $v) {
                hash_update($ctx, self::cellDigest($v));
            }
            return bin2hex(substr(hash_final($ctx, true), 0, 16));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TOTAL_COLUMN_HASH_ORDERED, [$table, $col, $options]);
        }
    }

    /** 1 行のハッシュ */
    public static function rowHash(array $cells, string $options): string
    {
        try {
            $o = Core::parseOpts($options, ['trim', 'num']);
            $t = Core::optInt($o, 'trim', 0, 1, 0) === 1;
            $num = Core::optCols($o, 'num', Core::MAX_COLS) ?? [];
            if (count($cells) > Core::MAX_COLS) {
                throw Err::range('範囲の外です', ReconcileTotalsErrorCodes::ROW_TOO_WIDE);
            }
            $cs = self::colList(null, count($cells));
            return substr(bin2hex(self::rowDigest(self::rowCells($cells, $cs, $t, self::numSet($num), 1))), 0, 32);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TOTAL_ROW_HASH, [$cells, $options]);
        }
    }

    /** 表のハッシュ（行の順によらない） */
    public static function tableHash(array $table, string $options): string
    {
        try {
            list($h, $t, $num, $cols) = self::rowOpts($options);
            $acc = self::newSet();
            foreach (self::digests($table, $h, $t, $num, $cols) as $d) {
                self::setAdd($acc, $d);
            }
            return self::setFinish($acc);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TOTAL_TABLE_HASH, [$table, $options]);
        }
    }

    /** 表のハッシュ（行の順を含む） */
    public static function tableHashOrdered(array $table, string $options): string
    {
        try {
            list($h, $t, $num, $cols) = self::rowOpts($options);
            $ctx = hash_init('sha256');
            foreach (self::digests($table, $h, $t, $num, $cols) as $d) {
                hash_update($ctx, $d);
            }
            return bin2hex(substr(hash_final($ctx, true), 0, 16));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TOTAL_TABLE_HASH_ORDERED, [$table, $options]);
        }
    }

    /** 列の合計（小数も正確に） */
    public static function columnSum(array $table, int $col, string $options): string
    {
        try {
            Core::needCol($col);
            $o = Core::parseOpts($options, ['header', 'blank']);
            $h = Core::optInt($o, 'header', 0, 1, 0) === 1;
            $b = Core::optInt($o, 'blank', 0, 1, 0);
            list($t, $s) = self::sumOf(self::readColSums(Core::dataRows($table, $h), $col, $b));
            return Core::fmtDec($t, $s);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TOTAL_COLUMN_SUM, [$table, $col, $options]);
        }
    }

    /**
     * キーごとの件数と合計
     *
     * @return array<int, string[]>
     */
    public static function groupTotals(array $table, int $kcol, int $vcol, string $options): array
    {
        try {
            Core::needCol($kcol);
            Core::needCol($vcol);
            $o = Core::parseOpts($options, ['header', 'trim']);
            $h = Core::optInt($o, 'header', 0, 1, 0) === 1;
            $tr = Core::optInt($o, 'trim', 0, 1, 0) === 1;
            $rows = Core::dataRows($table, $h);
            $groups = [];   // 'k' . キー => [キー, 件数, [桁数 => 和]]
            $sc = 0;
            foreach ($rows as $ir) {
                $r = $ir[1];
                $k = Core::cell($r, $kcol);
                if ($tr) {
                    $k = Core::strip($k);
                }
                $gk = 'k' . $k;
                if (!isset($groups[$gk])) {
                    $groups[$gk] = [$k, 0, []];
                }
                $groups[$gk][1]++;
                $c = Core::cell($r, $vcol);
                if (Core::strip($c) !== '') {
                    try {
                        list($v, $s) = Core::readNumber($c, 0);
                    } catch (\Throwable $e) {
                        if (Core::isCatch($e)) {
                            throw Core::at($e, (string) $ir[0]);
                        }
                        throw $e;
                    }
                    self::accAdd($groups[$gk][2], $v, $s);
                    if ($s > $sc) {
                        $sc = $s;
                    }
                }
            }
            if ($sc > Core::MAX_SCALE_SUM) {
                throw Err::range('範囲の外です', MigrateErrorCodes::SCALE_TOO_LARGE);
            }
            ksort($groups, SORT_STRING);
            $out = [];
            foreach ($groups as $g) {
                $acc = $g[2];
                self::accAdd($acc, 0, $sc);
                list($tot) = self::sumOf($acc);
                $out[] = [$g[0], (string) $g[1], Core::fmtDec($tot, $sc)];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TOTAL_GROUP_TOTALS, [$table, $kcol, $vcol, $options]);
        }
    }

    /**
     * spec（cols=列:種類,…;table=hash|ordhash）を読む。
     *
     * @return array{0: array<int, array{0: int, 1: string}>, 1: ?string}
     */
    private static function parseCtSpec(string $spec): array
    {
        $o = Core::parseOpts($spec, ['cols', 'table']);
        $items = [];
        if (array_key_exists('cols', $o)) {
            $parts = explode(',', $o['cols']);
            if (count($parts) > Core::MAX_COLS) {
                throw Err::invalid('cols', '不正な値です', ReconcileTotalsErrorCodes::BAD_CONTROL_SPEC);
            }
            foreach ($parts as $p) {
                $i = strpos($p, ':');
                $c = $i === false ? $p : substr($p, 0, $i);
                $k = $i === false ? '' : substr($p, $i + 1);
                if (!Core::isDig($c) || strlen($c) > 4 || $c[0] === '0' || (int) $c > Core::MAX_COLS
                    || !in_array($k, self::CT_KINDS, true)) {
                    throw Err::invalid('cols', '不正な値です', ReconcileTotalsErrorCodes::BAD_CONTROL_SPEC);
                }
                $items[] = [(int) $c, $k];
            }
        }
        $tk = array_key_exists('table', $o) ? $o['table'] : null;
        if ($tk !== null && $tk !== 'hash' && $tk !== 'ordhash') {
            throw Err::invalid('table', '不正な値です', ReconcileTotalsErrorCodes::BAD_CONTROL_SPEC);
        }
        return [$items, $tk];
    }

    /**
     * コントロールトータル（件数・合計・ハッシュ）を出す
     *
     * @return array<int, string[]>
     */
    public static function controlTotals(array $table, string $spec, string $options): array
    {
        try {
            list($items, $tk) = self::parseCtSpec($spec);
            list($h, $t, $num) = self::rowOpts($options, ['header', 'trim', 'num']);
            $rows = Core::dataRows($table, $h);
            $out = [['0', 'rows', (string) count($rows)]];
            $numSet = self::numSet($num);
            foreach ($items as $it) {
                $col = $it[0];
                $k = $it[1];
                if ($k === 'sum') {
                    list($ts, $sc) = self::sumOf(self::readColSums($rows, $col, 0));
                    $out[] = [(string) $col, $k, Core::fmtDec($ts, $sc)];
                    continue;
                }
                $gen = self::colNorm($rows, $col, $t, isset($numSet[$col]));
                if ($k === 'hash') {
                    $acc = self::newSet();
                    foreach ($gen as $v) {
                        self::setAdd($acc, self::cellDigest($v));
                    }
                    $out[] = [(string) $col, $k, self::setFinish($acc)];
                } elseif ($k === 'ordhash') {
                    $ctx = hash_init('sha256');
                    foreach ($gen as $v) {
                        hash_update($ctx, self::cellDigest($v));
                    }
                    $out[] = [(string) $col, $k, bin2hex(substr(hash_final($ctx, true), 0, 16))];
                } elseif ($k === 'nonblank' || $k === 'blank') {
                    $nb = 0;
                    $bl = 0;
                    foreach ($gen as $v) {
                        if (Core::strip($v) !== '') {
                            $nb++;
                        } else {
                            $bl++;
                        }
                    }
                    $out[] = [(string) $col, $k, (string) ($k === 'nonblank' ? $nb : $bl)];
                } else {
                    $seen = [];
                    foreach ($gen as $v) {
                        if (Core::strip($v) !== '') {
                            $seen['k' . $v] = true;
                        }
                    }
                    $out[] = [(string) $col, $k, (string) count($seen)];
                }
            }
            if ($tk !== null && $tk !== '') {
                if ($tk === 'hash') {
                    $acc = self::newSet();
                    foreach (self::digests($table, $h, $t, $num, null) as $d) {
                        self::setAdd($acc, $d);
                    }
                    $val = self::setFinish($acc);
                } else {
                    $ctx = hash_init('sha256');
                    foreach (self::digests($table, $h, $t, $num, null) as $d) {
                        hash_update($ctx, $d);
                    }
                    $val = bin2hex(substr(hash_final($ctx, true), 0, 16));
                }
                $out[] = ['0', 'table' . $tk, $val];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TOTAL_CONTROL_TOTALS, [$table, $spec, $options]);
        }
    }

    /** 数字だけの文字列を整数として正規化（先頭の 0 を落とす。空なら 0） */
    private static function normDigits(string $s): string
    {
        $d = ltrim($s, '0');
        return $d === '' ? '0' : $d;
    }

    /** 数字列（正規化済み）の大小 */
    private static function cmpDigits(string $a, string $b): int
    {
        $la = strlen($a);
        $lb = strlen($b);
        if ($la !== $lb) {
            return $la <=> $lb;
        }
        return strcmp($a, $b) <=> 0;
    }

    /**
     * 移行の前後のコントロールトータルを突き合わせる
     *
     * @param array<int, string[]> $a
     * @param array<int, string[]> $b
     * @return array<int, string[]>
     */
    public static function compareTotals(array $a, array $b): array
    {
        try {
            foreach ([$a, $b] as $t) {
                foreach ($t as $r) {
                    if (count($r) !== 3) {
                        throw Err::shape();          // 表の列の数が決まった形（列|種類|値）と違う（boundary-rules §2.1）
                    }
                }
            }
            foreach ([$a, $b] as $t) {
                foreach ($t as $r) {
                    if (!Core::isDig($r[0])) {
                        throw Err::invalid(null, '不正な値です', ReconcileTotalsErrorCodes::BAD_TOTAL_COLUMN);
                    }
                }
            }
            $da = [];
            $db = [];
            $keys = [];   // キー文字列 => [数, 種類]
            foreach ($a as $r) {
                $n = self::normDigits($r[0]);
                $ks = $n . ':' . $r[1];
                $da[$ks] = $r[2];
                $keys[$ks] = [$n, $r[1]];
            }
            foreach ($b as $r) {
                $n = self::normDigits($r[0]);
                $ks = $n . ':' . $r[1];
                $db[$ks] = $r[2];
                $keys[$ks] = [$n, $r[1]];
            }
            $list = array_values($keys);
            usort($list, function ($x, $y) {
                $c = self::cmpDigits($x[0], $y[0]);
                return $c !== 0 ? $c : (strcmp($x[1], $y[1]) <=> 0);
            });
            $out = [];
            foreach ($list as $k) {
                $ks = $k[0] . ':' . $k[1];
                $ina = array_key_exists($ks, $da);
                $inb = array_key_exists($ks, $db);
                if ($ina && $inb) {
                    $x = $da[$ks];
                    $y = $db[$ks];
                    $same = $x === $y;
                    if (!$same && $k[1] === 'sum') {
                        try {
                            $same = Core::decCmp(Core::readNumber($x), Core::readNumber($y)) === 0;
                        } catch (\Throwable $e) {
                            if (!Core::isCatch($e)) {
                                throw $e;
                            }
                            $same = false;
                        }
                    }
                    $out[] = [$k[0], $k[1], $x, $y, $same ? 'OK' : 'NG'];
                } elseif ($ina) {
                    $out[] = [$k[0], $k[1], $da[$ks], '', '前のみ'];
                } else {
                    $out[] = [$k[0], $k[1], '', $db[$ks], '後のみ'];
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TOTAL_COMPARE_TOTALS, [$a, $b]);
        }
    }

    /**
     * 移行の前後で、相手のない行を特定する
     *
     * @return array<int, string[]>
     */
    public static function unmatchedRows(array $before, array $after, string $options): array
    {
        try {
            $o = Core::parseOpts($options, ['header', 'trim', 'num', 'cols', 'cols_b']);
            $h = Core::optInt($o, 'header', 0, 1, 0) === 1;
            $t = Core::optInt($o, 'trim', 0, 1, 0) === 1;
            $num = Core::optCols($o, 'num', Core::MAX_COLS) ?? [];
            $ca = Core::optCols($o, 'cols', Core::MAX_COLS);
            $cb = Core::optCols($o, 'cols_b', Core::MAX_COLS) ?? $ca;
            $ns = self::numSet($num);

            $digs = function (array $table, ?array $cols) use ($h, $t, $ns) {
                $cs = self::colList($cols, Core::width($table));
                $out = [];
                foreach (Core::dataRows($table, $h) as $ir) {
                    $out[] = [$ir[0], substr(bin2hex(self::rowDigest(self::rowCells($ir[1], $cs, $t, $ns, $ir[0]))), 0, 32)];
                }
                return $out;
            };
            $da = $digs($before, $ca);
            $db = $digs($after, $cb);
            // ハッシュを並べ替えて、同じものどうしを順に組にする（同じ値が複数あるときは行の若い順）
            $cmp = function ($x, $y) {
                $c = strcmp($x[1], $y[1]);
                return $c !== 0 ? $c : ($x[0] <=> $y[0]);
            };
            usort($da, $cmp);
            usort($db, $cmp);
            $i = 0;
            $j = 0;
            $na = count($da);
            $nb = count($db);
            $ua = [];
            $ub = [];
            while ($i < $na && $j < $nb) {
                $c = strcmp($da[$i][1], $db[$j][1]);
                if ($c === 0) {
                    $i++;
                    $j++;
                } elseif ($c < 0) {
                    $ua[] = $da[$i];
                    $i++;
                } else {
                    $ub[] = $db[$j];
                    $j++;
                }
            }
            for (; $i < $na; $i++) {
                $ua[] = $da[$i];
            }
            for (; $j < $nb; $j++) {
                $ub[] = $db[$j];
            }
            $byRow = function ($x, $y) {
                return $x[0] <=> $y[0];
            };
            usort($ua, $byRow);
            usort($ub, $byRow);
            $out = [];
            foreach ($ua as $r) {
                $out[] = ['前', (string) $r[0], $r[1]];
            }
            foreach ($ub as $r) {
                $out[] = ['後', (string) $r[0], $r[1]];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TOTAL_UNMATCHED_ROWS, [$before, $after, $options]);
        }
    }

    /**
     * 行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る）
     *
     * @return array<int, string[]>
     */
    public static function blockHashes(array $table, int $size, string $options): array
    {
        try {
            if ($size < 1) {
                throw Err::invalid(null, '不正な値です', ReconcileTotalsErrorCodes::BAD_BLOCK_SIZE);
            }
            if ($size > Core::MAX_LEN * 10) {
                throw Err::range('範囲の外です', ReconcileTotalsErrorCodes::BLOCK_SIZE_TOO_LARGE);
            }
            list($h, $t, $num, $cols) = self::rowOpts($options);
            $rows = Core::dataRows($table, $h);
            $cs = self::colList($cols, Core::width($table));
            $ns = self::numSet($num);
            $out = [];
            $n = count($rows);
            for ($s = 0; $s < $n; $s += $size) {
                $end = min($s + $size, $n);
                $ctx = hash_init('sha256');
                for ($q = $s; $q < $end; $q++) {
                    $ir = $rows[$q];
                    hash_update($ctx, self::rowDigest(self::rowCells($ir[1], $cs, $t, $ns, $ir[0])));
                }
                $out[] = [(string) $rows[$s][0], (string) $rows[$end - 1][0], bin2hex(substr(hash_final($ctx, true), 0, 16))];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TOTAL_BLOCK_HASHES, [$table, $size, $options]);
        }
    }
}
