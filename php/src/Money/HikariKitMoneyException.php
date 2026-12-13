<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Money;

use InvalidArgumentException;

/** 範囲外の金額・不正な税率や端数処理の指定 */
class HikariKitMoneyException extends InvalidArgumentException
{
}
