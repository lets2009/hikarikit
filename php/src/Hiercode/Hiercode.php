<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Hiercode;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Bizcore\Spec;
use MileageTechno\HikariKit\Tree\Loader;
use MileageTechno\HikariKit\Hiercode\ErrorCodes as HiercodeErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Hiercode\ErrorCodes as LookCodes;

/**
 * 階層コード（hiercode.code.*）。コードの定義は spec（widths・sep・pad・chars）。
 *
 * `01-02-003` のような階層コードの検査・段・親・祖先・並べ替え・親子の表との変換・次の兄弟の採番。
 * 手本は Python 版 hikarikit/hiercode/code.py。仕様は docs/hierarchy.md・docs/hierarchy-design.md。
 * コードは ASCII だけを扱うので、段の長さ・切り出しは byte で数える（ASCII 以外は段の書き方の誤りとして !INVALID になる）。
 * 親子の表の読み込みは tree の部品（Tree\Loader）を使う。値が無い戻り値は null。
 */
final class Hiercode
{
    const SEPS = ['', '-', '.', '/', '_', ':'];
    const HC_KNOWN = ['widths', 'sep', 'pad', 'chars'];
    const LEVEL_MAX = 8;
    const WIDTH_MAX = 6;
    const TOTAL_MAX = 24;
    const ALNUM = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

    private function __construct()
    {
    }

    /**
     * spec の読み取り。
     *
     * @return array{w: int[], sep: string, pad: int, alnum: bool, K: int}
     */
    private static function cfg(string $spec): array
    {
        $sp = Spec::parse($spec, self::HC_KNOWN, ['widths']);
        $ws = explode(',', $sp['widths']);
        $okw = count($ws) <= self::LEVEL_MAX;
        foreach ($ws as $w) {
            if (strlen($w) !== 1 || $w[0] < '0' || $w[0] > '9') {
                $okw = false;
            }
        }
        if (!$okw) {
            throw Err::invalid('widths', 'widths の書き方が不正です', HiercodeErrorCodes::BAD_WIDTHS);
        }
        $w = [];
        foreach ($ws as $x) {
            $w[] = (int) $x;
        }
        if (min($w) < 1 || max($w) > self::WIDTH_MAX || array_sum($w) > self::TOTAL_MAX) {
            throw Err::invalid('widths', 'widths の範囲が不正です', HiercodeErrorCodes::BAD_WIDTHS);
        }
        $sep = $sp['sep'] ?? '';
        if (!in_array($sep, self::SEPS, true)) {
            throw Err::invalid('sep', 'sep が不正です', HiercodeErrorCodes::BAD_SEP);
        }
        $pad = Spec::int($sp, 'pad', 0, 1, 0);
        $ch = $sp['chars'] ?? 'digit';
        if ($ch !== 'digit' && $ch !== 'alnum') {
            throw Err::invalid('chars', 'chars は digit か alnum です', HiercodeErrorCodes::BAD_CHARS);
        }
        return ['w' => $w, 'sep' => $sep, 'pad' => $pad, 'alnum' => $ch === 'alnum', 'K' => count($w)];
    }

    /** @param array{w: int[], sep: string, pad: int, alnum: bool, K: int} $c */
    private static function okseg(string $s, int $w, array $c): bool
    {
        if (strlen($s) !== $w) {
            return false;
        }
        for ($i = 0; $i < $w; $i++) {
            $ch = $s[$i];
            if ($c['alnum']) {
                if (strpos(self::ALNUM, $ch) === false) {
                    return false;
                }
            } elseif ($ch < '0' || $ch > '9') {
                return false;
            }
        }
        return true;
    }

