<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates;

use InvalidArgumentException;

/**
 * JP Hikari Kit 日付モジュールの例外。
 * getKind() で原因の種類が分かる（C 版のエラー番号と対応）。
 */
class HikariKitDateException extends InvalidArgumentException
{
    /** 対応範囲の外（C 版 UF_ERR_RANGE） */
    const RANGE = 'RANGE';
    /** 存在しない日付・元号の期間外・不正な引数（C 版 UF_ERR_INVALID） */
    const INVALID = 'INVALID';
    /** 文字列を読み取れない（C 版 UF_ERR_PARSE） */
    const PARSE = 'PARSE';

    /** @var string */
    private $kind;

    /** @var string|null エラー番号（HK-DATE-0001 など。一覧は docs/error-codes.md） */
    private $errorCode;

    public function __construct(string $kind, string $message, ?string $errorCode = null)
    {
        parent::__construct($errorCode !== null ? '[' . $errorCode . '] ' . $message : $message);
        $this->kind = $kind;
        $this->errorCode = $errorCode;
    }

    /** エラー番号。無ければ null（文面の先頭にも付く）。PHP 標準の getCode() は使わない */
    public function getErrorCode(): ?string
    {
        return $this->errorCode;
    }

    /** 'RANGE' / 'INVALID' / 'PARSE' */
    public function getKind(): string
    {
        return $this->kind;
    }
}
