<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Migrate;

use MileageTechno\HikariKit\Bizcore\Big;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Spec;
use MileageTechno\HikariKit\Bizcore\Table;
use MileageTechno\HikariKit\Bizcore\Utf8;
use MileageTechno\HikariKit\Dates\HikariKitDateException;
use MileageTechno\HikariKit\Text\Cp932;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Migrate\ErrorCodes as MigrateErrorCodes;

/**
 * 移行・変換の共通の部品（migrate・codemap・reconcile_totals・delta・validate が使う内部のモジュール）。Python 版 migrate/_core.py の移植。
 *
 * 数のゆれの読み取り（readNumber）・空と真偽のゆれ・全角半角のゆれの吸収・長さの数え方・spec（オプション）の読み取りの補助・表の補助。
 * 浮動小数点は使わない。エラーは Bizcore の HikariKitError（日付の部品のエラー HikariKitDateException はそのまま通す）。
 * 値（符号つき整数）は int か Big（N の決まり: int に収まるなら int）。
 *
 * @internal
 */
final class Core
{
    const MAX_ROWS = 2000000;          // 表の行数
    const MAX_COLS = 1000;             // 列番号・定義の規則の数
    const MAX_LEN = 1000000;           // 長さ・幅・桁位置の引数
    const MAX_DIGITS = 38;             // 小数の桁数の合計
    const MAX_SCALE_SUM = 9;           // 合計の小数点以下の桁数
    const I63 = PHP_INT_MAX;           // 64 ビット符号つき整数の最大（合計の答えの範囲）
    const MAX_LIST = 1000000;          // 一覧の要素数

    /** 空白として扱う文字（前後を取る・空の判定）: 半角の空白・タブ・CR・LF と全角の空白 */
    const WS_CHARS = [' ', "\t", "\r", "\n", "\u{3000}"];

    const BLANK_TOKENS = ['', 'null', 'nil', 'n/a', '-', '--', '\\n'];
    const TRUE_TOKENS = ['1', 'y', 'yes', 'true', 't', 'on', '有', '有り', 'あり', '○', '〇', '◯', '◎', 'はい', '要', '真'];
    const FALSE_TOKENS = ['0', 'n', 'no', 'false', 'f', 'off', '無', '無し', 'なし', '×', '✕', 'いいえ', '不要', '偽'];

    /** 引数の仕様の「必須」の印（Python の REQ = None） */
    const REQ = null;

    private function __construct()
    {
    }

    /**
     * 実行役の取り決めで !RANGE などに書き直される例外か（このモジュールの例外と、日付の部品の例外）
     *
     * @phpstan-assert-if-true HikariKitError|HikariKitDateException $e
     */
    public static function isCatch(\Throwable $e): bool
    {
        return $e instanceof HikariKitError || $e instanceof HikariKitDateException;
    }

    /** エラーを実行役の書き方（`!INVALID@場所` など）にする */
    public static function codeOf(\Throwable $e): string
    {
        if (!self::isCatch($e)) {
            throw $e;
        }
        $where = method_exists($e, 'getWhere') ? $e->getWhere() : null;
        return '!' . $e->getKind() . ($where !== null ? '@' . $where : '');
    }

    /**
     * 表の where 番目（行:列）で起きたエラー e を、場所つきのエラーにする。
     * !RANGE は場所を付けない。!PARSE（欄の中身が読めない）は !INVALID@場所（docs/boundary-rules.md §1.2・§2.1: 場所 @ は !INVALID だけ）。
     *
     * @param HikariKitError|HikariKitDateException $e
     */
    public static function at(\Throwable $e, string $where): HikariKitError
    {
        $kind = $e->getKind();
        $code = $e->getErrorCode();
        if ($kind === HikariKitError::RANGE) {
            return new HikariKitError(HikariKitError::RANGE, '', null, $code);
        }
        if ($kind === HikariKitError::PARSE) {
            // 種類が !INVALID に変わるので、元の番号（!PARSE の番号）は引き継げない（番号の種類は 1 つ）
            $kind = HikariKitError::INVALID;
            $code = MigrateErrorCodes::CELL_UNREADABLE;
        }
        return new HikariKitError($kind, '', $where, $code);
    }

