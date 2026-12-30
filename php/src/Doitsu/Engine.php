<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Doitsu;

use MileageTechno\HikariKit\Nayose\Nayose;
use MileageTechno\HikariKit\Doitsu\ErrorCodes as DoitsuErrorCodes;

/**
 * 同一判定の共通部分（spec の読み取り・項目の比べ方・比べる組の選び方）。仕様は 説明書_同一判定モジュール.md。
 * 浮動小数点は使わない。利用者は Score・Cluster を使う。
 *
 * @internal
 */
final class Engine
{
    private const KINDS = ['exact', 'company', 'person', 'kana', 'address', 'phone', 'postal', 'similar'];
    private const COL = '[1-9][0-9]{0,8}';
    private const MAX_FIELDS = 100;
    private const MAX_BLOCKS = 10;
    private const MAX_WEIGHT = 1000;
    private const MAX_BLOCK_LEN = 20;
    private const MAX_PAIRS_LIMIT = 10000000;

    private function __construct()
    {
    }

    private static function bad(string $msg, string $errorCode): HikariKitDoitsuException
    {
        return new HikariKitDoitsuException($msg, $errorCode);
    }

    /**
     * @param string[] $allowed
     * @return array{fields: array<int, array{0:int,1:string,2:int}>, threshold: int, block: array<int, array{0:int,1:string,2:int}>, max_pairs: int}
     */
    public static function parseSpec(string $spec, array $allowed): array
    {
        $seen = [];
        foreach (explode(';', $spec) as $part) {
            $i = strpos($part, '=');
            if ($i === false) {
                throw self::bad('spec は 名前=値 を ; でつなぐ', DoitsuErrorCodes::SPEC_SYNTAX);
            }
            $name = substr($part, 0, $i);
            if (!in_array($name, $allowed, true) || array_key_exists($name, $seen)) {
                throw self::bad('spec の名前が不正です: ' . $name, DoitsuErrorCodes::BAD_SPEC_NAME);
            }
            $seen[$name] = substr($part, $i + 1);
        }
        if (!isset($seen['fields'])) {
            throw self::bad('spec に fields がありません', DoitsuErrorCodes::MISSING_FIELDS);
        }
        $fields = [];
        foreach (explode(',', $seen['fields']) as $x) {
            if (!preg_match('/\A(' . self::COL . '):([a-z]+):([1-9][0-9]{0,3})\z/', $x, $m)
                || !in_array($m[2], self::KINDS, true) || (int) $m[3] > self::MAX_WEIGHT) {
                throw self::bad('fields は 列:種類:重み を , でつなぐ', DoitsuErrorCodes::BAD_FIELDS);
            }
            $fields[] = [(int) $m[1], $m[2], (int) $m[3]];
        }
        if (count($fields) > self::MAX_FIELDS) {
            throw self::bad('fields が多すぎます', DoitsuErrorCodes::TOO_MANY_FIELDS);
        }
        $threshold = 80;
        $block = [];
        $maxPairs = 1000000;
        if (isset($seen['threshold'])) {
            $v = $seen['threshold'];
            if (!preg_match('/\A[1-9][0-9]{0,2}\z/', $v) || (int) $v > 100) {
                throw self::bad('threshold は 1〜100', DoitsuErrorCodes::BAD_THRESHOLD);
            }
            $threshold = (int) $v;
        }
        if (isset($seen['block'])) {
            foreach (explode(',', $seen['block']) as $x) {
                if (!preg_match('/\A(' . self::COL . '):([a-z]+):([1-9][0-9]?)\z/', $x, $m)
                    || !in_array($m[2], self::KINDS, true) || (int) $m[3] > self::MAX_BLOCK_LEN) {
                    throw self::bad('block は 列:種類:長さ を , でつなぐ', DoitsuErrorCodes::BAD_BLOCK);
                }
                $block[] = [(int) $m[1], $m[2], (int) $m[3]];
            }
            if (count($block) > self::MAX_BLOCKS) {
                throw self::bad('block が多すぎます', DoitsuErrorCodes::TOO_MANY_BLOCKS);
            }
        }
        if (isset($seen['max_pairs'])) {
            $v = $seen['max_pairs'];
            if (!preg_match('/\A[1-9][0-9]{0,7}\z/', $v) || (int) $v > self::MAX_PAIRS_LIMIT) {
                throw self::bad('max_pairs は 1〜10000000', DoitsuErrorCodes::BAD_MAX_PAIRS);
            }
            $maxPairs = (int) $v;
        }
        return ['fields' => $fields, 'threshold' => $threshold, 'block' => $block, 'max_pairs' => $maxPairs];
    }

