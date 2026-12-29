<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Tree;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Tree\ErrorCodes as TreeErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Tree\ErrorCodes as LookCodes;

/**
 * 親子の表（診断・循環・根・子・子孫・祖先・パス・深さ・葉・最小共通祖先・深さ優先の番号づけ・下から積み上げ）。tree.tree.*。
 *
 * 表は `子|親|…`（親が空なら根。3 列目は path なら表示名・rollup なら値）。
 * 仕様は docs/hierarchy.md・docs/hierarchy-design.md。再帰は使わない（深い階層でも落ちない）。
 * 手本は Python 版 hikarikit/tree/tree.py。小数は Scaled の「整数＋桁数」（浮動小数点を使わない）。値が無い戻り値は null。
 */
final class Tree
{
    /** dfs_order の番号の長さの合計の上限（深い木で番号が 2 乗に増えるのを防ぐ） */
    const OUTLINE_CHARS = 10000000;

    private function __construct()
    {
    }

    /**
     * [id, 深さ（根が 1）, 番号 '1.2.3' か null] の一覧を深さ優先（先に親）で返す。nums=false なら番号は作らない。
     *
     * @return array<int, array{0: string, 1: int, 2: string|null}>
     */
    private static function preorder(Loaded $t, int $sort = 0, bool $nums = false): array
    {
        $roots = $t->roots;
        $kids = $t->kids;
        if ($sort !== 0) {
            sort($roots, SORT_STRING);
            $kids = [];
            foreach ($t->ids as $k) {
                $v = $t->kids[$k];
                sort($v, SORT_STRING);
                $kids[$k] = $v;
            }
        }
        $out = [];
        $stack = [];
        $used = 0;
        for ($i = count($roots) - 1; $i >= 0; $i--) {
            $stack[] = [$roots[$i], 1, $nums ? (string) ($i + 1) : null];
        }
        while (count($stack) > 0) {
            [$k, $dep, $num] = array_pop($stack);
            $out[] = [$k, $dep, $num];
            $ch = $kids[$k];
            for ($i = count($ch) - 1; $i >= 0; $i--) {
                $nn = null;
                if ($nums) {
                    $nn = $num . '.' . ($i + 1);
                    $used += strlen($nn);
                    if ($used > self::OUTLINE_CHARS) {
                        throw Err::range('番号が長すぎます', TreeErrorCodes::OUTLINE_TOO_LONG);
                    }
                }
                $stack[] = [$ch[$i], $dep + 1, $nn];
            }
        }
        return $out;
    }

    private static function need(Loaded $t, string $k): void
    {
        if (!isset($t->row[$k])) {
            throw Err::invalid(null, '表に無い id です', TreeErrorCodes::UNKNOWN_ID);
        }
    }

    /** @param array<int, array<int, string>> $table */
    private static function load(array $table): Loaded
    {
        return Loader::load(Scaled::needRows($table));
    }

    /**
     * k の子孫（k を含まない）を深さ優先で。
     *
     * @return string[]
     */
    private static function descend(Loaded $t, string $k): array
    {
        $out = [];
        $stack = array_reverse($t->kids[$k]);
        while (count($stack) > 0) {
            $u = array_pop($stack);
            $out[] = $u;
            for ($i = count($t->kids[$u]) - 1; $i >= 0; $i--) {
                $stack[] = $t->kids[$u][$i];
            }
        }
        return $out;
    }

    /**
     * k の祖先（近い親から根へ）。
     *
     * @return string[]
     */
    private static function up(Loaded $t, string $k): array
    {
        $out = [];
        $p = $t->par[$k];
        while ($p !== null) {
            $out[] = $p;
            $p = $t->par[$p];
        }
        return $out;
    }

    private static function need01(int $v): int
    {
        if ($v < 0 || $v > 1) {
            throw Err::invalid(null, '0 か 1 です', ComErrorCodes::BAD_ENUM);
        }
        return $v;
    }

