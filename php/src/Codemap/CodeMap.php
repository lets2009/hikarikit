<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Codemap;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Migrate\Core;
use MileageTechno\HikariKit\Codemap\ErrorCodes as CodemapErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Codemap\ErrorCodes as LookCodes;

/**
 * コード変換表（旧コード→新コード）: 適用（ゆれの吸収・見つからないとき・1 対多の扱い）、検査（空・重複・1 対多・循環・連鎖）、
 * ひっくり返す・つなぐ（仕様は 説明書_データ移行モジュール.md）。Python 版 codemap/codemap.py の移植（関数 id codemap.map.*）。
 * 表は「旧|新」の 2 列の行（足りない行は !INVALID@map:行）。
 *
 * PHP の配列のキーは「整数に見える文字列」が整数になるので、利用者の文字列をキーにするときは必ず 'k' を前に付ける。
 */
final class CodeMap
{
    const REASONS_MAP = [
        1 => '旧コードが空です', 2 => '新コードが空です', 3 => '同じ行が重複しています',
        4 => '同じ旧コードに別の新コードがあります（1対多）', 5 => '旧コードと新コードが同じです',
        6 => '循環しています', 7 => '連鎖しています（新コードがさらに別のコードに変わります）',
    ];

    private function __construct()
    {
    }

    /**
     * @param string[] $allowed
     * @return array<string, mixed>
     */
    private static function mapOpts(string $options, array $allowed): array
    {
        $o = Core::parseOpts($options, $allowed);
        $r = [
            'missing' => Core::optInt($o, 'missing', 0, 3, 0),
            'dup' => Core::optInt($o, 'dup', 0, 2, 0),
            'fold' => Core::optInt($o, 'fold', 0, 7, 0),
            'header' => Core::optInt($o, 'header', 0, 1, 0),
            'blank' => Core::optInt($o, 'blank', 0, 1, 0),
            'unmatched' => Core::optInt($o, 'unmatched', 0, 2, 0),
            'default' => array_key_exists('default', $o) ? $o['default'] : null,
        ];
        if ($r['missing'] === 3 && $r['default'] === null) {
            throw Err::invalid('default', '不正な値です', CodemapErrorCodes::MISSING_DEFAULT);
        }
        return $r;
    }

    /**
     * 表の形を確かめて、[行番号, 旧, 新] を 1 つずつ返す走査にする（確かめは全行を先に行う）
     *
     * @param array<int, string[]> $table
     * @return \Generator<int, array{0: int, 1: string, 2: string}>
     */
    private static function loadMap(array $table, int $header, string $label = 'map'): \Generator
    {
        Core::checkTable($table);
        $i = 0;
        foreach ($table as $r) {
            $i++;
            if ($header && $i === 1) {
                continue;
            }
            if (count($r) < 2) {
                throw Err::invalid($label . ':' . $i, '不正な値です', CodemapErrorCodes::SHORT_MAP_ROW);
            }
        }
        return self::walk($table, $header);
    }

    /**
     * @param array<int, string[]> $table
     * @return \Generator<int, array{0: int, 1: string, 2: string}>
     */
    private static function walk(array $table, int $header): \Generator
    {
        $i = 0;
        foreach ($table as $r) {
            $i++;
            if ($header && $i === 1) {
                continue;
            }
            yield [$i, $r[0], $r[1]];
        }
    }

    /**
     * 旧キー（'k' 付き）→ 新コードの並び
     *
     * @param iterable $entries [行番号, 旧, 新] の並び
     * @return array<string, string[]>
     */
    private static function index(iterable $entries, int $fold): array
    {
        $idx = [];
        foreach ($entries as $e) {
            $idx['k' . Core::foldKey($e[1], $fold)][] = $e[2];
        }
        return $idx;
    }

    /** 新コードの並びに違うものが混ざっているか */
    private static function manyDistinct(array $news): bool
    {
        $f = $news[0];
        foreach ($news as $n) {
            if ($n !== $f) {
                return true;
            }
        }
        return false;
    }

