<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Doitsu;

use InvalidArgumentException;

/** JP Hikari Kit 同一判定モジュールの例外。spec・列・比べる組の数が不正のときに投げる。 */
class HikariKitDoitsuException extends InvalidArgumentException
{
    /** @var string|null エラー番号（HK-DOITSU-0001 など。一覧は docs/error-codes.md） */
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
