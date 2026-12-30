<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Migrate;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Dates\Wareki;
use MileageTechno\HikariKit\DatesText\DateText;
use MileageTechno\HikariKit\Nayose\Nayose;
use MileageTechno\HikariKit\Number\CheckDigits;
use MileageTechno\HikariKit\Number\PhoneNumbers;
use MileageTechno\HikariKit\Text\Cp932;
use MileageTechno\HikariKit\Text\Kana;
use MileageTechno\HikariKit\Migrate\ErrorCodes as MigrateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Migrate\ErrorCodes as LookCodes;

/**
 * 変換の種類（kind）を名前で選ぶ値・列・表の一括変換と、桁あふれの検出（仕様は 説明書_データ移行モジュール.md）。
 * Python 版 migrate/convert.py の移植（関数 id migrate.convert.*）。
 *
 * 既存のモジュール（カナ・名寄せ・電話番号・和暦・日付の読み書き・CP932・検査数字）の関数を、種類の名前で呼べる。
 */
final class Convert
{
    /** 桁あふれの検出の種類 → 数の引数の個数 */
    const LIMIT_KINDS = ['chars' => 1, 'cp932' => 1, 'utf8' => 1, 'decimal' => 2, 'int' => 2];

    private function __construct()
    {
    }

    /**
     * 変換の種類: 名前 => [引数の仕様, 読み取りの種類か（空なら空のまま）, 関数 または null]
     * 引数の仕様: I(下, 上, 既定) 整数・S(既定) 文字列（空を許す）・SN(既定) 文字列（空は不可）・E([候補], 既定) 候補から選ぶ
     *
     * @internal
     * @return array<string, array{0: array, 1: bool, 2: ?callable}>
     */
    public static function kinds_(): array
    {
        static $k = null;
        if ($k !== null) {
            return $k;
        }
        $nay = function (string $name) {
            return function ($t, ...$a) use ($name) {
                return Core::lib([Nayose::class, $name], $t, ...$a);
            };
        };
        $k = [
            'copy' => [[], false, function ($t) {
                return $t;
            }],
            'trim' => [[], false, function ($t) {
                return Core::strip($t);
            }],
            'const' => [[Core::S(Core::REQ)], false, function ($t, $v) {
                return $v;
            }],
            'default' => [[Core::S(Core::REQ)], false, function ($t, $v) {
                return Core::isBlank($t) ? $v : $t;
            }],
            'blank' => [[], false, function ($t) {
                return Core::isBlank($t) ? '' : $t;
            }],
            'upper' => [[], false, function ($t) {
                return strtr($t, 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ');
            }],
            'lower' => [[], false, function ($t) {
                return Core::asciiLower($t);
            }],
            'substr' => [[Core::I(1, Core::MAX_LEN), Core::I(0, Core::MAX_LEN)], false, function ($t, $a, $n) {
                return Value::substr($t, $a, $n);
            }],
            'split' => [[Core::SN(Core::REQ), Core::I(1, Core::MAX_LEN)], false, function ($t, $d, $i) {
                return Value::splitPart($t, $d, $i);
            }],
            'pad' => [[Core::I(0, Core::MAX_LEN), Core::S('0'), Core::E(['L', 'R'], 'L')], false,
                function ($t, $w, $fch, $side) {
                    return Value::pad($t, $w, $fch, $side === 'L' ? 0 : 1);
                }],
            'replace' => [[Core::SN(Core::REQ), Core::S(Core::REQ)], false, function ($t, $a, $b) {
                return str_replace($a, $b, $t);
            }],
            'digits' => [[], false, function ($t) {
                return preg_replace('/[^0-9]/', '', Core::foldWidth($t));
            }],
            'fit' => [[Core::I(1, Core::MAX_LEN), Core::E(['chars', 'cp932', 'utf8'], 'chars'), Core::E(['cut', 'error'], 'cut')], false,
                function ($t, $mx, $unit, $mode) {
                    return Value::fitText(
                        $t,
                        $mx,
                        (int) array_search($unit, ['chars', 'cp932', 'utf8'], true),
                        (int) array_search($mode, ['cut', 'error'], true)
                    );
                }],
            'bool' => [[Core::S('true'), Core::S('false')], true, function ($t, $yes, $no) {
                return Core::parseBool($t) ? $yes : $no;
            }],
            'number' => [[Core::I(0, 2, 0)], true, function ($t, $mode) {
                return Value::parseNumber($t, $mode);
            }],
            'scale' => [[Core::I(0, 18), Core::I(0, 3, 1)], true, function ($t, $s, $m) {
                return Value::setScale($t, $s, $m);
            }],
            'decimal' => [[Core::I(1, 38), Core::I(0, 38), Core::I(0, 3, 1)], true, function ($t, $p, $s, $m) {
                return Value::fitDecimal($t, $p, $s, $m);
            }],
            'int' => [[Core::E(['8', '16', '32', '64'], '64'), Core::E(['0', '1'], '1')], true, function ($t, $b, $sg) {
                return Value::fitInt($t, (int) $b, $sg === '1');
            }],
            'date' => [[], true, function ($t) {
                return self::parseDate($t)->format('Y-m-d');
            }],
            'wareki' => [[], true, function ($t) {
                return Core::lib([Wareki::class, 'parse'], Core::strip($t))->format('Y-m-d');
            }],
            'date_format' => [[Core::SN(Core::REQ)], true, function ($t, $p) {
                return DateText::formatDate(self::parseDate($t), $p);
            }],
            'year_month' => [[], true, function ($t) {
                return DateText::parseYearMonth(Core::strip($t));
            }],
            'wareki_format' => [[Core::I(0, 3, 0)], true, function ($t, $style) {
                $d = self::parseDate($t);
                return Core::lib([Wareki::class, 'format'], $d, $style);
            }],
            'hankaku' => [[Core::I(0, 15, 15)], false, function ($t, $flags) {
                return Core::lib([Kana::class, 'toHankaku'], $t, $flags);
            }],
            'zenkaku' => [[Core::I(0, 15, 15)], false, function ($t, $flags) {
                return Core::lib([Kana::class, 'toZenkaku'], $t, $flags);
            }],
            'hira2kata' => [[], false, function ($t) {
                return Core::lib([Kana::class, 'hiraganaToKatakana'], $t);
            }],
            'kata2hira' => [[], false, function ($t) {
                return Core::lib([Kana::class, 'katakanaToHiragana'], $t);
            }],
            'nayose_text' => [[Core::I(0, 255, 63)], false, $nay('normalizeText')],
            'nayose_company' => [[Core::I(0, 255, 63), Core::I(0, 2, 0)], false, $nay('normalizeCompany')],
            'nayose_person' => [[Core::I(0, 255, 63)], false, $nay('normalizePerson')],
            'nayose_kana' => [[Core::I(0, 255, 63)], false, $nay('normalizeKana')],
            'nayose_address' => [[Core::I(0, 255, 63)], false, $nay('normalizeAddress')],
            'kanji' => [[], false, $nay('standardKanji')],
            'phone' => [[], true, function ($t) {
                return Core::lib([PhoneNumbers::class, 'formatPhone'], Core::strip($t));
            }],
            'postal' => [[], true, function ($t) {
                return Core::lib([PhoneNumbers::class, 'formatPostalCode'], Core::strip($t));
            }],
            'cp932_safe' => [[], false, function ($t) {
                return Core::lib([Cp932::class, 'toCp932Safe'], $t);
            }],
            'code_normalize' => [[], false, function ($t) {
                return Core::lib([CheckDigits::class, 'normalize'], $t);
            }],
            'concat' => [[Core::S('')], false, null],       // 複数の元の列をつなぐ（apply だけ）
        ];
        return $k;
    }

    private static function parseDate(string $t)
    {
        return DateText::parseDate(Core::strip($t));
    }

    /**
     * 引数の並びを検査して、既定値を補った型つきの並びにする。誤りは !INVALID。
     *
     * @param string[] $params
     * @return array<int, mixed>
     */
    public static function normParams(string $kind, array $params): array
    {
        $kinds = self::kinds_();
        if (!array_key_exists($kind, $kinds)) {
            throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_PARAM);
        }
        $spec = $kinds[$kind][0];
        $params = array_values($params);
        if (count($params) > count($spec)) {
            throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_PARAM);
        }
        $out = [];
        foreach ($spec as $i => $sp) {
            if ($i < count($params)) {
                $p = $params[$i];
                if ($sp[0] === 'int') {
                    if (!Core::isDig($p) || strlen($p) > 9 || (int) $p < $sp[1] || (int) $p > $sp[2]) {
                        throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_PARAM);
                    }
                    $out[] = (int) $p;
                } elseif ($sp[0] === 'enum') {
                    if (!in_array($p, $sp[1], true)) {
                        throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_PARAM);
                    }
                    $out[] = $p;
                } else {
                    if ($p === '' && !$sp[2]) {
                        throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_PARAM);
                    }
                    $out[] = $p;
                }
            } else {
                if ($sp[0] === 'int') {
                    $d = $sp[3];
                } elseif ($sp[0] === 'enum') {
                    $d = $sp[2];
                } else {
                    $d = $sp[1];
                }
                if ($d === null) {
                    throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_PARAM);
                }
                $out[] = $d;
            }
        }
        if ($kind === 'decimal' && $out[1] > $out[0]) {
            throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_PARAM);
        }
        return $out;
    }

    /** @param string[] $params */
    public static function convertValue(string $text, string $kind, array $params): string
    {
        $p = self::normParams($kind, $params);
        $k = self::kinds_()[$kind];
        if ($k[2] === null) {
            throw Err::invalid(null, '不正な値です', MigrateErrorCodes::CONCAT_NEEDS_TABLE);
        }
        if ($k[1] && Core::isBlank($text)) {
            return '';
        }
        Core::surrogateFree($text);
        return $k[2]($text, ...$p);
    }

    // ---- 定義の表 `新しい列の名前|元の列|種類|引数…`
    /**
     * @param array<int, string[]> $defs
     * @return array<int, array{0: string, 1: int[], 2: string, 3: array}>
     */
    private static function prepDefs(array $defs, int $ncols): array
    {
        if (count($defs) > Core::MAX_COLS) {
            throw Err::range('範囲の外です', MigrateErrorCodes::TOO_MANY_RULES);
        }
        if (count($defs) === 0) {
            throw Err::invalid('defs:0', '不正な値です', MigrateErrorCodes::EMPTY_DEFS);
        }
        $kinds = self::kinds_();
        $rules = [];
        $i = 0;
        foreach ($defs as $r) {
            $i++;
            $w = 'defs:' . $i;
            if (count($r) < 3) {
                throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_DEF_ROW);
            }
            $name = $r[0];
            $src = $r[1];
            $kind = $r[2];
            if (!array_key_exists($kind, $kinds)) {
                throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_DEF_ROW);
            }
            $srcs = [];
            if ($src === '0') {
                if ($kind !== 'const') {
                    throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_DEF_ROW);
                }
            } else {
                // つなぐ列が上限を超える定義は、ばらす前に断る（同じ場所の !INVALID なので答えは変わらない。
                // 100 万個を超える列を配列にすると PHP 7.4 の既定のメモリ 128MB を超えるため）
                if (substr_count($src, '+') + 1 > Core::MAX_LEN) {
                    throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_DEF_SOURCE);
                }
                $parts = explode('+', $src);
                if (count($parts) > 1 && $kind !== 'concat') {
                    throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_DEF_ROW);
                }
                foreach ($parts as $p) {
                    if (!Core::isDig($p) || strlen($p) > 4 || $p[0] === '0' || (int) $p > Core::MAX_COLS) {
                        throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_DEF_SOURCE);
                    }
                    if ($ncols && (int) $p > $ncols) {
                        throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_DEF_SOURCE);
                    }
                    $srcs[] = (int) $p;
                }
                if (count($parts) > Core::MAX_LEN) {
                    throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_DEF_SOURCE);
                }
            }
            if ($kind === 'const' && $src !== '0' && count($srcs) !== 1) {
                throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_DEF_ROW);
            }
            try {
                $params = self::normParams($kind, array_slice($r, 3));
            } catch (\Throwable $e) {
                if (Core::isCatch($e)) {
                    throw Err::invalid($w, '不正な値です', $e->getErrorCode());
                }
                throw $e;
            }
            $rules[] = [$name, $srcs, $kind, $params];
        }
        return $rules;
    }

    /**
     * @param string[] $row
     * @param array{0: string, 1: int[], 2: string, 3: array} $rule
     */
    private static function applyRule(array $row, array $rule): string
    {
        list(, $srcs, $kind, $params) = $rule;
        if ($kind === 'concat') {
            $cells = [];
            foreach ($srcs as $c) {
                Core::surrogateFree(Core::cell($row, $c));
            }
            foreach ($srcs as $c) {
                $cells[] = Core::cell($row, $c);
            }
            return implode($params[0], $cells);
        }
        $text = count($srcs) > 0 ? Core::cell($row, $srcs[0]) : '';
        $spec = self::kinds_()[$kind];
        if ($spec[1] && Core::isBlank($text)) {
            return '';
        }
        Core::surrogateFree($text);
        return $spec[2]($text, ...$params);
    }

    /**
     * @param array<int, string[]> $table
     * @param array $rules
     * @param ?array $errs 誤りの一覧（null でなければ集めるだけ）
     * @return array<int, string[]>
     */
    private static function convertTable(array $table, array $rules, int $header, int $onError, ?array &$errs): array
    {
        Core::checkTable($table);
        $out = [];
        if ($header && count($table) > 0) {
            $h = [];
            foreach ($rules as $r) {
                $h[] = $r[0];
            }
            $out[] = $h;
        }
        $ri = 0;
        foreach ($table as $row) {
            $ri++;
            if ($header && $ri === 1) {
                continue;
            }
            $new = [];
            $k = 0;
            foreach ($rules as $rule) {
                $k++;
                try {
                    $new[] = self::applyRule($row, $rule);
                } catch (\Throwable $e) {
                    if (!Core::isCatch($e)) {
                        throw $e;
                    }
                    if ($errs !== null) {
                        $src = count($rule[1]) > 0 ? Core::cell($row, $rule[1][0]) : '';
                        $errs[] = [(string) $ri, (string) $k, $rule[0], Core::codeOf($e), $src];
                    }
                    if ($errs === null && $onError === 0) {
                        throw Core::at($e, $ri . ':' . $k);
                    }
                    if ($onError === 2 && count($rule[1]) > 0) {
                        $new[] = Core::cell($row, $rule[1][0]);
                    } else {
                        $new[] = '';
                    }
                }
            }
            $out[] = $new;
        }
        return $out;
    }

    /** @return int[] [header, on_error] */
    private static function convOpts(string $options): array
    {
        $o = Core::parseOpts($options, ['header', 'on_error']);
        return [Core::optInt($o, 'header', 0, 1, 0), Core::optInt($o, 'on_error', 0, 2, 0)];
    }

    // ---- 公開 API（関数 id migrate.convert.*）

    /**
     * 値を 1 つ、名前で選んだ変換にかける
     *
     * @param string[] $params
     */
    public static function value(string $text, string $kind, array $params): string
    {
        try {
            return self::convertValue($text, $kind, $params);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CONVERT_VALUE, [$text, $kind, $params]);
        }
    }

    /**
     * 変換の種類の一覧
     *
     * @return string[]
     */
    public static function kinds(): array
    {
        $names = array_map('strval', array_keys(self::kinds_()));
        sort($names, SORT_STRING);
        return $names;
    }

    /**
     * 表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する
     *
     * @param array<int, string[]> $table
     * @param array<int, string[]> $defs
     * @return array<int, string[]>
     */
    public static function apply(array $table, array $defs, string $options): array
    {
        try {
            list($header, $onError) = self::convOpts($options);
            $rules = self::prepDefs($defs, Core::width($table));
            $errs = null;
            return self::convertTable($table, $rules, $header, $onError, $errs);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CONVERT_APPLY, [$table, $defs, $options]);
        }
    }

    /** 変換の定義の誤りを調べる（定義の数を返す）
     *
     * @param array<int, string[]> $defs
     */
    public static function checkDefs(array $defs, int $ncols): int
    {
        try {
            if ($ncols < 0) {
                throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_ARGUMENT);
            }
            return count(self::prepDefs($defs, $ncols));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CONVERT_CHECK_DEFS, [$defs, $ncols]);
        }
    }

    /**
     * 変換で誤りになったセルの一覧（移行の報告書の材料）
     *
     * @param array<int, string[]> $table
     * @param array<int, string[]> $defs
     * @return array<int, string[]>
     */
    public static function errors(array $table, array $defs, string $options): array
    {
        try {
            list($header) = self::convOpts($options);
            $rules = self::prepDefs($defs, Core::width($table));
            $errs = [];
            self::convertTable($table, $rules, $header, 1, $errs);
            return $errs;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CONVERT_ERRORS, [$table, $defs, $options]);
        }
    }

    /**
     * 表の 1 列だけを変換する
     *
     * @param array<int, string[]> $table
     * @param string[] $params
     * @return array<int, string[]>
     */
    public static function applyColumn(array $table, int $col, string $kind, array $params, string $options): array
    {
        try {
            list($header, $onError) = self::convOpts($options);
            Core::needCol($col);
            self::normParams($kind, $params);
            if (self::kinds_()[$kind][2] === null) {
                throw Err::invalid(null, '不正な値です', MigrateErrorCodes::CONCAT_NEEDS_TABLE);
            }
            Core::checkTable($table);
            $out = [];
            $ri = 0;
            foreach ($table as $row) {
                $ri++;
                if (!($header && $ri === 1)) {
                    $text = Core::cell($row, $col);
                    try {
                        $v = self::convertValue($text, $kind, $params);
                    } catch (\Throwable $e) {
                        if (!Core::isCatch($e)) {
                            throw $e;
                        }
                        if ($onError === 0) {
                            throw Core::at($e, $ri . ':' . $col);
                        }
                        $v = $onError === 2 ? $text : '';
                    }
                    if ($col > count($row)) {
                        $row = array_pad($row, $col, '');
                    }
                    $row[$col - 1] = $v;
                }
                $out[] = $row;
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CONVERT_APPLY_COLUMN, [$table, $col, $kind, $params, $options]);
        }
    }

    /**
     * 桁あふれ・文字数あふれのセルを探す
     *
     * @param array<int, string[]> $table
     * @param array<int, string[]> $limits
     * @return array<int, string[]>
     */
    public static function findOverflow(array $table, array $limits, string $options): array
    {
        try {
            $o = Core::parseOpts($options, ['header']);
            $header = Core::optInt($o, 'header', 0, 1, 0);
            $lim = self::prepLimits($limits);
            Core::checkTable($table);
            $out = [];
            $ri = 0;
            foreach ($table as $row) {
                $ri++;
                if ($header && $ri === 1) {
                    continue;
                }
                foreach ($lim as list($col, $k, $a)) {
                    $t = Core::cell($row, $col);
                    if (Core::isBlank($t) && ($k === 'decimal' || $k === 'int')) {
                        continue;
                    }
                    if ($t === '' && ($k === 'chars' || $k === 'cp932' || $k === 'utf8')) {
                        continue;
                    }
                    if ($k === 'chars' || $k === 'cp932' || $k === 'utf8') {
                        $unit = (int) array_search($k, ['chars', 'cp932', 'utf8'], true);
                        try {
                            $n = Core::textLength($t, $unit);
                        } catch (\Throwable $e) {
                            if (!Core::isCatch($e)) {
                                throw $e;
                            }
                            $out[] = [(string) $ri, (string) $col, $k, '-', (string) $a[0]];
                            continue;
                        }
                        if ($n > $a[0]) {
                            $out[] = [(string) $ri, (string) $col, $k, (string) $n, (string) $a[0]];
                        }
                    } elseif ($k === 'decimal') {
                        try {
                            Value::fitDecimal($t, $a[0], $a[1], 0);     // 小数点以下は切り捨てて入るか（整数部の桁あふれ・読めない値を見る）
                        } catch (\Throwable $e) {
                            if (!Core::isCatch($e)) {
                                throw $e;
                            }
                            $out[] = [(string) $ri, (string) $col, $k, $t, $a[0] . ',' . $a[1]];
                        }
                    } else {
                        try {
                            Value::fitInt($t, $a[0], $a[1] === 1);
                        } catch (\Throwable $e) {
                            if (!Core::isCatch($e)) {
                                throw $e;
                            }
                            $out[] = [(string) $ri, (string) $col, $k, $t, ($a[1] ? 's' : 'u') . $a[0]];
                        }
                    }
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CONVERT_FIND_OVERFLOW, [$table, $limits, $options]);
        }
    }

    /**
     * @param array<int, string[]> $limits
     * @return array<int, array{0: int, 1: string, 2: int[]}>
     */
    private static function prepLimits(array $limits): array
    {
        if (count($limits) > Core::MAX_COLS) {
            throw Err::range('範囲の外です', MigrateErrorCodes::TOO_MANY_RULES);
        }
        $out = [];
        $i = 0;
        foreach ($limits as $r) {
            $i++;
            $w = 'limits:' . $i;
            if (count($r) < 3 || !Core::isDig($r[0]) || strlen($r[0]) > 4 || $r[0][0] === '0' || (int) $r[0] > Core::MAX_COLS) {
                throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_LIMIT_ROW);
            }
            $k = $r[1];
            if (!array_key_exists($k, self::LIMIT_KINDS) || count($r) !== 2 + self::LIMIT_KINDS[$k]) {
                throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_LIMIT_ROW);
            }
            $a = [];
            for ($j = 2; $j < count($r); $j++) {
                if (!Core::isDig($r[$j]) || strlen($r[$j]) > 9) {
                    throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_LIMIT_ROW);
                }
                $a[] = (int) $r[$j];
            }
            if (($k === 'chars' || $k === 'cp932' || $k === 'utf8') && !($a[0] >= 1 && $a[0] <= Core::MAX_LEN)) {
                throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_LIMIT_ROW);
            }
            if ($k === 'decimal' && !($a[0] >= 1 && $a[0] <= 38 && $a[1] >= 0 && $a[1] <= $a[0])) {
                throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_LIMIT_ROW);
            }
            if ($k === 'int' && !(in_array($a[0], [8, 16, 32, 64], true) && ($a[1] === 0 || $a[1] === 1))) {
                throw Err::invalid($w, '不正な値です', MigrateErrorCodes::BAD_LIMIT_ROW);
            }
            $out[] = [(int) $r[0], $k, $a];
        }
        return $out;
    }
}
