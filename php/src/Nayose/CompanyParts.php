<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Nayose;

/** Nayose::companyParts() の結果：法人格の種類（番号）・位置・本体。 */
final class CompanyParts
{
    /** 位置：法人格が無い */
    public const POSITION_NONE = 0;
    /** 位置：名前の前（株式会社サンプル） */
    public const POSITION_FRONT = 1;
    /** 位置：名前の後ろ（サンプル株式会社） */
    public const POSITION_BACK = 2;

    /** @var int */
    private $type;
    /** @var int */
    private $position;
    /** @var string */
    private $body;

    /** @internal */
    public function __construct(int $type, int $position, string $body)
    {
        $this->type = $type;
        $this->position = $position;
        $this->body = $body;
    }

    /** 法人格の種類の番号（tests/vectors/nayose_table_corp.tsv の id）。0 は法人格なし */
    public function getType(): int
    {
        return $this->type;
    }

    /** 0 なし、1 前、2 後 */
    public function getPosition(): int
    {
        return $this->position;
    }

    /** 法人格を除いた本体（COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形） */
    public function getBody(): string
    {
        return $this->body;
    }
}
