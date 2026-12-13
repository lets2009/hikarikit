<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Bizcore;

/** 例外の作り方（場所 @ を付けるのは INVALID だけ。docs/boundary-rules.md §1.2） */
final class Err
{
    private function __construct()
    {
    }

    public static function range(string $message = '範囲の外です'): HikariKitError
    {
        return new HikariKitError(HikariKitError::RANGE, $message);
    }

    public static function invalid(?string $where = null, string $message = '不正な値です'): HikariKitError
    {
        return new HikariKitError(
            HikariKitError::INVALID,
            $message . ($where !== null && $where !== '' ? '（' . $where . '）' : ''),
            $where
        );
    }

    public static function parse(string $message = '読み取れません', ?string $where = null): HikariKitError
    {
        return new HikariKitError(HikariKitError::PARSE, $message, $where);
    }

    /** 表の列の数が違う（実行役では !PROTOCOL） */
    public static function shape(string $message = '表の列の数が違います'): HikariKitError
    {
        return new HikariKitError(HikariKitError::PROTOCOL, $message);
    }
}