    /** @return string[] コードポイントごとの UTF-8 文字 */
    private static function chars(string $s): array
    {
        if ($s === '') {
            return [];
        }
        $r = preg_split('//u', $s, -1, PREG_SPLIT_NO_EMPTY);
        return $r === false ? str_split($s) : $r;
    }

    private static function digits(string $s): string
    {
        $out = '';
        foreach (self::chars($s) as $c) {
            if (strlen($c) === 1) {
                if ($c >= '0' && $c <= '9') {
                    $out .= $c;
                }
            } elseif (strlen($c) === 3) {
                $cp = ((ord($c[0]) & 0x0F) << 12) | ((ord($c[1]) & 0x3F) << 6) | (ord($c[2]) & 0x3F);
                if ($cp >= 0xFF10 && $cp <= 0xFF19) {
                    $out .= chr($cp - 0xFEE0);
                }
            }
        }
        return $out;
    }

    private static function normalize(string $kind, string $v): string
    {
        switch ($kind) {
            case 'exact':
                return $v;
            case 'company':
                return Nayose::normalizeCompany($v, Nayose::STANDARD, Nayose::CORP_REMOVE);
            case 'person':
                return Nayose::normalizePerson($v, Nayose::STANDARD);
            case 'kana':
                return Nayose::normalizeKana($v, Nayose::LOOSE);
            case 'address':
                return Nayose::normalizeAddress($v, Nayose::STANDARD);
            case 'similar':
                return Nayose::normalizeText($v, Nayose::STANDARD);
            case 'phone':
                $d = self::digits($v);
                $t = preg_replace('/\A[ \x{3000}]+/u', '', $v);
                if (is_string($t) && (strncmp($t, '+', 1) === 0 || strncmp($t, '＋', 3) === 0) && strncmp($d, '81', 2) === 0) {
                    $d = '0' . substr($d, 2);
                }
                return $d;
            default:
                $d = self::digits($v);
                return strlen($d) === 7 ? $d : '';
        }
    }

    /**
     * レーベンシュタイン距離（コードポイント単位）。
     *
     * @param string[] $a
     * @param string[] $b
     */
    private static function lev(array $a, array $b): int
    {
        if (count($a) < count($b)) {
            $t = $a;
            $a = $b;
            $b = $t;
        }
        $m = count($b);
        $prev = range(0, $m);
        $na = count($a);
        for ($i = 1; $i <= $na; $i++) {
            $cur = [$i];
            $ca = $a[$i - 1];
            for ($j = 1; $j <= $m; $j++) {
                $cost = $ca === $b[$j - 1] ? 0 : 1;
                $cur[$j] = min($prev[$j] + 1, $cur[$j - 1] + 1, $prev[$j - 1] + $cost);
            }
            $prev = $cur;
        }
        return $prev[$m];
    }

    private static function similar(string $a, string $b): int
    {
        $x = self::chars($a);
        $y = self::chars($b);
        $n = max(count($x), count($y));
        return intdiv(100 * ($n - self::lev($x, $y)), $n);
    }

    /** @return array{0:string,1:string} */
    private static function splitDigit(string $s): array
    {
        if (preg_match('/[0-9]/', $s, $m, PREG_OFFSET_CAPTURE)) {
            $i = $m[0][1];
            return [substr($s, 0, $i), substr($s, $i)];
        }
        return [$s, ''];
    }

    private static function points(string $kind, string $a, string $b): int
    {
        switch ($kind) {
            case 'exact':
                return $a === $b ? 100 : 0;
            case 'phone':
                if ($a === $b) {
                    return 100;
                }
                return strlen($a) >= 4 && strlen($b) >= 4 && substr($a, -4) === substr($b, -4) ? 30 : 0;
            case 'postal':
                if ($a === $b) {
                    return 100;
                }
                return substr($a, 0, 3) === substr($b, 0, 3) ? 30 : 0;
            case 'address':
                if ($a === $b) {
                    return 100;
                }
                [$pa, $ta] = self::splitDigit($a);
                [$pb, $tb] = self::splitDigit($b);
                if (($ta === '' && $tb === '') || $ta === $tb) {
                    return self::similar($a, $b);
                }
                return $pa === $pb ? 50 : 0;
            default:
                return self::similar($a, $b);
        }
    }

    /** @param string[] $row */
    public static function cell(array $row, int $col): string
    {
        return $col <= count($row) ? (string) $row[$col - 1] : '';
    }

    /**
     * @param string[] $row
     * @param array<int, array{0:int,1:string,2:int}> $fields
     * @return string[]
     */
    public static function normRow(array $row, array $fields): array
    {
        $out = [];
        foreach ($fields as $f) {
            $out[] = self::normalize($f[1], self::cell($row, $f[0]));
        }
        return $out;
    }

