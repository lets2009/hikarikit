<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesCalc;

use MileageTechno\HikariKit\Dates\HikariKitDateException;

/**
 * 日付の拡充（dates_calc・dates_text・dates_calendar・koyomi）の例外。
 * 日付モジュールの HikariKitDateException の一種で、getKind() が RANGE / INVALID / PARSE を返す。
 */
class HikariKitCalcException extends HikariKitDateException
{
}
