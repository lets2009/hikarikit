<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Doitsu;

/** 2 件の似ている度合いの点数。仕様は docs/doitsu.md。 */
final class Score
{
    private function __construct()
    {
    }

    /**
     * 1 件 $a・$b（文字列の並び）を $spec（`fields=列:種類:重み,…`）で比べる。
     *
     * @param string[] $a
     * @param string[] $b
     * @throws HikariKitDoitsuException spec が不正なとき
     */
    public static function pair(array $a, array $b, string $spec): PairScore
    {
        $sp = Engine::parseSpec($spec, ['fields']);
        $fields = $sp['fields'];
        [$s, $per] = Engine::score(Engine::normRow(array_values($a), $fields), Engine::normRow(array_values($b), $fields), $fields);
        $out = [];
        foreach ($fields as $i => $f) {
            $out[] = [$f[0], $per[$i]];
        }
        return new PairScore($s, $out);
    }
}
