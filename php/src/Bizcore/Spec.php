<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Bizcore;

use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;

/**
 * spec（`名前=値;名前=値`）の読み取り。拡充の新しいモジュールはすべてこの決まりで読む（docs/porting-guide-4.md §3）。
 *
 * 決まり:
 *   - 空の文字列は空の指定。要素は `;` で区切る。空の要素（`;;`・末尾の `;`）は読み飛ばす。空白は取り除かない（値の一部）。
 *   - `=` の無い要素・名前が空の要素は `!INVALID@spec`。
 *   - 知らない名前・同じ名前が 2 回は `!INVALID@名前`。
 *   - 値の誤り（数の形・範囲）・必須の名前が無いときは `!INVALID@名前`。
 *   - 数は ASCII の数字だけ（`-?[0-9]+`・18 桁まで。小数は `-?[0-9]+(\.[0-9]+)?`）。
 */
final class Spec
{
    /** 「既定値なし」の印（spec に無ければ !INVALID@名前） */
    const REQUIRED = "\0REQUIRED\0";

    private function __construct()
    {
    }

    /**
     * spec を [名前 => 値の文字列] にする（名前の並びは書いた順）。
     *
     * @param string[] $allowed
     * @param string[] $required
     * @return array<string, string>
     */
    public static function parse(string $text, array $allowed, array $required = [], string $where = 'spec'): array
    {
        $out = [];
        if ($text !== '') {
            foreach (explode(';', $text) as $part) {
                if ($part === '') {
                    continue;
                }
                $eq = strpos($part, '=');
                if ($eq === false || $eq === 0) {
                    throw Err::invalid($where, 'spec の書き方が不正です', BizcoreErrorCodes::SPEC_SYNTAX);
                }
                $name = Str::sub($part, 0, $eq);
                $value = Str::sub($part, $eq + 1);
                if (!in_array($name, $allowed, true) || array_key_exists($name, $out)) {
                    throw Err::invalid($name, 'spec の名前が不正です', BizcoreErrorCodes::SPEC_UNKNOWN_NAME);
                }
                $out[$name] = $value;
            }
        }
        foreach ($required as $name) {
            if (!array_key_exists($name, $out)) {
                throw Err::invalid($name, 'spec に必要な名前がありません', BizcoreErrorCodes::SPEC_MISSING_NAME);
            }
        }
        return $out;
    }

    /**
     * spec の整数。無ければ default（REQUIRED なら !INVALID@名前）。形・範囲の誤りは !INVALID@名前（rangeIsError なら hi を超えたときだけ !RANGE）。
     *
     * @param array<string, string> $spec
     * @param mixed $default
     * @return mixed
     */
    public static function int(array $spec, string $name, ?int $lo = null, ?int $hi = null, $default = self::REQUIRED, bool $rangeIsError = false)
    {
        if (!array_key_exists($name, $spec)) {
            if ($default === self::REQUIRED) {
                throw Err::invalid($name, 'spec に必要な名前がありません', BizcoreErrorCodes::SPEC_MISSING_NAME);
            }
            return $default;
        }
        return Arith::parseAsciiInt($spec[$name], $lo, $hi, $name, $rangeIsError);
    }

    /**
     * spec の小数（10^scale 倍の整数）。無ければ default。形の誤り・桁の超過は !INVALID@名前。
     *
     * @param array<string, string> $spec
     * @param mixed $default
     * @return mixed
     */
    public static function decimal(array $spec, string $name, int $scale, bool $allowNeg = false, $default = self::REQUIRED, ?int $maxIntDigits = null)
    {
        if (!array_key_exists($name, $spec)) {
            if ($default === self::REQUIRED) {
                throw Err::invalid($name, 'spec に必要な名前がありません', BizcoreErrorCodes::SPEC_MISSING_NAME);
            }
            return $default;
        }
        return Decimal::parseDecimal($spec[$name], $scale, $allowNeg, $name, $maxIntDigits);
    }
}