    /**
     * 既存のモジュールの関数を呼ぶ。そのモジュールの例外（InvalidArgumentException の仲間）は !INVALID にする
     * （日付・このモジュールの例外はそのまま）。
     *
     * @param mixed ...$args
     * @return mixed
     */
    public static function lib(callable $f, ...$args)
    {
        try {
            return $f(...$args);
        } catch (HikariKitError | HikariKitDateException $e) {
            throw $e;
        } catch (\InvalidArgumentException $e) {
            throw Err::invalid(null, '不正な値です', method_exists($e, 'getErrorCode') ? $e->getErrorCode() : null);
        }
    }

    public static function foldWidth(string $s): string
    {
        return Table::fullwidthAsciiToHalf($s);
    }

    /**
     * `名前=値;…`（Spec::parse と同じ決まり）
     *
     * @param string[] $allowed
     * @param string[] $required
     * @return array<string, string>
     */
    public static function parseOpts(string $spec, array $allowed, array $required = []): array
    {
        return Spec::parse($spec, $allowed, $required);
    }

    /**
     * spec の整数（`-?[0-9]+`・18 桁まで）。無ければ default。形・範囲の誤りは !INVALID@名前。
     *
     * @param array<string, string> $o
     * @param mixed $default
     * @return mixed
     */
    public static function optInt(array $o, string $name, ?int $lo, ?int $hi, $default)
    {
        return Spec::int($o, $name, $lo, $hi, $default);
    }

    /**
     * `1,3,5` の列番号の並び（1〜1000・重なりなし）。無ければ null。誤りは !INVALID@名前。
     *
     * @param array<string, string> $o
     * @return int[]|null
     */
    public static function optCols(array $o, string $name, int $maxn = 100): ?array
    {
        if (!array_key_exists($name, $o)) {
            return null;
        }
        return self::parseCols($o[$name], $name, $maxn);
    }

    /** 空でなく、ASCII の 0〜9 だけか */
    public static function isDig(string $s): bool
    {
        return $s !== '' && preg_match('/\A[0-9]+\z/', $s) === 1;
    }

    /** 前後の WS_CHARS を取る（Python の s.strip(WS)） */
    public static function strip(string $s): string
    {
        $n = strlen($s);
        $i = 0;
        while ($i < $n) {
            if ($s[$i] === ' ' || $s[$i] === "\t" || $s[$i] === "\r" || $s[$i] === "\n") {
                $i++;
            } elseif (Str::sub($s, $i, 3) === "\u{3000}") {
                $i += 3;
            } else {
                break;
            }
        }
        while ($n > $i) {
            $c = $s[$n - 1];
            if ($c === ' ' || $c === "\t" || $c === "\r" || $c === "\n") {
                $n--;
            } elseif ($n - 3 >= $i && Str::sub($s, $n - 3, 3) === "\u{3000}") {
                $n -= 3;
            } else {
                break;
            }
        }
        return Str::sub($s, $i, $n - $i);
    }

    /** ASCII の英大文字だけを小文字にする */
    public static function asciiLower(string $s): string
    {
        return strtr($s, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz');
    }

    /** 照合のためのキーのゆれの吸収。flags: 1 前後の空白を取る・2 全角の英数記号を半角に・4 英大文字を小文字に（この順に適用: 2 → 1 → 4） */
    public static function foldKey(string $s, int $flags): string
    {
        if (($flags & 2) !== 0) {
            $s = self::foldWidth($s);
        }
        if (($flags & 1) !== 0) {
            $s = self::strip($s);
        }
        if (($flags & 4) !== 0) {
            $s = self::asciiLower($s);
        }
        return $s;
    }

    /** @return int[] */
    public static function parseCols(string $v, string $where, int $maxn = 100): array
    {
        $parts = explode(',', $v);
        if (count($parts) > $maxn) {
            throw Err::invalid($where, '不正な値です', MigrateErrorCodes::BAD_COLUMN_LIST);
        }
        $out = [];
        foreach ($parts as $p) {
            if (!self::isDig($p) || strlen($p) > 4 || $p[0] === '0') {
                throw Err::invalid($where, '不正な値です', MigrateErrorCodes::BAD_COLUMN_LIST);
            }
            $n = (int) $p;
            if ($n < 1 || $n > self::MAX_COLS || in_array($n, $out, true)) {
                throw Err::invalid($where, '不正な値です', MigrateErrorCodes::BAD_COLUMN_LIST);
            }
            $out[] = $n;
        }
        return $out;
    }

    /** @param array<int, mixed> $t */
    public static function checkTable(array $t): void
    {
        if (count($t) > self::MAX_ROWS) {
            throw Err::range('範囲の外です', MigrateErrorCodes::TOO_MANY_ROWS);
        }
    }

    /**
     * 1 始まりの列番号のセル。行が短ければ空。
     *
     * @param string[] $row
     */
    public static function cell(array $row, int $c): string
    {
        return $c <= count($row) ? $row[$c - 1] : '';
    }

    /** @param array<int, string[]> $t */
    public static function width(array $t): int
    {
        $w = 0;
        foreach ($t as $r) {
            $w = max($w, count($r));
        }
        return $w;
    }

    public static function needCol(int $c, ?int $ncols = null): int
    {
        if ($c < 1) {
            throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_COLUMN_NUMBER);
        }
        if ($c > self::MAX_COLS) {
            throw Err::range('範囲の外です', MigrateErrorCodes::COLUMN_TOO_LARGE);
        }
        return $c;
    }

