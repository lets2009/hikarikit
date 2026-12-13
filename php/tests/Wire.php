<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates\Tests;

use HikariKitRunner\ProtocolError;
use HikariKitRunner\RunnerError;
use HikariKitRunner\Values;
use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\DatesCalendar\HikariKitCalendarException;
use MileageTechno\HikariKit\Dates\HikariKitDateException;
use PHPUnit\Framework\TestCase;

require_once __DIR__ . '/../runner/Values.php';

/**
 * 拡充の新しいモジュール（docs/porting-guide-4.md）の正解表を、関数ごとに全件照合する補助。
 * 見出しは fn・a〜h（引数の数だけ）・expected。値は実行役の書き方のまま。
 * 引数は実行役と同じ読み方（runner/Values.php）で読み、関数は実行役の表（runner/modules/<モジュール>.php）をそのまま呼ぶ。
 * 手本は python/tests/vectors.py の wire_arg・wire_value・check_wire。
 */
final class Wire
{
    /** 正解表の場所 */
    public static function dir(): string
    {
        $env = getenv('HIKARIKIT_VECTORS');
        return ($env !== false && $env !== '') ? $env : __DIR__ . '/../../tests/vectors';
    }

    /**
     * 実行役の関数の表（runner/modules/<モジュール>.php）。id => [引数の型（空白区切り）, 戻り値の型, 関数]
     *
     * @return array<string, array{0: string, 1: string, 2: callable}>
     */
    public static function functions(string $module): array
    {
        /** @var array $t */
        $t = require __DIR__ . '/../runner/modules/' . $module . '.php';
        return $t;
    }

    /**
     * 正解表の行 {fn, args（a〜h の列。空の列も含む）, expected} を 1 行ずつ返す（表を丸ごとメモリに載せない）。
     *
     * @return \Generator<int, array{fn: string, args: string[], expected: string}>
     */
    public static function rows(string $name): \Generator
    {
        $header = null;
        foreach (self::rawLines($name) as $line) {
            $cols = explode("\t", $line);
            if ($header === null) {
                $header = $cols;
                continue;
            }
            yield self::row($header, $cols);
        }
    }

    /**
     * 見出し行・データ行を順に返す（コメントと、見出しの前の空行は飛ばす）。
     *
     * @return \Generator<int, string>
     */
    private static function rawLines(string $name): \Generator
    {
        $path = self::dir() . '/' . $name;
        $fh = fopen($path, 'rb');
        if ($fh === false) {
            throw new \RuntimeException('正解表が読めません: ' . $name);
        }
        try {
            $header = true;
            while (($line = fgets($fh)) !== false) {
                $line = rtrim($line, "\r\n");
                if ($line !== '' && $line[0] === '#') {
                    continue;
                }
                if ($line === '' && $header) {
                    continue;
                }
                $header = false;
                yield $line;
            }
        } finally {
            fclose($fh);
        }
    }

    /**
     * @param string[] $header
     * @param string[] $cols
     * @return array{fn: string, args: string[], expected: string}
     */
    private static function row(array $header, array $cols): array
    {
        $d = [];
        foreach ($header as $i => $h) {
            $d[$h] = $cols[$i] ?? '';
        }
        $args = [];
        foreach (['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'] as $c) {
            if (array_key_exists($c, $d)) {
                $args[] = $d[$c];
            }
        }
        return ['fn' => $d['fn'], 'args' => $args, 'expected' => $d['expected']];
    }

    /** 例外を実行役の書き方のエラーにする（想定外の例外は投げ直す） */
    public static function errorCode(\Throwable $e): string
    {
        if ($e instanceof ProtocolError) {
            return '!PROTOCOL';
        }
        if ($e instanceof RunnerError) {
            return $e->code2;
        }
        if ($e instanceof HikariKitError) {
            return $e->code();
        }
        if ($e instanceof HikariKitCalendarException) {
            $where = $e->getWhere();
            return '!' . $e->getKind() . ($where !== null ? '@' . $where : '');
        }
        if ($e instanceof HikariKitDateException) {
            return '!' . $e->getKind();
        }
        throw $e;
    }

    /**
     * 引数の文字列 $args を型 $types（空白区切り）で読み、$fn を呼んで、実行役の書き方の答え（エラーは !RANGE・!INVALID@場所 など）を返す。
     *
     * @param string[] $args
     */
    public static function outcome(string $types, string $ret, callable $fn, array $args): string
    {
        $ts = preg_split('/\s+/', trim($types), -1, PREG_SPLIT_NO_EMPTY);
        try {
            $vals = [];
            $longMin = false;
            foreach ($ts as $i => $t) {
                $optional = substr($t, -1) === '?';
                $t = $optional ? substr($t, 0, -1) : $t;
                $raw = $args[$i] ?? '';
                if ($optional && $raw === Values::NULL) {
                    $vals[] = null;
                    continue;
                }
                $v = Values::parse($t, $raw);
                if ($t === 'long' && $v === PHP_INT_MIN) {
                    $longMin = true;
                }
                $vals[] = $v;
            }
            if ($longMin) {
                throw new RunnerError('!INVALID', '64 ビットの最小値は受けません');
            }
            return Values::format($ret, $fn(...$vals));
        } catch (\Throwable $e) {
            return self::errorCode($e);
        }
    }

    /**
     * $fns（関数 id → [引数の型, 戻り値の型, 関数]。実行役の表と同じ形）を、正解表 $tables の行で全件照合する。
     * どの関数にも $minimum 行以上あること、正解表に $fns に無い関数の行が無いこと、不一致が無いことを確かめる。照合した行の数を返す。
     *
     * @param string[] $tables
     * @param array<string, array{0: string, 1: string, 2: callable}> $fns
     */
    public static function check(TestCase $test, array $tables, array $fns, int $minimum = 1): int
    {
        // 行は関数ごとに「表の番号 TAB 元の行」の文字列で持ち、照合のときに読む（配列で持つとメモリを食う）
        $byFn = [];
        $headers = [];
        foreach ($tables as $ti => $name) {
            foreach (self::rawLines($name) as $line) {
                if (!isset($headers[$ti])) {
                    $headers[$ti] = explode("\t", $line);
                    continue;
                }
                $cols = explode("\t", $line);
                $fnIdx = array_search('fn', $headers[$ti], true);
                $byFn[$cols[$fnIdx] ?? ''][] = $ti . "\t" . $line;
            }
        }
        $extra = array_values(array_diff(array_keys($byFn), array_keys($fns)));
        sort($extra);
        $test->assertSame([], $extra, '正解表にあるのに照合していない関数');
        $ids = array_keys($fns);
        sort($ids);
        $count = 0;
        foreach ($ids as $id) {
            [$types, $ret, $fn] = $fns[$id];
            $rs = $byFn[$id] ?? [];
            $test->assertTrue(count($rs) >= $minimum, '正解表に行がありません: ' . $id);
            $ng = [];
            foreach ($rs as $packed) {
                $p = strpos($packed, "\t");
                $r = self::row($headers[(int) substr($packed, 0, $p)], explode("\t", substr($packed, $p + 1)));
                $got = self::outcome($types, $ret, $fn, $r['args']);
                if ($got !== $r['expected']) {
                    $ng[] = $id . ' ' . json_encode($r['args'], JSON_UNESCAPED_UNICODE)
                        . "\n  期待=[" . $r['expected'] . "]\n  結果=[" . $got . ']';
                }
            }
            $test->assertSame([], array_slice($ng, 0, 10), $id . ': ' . count($ng) . ' 件の不一致（' . count($rs) . ' 件中）');
            $count += count($rs);
        }
        return $count;
    }
}
