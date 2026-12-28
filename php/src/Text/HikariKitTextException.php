<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Text;

use InvalidArgumentException;

/**
 * JP Hikari Kit 文字モジュールの例外。
 * getIndex() で、変換できなかった文字の位置（入力のコードポイント位置、0 始まり）が分かる。
 * 入力が不正な UTF-8 のときも、この例外で最初の不正なバイト列の位置を返す。
 */
class HikariKitTextException extends InvalidArgumentException
{
    /** @var int */
    private $index;

    /** @var string|null エラー番号（HK-TEXT-0001 など。一覧は docs/error-codes.md） */
    private $errorCode;

    public function __construct(int $index, string $message, ?string $errorCode = null)
    {
        parent::__construct($errorCode !== null ? '[' . $errorCode . '] ' . $message : $message);
        $this->errorCode = $errorCode;
        $this->index = $index;
    }

    /** 変換できなかった文字の位置（コードポイント単位・0 始まり） */
    public function getIndex(): int
    {
        return $this->index;
    }

    /** エラー番号。無ければ null（文面の先頭にも付く）。PHP 標準の getCode() は使わない */
    public function getErrorCode(): ?string
    {
        return $this->errorCode;
    }
}