    /**
     * 診断。`種類|id|詳細` の行（DUPLICATE＝同じ id が複数行、ORPHAN＝親が表に無い、CYCLE＝循環）。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function check(array $table): array
    {
        try {
            $t = Loader::load(Scaled::needRows($table), true);
            $out = [];
            foreach ($t->ids as $k) {
                if (isset($t->dups[$k])) {
                    $out[] = ['DUPLICATE', $k, (string) $t->dups[$k]];
                }
            }
            foreach ($t->orphans as $k) {
                $out[] = ['ORPHAN', $k, $t->rawpar[$k]];
            }
            foreach ($t->ids as $k) {
                if (isset($t->cyc[$k])) {
                    $out[] = ['CYCLE', $k, ''];
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_CHECK, [$table]);
        }
    }

    /** @param array<int, array<int, string>> $table */
    public static function hasCycle(array $table): bool
    {
        try {
            return count(Loader::load(Scaled::needRows($table), true)->cyc) > 0;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_HAS_CYCLE, [$table]);
        }
    }

    /**
     * @param array<int, array<int, string>> $table
     * @return string[]
     */
    public static function cycleMembers(array $table): array
    {
        try {
            $t = Loader::load(Scaled::needRows($table), true);
            $out = [];
            foreach ($t->ids as $k) {
                if (isset($t->cyc[$k])) {
                    $out[] = $k;
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_CYCLE_MEMBERS, [$table]);
        }
    }

    /**
     * @param array<int, array<int, string>> $table
     * @return string[]
     */
    public static function roots(array $table): array
    {
        try {
            return self::load($table)->roots;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_ROOTS, [$table]);
        }
    }

    /**
     * @param array<int, array<int, string>> $table
     * @return string[]
     */
    public static function orphans(array $table): array
    {
        try {
            return self::load($table)->orphans;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_ORPHANS, [$table]);
        }
    }

    /**
     * @param array<int, array<int, string>> $table
     * @return string[]
     */
    public static function children(array $table, string $id): array
    {
        try {
            $t = self::load($table);
            self::need($t, $id);
            return $t->kids[$id];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_CHILDREN, [$table, $id]);
        }
    }

    /**
     * @param array<int, array<int, string>> $table
     * @return string[]
     */
    public static function descendants(array $table, string $id, bool $includeSelf): array
    {
        try {
            $t = self::load($table);
            self::need($t, $id);
            $d = self::descend($t, $id);
            return $includeSelf ? array_merge([$id], $d) : $d;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_DESCENDANTS, [$table, $id, $includeSelf]);
        }
    }

    /**
     * @param array<int, array<int, string>> $table
     * @return string[]
     */
    public static function ancestors(array $table, string $id): array
    {
        try {
            $t = self::load($table);
            self::need($t, $id);
            return self::up($t, $id);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_ANCESTORS, [$table, $id]);
        }
    }

    /** @param array<int, array<int, string>> $table */
    public static function path(array $table, string $id, string $sep): string
    {
        try {
            $t = self::load($table);
            self::need($t, $id);
            $chain = array_merge([$id], self::up($t, $id));
            $labels = [];
            for ($i = count($chain) - 1; $i >= 0; $i--) {
                $k = $chain[$i];
                $r = $t->row[$k];
                $labels[] = (count($r) >= 3 && $r[2] !== '') ? $r[2] : $k;
            }
            return implode($sep, $labels);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_PATH, [$table, $id, $sep]);
        }
    }

    /** @param array<int, array<int, string>> $table */
    public static function depth(array $table, string $id, int $base): int
    {
        try {
            $t = self::load($table);
            $b = self::need01($base);
            self::need($t, $id);
            return count(self::up($t, $id)) + $b;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_DEPTH, [$table, $id, $base]);
        }
    }

    /** @param array<int, array<int, string>> $table */
    public static function isLeaf(array $table, string $id): bool
    {
        try {
            $t = self::load($table);
            self::need($t, $id);
            return count($t->kids[$id]) === 0;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_IS_LEAF, [$table, $id]);
        }
    }

    /**
     * @param array<int, array<int, string>> $table
     * @return string[]
     */
    public static function leaves(array $table): array
    {
        try {
            $t = self::load($table);
            $out = [];
            foreach (self::preorder($t) as $e) {
                if (count($t->kids[$e[0]]) === 0) {
                    $out[] = $e[0];
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_LEAVES, [$table]);
        }
    }

    /** @param array<int, array<int, string>> $table */
    public static function subtreeSize(array $table, string $id): int
    {
        try {
            $t = self::load($table);
            self::need($t, $id);
            return 1 + count(self::descend($t, $id));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_SUBTREE_SIZE, [$table, $id]);
        }
    }

    /** @param array<int, array<int, string>> $table */
    public static function isDescendant(array $table, string $id, string $ancestor): bool
    {
        try {
            $t = self::load($table);
            self::need($t, $id);
            self::need($t, $ancestor);
            return in_array($ancestor, self::up($t, $id), true);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_IS_DESCENDANT, [$table, $id, $ancestor]);
        }
    }

    /** @param array<int, array<int, string>> $table */
    public static function lowestCommonAncestor(array $table, string $a, string $b): ?string
    {
        try {
            $t = self::load($table);
            self::need($t, $a);
            self::need($t, $b);
            $sa = [$a => true];
            foreach (self::up($t, $a) as $k) {
                $sa[$k] = true;
            }
            foreach (array_merge([$b], self::up($t, $b)) as $k) {
                if (isset($sa[$k])) {
                    return $k;
                }
            }
            return null;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_LOWEST_COMMON_ANCESTOR, [$table, $a, $b]);
        }
    }

    /** @param array<int, array<int, string>> $table */
    public static function wouldCycle(array $table, string $id, string $newParent): bool
    {
        try {
            $t = self::load($table);
            self::need($t, $id);
            if ($newParent === '') {
                return false;
            }
            self::need($t, $newParent);
            return $newParent === $id || in_array($id, self::up($t, $newParent), true);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_WOULD_CYCLE, [$table, $id, $newParent]);
        }
    }

    /**
     * 深さ優先の並びと番号。`番号|id|深さ`。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function dfsOrder(array $table, int $sort): array
    {
        try {
            $t = self::load($table);
            $s = self::need01($sort);
            $out = [];
            foreach (self::preorder($t, $s, true) as $e) {
                $out[] = [(string) $e[2], $e[0], (string) $e[1]];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_DFS_ORDER, [$table, $sort]);
        }
    }

    /**
     * 子の値の積み上げ。`id|自分の値|部分木の集計`（agg: 0 合計・1 件数・2 最大・3 最小）。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function rollup(array $table, int $agg): array
    {
        try {
            $rows = Scaled::needRows($table);
            if ($agg < 0 || $agg > 3) {
                throw Err::invalid(null, '集計は 0〜3 です', ComErrorCodes::BAD_ENUM);
            }
            $t = Loader::load($rows);
            $ps = [];
            foreach ($t->ids as $k) {
                $r = $t->row[$k];
                if (count($r) >= 3 && $r[2] !== '') {
                    $p = Scaled::parseDec($r[2]);
                    $ps[] = [$k, $p[0], $p[1]];
                }
            }
            $s = 0;
            foreach ($ps as $p) {
                $s = max($s, $p[2]);
            }
            $vals = [];
            foreach ($ps as $p) {
                $vals[$p[0]] = Scaled::rescale($p[1], $p[2], $s);
            }
            $order = self::preorder($t);
            $cnt = [];
            $tot = [];
            $mx = [];
            $mn = [];
            foreach ($t->ids as $k) {
                $has = isset($vals[$k]);
                $cnt[$k] = $has ? 1 : 0;
                $tot[$k] = $has ? $vals[$k] : 0;
                $mx[$k] = $has ? $vals[$k] : null;
                $mn[$k] = $has ? $vals[$k] : null;
            }
            // 子の合計を親へ（先祖が先に出る順の逆）
            for ($i = count($order) - 1; $i >= 0; $i--) {
                $k = $order[$i][0];
                $p = $t->par[$k];
                if ($p === null) {
                    continue;
                }
                $cnt[$p] += $cnt[$k];
                $tot[$p] = N::add($tot[$p], $tot[$k]);
                if ($mx[$k] !== null && ($mx[$p] === null || $mx[$k] > $mx[$p])) {
                    $mx[$p] = $mx[$k];
                }
                if ($mn[$k] !== null && ($mn[$p] === null || $mn[$k] < $mn[$p])) {
                    $mn[$p] = $mn[$k];
                }
            }
            $out = [];
            foreach ($order as $e) {
                $k = $e[0];
                $own = isset($vals[$k]) ? Scaled::fmtDec($vals[$k], $s) : '';
                if ($agg === 0) {
                    $tv = Scaled::fmtDec(Scaled::ck($tot[$k]), $s);
                } elseif ($agg === 1) {
                    $tv = (string) $cnt[$k];
                } elseif ($agg === 2) {
                    $tv = $mx[$k] !== null ? Scaled::fmtDec($mx[$k], $s) : '';
                } else {
                    $tv = $mn[$k] !== null ? Scaled::fmtDec($mn[$k], $s) : '';
                }
                $out[] = [$k, $own, $tv];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TREE_ROLLUP, [$table, $agg]);
        }
    }
}
