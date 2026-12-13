<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Tsugo;

/**
 * 突合の結果の 1 行。状態、左・右の件番号（1 始まり。無い側は 0）、違った比べる項目の番号（, でつないだもの）。
 */
final class MatchRow
{
    public const MATCH = 'MATCH';
    public const DIFF = 'DIFF';
    public const LEFT = 'LEFT';
    public const RIGHT = 'RIGHT';
    public const BAD = 'BAD';

    /** @var string */
    private $status;
    /** @var int */
    private $left;
    /** @var int */
    private $right;
    /** @var string */
    private $columns;

    public function __construct(string $status, int $left, int $right, string $columns)
    {
        $this->status = $status;
        $this->left = $left;
        $this->right = $right;
        $this->columns = $columns;
    }

    public function getStatus(): string
    {
        return $this->status;
    }

    public function getLeft(): int
    {
        return $this->left;
    }

    public function getRight(): int
    {
        return $this->right;
    }

    public function getColumns(): string
    {
        return $this->columns;
    }

    /** @return string[] 状態・左の件番号・右の件番号・違った列 */
    public function toList(): array
    {
        return [$this->status, (string) $this->left, (string) $this->right, $this->columns];
    }
}