    // ---------------------------------------------------------------- 10 進数（整数部 × 10^-scale の整数で持つ）
    /**
     * 数のゆれを読んで [符号つき整数（int か Big）, 小数点以下の桁数] にする。
     *
     * 受ける形（前後の空白は無視。全角の数字・記号は半角と同じ）: `1234` `1,234`（3 桁区切りだけ）`12.50` `+5` `-5` `−5` `△5` `▲5`
     * `(1,234)` `¥1,234` `1,234円` `5-`（末尾のマイナス）`-¥5`。負の印は 1 つだけ。読めないと !PARSE、桁が 38 を超えると !RANGE。
     * mode 0 そのまま・1 整数だけ（小数点以下がすべて 0 なら落とす。0 以外があれば !INVALID）・2 小数点以下の末尾の 0 を落とす。
     *
     * @return array{0: int|Big, 1: int}
     */
    public static function readNumber(string $text, int $mode = 0): array
    {
        $s = self::foldWidth($text);
        $s = str_replace(['－', '−', '￥', '，'], ['-', '-', '¥', ','], $s);
        $s = self::strip($s);
        $neg = 0;
        if (self::startsWith($s, '(') && self::endsWith($s, ')') && strlen($s) >= 2) {
            $neg++;
            $s = self::strip(Str::sub($s, 1, strlen($s) - 2));
        }
        if (self::startsWith($s, '△') || self::startsWith($s, '▲')) {
            $neg++;
            $s = self::strip(Str::sub($s, 3));
        }
        if (self::startsWith($s, '+') || self::startsWith($s, '-')) {
            if ($s[0] === '-') {
                $neg++;
            }
            $s = self::strip(Str::sub($s, 1));
        }
        if (self::startsWith($s, '¥')) {
            $s = self::strip(Str::sub($s, 2));
            if (self::startsWith($s, '+') || self::startsWith($s, '-')) {
                if ($s[0] === '-') {
                    $neg++;
                }
                $s = self::strip(Str::sub($s, 1));
            }
        }
        if (self::endsWith($s, '円')) {
            $s = self::strip(Str::sub($s, 0, strlen($s) - 3));
        }
        if (self::endsWith($s, '-')) {
            $neg++;
            $s = self::strip(Str::sub($s, 0, strlen($s) - 1));
        }
        if ($neg > 1 || $s === '') {
            throw Err::parse('読み取れません', null, MigrateErrorCodes::NUMBER_UNREADABLE);
        }
        $dot = strpos($s, '.');
        if ($dot !== false) {
            $ip = Str::sub($s, 0, $dot);
            $fp = Str::sub($s, $dot + 1);
            if (!self::isDig($fp)) {
                throw Err::parse('読み取れません', null, MigrateErrorCodes::NUMBER_UNREADABLE);
            }
        } else {
            $ip = $s;
            $fp = '';
        }
        if (strpos($ip, ',') !== false) {
            $g = explode(',', $ip);
            $ok = strlen($g[0]) >= 1 && strlen($g[0]) <= 3;
            foreach ($g as $k => $x) {
                if ($k > 0 && strlen($x) !== 3) {
                    $ok = false;
                }
                if (!self::isDig($x)) {
                    $ok = false;
                }
            }
            if (!$ok) {
                throw Err::parse('読み取れません', null, MigrateErrorCodes::NUMBER_UNREADABLE);
            }
            $ip = implode('', $g);
        }
        if (!self::isDig($ip)) {
            throw Err::parse('読み取れません', null, MigrateErrorCodes::NUMBER_UNREADABLE);
        }
        $ip = ltrim($ip, '0');
        if ($ip === '') {
            $ip = '0';
        }
        if ($mode === 2) {
            $fp = rtrim($fp, '0');
        } elseif ($mode === 1) {
            if (trim($fp, '0') !== '') {
                throw Err::invalid(null, '不正な値です', MigrateErrorCodes::NOT_WHOLE_NUMBER);
            }
            $fp = '';
        }
        if (($ip === '0' ? 0 : strlen($ip)) + strlen($fp) > self::MAX_DIGITS) {   // 整数部が 0 だけなら 0 桁と数える
            throw Err::range('範囲の外です', MigrateErrorCodes::NUMBER_TOO_LONG);
        }
        $v = N::ofDigits($ip . $fp);
        return [($neg !== 0 && !N::eq($v, 0)) ? N::neg($v) : $v, strlen($fp)];
    }

