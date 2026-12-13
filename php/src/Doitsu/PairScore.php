<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Doitsu;

/** 2 件の点数。項目ごとの点は `[列, 点または null]` の並び（null は比べなかった項目）。 */
final class PairScore
{
    /** @var int */
    private $score;
    /** @var array<int, array{0:int, 1:?int}> */
    private $fields;

    /** @param array<int, array{0:int, 1:?int}> $fields */
    public function __construct(int $score, array $fields)
    {
        $this->score = $score;
        $this->fields = $fields;
    }

    public function getScore(): int
    {
        return $this->score;
    }

    /** @return array<int, array{0:int, 1:?int}> */
    public function getFields(): array
    {
        return $this->fields;
    }

    /** 項目ごとの点を `列:点` を `,` でつないだ文字列にする（比べなかった項目は `列:-`）。 */
    public function detail(): string
    {
        $out = [];
        foreach ($this->fields as $f) {
            $out[] = $f[0] . ':' . ($f[1] === null ? '-' : (string) $f[1]);
        }
        return implode(',', $out);
    }

    public function __toString(): string
    {
        return $this->score . '|' . $this->detail();
    }
}