    /**
     * コード → 段ごとの文字列の一覧。誤りは !INVALID。
     *
     * @param array{w: int[], sep: string, pad: int, alnum: bool, K: int} $c
     * @return string[]
     */
    private static function parseCode(string $code, array $c): array
    {
        $code = Str::cpFold($code);
        if ($code === '') {
            throw Err::invalid(null, 'コードが空です', HiercodeErrorCodes::CODE_EMPTY);
        }
        if ($c['sep'] !== '') {
            $parts = explode($c['sep'], $code);
        } else {
            $n = strlen($code);
            $tot = 0;
            $cuts = [];
            foreach ($c['w'] as $w) {
                $tot += $w;
                $cuts[] = $tot;
            }
            if ($c['pad'] === 1) {
                if ($n !== $tot) {
                    throw Err::invalid(null, 'コードの長さが不正です', HiercodeErrorCodes::BAD_CODE_LENGTH);
                }
                $L = $c['K'];
            } else {
                $idx = array_search($n, $cuts, true);
                if ($idx === false) {
                    throw Err::invalid(null, 'コードの長さが不正です', HiercodeErrorCodes::BAD_CODE_LENGTH);
                }
                $L = $idx + 1;
            }
            $parts = [];
            $pos = 0;
            for ($i = 0; $i < $L; $i++) {
                $parts[] = substr($code, $pos, $c['w'][$i]);
                $pos += $c['w'][$i];
            }
        }
        if ($c['pad'] === 1) {
            if (count($parts) !== $c['K']) {
                throw Err::invalid(null, '段の数が不正です', HiercodeErrorCodes::BAD_LEVEL_COUNT);
            }
        } elseif (count($parts) > $c['K']) {
            throw Err::invalid(null, '段の数が不正です', HiercodeErrorCodes::BAD_LEVEL_COUNT);
        }
        foreach ($parts as $i => $s) {
            if (!self::okseg($s, $c['w'][$i], $c)) {
                throw Err::invalid(null, '段の書き方が不正です', HiercodeErrorCodes::BAD_SEGMENT);
            }
        }
        $segs = $parts;
        if ($c['pad'] === 1) {
            while (count($segs) > 0 && $segs[count($segs) - 1] === str_repeat('0', $c['w'][count($segs) - 1])) {
                array_pop($segs);
            }
        }
        if (count($segs) === 0) {
            throw Err::invalid(null, 'コードが全部 0 です', HiercodeErrorCodes::ZERO_SEGMENT);
        }
        foreach ($segs as $i => $s) {
            if ($s === str_repeat('0', $c['w'][$i])) {
                throw Err::invalid(null, '段が 0 です', HiercodeErrorCodes::ZERO_SEGMENT);
            }
        }
        return $segs;
    }

    /**
     * @param string[] $segs
     * @param array{w: int[], sep: string, pad: int, alnum: bool, K: int} $c
     */
    private static function fmtCode(array $segs, array $c): string
    {
        $parts = $segs;
        if ($c['pad'] === 1) {
            for ($i = count($parts); $i < $c['K']; $i++) {
                $parts[] = str_repeat('0', $c['w'][$i]);
            }
        }
        return implode($c['sep'], $parts);
    }

    /** @param array{w: int[], sep: string, pad: int, alnum: bool, K: int} $c */
    private static function segval(string $s, array $c): int
    {
        return $c['alnum'] ? intval($s, 36) : (int) $s;
    }

    /** @param array{w: int[], sep: string, pad: int, alnum: bool, K: int} $c */
    private static function segstr(int $v, int $w, array $c): string
    {
        if ($v < 1) {
            throw Err::invalid(null, '段の番号は 1 以上です', HiercodeErrorCodes::ZERO_SEGMENT);
        }
        if ($c['alnum']) {
            $s = '';
            $x = $v;
            while ($x > 0) {
                $s = self::ALNUM[$x % 36] . $s;
                $x = intdiv($x, 36);
            }
        } else {
            $s = (string) $v;
        }
        if (strlen($s) > $w) {
            throw Err::range('段の桁数に入りません', HiercodeErrorCodes::SEGMENT_OVERFLOW);
        }
        return str_pad($s, $w, '0', STR_PAD_LEFT);
    }

