<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Number;

use InvalidArgumentException;

/** 検査用数字を計算できない入力、整形できない番号（桁数違い・数字以外を含む・不正な UTF-8 など） */
class HikariKitNumberException extends InvalidArgumentException
{
}
