<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Nayose;

use InvalidArgumentException;

/** JP Hikari Kit 名寄せモジュールの例外。flags・corp_mode が範囲外のとき、入力が不正な UTF-8 のときに投げる。 */
class HikariKitNayoseException extends InvalidArgumentException
{
}
