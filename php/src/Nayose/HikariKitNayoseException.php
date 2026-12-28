<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Nayose;

use InvalidArgumentException;

/** JP Hikari Kit 名寄せモジュールの例外。flags・corp_mode が範囲外のとき、入力が不正な UTF-8 のときに投げる。 */
class HikariKitNayoseException extends InvalidArgumentException
{
    /** @var string|null エラー番号（HK-NAYOSE-0001 など。一覧は docs/error-codes.md） */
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
