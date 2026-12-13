<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Doitsu;

use InvalidArgumentException;

/** JP Hikari Kit 同一判定モジュールの例外。spec・列・比べる組の数が不正のときに投げる。 */
class HikariKitDoitsuException extends InvalidArgumentException
{
}
