<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Tree;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Tree\ErrorCodes as TreeErrorCodes;

/**
 * 親子の表の読み込み（tree と hiercode が使う内部の部品）。再帰を使わない。Python 版 tree._load の移植。
 *
 * @internal
 */
final class Loader
{
    private function __construct()
    {
    }

    /**
     * 親子の表 `子|親|…` を読む。tolerant なら重複・循環があっても読む（診断用）。
     * 重複した id は最初の行を採る。親が表に無い行（親なし扱い）は orphans に入れ、根として扱う。
     * tolerant でなくて重複・循環があれば !INVALID。
     *
     * @param array<int, array<int, string>> $rows
     */
    public static function load(array $rows, bool $tolerant = false): Loaded
    {
        $t = new Loaded();
        foreach ($rows as $r) {
            if (count($r) < 2 || $r[0] === '') {
                throw Err::invalid(null, '行の形が不正です（子|親|…）', TreeErrorCodes::BAD_ROW);
            }
        }
        foreach ($rows as $r) {
            $k = $r[0];
            if (isset($t->row[$k])) {
                $t->dups[$k] = ($t->dups[$k] ?? 1) + 1;
                continue;
            }
            $t->row[$k] = $r;
            $t->ids[] = $k;
            $t->rawpar[$k] = $r[1];
        }
        foreach ($t->ids as $k) {
            $p = $t->rawpar[$k];
            if ($p === '') {
                $t->par[$k] = null;
            } elseif (isset($t->row[$p])) {
                $t->par[$k] = $p;
            } else {
                $t->par[$k] = null;
                $t->orphans[] = $k;
            }
        }
        $t->cyc = self::cycleSet($t->ids, $t->par);
        if (!$tolerant && (count($t->dups) > 0 || count($t->cyc) > 0)) {
            throw Err::invalid(null, 'id の重複か循環があります', TreeErrorCodes::DUP_OR_CYCLE);
        }
        foreach ($t->ids as $k) {
            $t->kids[$k] = [];
        }
        foreach ($t->ids as $k) {
            $p = $t->par[$k];
            if ($p === null) {
                $t->roots[] = $k;
            } else {
                $t->kids[$p][] = $k;
            }
        }
        return $t;
    }

    /**
     * 親をたどる辺でできる循環に含まれる id の集合（id => true）。
     *
     * @param string[] $ids
     * @param array<string, string|null> $par
     * @return array<string, bool>
     */
    public static function cycleSet(array $ids, array $par): array
    {
        $state = [];
        $cyc = [];
        foreach ($ids as $s) {
            if (isset($state[$s])) {
                continue;
            }
            $path = [];
            $pos = [];
            $u = $s;
            while ($u !== null && !isset($state[$u])) {
                $state[$u] = 1;
                $pos[$u] = count($path);
                $path[] = $u;
                $u = $par[$u];
            }
            if ($u !== null && $state[$u] === 1) {
                $n = count($path);
                for ($x = $pos[$u]; $x < $n; $x++) {
                    $cyc[$path[$x]] = true;
                }
            }
            foreach ($path as $v) {
                $state[$v] = 2;
            }
        }
        return $cyc;
    }
}
