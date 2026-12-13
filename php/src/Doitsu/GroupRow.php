<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Doitsu;

/** 束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。 */
final class GroupRow
{
    /** @var int[] */
    private $v;

    public function __construct(int $index, int $cluster, int $representative, int $representativeScore, int $partner, int $partnerScore)
    {
        $this->v = [$index, $cluster, $representative, $representativeScore, $partner, $partnerScore];
    }

    public function getIndex(): int
    {
        return $this->v[0];
    }

    public function getCluster(): int
    {
        return $this->v[1];
    }

    public function getRepresentative(): int
    {
        return $this->v[2];
    }

    public function getRepresentativeScore(): int
    {
        return $this->v[3];
    }

    public function getPartner(): int
    {
        return $this->v[4];
    }

    public function getPartnerScore(): int
    {
        return $this->v[5];
    }

    /** @return string[] */
    public function toList(): array
    {
        return array_map('strval', $this->v);
    }
}
