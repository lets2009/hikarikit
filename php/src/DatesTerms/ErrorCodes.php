<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesTerms;

/** 締め・支払い・契約の期間のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 締め・支払い・期間・サイトの書き方が読み取れません */
    public const UNREADABLE = 'HK-TERMS-0001';

    /** 一緒に使えない名前が書かれています */
    public const SPEC_KEY_NOT_ALLOWED = 'HK-TERMS-0002';

    /** 締め日・支払日の日が範囲の外です */
    public const BAD_CLOSING_DAY = 'HK-TERMS-0003';

    /** 期間・サイトの長さが不正です */
    public const BAD_TERM_LENGTH = 'HK-TERMS-0004';

    /** 期間・サイトが長すぎます */
    public const TERM_TOO_LONG = 'HK-TERMS-0005';

    /** 月度の名づけ方と締め日が合いません */
    public const NAMING_CLOSING_DAY = 'HK-TERMS-0006';

    /** 月の一覧が 1,200 か月を超えます */
    public const TOO_MANY_MONTHS = 'HK-TERMS-0007';

    /** 回数・個数が不正です */
    public const BAD_COUNT = 'HK-TERMS-0008';

    /** 更新の回数が 10,000 回を超えます */
    public const TOO_MANY_RENEWALS = 'HK-TERMS-0009';

    /** 調べる日が開始日より前です */
    public const ON_BEFORE_START = 'HK-TERMS-0010';

    /** 金額が負です */
    public const NEGATIVE_AMOUNT = 'HK-TERMS-0011';

    /** 金額が 10^12 を超えます */
    public const AMOUNT_TOO_LARGE = 'HK-TERMS-0012';

    /** 開始と終了が同じ月ではありません */
    public const NOT_SAME_MONTH = 'HK-TERMS-0013';

    /** その月に営業日がありません */
    public const NO_BUSINESS_DAY_IN_MONTH = 'HK-TERMS-0014';

    /** 繰り返しの規則の種類か値が不正です */
    public const BAD_RULE = 'HK-TERMS-0015';

    /** 探す範囲が広すぎます */
    public const SEARCH_TOO_WIDE = 'HK-TERMS-0016';
}
