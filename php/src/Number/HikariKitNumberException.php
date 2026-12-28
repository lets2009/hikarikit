<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Number;

use InvalidArgumentException;

/** 検査用数字を計算できない入力、整形できない番号（桁数違い・数字以外を含む・不正な UTF-8 など） */
class HikariKitNumberException extends InvalidArgumentException
{
    /** @var string|null エラー番号（HK-NUMBER-0001 など。一覧は docs/error-codes.md） */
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
