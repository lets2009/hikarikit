<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesCalendar;

use MileageTechno\HikariKit\DatesCalc\HikariKitCalcException;

/**
 * カレンダーの定義の誤り。getWhere() に場所（`yearly:2` や `weekly` など）が入る（無ければ null）。
 * 実行役の取り決めでは `!INVALID@yearly:2` と書く（場所が空文字のときも `@` は付ける。null と空は区別する）。
 */
class HikariKitCalendarException extends HikariKitCalcException
{
    /** @var string|null */
    private $where;

    public function __construct(string $kind, string $message, ?string $where = null, ?string $errorCode = null)
    {
        parent::__construct($kind, $message, $errorCode);
        $this->where = $where;
    }

    /** 誤りの場所（名前か 名前:何番目）。無ければ null */
    public function getWhere(): ?string
    {
        return $this->where;
    }

    /** 定義の誤り（INVALID）を作る */
    public static function invalidAt(?string $where = null, string $message = 'カレンダーの定義が不正です', ?string $errorCode = null): self
    {
        return new self(self::INVALID, $message . ($where !== null && $where !== '' ? '（' . $where . '）' : ''), $where, $errorCode);
    }
}
