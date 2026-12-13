<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesCalc\Tests;

use DateTimeImmutable;
use DateTimeInterface;
use MileageTechno\HikariKit\DatesCalc\HikariKitCalcException;
use PHPUnit\Framework\TestCase;

/**
 * 日付の拡充・旧暦（dates_calc・dates_text・dates_calendar・koyomi）の正解表（tests/vectors/*.tsv）を、関数ごとに引く補助。
 * 1 つの表に複数の関数が入っていて、見出しの fn 列で関数を選び、引数は a〜e の列を順に使い、答えは expected。
 */
final class DatesExtVectors
{
    /** 正解表の場所（環境変数 HIKARIKIT_VECTORS、無ければ php/ から見て ../tests/vectors） */
    public static function dir(): string
    {
        $env = getenv('HIKARIKIT_VECTORS');
        return ($env !== false && $env !== '') ? $env : __DIR__ . '/../../../tests/vectors';
    }

    /**
     * 正解表から、関数 $fn の行 [a, b, c, d, e, expected] を返す（見出しとコメントは除く）。
     *
     * @return string[][]
     */
    public static function fnRows(string $name, string $fn): array
    {
        $lines = file(self::dir() . '/' . $name, FILE_IGNORE_NEW_LINES);
        if ($lines === false) {
            throw new \RuntimeException('正解表が読めません: ' . $name);
        }
        $rows = [];
        $header = true;
        foreach ($lines as $line) {
            $line = rtrim($line, "\r");
            if ($line !== '' && $line[0] === '#') {
                continue;
            }
            if ($header) {
                $header = false;
                continue;
            }
            $c = explode("\t", $line);
            if ($c[0] === $fn) {
                $c = array_pad($c, 7, '');
                $rows[] = array_slice($c, 1, 6);
            }
        }
        return $rows;
    }

    /** 正解表の日付の引数。形は YYYY-MM-DD だが存在しない日（2100-02-29・0000-01-01）は INVALID の例外 */
    public static function dateArg(string $s): DateTimeImmutable
    {
        if (preg_match('/\A([0-9]{4})-([0-9]{2})-([0-9]{2})\z/', $s, $m) === 1
            && (int) $m[1] >= 1 && checkdate((int) $m[2], (int) $m[3], (int) $m[1])) {
            return new DateTimeImmutable($s . ' 00:00:00', new \DateTimeZone('UTC'));
        }
        throw new HikariKitCalcException(HikariKitCalcException::INVALID, '存在しない日付です: ' . $s);
    }

    private static function cellEscape(string $s): string
    {
        return str_replace(['\\', ';', '|', "\t", "\n"], ['\\\\', '\;', '\\|', '\\t', '\\n'], $s);
    }

    /**
     * 戻り値を、実行役の取り決めと同じ書き方の文字列にする
     * （null は !NULL・一覧は | でつなぐ・表は行を ; 列を | でつなぐ・日付は YYYY-MM-DD）。
     *
     * @param mixed $v
     */
    public static function wire($v): string
    {
        if ($v === null) {
            return '!NULL';
        }
        if (is_bool($v)) {
            return $v ? 'true' : 'false';
        }
        if ($v instanceof DateTimeInterface) {
            return $v->format('Y-m-d');
        }
        if (is_array($v)) {
            if (count($v) > 0 && is_array($v[0])) {
                $rows = [];
                foreach ($v as $row) {
                    $rows[] = implode('|', array_map(function ($c) {
                        return self::cellEscape((string) $c);
                    }, $row));
                }
                return implode(';', $rows);
            }
            return implode('|', array_map([self::class, 'wire'], $v));
        }
        return (string) $v;
    }

    /** f() の結果を wire() の書き方で返す。日付のエラーは !RANGE・!INVALID・!PARSE（場所つきは !INVALID@場所） */
    public static function outcome(callable $f): string
    {
        try {
            return self::wire($f());
        } catch (HikariKitCalcException $e) {
            $where = method_exists($e, 'getWhere') ? $e->getWhere() : null;
            return '!' . $e->getKind() . ($where !== null ? '@' . $where : '');
        }
    }

    /**
     * $fns（関数 id → 引数の文字列 a〜e を受ける関数）を、正解表 $tables の行で全件照合する。
     * どの関数にも 1 行以上あること、不一致が無いことを確かめる。照合した件数を返す。
     *
     * @param string[] $tables
     * @param array<string, callable> $fns
     */
    public static function check(TestCase $test, array $tables, array $fns): int
    {
        $count = 0;
        ksort($fns);
        foreach ($fns as $fid => $call) {
            $rows = [];
            foreach ($tables as $t) {
                $rows = array_merge($rows, self::fnRows($t, $fid));
            }
            $test->assertNotEmpty($rows, '正解表に行がありません: ' . $fid);
            $ng = [];
            foreach ($rows as $r) {
                $got = self::outcome(function () use ($call, $r) {
                    return $call($r[0], $r[1], $r[2], $r[3], $r[4]);
                });
                if ($got !== $r[5]) {
                    $ng[] = $fid . ' ' . json_encode(array_slice($r, 0, 5), JSON_UNESCAPED_UNICODE)
                        . "\n  期待=[" . $r[5] . "]\n  結果=[" . $got . ']';
                }
            }
            $test->assertSame([], array_slice($ng, 0, 10), $fid . ': ' . count($ng) . ' 件の不一致（' . count($rows) . ' 件中）');
            $count += count($rows);
        }
        return $count;
    }
}