    /**
     * 点数と項目ごとの点（null は比べなかった項目）。
     *
     * @param string[] $na
     * @param string[] $nb
     * @param array<int, array{0:int,1:string,2:int}> $fields
     * @return array{0:int, 1:array<int, ?int>}
     */
    public static function score(array $na, array $nb, array $fields): array
    {
        $total = 0;
        $wsum = 0;
        $per = [];
        foreach ($fields as $i => $f) {
            $x = $na[$i];
            $y = $nb[$i];
            if ($x === '' || $y === '') {
                $per[] = null;
                continue;
            }
            $p = self::points($f[1], $x, $y);
            $per[] = $p;
            $total += $p * $f[2];
            $wsum += $f[2];
        }
        return [$wsum > 0 ? intdiv($total, $wsum) : 0, $per];
    }

    /**
     * @param array<int, array{0:int,1:string,2:int}> $fields
     * @param array<int, ?int> $per
     */
    public static function fmtPer(array $fields, array $per): string
    {
        $out = [];
        foreach ($fields as $i => $f) {
            $out[] = $f[0] . ':' . ($per[$i] === null ? '-' : (string) $per[$i]);
        }
        return implode(',', $out);
    }

    private static function blockKey(string $kind, string $v, int $n): ?string
    {
        $nv = self::normalize($kind, $v);
        if ($nv === '') {
            return null;
        }
        if ($kind === 'phone') {
            return strlen($nv) > $n ? substr($nv, -$n) : $nv;
        }
        $cs = self::chars($nv);
        return count($cs) > $n ? implode('', array_slice($cs, 0, $n)) : $nv;
    }

    /**
     * @param array<int, string[]> $rows
     * @param array<string, mixed> $sp
     * @return array<int, array{0:int,1:int}>
     */
    private static function candidates(array $rows, array $sp): array
    {
        $n = count($rows);
        $limit = $sp['max_pairs'];
        if (count($sp['block']) === 0) {
            if (intdiv($n * ($n - 1), 2) > $limit) {
                throw self::bad('比べる組の数が max_pairs を超えています', DoitsuErrorCodes::TOO_MANY_PAIRS);
            }
            $out = [];
            for ($i = 0; $i < $n; $i++) {
                for ($j = $i + 1; $j < $n; $j++) {
                    $out[] = [$i, $j];
                }
            }
            return $out;
        }
        $seen = [];
        foreach ($sp['block'] as $b) {
            $buckets = [];
            foreach ($rows as $i => $r) {
                $k = self::blockKey($b[1], self::cell($r, $b[0]), $b[2]);
                if ($k !== null) {
                    $buckets['k' . $k][] = $i;
                }
            }
            foreach ($buckets as $idx) {
                $c = count($idx);
                for ($x = 0; $x < $c; $x++) {
                    for ($y = $x + 1; $y < $c; $y++) {
                        $seen[$idx[$x] * $n + $idx[$y]] = true;
                        if (count($seen) > $limit) {
                            throw self::bad('比べる組の数が max_pairs を超えています', DoitsuErrorCodes::TOO_MANY_PAIRS);
                        }
                    }
                }
            }
        }
        ksort($seen);
        $out = [];
        foreach (array_keys($seen) as $k) {
            $out[] = [intdiv($k, $n), $k % $n];
        }
        return $out;
    }

    /**
     * @param array<int, string[]> $rows
     * @return array{0: array<string, mixed>, 1: array<int, string[]>, 2: array<int, array{0:int,1:int,2:int,3:array<int, ?int>}>}
     */
    public static function prepare(array $rows, string $spec): array
    {
        $sp = self::parseSpec($spec, ['fields', 'threshold', 'block', 'max_pairs']);
        $rows = array_values($rows);
        if (count($rows) > 0) {
            $w = 0;
            foreach ($rows as $r) {
                $w = max($w, count($r));
            }
            foreach (array_merge($sp['fields'], $sp['block']) as $f) {
                if ($f[0] > $w) {
                    throw self::bad('列の番号が表の幅を超えています', DoitsuErrorCodes::COLUMN_BEYOND_WIDTH);
                }
            }
        }
        $norms = [];
        foreach ($rows as $r) {
            $norms[] = self::normRow($r, $sp['fields']);
        }
        $edges = [];
        foreach (self::candidates($rows, $sp) as $p) {
            [$s, $per] = self::score($norms[$p[0]], $norms[$p[1]], $sp['fields']);
            if ($s >= $sp['threshold']) {
                $edges[] = [$p[0], $p[1], $s, $per];
            }
        }
        return [$sp, $norms, $edges];
    }
}