    /** コードが定義に合うか。コードの誤りは false（spec の誤りは !INVALID@名前）。 */
    public static function validate(string $code, string $spec): bool
    {
        try {
            $c = self::cfg($spec);
            try {
                self::parseCode($code, $c);
                return true;
            } catch (HikariKitError $e) {
                if ($e->getKind() === HikariKitError::INVALID && $e->getWhere() === null) {
                    return false;
                }
                throw $e;
            }
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CODE_VALIDATE, [$code, $spec]);
        }
    }

    /** 段の数。 */
    public static function level(string $code, string $spec): int
    {
        try {
            $c = self::cfg($spec);
            return count(self::parseCode($code, $c));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CODE_LEVEL, [$code, $spec]);
        }
    }

    /**
     * 段ごとの文字列。
     *
     * @return string[]
     */
    public static function segments(string $code, string $spec): array
    {
        try {
            $c = self::cfg($spec);
            return self::parseCode($code, $c);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CODE_SEGMENTS, [$code, $spec]);
        }
    }

    /**
     * 段をコードにする。
     *
     * @param string[] $segments
     */
    public static function join(array $segments, string $spec): string
    {
        try {
            $c = self::cfg($spec);
            $segs = Scaled::needList($segments);
            if (count($segs) === 0 || count($segs) > $c['K']) {
                throw Err::invalid(null, '段の数が不正です', HiercodeErrorCodes::BAD_LEVEL_COUNT);
            }
            foreach (array_values($segs) as $i => $s) {
                if (!self::okseg($s, $c['w'][$i], $c) || $s === str_repeat('0', $c['w'][$i])) {
                    throw Err::invalid(null, '段の書き方が不正です', HiercodeErrorCodes::BAD_SEGMENT);
                }
            }
            return self::fmtCode(array_values($segs), $c);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CODE_JOIN, [$segments, $spec]);
        }
    }

    /** 親のコード（最上位なら null）。 */
    public static function parent(string $code, string $spec): ?string
    {
        try {
            $c = self::cfg($spec);
            $segs = self::parseCode($code, $c);
            if (count($segs) === 1) {
                return null;
            }
            return self::fmtCode(array_slice($segs, 0, count($segs) - 1), $c);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CODE_PARENT, [$code, $spec]);
        }
    }

    /**
     * 祖先のコード（近い親から最上位へ）。
     *
     * @return string[]
     */
    public static function ancestors(string $code, string $spec): array
    {
        try {
            $c = self::cfg($spec);
            $segs = self::parseCode($code, $c);
            $out = [];
            for ($k = count($segs) - 1; $k > 0; $k--) {
                $out[] = self::fmtCode(array_slice($segs, 0, $k), $c);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CODE_ANCESTORS, [$code, $spec]);
        }
    }

    /** a は b の祖先か（同じコードは祖先ではない）。 */
    public static function isAncestor(string $a, string $b, string $spec): bool
    {
        try {
            $c = self::cfg($spec);
            $sa = self::parseCode($a, $c);
            $sb = self::parseCode($b, $c);
            return count($sa) < count($sb) && array_slice($sb, 0, count($sa)) === $sa;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CODE_IS_ANCESTOR, [$a, $b, $spec]);
        }
    }

    /**
     * 段ごとの比べ（コードポイント順。短い方が先）。
     *
     * @param string[] $x
     * @param string[] $y
     */
    private static function cmpSegs(array $x, array $y): int
    {
        $n = min(count($x), count($y));
        for ($i = 0; $i < $n; $i++) {
            $c = strcmp($x[$i], $y[$i]);
            if ($c !== 0) {
                return $c < 0 ? -1 : 1;
            }
        }
        return count($x) <=> count($y);
    }

    /**
     * 階層の順に並べる（同じ段の並びは元の順）。
     *
     * @param string[] $codes
     * @return string[]
     */
    public static function sort(array $codes, string $spec): array
    {
        try {
            $c = self::cfg($spec);
            $cs = Scaled::needList($codes);
            $keyed = [];
            foreach (array_values($cs) as $i => $x) {
                $keyed[] = [self::parseCode($x, $c), $i, $x];
            }
            usort($keyed, function ($p, $q) {
                $r = self::cmpSegs($p[0], $q[0]);
                return $r !== 0 ? $r : $p[1] <=> $q[1];
            });
            $out = [];
            foreach ($keyed as $t) {
                $out[] = $t[2];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CODE_SORT, [$codes, $spec]);
        }
    }

    /**
     * コードの一覧 → `コード|親のコード`（最上位は空）。
     *
     * @param string[] $codes
     * @return array<int, array<int, string>>
     */
    public static function toTable(array $codes, string $spec): array
    {
        try {
            $c = self::cfg($spec);
            $cs = Scaled::needList($codes);
            $out = [];
            foreach ($cs as $x) {
                $segs = self::parseCode($x, $c);
                $out[] = [$x, count($segs) > 1 ? self::fmtCode(array_slice($segs, 0, count($segs) - 1), $c) : ''];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CODE_TO_TABLE, [$codes, $spec]);
        }
    }

    /**
     * 親子の表 → `id|コード`（兄弟は表の順に 1・2・3…）。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function fromTable(array $table, string $spec): array
    {
        try {
            $c = self::cfg($spec);
            $t = Loader::load(Scaled::needRows($table));
            $out = [];
            $stack = [];
            for ($i = count($t->roots) - 1; $i >= 0; $i--) {
                $stack[] = [$t->roots[$i], $i + 1, []];
            }
            while (count($stack) > 0) {
                [$k, $no, $psegs] = array_pop($stack);
                $L = count($psegs) + 1;
                if ($L > $c['K']) {
                    throw Err::range('段の数が多すぎます', HiercodeErrorCodes::TOO_MANY_LEVELS);
                }
                $segs = $psegs;
                $segs[] = self::segstr($no, $c['w'][$L - 1], $c);
                $out[] = [$k, self::fmtCode($segs, $c)];
                $ch = $t->kids[$k];
                for ($i = count($ch) - 1; $i >= 0; $i--) {
                    $stack[] = [$ch[$i], $i + 1, $segs];
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CODE_FROM_TABLE, [$table, $spec]);
        }
    }

    /**
     * 次の兄弟のコード（fill 0 は最大の次、1 は空き番号のいちばん小さいもの）。
     *
     * @param string[] $codes
     */
    public static function nextSibling(array $codes, string $parent, string $spec, int $fill): string
    {
        try {
            $c = self::cfg($spec);
            if ($fill < 0 || $fill > 1) {
                throw Err::invalid(null, 'fill は 0 か 1 です', ComErrorCodes::BAD_ENUM);
            }
            $cs = [];
            foreach (Scaled::needList($codes) as $x) {
                $cs[] = self::parseCode($x, $c);
            }
            $psegs = $parent === '' ? [] : self::parseCode($parent, $c);
            $L = count($psegs) + 1;
            if ($L > $c['K']) {
                throw Err::range('段の数が多すぎます', HiercodeErrorCodes::TOO_MANY_LEVELS);
            }
            $used = [];
            $max = 0;
            foreach ($cs as $s) {
                if (count($s) === $L && array_slice($s, 0, $L - 1) === $psegs) {
                    $v = self::segval($s[$L - 1], $c);
                    $used[$v] = true;
                    if ($v > $max) {
                        $max = $v;
                    }
                }
            }
            if ($fill === 0) {
                $v = $max + 1;
            } else {
                $v = 1;
                while (isset($used[$v])) {
                    $v++;
                }
            }
            $segs = $psegs;
            $segs[] = self::segstr($v, $c['w'][$L - 1], $c);
            return self::fmtCode($segs, $c);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CODE_NEXT_SIBLING, [$codes, $parent, $spec, $fill]);
        }
    }
}
