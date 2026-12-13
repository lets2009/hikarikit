<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Money;

/** 税率ごとの合計 */
final class RateTotal
{
    /** @var int */
    private $rate;
    /** @var int */
    private $net;
    /** @var int */
    private $tax;
    /** @var int */
    private $gross;

    public function __construct(int $rate, int $net, int $tax, int $gross)
    {
        $this->rate = $rate;
        $this->net = $net;
        $this->tax = $tax;
        $this->gross = $gross;
    }

    public function rate(): int
    {
        return $this->rate;
    }

    /** 税抜の合計 */
    public function net(): int
    {
        return $this->net;
    }

    /** 消費税 */
    public function tax(): int
    {
        return $this->tax;
    }

    /** 税込の合計 */
    public function gross(): int
    {
        return $this->gross;
    }
}
