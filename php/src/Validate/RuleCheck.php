<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Validate;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\DatesText\DateText;
use MileageTechno\HikariKit\Migrate\Core;
use MileageTechno\HikariKit\Number\CheckDigits;
use MileageTechno\HikariKit\Number\PhoneNumbers;
use MileageTechno\HikariKit\Validate\ErrorCodes as ValidateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Validate\ErrorCodes as LookCodes;

/**
 * 検査の種類（規則）の一覧と、理由の番号・日本語、値 1 つの検査（関数 id `validate.rule.*`）。
 * Python 版 validate/rules.py の移植（仕様は 説明書_入力の検査モジュール.md）。
 */
final class RuleCheck
{
    /** @var array<int, string> */
    const REASONS = [
        101 => '必須項目が空です',
        111 => '整数ではありません',
        112 => '小数の形（桁数・小数点以下の桁数）が違います',
        113 => '日付として読めません',
        114 => '時刻として読めません',
        115 => '年月として読めません',
        116 => '真偽の値として読めません',
        117 => '郵便番号の形ではありません',
        118 => '電話番号として読めません',
        119 => 'メールアドレスの形ではありません',
        120 => '使えない文字が含まれています',
        121 => 'CP932 で表せない文字が含まれています',
        131 => '個人番号として正しくありません',
        132 => '法人番号として正しくありません',
        133 => '適格請求書発行事業者の登録番号として正しくありません',
        134 => 'GTIN（JAN）として正しくありません',
        135 => '検査数字（Luhn）が合いません',
        141 => '長すぎます',
        142 => '短すぎます',
        143 => '長さが決まりと違います',
        151 => '最小値より小さいです',
        152 => '最大値より大きいです',
        153 => '日付が早すぎます',
        154 => '日付が遅すぎます',
        161 => '形式（マスク）に合いません',
        162 => '先頭が決まりと違います',
        163 => '末尾が決まりと違います',
        171 => '選べる値にありません',
        172 => '使えない値です',
        181 => '前の列が後の列より大きいです',
        182 => '前の列が後の列以上です',
        183 => '2 つの列が同じではありません',
        184 => '2 つの列が同じです',
        185 => '値を比べられません',
        186 => '合計が各列の和と合いません',
        187 => '合計が積と合いません',
        188 => '条件の列が決まった値のとき、必須の列が空です',
        189 => 'どの列も空です（どれか 1 つは必要）',
        191 => '参照先にありません',
        201 => '合計が明細の和と合いません',
        202 => '明細に対応する合計がありません',
        203 => '金額として読めません',
    ];

    /** @var array<string, array{0: array, 1: int, 2: ?callable}>|null */
    private static $rules = null;

    private function __construct()
    {
    }

    /** 長さ（unit 0 文字・1 CP932 のバイト・2 UTF-8 のバイト）。数えられなければ null（!INVALID） */
    private static function lenOf(string $v, int $unit): ?int
    {
        try {
            return Core::textLength($v, $unit);
        } catch (\Throwable $e) {
            if (!Core::isCatch($e)) {
                throw $e;
            }
            return null;
        }
    }

    /** 日付として読んだ ISO 形式（読めなければ null）。 @internal */
    public static function dateIso(string $v): ?string
    {
        try {
            $d = DateText::parseDate(Core::strip($v));
        } catch (\Throwable $e) {
            if (!Core::isCatch($e)) {
                throw $e;
            }
            return null;
        }
        return sprintf('%04d-%02d-%02d', (int) $d->format('Y'), (int) $d->format('n'), (int) $d->format('j'));
    }

    private static function boolOk(string $v): bool
    {
        try {
            return Core::parseBool($v) !== null;
        } catch (\Throwable $e) {
            if (!Core::isCatch($e)) {
                throw $e;
            }
            return false;
        }
    }

    /**
     * 値を数として読んで、境界（[値, 桁数]）と比べる（読めなければ null）。 @internal
     *
     * @param array{0: mixed, 1: int} $bound
     */
    private static function numCmp(string $v, array $bound): ?int
    {
        try {
            return Core::decCmp(Core::readNumber($v, 0), $bound);
        } catch (\Throwable $e) {
            if (!Core::isCatch($e)) {
                throw $e;
            }
            return null;
        }
    }

