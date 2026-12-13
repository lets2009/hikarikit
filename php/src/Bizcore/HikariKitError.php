<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Bizcore;

use InvalidArgumentException;

/**
 * 拡充の新しいモジュールの例外。種類（getKind）は RANGE・INVALID・PARSE・PROTOCOL、場所（getWhere）は無ければ null。
 * 実行役の取り決めでは `!INVALID@spec` のように書く（場所が空文字でも `@` は付ける。null と空を区別する）。
 * 場所を付けるのは INVALID だけ（docs/boundary-rules.md §1.2）。PROTOCOL は表の列の数の誤り（実行役では !PROTOCOL）。
 */
class HikariKitError extends InvalidArgumentException
{
    const RANGE = 'RANGE';
    const INVALID = 'INVALID';
    const PARSE = 'PARSE';
    const PROTOCOL = 'PROTOCOL';

    /** @var string */
    private $kind;
    /** @var string|null */
    private $where;

    public function __construct(string $kind, string $message = '', ?string $where = null)
    {
        parent::__construct($message !== '' ? $message : $kind);
        $this->kind = $kind;
        $this->where = $where;
    }

    public function getKind(): string
    {
        return $this->kind;
    }

    public function getWhere(): ?string
    {
        return $this->where;
    }

    /** 実行役の書き方（`!RANGE`・`!INVALID@spec` など） */
    public function code(): string
    {
        return '!' . $this->kind . ($this->where !== null ? '@' . $this->where : '');
    }
}
