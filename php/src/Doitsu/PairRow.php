<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Doitsu;

/** しきい値以上だった組。a < b（件番号。1 始まり）。 */
final class PairRow
{
    /** @var int */
    private $a;
    /** @var int */
    private $b;
    /** @var int */
    private $score;
    /** @var string */
    private $detail;

    public function __construct(int $a, int $b, int $score, string $detail)
    {
        $this->a = $a;
        $this->b = $b;
        $this->score = $score;
        $this->detail = $detail;
    }

    public function getA(): int
    {
        return $this->a;
    }

    public function getB(): int
    {
        return $this->b;
    }

    public function getScore(): int
    {
        return $this->score;
    }

    public function getDetail(): string
    {
        return $this->detail;
    }

    /** @return string[] */
    public function toList(): array
    {
        return [(string) $this->a, (string) $this->b, (string) $this->score, $this->detail];
    }
}