    /**
     * 種類 -> [引数の仕様, 理由の番号, 検査 f(値, 引数…) -> 真なら合格]。in / notin は引数が 1 個以上の可変長（仕様が 'list'）。
     *
     * @internal
     * @return array<string, array{0: mixed, 1: int, 2: ?callable}>
     */
    public static function rules(): array
    {
        if (self::$rules !== null) {
            return self::$rules;
        }
        $I = function (int $lo, int $hi, $d = null) {
            return Core::I($lo, $hi, $d);
        };
        self::$rules = [
            'required' => [[], 101, null],
            'int' => [[], 111, function ($v) {
                return ValueCheck::isInteger($v);
            }],
            'decimal' => [[$I(1, 38), $I(0, 38)], 112, function ($v, $p, $s) {
                return ValueCheck::isDecimal($v, $p, $s);
            }],
            'date' => [[$I(0, 2, 0)], 113, function ($v, $m) {
                return ValueCheck::isDate($v, $m);
            }],
            'time' => [[$I(0, 2, 0)], 114, function ($v, $m) {
                return ValueCheck::isTime($v, $m);
            }],
            'yearmonth' => [[], 115, function ($v) {
                return ValueCheck::isYearMonth($v);
            }],
            'bool' => [[], 116, function ($v) {
                return self::boolOk($v);
            }],
            'postal' => [[$I(0, 1, 0)], 117, function ($v, $m) {
                return ValueCheck::isPostal($v, $m);
            }],
            'phone' => [[], 118, function ($v) {
                return PhoneNumbers::isValidPhone($v);
            }],
            'email' => [[$I(0, 1, 0)], 119, function ($v, $m) {
                return ValueCheck::isEmail($v, $m);
            }],
            'charset' => [[$I(1, 2047)], 120, function ($v, $c) {
                return ValueCheck::isCharset($v, $c);
            }],
            'cp932' => [[], 121, function ($v) {
                return self::lenOf($v, 1) !== null;
            }],
            'mynumber' => [[], 131, function ($v) {
                return CheckDigits::isValidMyNumber($v);
            }],
            'corpno' => [[], 132, function ($v) {
                return CheckDigits::isValidCorporateNumber($v);
            }],
            'invoice' => [[], 133, function ($v) {
                return CheckDigits::isValidInvoiceNumber($v);
            }],
            'gtin' => [[], 134, function ($v) {
                return CheckDigits::isValidGtin($v);
            }],
            'luhn' => [[], 135, function ($v) {
                return CheckDigits::isValidLuhn($v);
            }],
            'maxlen' => [[$I(0, Core::MAX_LEN), $I(0, 2, 0)], 141, function ($v, $n, $u) {
                $l = self::lenOf($v, $u);
                return $l !== null && $l <= $n;
            }],
            'minlen' => [[$I(0, Core::MAX_LEN), $I(0, 2, 0)], 142, function ($v, $n, $u) {
                $l = self::lenOf($v, $u);
                return $l !== null && $l >= $n;
            }],
            'len' => [[$I(0, Core::MAX_LEN), $I(0, 2, 0)], 143, function ($v, $n, $u) {
                return self::lenOf($v, $u) === $n;
            }],
            'min' => [['dec'], 151, function ($v, $b) {
                $c = self::numCmp($v, $b);
                return $c === 0 || $c === 1;
            }],
            'max' => [['dec'], 152, function ($v, $b) {
                $c = self::numCmp($v, $b);
                return $c === 0 || $c === -1;
            }],
            'datemin' => [['date'], 153, function ($v, $b) {
                $d = self::dateIso($v);
                return $d !== null && strcmp($d, $b) >= 0;
            }],
            'datemax' => [['date'], 154, function ($v, $b) {
                $d = self::dateIso($v);
                return $d !== null && strcmp($d, $b) <= 0;
            }],
            'mask' => [['mask'], 161, function ($v, $m) {
                return ValueCheck::matchesMask($v, $m);
            }],
            'prefix' => [[Core::SN(Core::REQ)], 162, function ($v, $p) {
                return Str::startsWith($v, $p);
            }],
            'suffix' => [[Core::SN(Core::REQ)], 163, function ($v, $p) {
                return Str::endsWith($v, $p);
            }],
            'in' => [['list'], 171, function ($v, ...$xs) {
                return in_array($v, $xs, true);
            }],
            'notin' => [['list'], 172, function ($v, ...$xs) {
                return !in_array($v, $xs, true);
            }],
        ];
        return self::$rules;
    }

