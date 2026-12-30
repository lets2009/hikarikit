<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Delta;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Migrate\Core;
use MileageTechno\HikariKit\Delta\ErrorCodes as DeltaErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Delta\ErrorCodes as LookCodes;

/**
 * 前後の 2 つの表をキーで突き合わせた差分（追加・削除・変更した列・件数）の抽出（仕様は 説明書_データ移行モジュール.md）。
 * Python 版 delta/diff.py の移植（関数 id delta.diff.*）。
 */
final class Diff
{
    private function __construct()
    {
    }

    /**
     * @return array{0: int[], 1: ?int[], 2: int, 3: int, 4: int, 5: int[]} [key, cols, header, dupkey, trim, num]
     */
    private static function deltaSpec(string $spec): array
    {
        $o = Core::parseOpts($spec, ['key', 'cols', 'header', 'dupkey', 'trim', 'num'], ['key']);
        $key = Core::parseCols($o['key'], 'key', 20);
        $cols = Core::optCols($o, 'cols', Core::MAX_COLS);
        if ($cols !== null && count(array_intersect($cols, $key)) > 0) {
            throw Err::invalid('cols', '不正な値です', DeltaErrorCodes::COLS_OVERLAP_KEY);
        }
        $num = Core::optCols($o, 'num', Core::MAX_COLS);
        if ($num === null) {
            $num = [];
        }
        return [$key, $cols, Core::optInt($o, 'header', 0, 1, 0), Core::optInt($o, 'dupkey', 0, 2, 0),
            Core::optInt($o, 'trim', 0, 1, 0), $num];
    }

    /**
     * キーの順に並べた [[キーの文字列, 行], …]。キーの組は、大小の順が変わらない書き方で 1 本の文字列にする
     * （各セルの NUL を NUL FF にして、セルの終わりに NUL NUL を付ける。UTF-8 に 0xFF は無い）。
     * 同じキーは dupkey: 0 !INVALID@label:行・1 最初の行・2 最後の行。並べ替えは安定（行番号を後ろに付けて並べる）。
     *
     * @param array<int, string[]> $table
     * @param int[] $key
     * @return array<int, array{0: string, 1: string[]}>
     */
    private static function loadKeyed(array $table, array $key, int $header, int $dupkey, int $trim, string $label): array
    {
        Core::checkTable($table);
        $keys = [];
        $rows = [];
        $i = 0;
        foreach ($table as $r) {
            $i++;
            if ($header && $i === 1) {
                continue;
            }
            $k = '';
            foreach ($key as $c) {
                $cell = Core::cell($r, $c);
                if ($trim) {
                    $cell = Core::strip($cell);
                }
                $k .= str_replace("\0", "\0\xFF", $cell) . "\0\0";
            }
            $keys[] = $k . pack('N', $i);
            $rows[$i] = $r;
        }
        sort($keys, SORT_STRING);
        $out = [];
        $minDup = null;
        $lastK = null;
        $m = -1;
        foreach ($keys as $full) {
            $k = substr($full, 0, -4);
            $i = unpack('N', substr($full, -4))[1];
            if ($lastK !== null && $lastK === $k) {
                if ($minDup === null || $i < $minDup) {
                    $minDup = $i;
                }
                if ($dupkey === 2) {
                    $out[$m][1] = $rows[$i];
                }
                continue;
            }
            $out[] = [$k, $rows[$i]];
            $m++;
            $lastK = $k;
        }
        if ($minDup !== null && $dupkey === 0) {
            throw Err::invalid($label . ':' . $minDup, '不正な値です', DeltaErrorCodes::DUPLICATE_KEY);      // 2 回目以降の行のうち、いちばん若い行
        }
        return $out;
    }

    private static function cellsEqual(string $a, string $b, int $trim, bool $numeric): bool
    {
        if ($trim) {
            $a = Core::strip($a);
            $b = Core::strip($b);
        }
        if ($numeric) {
            if ($a === '' && $b === '') {
                return true;
            }
            try {
                $x = Core::readNumber($a, 0);
                $y = Core::readNumber($b, 0);
                return Core::decCmp($x, $y) === 0;
            } catch (\Throwable $e) {
                if (!Core::isCatch($e)) {
                    throw $e;
                }
                return $a === $b;
            }
        }
        return $a === $b;
    }

    /**
     * 前後を突き合わせて、事象ごとに $f(種別, 前の行, 後の行, [変わった列]) を呼ぶ。種別 A 追加・D 削除・C 変更・U 変更なし。
     * キーの順（前後の突き合わせの順）に呼ぶ。$f が false を返したら打ち切る。key を返す。
     *
     * @param array<int, string[]> $before
     * @param array<int, string[]> $after
     * @return int[]
     */
    private static function delta(array $before, array $after, string $spec, callable $f): array
    {
        list($key, $cols, $header, $dupkey, $trim, $num) = self::deltaSpec($spec);
        $A = self::loadKeyed($before, $key, $header, $dupkey, $trim, 'before');
        $B = self::loadKeyed($after, $key, $header, $dupkey, $trim, 'after');
        $w = max(Core::width($before), Core::width($after));
        if ($cols !== null) {
            $cmpCols = $cols;
        } else {
            $cmpCols = [];
            for ($c = 1; $c <= $w; $c++) {
                if (!in_array($c, $key, true)) {
                    $cmpCols[] = $c;
                }
            }
        }
        $numSet = [];
        foreach ($num as $c) {
            $numSet[$c] = true;
        }
        $i = 0;
        $j = 0;
        $na = count($A);
        $nb = count($B);
        while ($i < $na || $j < $nb) {
            if ($j >= $nb || ($i < $na && strcmp($A[$i][0], $B[$j][0]) < 0)) {
                $r = $f('D', $A[$i][1], null, []);
                $i++;
            } elseif ($i >= $na || strcmp($B[$j][0], $A[$i][0]) < 0) {
                $r = $f('A', null, $B[$j][1], []);
                $j++;
            } else {
                $ra = $A[$i][1];
                $rb = $B[$j][1];
                $ch = [];
                foreach ($cmpCols as $c) {
                    if (!self::cellsEqual(Core::cell($ra, $c), Core::cell($rb, $c), $trim, isset($numSet[$c]))) {
                        $ch[] = $c;
                    }
                }
                $r = $f(count($ch) > 0 ? 'C' : 'U', $ra, $rb, $ch);
                $i++;
                $j++;
            }
            if ($r === false) {
                break;
            }
        }
        return $key;
    }

