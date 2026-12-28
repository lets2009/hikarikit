<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Money;

use InvalidArgumentException;

/** 範囲外の金額・不正な税率や端数処理の指定 */
class HikariKitMoneyException extends InvalidArgumentException
{
    /** @var string|null エラー番号（HK-MONEY-0001 など。一覧は docs/error-codes.md） */
    private $errorCode;

    public function __construct(string $message = '', ?string $errorCode = null)
    {
        parent::__construct($errorCode !== null ? '[' . $errorCode . '] ' . $message : $message);
        $this->errorCode = $errorCode;
    }

    /** エラー番号。無ければ null（文面の先頭にも付く）。PHP 標準の getCode() は使わない */
    public function getErrorCode(): ?string
    {
        return $this->errorCode;
    }
}