    /**
     * 規則の引数を読んで整える（知らない種類・引数の数・範囲の誤りは !INVALID）。 @internal
     *
     * @param string[] $params
     * @return array<int, mixed>
     */
    public static function normRuleParams(string $kind, array $params): array
    {
        $rules = self::rules();
        if (!array_key_exists($kind, $rules)) {
            throw Err::invalid(null, '不正な値です', ValidateErrorCodes::UNKNOWN_RULE);
        }
        $spec = $rules[$kind][0];
        if ($spec === ['list']) {
            if (count($params) === 0) {
                throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_RULE_PARAM);
            }
            return array_values($params);
        }
        if (count($params) > count($spec)) {
            throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_RULE_PARAM);
        }
        $out = [];
        foreach ($spec as $i => $sp) {
            if ($i >= count($params)) {
                if (is_array($sp) && $sp[0] === 'int' && $sp[3] !== null) {
                    $out[] = $sp[3];
                    continue;
                }
                throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_RULE_PARAM);
            }
            $p = $params[$i];
            if ($sp === 'dec') {
                $out[] = Core::readNumber($p, 0);
            } elseif ($sp === 'date') {
                if (ValueCheck::dateParts($p, '-') === null) {
                    throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_RULE_PARAM);
                }
                $out[] = $p;
            } elseif ($sp === 'mask') {
                ValueCheck::maskParse($p);
                if ($p === '') {
                    throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_MASK);
                }
                $out[] = $p;
            } elseif ($sp[0] === 'int') {
                if (!Core::isDig($p) || strlen($p) > 9 || !($sp[1] <= (int) $p && (int) $p <= $sp[2])) {
                    throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_RULE_PARAM);
                }
                $out[] = (int) $p;
            } else {
                if ($p === '' && !$sp[2]) {
                    throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_RULE_PARAM);
                }
                $out[] = $p;
            }
        }
        if ($kind === 'decimal' && $out[1] > $out[0]) {
            throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_RULE_PARAM);
        }
        return $out;
    }

    /**
     * 検査 1 つを実行する。 @internal
     *
     * @param array<int, mixed> $p
     */
    public static function runRule(string $kind, string $v, array $p): bool
    {
        $f = self::rules()[$kind][2];
        return (bool) $f($v, ...$p);
    }

    /**
     * 検査の定義（規則の表）を列ごとにまとめる。誤りは !INVALID@rules:何番目。 @internal
     *
     * @param array<int, string[]> $rules
     * @return array<int, array<int, array{0: string, 1: array}>> 列 => [[種類, 引数], …]
     */
    public static function prepRules(array $rules): array
    {
        if (count($rules) > 10000) {
            throw Err::range('範囲の外です', ValidateErrorCodes::TOO_MANY_RULES);
        }
        $cols = [];
        $i = 0;
        foreach ($rules as $r) {
            $i++;
            $w = 'rules:' . $i;
            if (count($r) < 2 || !Core::isDig($r[0]) || strlen($r[0]) > 4 || $r[0][0] === '0' || (int) $r[0] > Core::MAX_COLS) {
                throw Err::invalid($w, '不正な値です', ValidateErrorCodes::BAD_RULE_ROW);
            }
            try {
                $p = self::normRuleParams($r[1], array_slice($r, 2));
            } catch (\Throwable $e) {
                if (!Core::isCatch($e)) {
                    throw $e;
                }
                throw Err::invalid($w, '不正な値です', $e->getKind() === 'INVALID' ? $e->getErrorCode() : ValidateErrorCodes::BAD_RULE_ROW);
            }
            $cols[(int) $r[0]][] = [$r[1], $p];
        }
        return $cols;
    }

    /**
     * 理由の番号と日本語の一覧
     *
     * @return array<int, string[]>
     */
    public static function reasons(): array
    {
        $out = [];
        foreach (self::REASONS as $k => $v) {
            $out[] = [(string) $k, $v];
        }
        return $out;
    }

    /**
     * 値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）
     *
     * @param string[] $params
     */
    public static function checkValue(string $text, string $kind, array $params): int
    {
        try {
            $p = self::normRuleParams($kind, $params);
            if ($kind === 'required') {
                return Core::strip($text) === '' ? 101 : 0;
            }
            if (Core::strip($text) === '') {
                return 0;
            }
            try {
                $ok = self::runRule($kind, $text, $p);
            } catch (\Throwable $e) {
                if (!Core::isCatch($e)) {
                    throw $e;
                }
                $ok = false;
            }
            return $ok ? 0 : self::rules()[$kind][1];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RULE_CHECK_VALUE, [$text, $kind, $params]);
        }
    }

    /**
     * 検査の定義の誤りを調べる
     *
     * @param array<int, string[]> $rules
     */
    public static function checkRules(array $rules): int
    {
        try {
            self::prepRules($rules);
            return count($rules);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RULE_CHECK_RULES, [$rules]);
        }
    }
}