    /**
     * @param array<string, string[]> $idx
     * @param array<string, mixed> $o
     */
    private static function lookup(string $code, array $idx, array $o): string
    {
        if ($o['blank'] && Core::strip($code) === '') {
            return $code;
        }
        $key = 'k' . Core::foldKey($code, $o['fold']);
        if (!array_key_exists($key, $idx)) {
            $m = $o['missing'];
            if ($m === 0) {
                throw Err::invalid(null, '不正な値です', CodemapErrorCodes::CODE_NOT_FOUND);
            }
            if ($m === 1) {
                return $code;
            }
            if ($m === 2) {
                return '';
            }
            return $o['default'];
        }
        $news = $idx[$key];
        if (self::manyDistinct($news)) {
            if ($o['dup'] === 0) {
                throw Err::invalid(null, '不正な値です', CodemapErrorCodes::CONFLICTING_MAPPING);
            }
            return $o['dup'] === 1 ? $news[0] : $news[count($news) - 1];
        }
        return $news[0];
    }

    /**
     * 辺 旧→新（空・自分自身は除く）。[行, 旧キー, 新キー] の並び。
     *
     * @param iterable $entries [行番号, 旧, 新] の並び
     * @return \Generator<int, array{0: int, 1: string, 2: string}>
     */
    private static function graph(iterable $entries, int $fold): \Generator
    {
        foreach ($entries as $e) {
            $a = Core::foldKey($e[1], $fold);
            $b = Core::foldKey($e[2], $fold);
            if (Core::strip($e[1]) !== '' && Core::strip($e[2]) !== '' && $a !== $b) {
                yield [$e[0], $a, $b];
            }
        }
    }

    /**
     * 強連結成分（Tarjan・再帰なし）。[ノード名（'k' 付き）→ ノード番号, ノード番号 → 成分番号, 成分番号 → 要素数]。
     * 成分の番号の付け方は答えに響かない（同じ成分かどうかと大きさだけを使う）。
     *
     * @param iterable $edges [行, 旧キー, 新キー] の並び
     * @return array{0: array<string, int>, 1: int[], 2: int[]}
     */
    private static function scc(iterable $edges): array
    {
        $id = [];
        $from = [];
        $to = [];
        $n = 0;
        foreach ($edges as $e) {
            $ak = 'k' . $e[1];
            $bk = 'k' . $e[2];
            if (!isset($id[$ak])) {
                $id[$ak] = $n++;
            }
            if (!isset($id[$bk])) {
                $id[$bk] = $n++;
            }
            $from[] = $id[$ak];
            $to[] = $id[$bk];
        }
        $head = $n > 0 ? array_fill(0, $n, -1) : [];
        $nxt = [];
        foreach ($from as $ei => $v) {
            $nxt[$ei] = $head[$v];
            $head[$v] = $ei;
        }
        unset($from);
        $index = $n > 0 ? array_fill(0, $n, -1) : [];
        $low = $n > 0 ? array_fill(0, $n, 0) : [];
        $onst = $n > 0 ? array_fill(0, $n, false) : [];
        $comp = $n > 0 ? array_fill(0, $n, -1) : [];
        $stack = [];
        $counter = 0;
        $ncomp = 0;
        $sizes = [];
        for ($r = 0; $r < $n; $r++) {
            if ($index[$r] !== -1) {
                continue;
            }
            $work = [$r];
            $index[$r] = $low[$r] = $counter++;
            $stack[] = $r;
            $onst[$r] = true;
            while (count($work) > 0) {
                $v = $work[count($work) - 1];
                $e = $head[$v];
                if ($e !== -1) {
                    $head[$v] = $nxt[$e];
                    $w = $to[$e];
                    if ($index[$w] === -1) {
                        $index[$w] = $low[$w] = $counter++;
                        $stack[] = $w;
                        $onst[$w] = true;
                        $work[] = $w;
                    } elseif ($onst[$w]) {
                        if ($index[$w] < $low[$v]) {
                            $low[$v] = $index[$w];
                        }
                    }
                } else {
                    array_pop($work);
                    if (count($work) > 0) {
                        $u = $work[count($work) - 1];
                        if ($low[$v] < $low[$u]) {
                            $low[$u] = $low[$v];
                        }
                    }
                    if ($low[$v] === $index[$v]) {
                        $cnt = 0;
                        while (true) {
                            $w = array_pop($stack);
                            $onst[$w] = false;
                            $comp[$w] = $ncomp;
                            $cnt++;
                            if ($w === $v) {
                                break;
                            }
                        }
                        $sizes[$ncomp] = $cnt;
                        $ncomp++;
                    }
                }
            }
        }
        return [$id, $comp, $sizes];
    }