    /**
     * (整数, 桁数) → 小数の文字列（桁数どおり。負は先頭に -）
     *
     * @param int|Big $v
     */
    public static function fmtDec($v, int $scale): string
    {
        $neg = N::sign($v) < 0;
        $s = N::toStr($neg ? N::neg($v) : $v);
        $s = str_pad($s, $scale + 1, '0', STR_PAD_LEFT);
        $body = $scale === 0 ? $s : Str::sub($s, 0, strlen($s) - $scale) . '.' . Str::sub($s, strlen($s) - $scale);
        return $neg ? '-' . $body : $body;
    }

    /**
     * 桁数 s の値 v を桁数 new にする（増やすときは 10 のべき乗倍・減らすときは端数処理 mode）
     *
     * @param int|Big $v
     * @return int|Big
     */
    public static function rescale($v, int $s, int $new, int $mode)
    {
        if ($new >= $s) {
            return N::mul($v, N::pow10($new - $s));
        }
        return N::roundDiv($v, N::pow10($s - $new), $mode);
    }

    /** @param int|Big $v */
    public static function ndigits($v): int
    {
        return strlen(N::toStr(N::abs($v)));
    }

    /**
     * 数としての比較のキー（末尾の 0 を落とした [値, 桁数]）
     *
     * @param int|Big $v
     * @return array{0: int|Big, 1: int}
     */
    public static function numEqKey($v, int $s): array
    {
        while ($s > 0 && N::sign(N::fmod($v, 10)) === 0) {
            $v = N::tdiv($v, 10);
            $s--;
        }
        return [$v, $s];
    }

    /**
     * 大きさの比べ（-1・0・1）。a・b は [値, 桁数]
     *
     * @param array{0: int|Big, 1: int} $a
     * @param array{0: int|Big, 1: int} $b
     */
    public static function decCmp(array $a, array $b): int
    {
        list($va, $sa) = $a;
        list($vb, $sb) = $b;
        $s = max($sa, $sb);
        $x = N::mul($va, N::pow10($s - $sa));
        $y = N::mul($vb, N::pow10($s - $sb));
        return N::cmp($x, $y);
    }

    // ---------------------------------------------------------------- 空・真偽のゆれ
    private static function tok(string $s): string
    {
        return self::asciiLower(self::strip(self::foldWidth($s)));
    }

    public static function isBlank(string $text): bool
    {
        return in_array(self::tok($text), self::BLANK_TOKENS, true);
    }

