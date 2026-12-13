<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Money;

/** インボイスの明細 1 行（税率と金額） */
final class InvoiceLine
{
    /** @var int */
    private $rate;
    /** @var int */
    private $amount;

    public function __construct(int $rate, int $amount)
    {
        $this->rate = $rate;
        $this->amount = $amount;
    }

    public function rate(): int
    {
        return $this->rate;
    }

    public function amount(): int
    {
        return $this->amount;
    }
}