    // ---- 公開 API（関数 id codemap.map.*）

    /** 変換表のキーのゆれをそろえる */
    public static function normalizeKey(string $code, int $fold): string
    {
        try {
            if ($fold < 0 || $fold > 7) {
                throw Err::invalid(null, '不正な値です', ComErrorCodes::BAD_ENUM);
            }
            return Core::foldKey($code, $fold);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MAP_NORMALIZE_KEY, [$code, $fold]);
        }
    }

    /**
     * 旧コードを新コードに変える（見つからないときの扱いを選ぶ）
     *
     * @param array<int, string[]> $mp
     */
    public static function apply(string $code, array $mp, string $options): string
    {
        try {
            $o = self::mapOpts($options, ['missing', 'default', 'dup', 'fold', 'header', 'blank']);
            return self::lookup($code, self::index(self::loadMap($mp, $o['header']), $o['fold']), $o);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MAP_APPLY, [$code, $mp, $options]);
        }
    }

    /**
     * コードの一覧をまとめて変える
     *
     * @param string[] $codes
     * @param array<int, string[]> $mp
     * @return string[]
     */
    public static function applyAll(array $codes, array $mp, string $options): array
    {
        try {
            $o = self::mapOpts($options, ['missing', 'default', 'dup', 'fold', 'header', 'blank']);
            if (count($codes) > Core::MAX_LIST) {
                throw Err::range('範囲の外です', CodemapErrorCodes::LIST_TOO_LONG);
            }
            $idx = self::index(self::loadMap($mp, $o['header']), $o['fold']);
            $out = [];
            $i = 0;
            foreach ($codes as $c) {
                $i++;
                try {
                    $out[] = self::lookup($c, $idx, $o);
                } catch (\Throwable $e) {
                    if (!Core::isCatch($e)) {
                        throw $e;
                    }
                    throw Core::at($e, (string) $i);
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MAP_APPLY_ALL, [$codes, $mp, $options]);
        }
    }

    /**
     * 表の 1 列のコードを変える
     *
     * @param array<int, string[]> $table
     * @param array<int, string[]> $mp
     * @return array<int, string[]>
     */
    public static function applyColumn(array $table, int $col, array $mp, string $options): array
    {
        try {
            $o = self::mapOpts($options, ['missing', 'default', 'dup', 'fold', 'header', 'blank']);
            Core::needCol($col);
            // 変換表には header を付けない（header オプションはデータ表の見出し行）
            $idx = self::index(self::loadMap($mp, 0), $o['fold']);
            Core::checkTable($table);
            $out = [];
            $ri = 0;
            foreach ($table as $row) {
                $ri++;
                if (!($o['header'] && $ri === 1)) {
                    try {
                        $v = self::lookup(Core::cell($row, $col), $idx, $o);
                    } catch (\Throwable $e) {
                        if (!Core::isCatch($e)) {
                            throw $e;
                        }
                        throw Core::at($e, $ri . ':' . $col);
                    }
                    if ($col > count($row)) {
                        $row = array_pad($row, $col, '');
                    }
                    $row[$col - 1] = $v;
                }
                $out[] = $row;
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MAP_APPLY_COLUMN, [$table, $col, $mp, $options]);
        }
    }

    /**
     * 変換表の誤りを調べる（空・重複・1 対多・旧=新・循環・連鎖）
     *
     * @param array<int, string[]> $mp
     * @return array<int, string[]>
     */
    public static function check(array $mp, string $options): array
    {
        try {
            $o = self::mapOpts($options, ['fold', 'header']);
            self::loadMap($mp, $o['header']);      // 形の確かめ
            $fold = $o['fold'];
            $problems = [];
            $seen = [];
            $firstNew = [];
            $multi = [];
            foreach (self::walk($mp, $o['header']) as $e) {
                $k = 'k' . Core::foldKey($e[1], $fold);
                $kn = Core::foldKey($e[2], $fold);
                if (!array_key_exists($k, $firstNew)) {
                    $firstNew[$k] = $kn;
                } elseif ($firstNew[$k] !== $kn) {
                    $multi[$k] = true;      // 同じ旧キーに別の新キーがある
                }
            }
            list($id, $comp, $sizes) = self::scc(self::graph(self::walk($mp, $o['header']), $fold));
            $outgoing = [];
            foreach (self::graph(self::walk($mp, $o['header']), $fold) as $e) {
                $outgoing['k' . $e[1]] = true;
            }
            foreach (self::walk($mp, $o['header']) as $e) {
                list($i, $old, $new) = $e;
                $ko = Core::foldKey($old, $fold);
                $kn = Core::foldKey($new, $fold);
                $blankO = Core::strip($old) === '';
                $blankN = Core::strip($new) === '';
                if ($blankO) {
                    $problems[] = [$i, 1, $old, $new];
                }
                if ($blankN) {
                    $problems[] = [$i, 2, $old, $new];
                }
                if (!$blankO) {
                    $sk = strlen($ko) . ':' . $ko . $kn;
                    if (isset($seen[$sk])) {
                        $problems[] = [$i, 3, $old, $new];
                    }
                    $seen[$sk] = true;
                    if (isset($multi['k' . $ko])) {
                        $problems[] = [$i, 4, $old, $new];
                    }
                }
                if (!$blankO && !$blankN && $ko === $kn) {
                    $problems[] = [$i, 5, $old, $new];
                }
                if (!$blankO && !$blankN && $ko !== $kn) {
                    $co = $comp[$id['k' . $ko]];
                    if ($sizes[$co] >= 2 && $co === $comp[$id['k' . $kn]]) {
                        $problems[] = [$i, 6, $old, $new];
                    } elseif (isset($outgoing['k' . $kn])) {
                        $problems[] = [$i, 7, $old, $new];
                    }
                }
            }
            // 並べ替えのキー (行, 理由) は重ならない（1 行につき理由は 1 つずつ）
            usort($problems, function ($a, $b) {
                return $a[0] !== $b[0] ? ($a[0] < $b[0] ? -1 : 1) : $a[1] <=> $b[1];
            });
            $out = [];
            foreach ($problems as $p) {
                $out[] = [(string) $p[0], $p[2], $p[3], (string) $p[1], self::REASONS_MAP[$p[1]]];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MAP_CHECK, [$mp, $options]);
        }
    }

    /**
     * 変換表の循環を見つける
     *
     * @param array<int, string[]> $mp
     * @return array<int, string[]>
     */
    public static function findCycles(array $mp, string $options): array
    {
        try {
            $o = self::mapOpts($options, ['fold', 'header']);
            self::loadMap($mp, $o['header']);      // 形の確かめ
            $edges = self::graph(self::walk($mp, $o['header']), $o['fold']);
            list($id, $comp, $sizes) = self::scc($edges);
            $groups = [];
            foreach ($id as $nk => $v) {          // ノード（'k' 付きの名前）
                $c = $comp[$v];
                if ($sizes[$c] >= 2) {
                    $groups[$c][] = Str::sub($nk, 1);
                }
            }
            $ordered = [];
            foreach ($groups as $m) {
                sort($m, SORT_STRING);
                $ordered[] = $m;
            }
            usort($ordered, function ($a, $b) {
                return strcmp($a[0], $b[0]);
            });
            $out = [];
            $n = 0;
            foreach ($ordered as $mem) {
                $n++;
                foreach ($mem as $m) {
                    $out[] = [(string) $n, $m];
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MAP_FIND_CYCLES, [$mp, $options]);
        }
    }

    /**
     * 多対 1（別の旧コードが同じ新コードになる）を見つける
     *
     * @param array<int, string[]> $mp
     * @return array<int, string[]>
     */
    public static function manyToOne(array $mp, string $options): array
    {
        try {
            $o = self::mapOpts($options, ['fold', 'header']);
            $byNew = [];
            $names = [];
            foreach (self::loadMap($mp, $o['header']) as $e) {
                $byNew['k' . $e[2]]['k' . Core::foldKey($e[1], $o['fold'])] = Core::foldKey($e[1], $o['fold']);
                $names['k' . $e[2]] = $e[2];
            }
            $keys = array_values($names);
            sort($keys, SORT_STRING);
            $out = [];
            foreach ($keys as $n) {
                if (count($byNew['k' . $n]) >= 2) {
                    $olds = array_values($byNew['k' . $n]);
                    sort($olds, SORT_STRING);
                    foreach ($olds as $old) {
                        $out[] = [$n, $old];
                    }
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MAP_MANY_TO_ONE, [$mp, $options]);
        }
    }

    /**
     * 1 対多（同じ旧コードに別の新コードがある）を見つける
     *
     * @param array<int, string[]> $mp
     * @return array<int, string[]>
     */
    public static function oneToMany(array $mp, string $options): array
    {
        try {
            $o = self::mapOpts($options, ['fold', 'header']);
            $byOld = [];
            $names = [];
            foreach (self::loadMap($mp, $o['header']) as $e) {
                $k = Core::foldKey($e[1], $o['fold']);
                $byOld['k' . $k]['k' . $e[2]] = $e[2];
                $names['k' . $k] = $k;
            }
            $keys = array_values($names);
            sort($keys, SORT_STRING);
            $out = [];
            foreach ($keys as $k) {
                if (count($byOld['k' . $k]) >= 2) {
                    $news = array_values($byOld['k' . $k]);
                    sort($news, SORT_STRING);
                    foreach ($news as $n) {
                        $out[] = [$k, $n];
                    }
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MAP_ONE_TO_MANY, [$mp, $options]);
        }
    }

    /**
     * 新から旧への表にひっくり返す
     *
     * @param array<int, string[]> $mp
     * @return array<int, string[]>
     */
    public static function invert(array $mp, string $options): array
    {
        try {
            $o = self::mapOpts($options, ['dup', 'header']);
            $order = [];
            $olds = [];
            $oldSet = [];
            foreach (self::loadMap($mp, $o['header']) as $e) {
                list($i, $old, $new) = $e;
                if (Core::strip($old) === '' || Core::strip($new) === '') {
                    throw Err::invalid('map:' . $i, '不正な値です', CodemapErrorCodes::BLANK_CODE_IN_MAP);
                }
                $nk = 'k' . $new;
                if (!array_key_exists($nk, $olds)) {
                    $olds[$nk] = [];
                    $oldSet[$nk] = [];
                    $order[] = $new;
                }
                if (!isset($oldSet[$nk]['k' . $old])) {
                    $oldSet[$nk]['k' . $old] = true;
                    $olds[$nk][] = $old;
                    if (count($olds[$nk]) > 1 && $o['dup'] === 0) {
                        throw Err::invalid('map:' . $i, '不正な値です', CodemapErrorCodes::CONFLICTING_MAPPING);
                    }
                }
            }
            $out = [];
            foreach ($order as $n) {
                $l = $olds['k' . $n];
                $out[] = [$n, $o['dup'] !== 2 ? $l[0] : $l[count($l) - 1]];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MAP_INVERT, [$mp, $options]);
        }
    }

    /**
     * 変換表に無いコード（抜け）を探す
     *
     * @param string[] $codes
     * @param array<int, string[]> $mp
     * @return string[]
     */
    public static function unmapped(array $codes, array $mp, string $options): array
    {
        try {
            $o = self::mapOpts($options, ['fold', 'header']);
            if (count($codes) > Core::MAX_LIST) {
                throw Err::range('範囲の外です', CodemapErrorCodes::LIST_TOO_LONG);
            }
            $keys = [];
            foreach (self::loadMap($mp, $o['header']) as $e) {
                $keys['k' . Core::foldKey($e[1], $o['fold'])] = true;
            }
            $out = [];
            $seen = [];
            foreach ($codes as $c) {
                $k = Core::foldKey($c, $o['fold']);
                if (!isset($keys['k' . $k]) && !isset($seen['k' . $k])) {
                    $seen['k' . $k] = true;
                    $out[] = $k;
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MAP_UNMAPPED, [$codes, $mp, $options]);
        }
    }

    /**
     * 使われていない旧コードを探す
     *
     * @param string[] $codes
     * @param array<int, string[]> $mp
     * @return string[]
     */
    public static function unused(array $codes, array $mp, string $options): array
    {
        try {
            $o = self::mapOpts($options, ['fold', 'header']);
            if (count($codes) > Core::MAX_LIST) {
                throw Err::range('範囲の外です', CodemapErrorCodes::LIST_TOO_LONG);
            }
            $used = [];
            foreach ($codes as $c) {
                $used['k' . Core::foldKey($c, $o['fold'])] = true;
            }
            $out = [];
            $seen = [];
            foreach (self::loadMap($mp, $o['header']) as $e) {
                $k = Core::foldKey($e[1], $o['fold']);
                if (!isset($used['k' . $k]) && !isset($seen['k' . $k])) {
                    $seen['k' . $k] = true;
                    $out[] = $k;
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MAP_UNUSED, [$codes, $mp, $options]);
        }
    }

    /**
     * 2 つの変換表をつなぐ（旧→中間→新）
     *
     * @param array<int, string[]> $a
     * @param array<int, string[]> $b
     * @return array<int, string[]>
     */
    public static function compose(array $a, array $b, string $options): array
    {
        try {
            $o = self::mapOpts($options, ['unmatched', 'dup', 'fold']);
            $idx = self::index(self::loadMap($b, 0, 'b'), $o['fold']);
            $out = [];
            foreach (self::loadMap($a, 0, 'a') as $e) {
                list($i, $old, $mid) = $e;
                $k = 'k' . Core::foldKey($mid, $o['fold']);
                if (!array_key_exists($k, $idx)) {
                    if ($o['unmatched'] === 0) {
                        continue;
                    }
                    if ($o['unmatched'] === 1) {
                        $out[] = [$old, $mid];
                        continue;
                    }
                    throw Err::invalid('a:' . $i, '不正な値です', CodemapErrorCodes::UNMATCHED_MIDDLE);
                }
                $news = $idx[$k];
                if (self::manyDistinct($news)) {
                    if ($o['dup'] === 0) {
                        throw Err::invalid('a:' . $i, '不正な値です', CodemapErrorCodes::CONFLICTING_MAPPING);
                    }
                    $out[] = [$old, $o['dup'] === 1 ? $news[0] : $news[count($news) - 1]];
                } else {
                    $out[] = [$old, $news[0]];
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_MAP_COMPOSE, [$a, $b, $options]);
        }
    }
}