    /** 真偽のゆれ。空なら null。読めなければ !INVALID */
    public static function parseBool(string $text): ?bool
    {
        $t = self::tok($text);
        if (in_array($t, self::BLANK_TOKENS, true)) {
            return null;
        }
        if (in_array($t, self::TRUE_TOKENS, true)) {
            return true;
        }
        if (in_array($t, self::FALSE_TOKENS, true)) {
            return false;
        }
        throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_BOOL);
    }

    // ---------------------------------------------------------------- 長さ・文字
    /** 1 文字（コードポイント）の長さ。unit 0 文字数・1 CP932 のバイト数（表せない文字は !INVALID）・2 UTF-8 のバイト数 */
    public static function charLen(int $cp, int $unit): int
    {
        if ($unit === 0) {
            return 1;
        }
        if ($unit === 2) {
            return $cp < 0x80 ? 1 : ($cp < 0x800 ? 2 : ($cp < 0x10000 ? 3 : 4));
        }
        if (!Cp932::isCp932Char($cp)) {
            throw Err::invalid(null, '不正な値です', MigrateErrorCodes::CHAR_NOT_CP932);
        }
        return ($cp <= 0x7F || ($cp >= 0xFF61 && $cp <= 0xFF9F)) ? 1 : 2;
    }

    public static function textLength(string $s, int $unit): int
    {
        $n = 0;
        foreach (Utf8::cps($s) as $cp) {
            $n += self::charLen($cp, $unit);
        }
        return $n;
    }

    /** サロゲート（U+D800〜U+DFFF）が混ざっていたら !INVALID */
    public static function surrogateFree(string $s): void
    {
        foreach (Utf8::cps($s) as $cp) {
            if ($cp >= 0xD800 && $cp <= 0xDFFF) {
                throw Err::invalid(null, '不正な値です', MigrateErrorCodes::SURROGATE_CHAR);
            }
        }
    }

    /**
     * [整数, 桁数] の並びの合計。桁数は最大の桁数にそろえる。桁数が 9 を超えると !RANGE。
     * check なら合計（桁をそろえた整数）が 64 ビット符号つき整数の範囲（±(2^63−1)）に入らないとき !RANGE（答えだけを確かめる。途中の値は見ない）。
     * check でない（等しいかを調べるだけの）ときは大きさを見ない。
     *
     * @param array<int, array{0: int|Big, 1: int}> $vals
     * @return array{0: int|Big, 1: int}
     */
    public static function sumScaled(array $vals, bool $check = true): array
    {
        $sc = 0;
        foreach ($vals as $p) {
            $sc = max($sc, $p[1]);
        }
        if ($sc > self::MAX_SCALE_SUM) {
            throw Err::range('範囲の外です', MigrateErrorCodes::SCALE_TOO_LARGE);
        }
        $total = 0;
        foreach ($vals as $p) {
            $total = N::add($total, N::mul($p[0], N::pow10($sc - $p[1])));
        }
        if ($check && !is_int($total)) {
            throw Err::range('範囲の外です', MigrateErrorCodes::SUM_OUT_OF_RANGE);
        }
        return [$total, $sc];
    }

    /**
     * 表のデータ行 [[行番号（1 始まり）, 行], …]。header なら 1 行目を除く
     *
     * @param array<int, string[]> $table
     * @return array<int, array{0: int, 1: string[]}>
     */
    public static function dataRows(array $table, bool $header): array
    {
        self::checkTable($table);
        $out = [];
        $i = 0;
        foreach ($table as $r) {
            $i++;
            if (!($header && $i === 1)) {
                $out[] = [$i, $r];
            }
        }
        return $out;
    }

    // 変換・検査の種類の引数の仕様: I 整数（下・上・既定）・S 文字列（空を許す）・SN 文字列（空は不可）・E 候補から選ぶ
    /** @return array{0: string, 1: ?int, 2: ?int, 3: mixed} */
    public static function I(?int $lo, ?int $hi, $d = null): array
    {
        return ['int', $lo, $hi, $d];
    }

    /** @return array{0: string, 1: mixed, 2: bool} */
    public static function S($d = null): array
    {
        return ['str', $d, true];
    }

    /** @return array{0: string, 1: mixed, 2: bool} */
    public static function SN($d = null): array
    {
        return ['str', $d, false];
    }

    /** @return array{0: string, 1: mixed, 2: mixed} */
    public static function E(array $cands, $d = null): array
    {
        return ['enum', $cands, $d];
    }

    private static function startsWith(string $s, string $p): bool
    {
        return strncmp($s, $p, strlen($p)) === 0;
    }

    private static function endsWith(string $s, string $p): bool
    {
        $n = strlen($p);
        return $n === 0 || (strlen($s) >= $n && Str::sub($s, -$n) === $p);
    }
}
