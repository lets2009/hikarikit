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

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_TERMS_PARSE = 'text|HK-TERMS-0001=0';

    /** @internal */
    public const LOOK_TERMS_FORMAT = 'text|HK-BIZ-0005=0 HK-BIZ-0018=0 HK-TERMS-0001=0';

    /** @internal */
    public const LOOK_TERMS_CLOSING_DATE = 'date,closing_day|HK-COM-0002=0 HK-COM-0005=1 HK-DATE-0002=0 HK-TERMS-0003=1';

    /** @internal */
    public const LOOK_TERMS_CLOSING_PERIOD = 'date,closing_day|HK-COM-0002=0 HK-COM-0005=1 HK-DATE-0002=0 HK-TERMS-0003=1';

    /** @internal */
    public const LOOK_TERMS_CLOSING_DATES = 'from_ym,to_ym,closing_day=|HK-CALC-0002=0.1 HK-TERMS-0003=2';

    /** @internal */
    public const LOOK_TERMS_FISCAL_MONTH = 'date,closing_day=,naming=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0003=1';

    /** @internal */
    public const LOOK_TERMS_FISCAL_MONTH_RANGE = 'ym,closing_day=,naming=|HK-CALC-0002=0 HK-COM-0001=2 HK-TERMS-0003=1';

    /** @internal */
    public const LOOK_TERMS_PAYMENT_DATE = 'date,terms,calendar,adjust=|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1';

    /** @internal */
    public const LOOK_TERMS_PAYMENT_DATES = 'from_ym,to_ym,terms,calendar,adjust=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CALC-0002=0.1 HK-COM-0001=4 HK-TERMS-0001=2';

    /** @internal */
    public const LOOK_TERMS_BILL_DUE_DATE = 'date,site,calendar,adjust=|HK-CAL-0001=2 HK-CAL-0003=2 HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-TERMS-0001=1';

    /** @internal */
    public const LOOK_TERMS_PRORATE = 'amount,from,to,basis=,mode=|HK-CALC-0007=1.2 HK-COM-0001=3.4 HK-COM-0002=1.2 HK-COM-0005=0 HK-TERMS-0011=0 HK-TERMS-0012=0 HK-TERMS-0013=1.2';

    /** @internal */
    public const LOOK_TERMS_PRORATE_BUSINESS = 'amount,from,to,calendar,mode=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-CALC-0007=1.2 HK-COM-0001=4 HK-COM-0002=1.2 HK-COM-0005=0 HK-TERMS-0011=0 HK-TERMS-0012=0 HK-TERMS-0013=1.2';

    /** @internal */
    public const LOOK_TERMS_CONTRACT_END = 'start,term,first_day=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1';

    /** @internal */
    public const LOOK_TERMS_WARRANTY_END = 'delivery,term|HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1';

    /** @internal */
    public const LOOK_TERMS_RENEWAL_END = 'start,term,n=,first_day=|HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1 HK-TERMS-0008=2 HK-TERMS-0009=2';

    /** @internal */
    public const LOOK_TERMS_CURRENT_TERM = 'start,term,on,first_day=|HK-COM-0001=3 HK-COM-0002=0.2 HK-DATE-0002=2 HK-TERMS-0001=1 HK-TERMS-0009=0.2 HK-TERMS-0010=0.2';

    /** @internal */
    public const LOOK_TERMS_NOTICE_DEADLINE = 'base,notice,end_mode=,calendar,adjust=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-COM-0001=2.4 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-TERMS-0001=1';

    /** @internal */
    public const LOOK_TERMS_RECUR_NEXT = 'rule,anchor,from,n=,calendar|HK-BIZ-0005=0 HK-BIZ-0014=3 HK-BIZ-0017=0 HK-BIZ-0018=0 HK-CAL-0001=4 HK-CAL-0003=4 HK-COM-0002=1.2 HK-DATE-0001=1.2 HK-DATE-0002=1.2 HK-TERMS-0008=3 HK-TERMS-0015=0';
}