    // ---- 公開 API（関数 id delta.diff.*）

    /**
     * 前後の表の差分（追加・変更の列・削除）
     *
     * @param array<int, string[]> $before
     * @param array<int, string[]> $after
     * @return array<int, string[]>
     */
    public static function diff(array $before, array $after, string $spec): array
    {
        try {
            $out = [];
            // キーの列は spec の読み取り後に分かるので、先に読む（誤りの順は delta と同じ: 読み取りが最初）
            list($key) = self::deltaSpec($spec);
            self::delta($before, $after, $spec, function ($kind, $ra, $rb, $ch) use (&$out, $key) {
                if ($kind === 'U') {
                    return null;
                }
                $src = $rb !== null ? $rb : $ra;
                $keycells = [];
                foreach ($key as $c) {
                    $keycells[] = Core::cell($src, $c);
                }
                if ($kind === 'A' || $kind === 'D') {
                    $out[] = array_merge([$kind, '0', '', ''], $keycells);
                } else {
                    foreach ($ch as $c) {
                        $out[] = array_merge(['C', (string) $c, Core::cell($ra, $c), Core::cell($rb, $c)], $keycells);
                    }
                }
                return null;
            });
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DIFF_DIFF, [$before, $after, $spec]);
        }
    }

    /**
     * 追加された行
     *
     * @param array<int, string[]> $before
     * @param array<int, string[]> $after
     * @return array<int, string[]>
     */
    public static function added(array $before, array $after, string $spec): array
    {
        try {
            $out = [];
            self::delta($before, $after, $spec, function ($kind, $ra, $rb) use (&$out) {
                if ($kind === 'A') {
                    $out[] = array_values($rb);
                }
                return null;
            });
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DIFF_ADDED, [$before, $after, $spec]);
        }
    }

    /**
     * 削除された行
     *
     * @param array<int, string[]> $before
     * @param array<int, string[]> $after
     * @return array<int, string[]>
     */
    public static function deleted(array $before, array $after, string $spec): array
    {
        try {
            $out = [];
            self::delta($before, $after, $spec, function ($kind, $ra) use (&$out) {
                if ($kind === 'D') {
                    $out[] = array_values($ra);
                }
                return null;
            });
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DIFF_DELETED, [$before, $after, $spec]);
        }
    }

    /**
     * 変更された行（後の姿）
     *
     * @param array<int, string[]> $before
     * @param array<int, string[]> $after
     * @return array<int, string[]>
     */
    public static function changedRows(array $before, array $after, string $spec): array
    {
        try {
            $out = [];
            self::delta($before, $after, $spec, function ($kind, $ra, $rb) use (&$out) {
                if ($kind === 'C') {
                    $out[] = array_values($rb);
                }
                return null;
            });
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DIFF_CHANGED_ROWS, [$before, $after, $spec]);
        }
    }

    /**
     * 追加・変更・削除・変更なしの件数
     *
     * @param array<int, string[]> $before
     * @param array<int, string[]> $after
     * @return int[]
     */
    public static function summary(array $before, array $after, string $spec): array
    {
        try {
            $n = ['A' => 0, 'C' => 0, 'D' => 0, 'U' => 0];
            self::delta($before, $after, $spec, function ($kind) use (&$n) {
                $n[$kind]++;
                return null;
            });
            return [$n['A'], $n['C'], $n['D'], $n['U']];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DIFF_SUMMARY, [$before, $after, $spec]);
        }
    }

    /**
     * 列ごとの変更の件数
     *
     * @param array<int, string[]> $before
     * @param array<int, string[]> $after
     * @return array<int, string[]>
     */
    public static function changedColumns(array $before, array $after, string $spec): array
    {
        try {
            $cnt = [];
            self::delta($before, $after, $spec, function ($kind, $ra, $rb, $ch) use (&$cnt) {
                foreach ($ch as $c) {
                    $cnt[$c] = ($cnt[$c] ?? 0) + 1;
                }
                return null;
            });
            ksort($cnt, SORT_NUMERIC);
            $out = [];
            foreach ($cnt as $c => $n) {
                $out[] = [(string) $c, (string) $n];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DIFF_CHANGED_COLUMNS, [$before, $after, $spec]);
        }
    }

    /**
     * 前後で差分が無いか
     *
     * @param array<int, string[]> $before
     * @param array<int, string[]> $after
     */
    public static function isSame(array $before, array $after, string $spec): bool
    {
        try {
            $same = true;
            self::delta($before, $after, $spec, function ($kind) use (&$same) {
                if ($kind !== 'U') {
                    $same = false;
                    return false;
                }
                return null;
            });
            return $same;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DIFF_IS_SAME, [$before, $after, $spec]);
        }
    }
}
