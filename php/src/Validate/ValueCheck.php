<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Validate;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Bizcore\Utf8;
use MileageTechno\HikariKit\DatesCalc\Core as DC;
use MileageTechno\HikariKit\DatesText\DateText;
use MileageTechno\HikariKit\Migrate\Core;
use MileageTechno\HikariKit\Validate\ErrorCodes as ValidateErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Validate\ErrorCodes as LookCodes;

/**
 * 値 1 つの形の検査: 整数・小数・日付・時刻・年月・郵便番号・メール・文字の種類・マスク・数の比較
 * （関数 id `validate.value.*`。Python 版 validate/value.py の移植。仕様は 説明書_入力の検査モジュール.md）。
 */
final class ValueCheck
{
    private function __construct()
    {
    }

    /**
     * `YYYY-MM-DD`（sep が空なら `YYYYMMDD`）を [年, 月, 日] に。形・実在の誤りは null。
     *
     * @internal
     * @return int[]|null
     */
    public static function dateParts(string $t, string $sep): ?array
    {
        if ($sep !== '') {
            if (strlen($t) !== 10 || $t[4] !== $sep || $t[7] !== $sep) {
                return null;
            }
            $y = substr($t, 0, 4);
            $m = substr($t, 5, 2);
            $d = substr($t, 8);
        } else {
            if (strlen($t) !== 8) {
                return null;
            }
            $y = substr($t, 0, 4);
            $m = substr($t, 4, 2);
            $d = substr($t, 6);
        }
        if (!(Core::isDig($y) && Core::isDig($m) && Core::isDig($d))) {
            return null;
        }
        $y = (int) $y;
        $m = (int) $m;
        $d = (int) $d;
        if ($y < 1 || $m < 1 || $m > 12 || $d < 1 || $d > DC::dim($y, $m)) {
            return null;
        }
        return [$y, $m, $d];
    }

    /** @param int $cp 1 文字の種類（9AaZN*K）の文字のコードポイント */
    private static function isMaskClass(int $cp): bool
    {
        return $cp === 0x39 || $cp === 0x41 || $cp === 0x61 || $cp === 0x5A || $cp === 0x4E || $cp === 0x2A || $cp === 0x4B;
    }

    /**
     * マスクを [[種類 'lit'|'cls', コードポイント], …] にする（末尾の `\` は !INVALID）。
     *
     * @internal
     * @return array<int, array{0: string, 1: int}>
     */
    public static function maskParse(string $mask): array
    {
        $cps = Utf8::cps($mask);
        $n = count($cps);
        $out = [];
        $i = 0;
        while ($i < $n) {
            $c = $cps[$i];
            if ($c === 0x5C) {
                if ($i + 1 >= $n) {
                    throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_MASK);
                }
                $out[] = ['lit', $cps[$i + 1]];
                $i += 2;
            } else {
                $out[] = [self::isMaskClass($c) ? 'cls' : 'lit', $c];
                $i++;
            }
        }
        return $out;
    }

    private static function maskOk(string $kind, int $ch, int $o): bool
    {
        if ($kind === 'lit') {
            return $o === $ch;
        }
        switch ($ch) {
            case 0x39: // 9
                return $o >= 0x30 && $o <= 0x39;
            case 0x41: // A
                return $o >= 0x41 && $o <= 0x5A;
            case 0x61: // a
                return $o >= 0x61 && $o <= 0x7A;
            case 0x5A: // Z
                return ($o >= 0x41 && $o <= 0x5A) || ($o >= 0x61 && $o <= 0x7A);
            case 0x4E: // N
                return ($o >= 0x30 && $o <= 0x39) || ($o >= 0x41 && $o <= 0x5A) || ($o >= 0x61 && $o <= 0x7A);
            case 0x2A: // *
                return true;
            default: // K
                return ($o >= 0x30A1 && $o <= 0x30F6) || $o === 0x30FB || $o === 0x30FC;
        }
    }

    /** 使える文字の種類（bit）に、コードポイント o が入るか */
    private static function classHas(int $bit, int $o): bool
    {
        switch ($bit) {
            case 1:
                return $o >= 0x30 && $o <= 0x39;
            case 2:
                return $o >= 0x41 && $o <= 0x5A;
            case 4:
                return $o >= 0x61 && $o <= 0x7A;
            case 8:
                return $o >= 0x21 && $o <= 0x7E && !($o >= 0x30 && $o <= 0x39) && !($o >= 0x41 && $o <= 0x5A) && !($o >= 0x61 && $o <= 0x7A);
            case 16:
                return $o === 0x20;
            case 32:
                return ($o >= 0x30A1 && $o <= 0x30F6) || $o === 0x30FB || $o === 0x30FC;
            case 64:
                return ($o >= 0x3041 && $o <= 0x3096) || $o === 0x30FC;
            case 128:
                return $o >= 0xFF61 && $o <= 0xFF9F;
            case 256:
                return $o === 0x3000;
            case 512:
                return ($o >= 0xFF10 && $o <= 0xFF19) || ($o >= 0xFF21 && $o <= 0xFF3A) || ($o >= 0xFF41 && $o <= 0xFF5A);
            default: // 1024
                return ($o >= 0x4E00 && $o <= 0x9FFF) || ($o >= 0x3400 && $o <= 0x4DBF) || $o === 0x3005 || $o === 0x3006;
        }
    }

    /** 日付の読み取り（和暦・漢数字なども）で読めるか。 @internal */
    public static function dateOk(string $t): bool
    {
        try {
            DateText::parseDate($t);
        } catch (\Throwable $e) {
            if (!Core::isCatch($e)) {
                throw $e;
            }
            return false;
        }
        return true;
    }

    /** 整数の形か調べる */
    public static function isInteger(string $t): bool
    {
        $body = ($t !== '' && ($t[0] === '+' || $t[0] === '-')) ? Str::sub($t, 1) : $t;
        return Core::isDig($body) && strlen($body) <= 38;
    }

    /** DECIMAL(全体の桁数, 小数点以下)に収まる小数の形か調べる */
    public static function isDecimal(string $t, int $prec, int $scale): bool
    {
        try {
            if ($prec < 1 || $prec > 38 || $scale < 0 || $scale > $prec) {
                throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_DECIMAL_SPEC);
            }
            $body = ($t !== '' && ($t[0] === '+' || $t[0] === '-')) ? Str::sub($t, 1) : $t;
            list($ip, $dot, $fp) = Str::partition($body, '.');
            if (!Core::isDig($ip) || ($dot !== '' && !Core::isDig($fp))) {
                return false;
            }
            $ip = ltrim($ip, '0');
            return strlen($fp) <= $scale && strlen($ip) <= $prec - $scale;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_IS_DECIMAL, [$t, $prec, $scale]);
        }
    }

    /** 日付の形か調べる */
    public static function isDate(string $t, int $mode): bool
    {
        try {
            if ($mode < 0 || $mode > 2) {
                throw Err::invalid(null, '不正な値です', ComErrorCodes::BAD_ENUM);
            }
            if ($mode === 2) {
                return self::dateOk($t);
            }
            if (self::dateParts($t, '-') !== null) {
                return true;
            }
            return $mode === 1 && (self::dateParts($t, '/') !== null || self::dateParts($t, '') !== null);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_IS_DATE, [$t, $mode]);
        }
    }

    /** 時刻の形か調べる */
    public static function isTime(string $t, int $mode): bool
    {
        try {
            if ($mode < 0 || $mode > 2) {
                throw Err::invalid(null, '不正な値です', ComErrorCodes::BAD_ENUM);
            }
            $n = $mode === 2 ? 8 : 5;
            if (strlen($t) !== $n || $t[2] !== ':' || ($mode === 2 && $t[5] !== ':')) {
                return false;
            }
            $hh = substr($t, 0, 2);
            $mm = substr($t, 3, 2);
            $ss = $mode === 2 ? substr($t, 6) : '00';
            if (!(Core::isDig($hh) && Core::isDig($mm) && Core::isDig($ss))) {
                return false;
            }
            $h = (int) $hh;
            $m = (int) $mm;
            $s = (int) $ss;
            if ($mode === 1 && $h === 24) {
                return $m === 0;
            }
            return $h <= 23 && $m <= 59 && $s <= 59;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_IS_TIME, [$t, $mode]);
        }
    }

    /** 年月（YYYY-MM）の形か調べる */
    public static function isYearMonth(string $t): bool
    {
        if (strlen($t) !== 7 || $t[4] !== '-' || !Core::isDig(substr($t, 0, 4)) || !Core::isDig(substr($t, 5))) {
            return false;
        }
        $m = (int) substr($t, 5);
        return (int) substr($t, 0, 4) >= 1 && $m >= 1 && $m <= 12;
    }

    /** 郵便番号の形か調べる（存在は調べない） */
    public static function isPostal(string $t, int $mode): bool
    {
        try {
            if ($mode < 0 || $mode > 1) {
                throw Err::invalid(null, '不正な値です', ComErrorCodes::BAD_ENUM);
            }
            if (strlen($t) === 8 && $t[3] === '-') {
                return Core::isDig(substr($t, 0, 3)) && Core::isDig(substr($t, 4));
            }
            return $mode === 1 && strlen($t) === 7 && Core::isDig($t);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_IS_POSTAL, [$t, $mode]);
        }
    }

    /** メールアドレスの local 部に使える文字か（`A-Za-z0-9` と ``!#$%&'*+/=?^_`{|}~.-``） */
    private static function allIn(string $s, string $set): bool
    {
        return $s !== '' && strspn($s, $set) === strlen($s);
    }

    /** メールアドレスの形か調べる */
    public static function isEmail(string $t, int $mode): bool
    {
        try {
            if ($mode < 0 || $mode > 1) {
                throw Err::invalid(null, '不正な値です', ComErrorCodes::BAD_ENUM);
            }
            $alnum = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
            $atext = $alnum . "!#$%&'*+/=?^_`{|}~.-";
            if (strlen($t) > 254 || substr_count($t, '@') !== 1) {
                return false;
            }
            list($local, $_at, $domain) = Str::partition($t, '@');
            $ll = strlen($local);
            if ($ll < 1 || $ll > 64 || !self::allIn($local, $atext)) {
                return false;
            }
            if ($mode === 0 && ($local[0] === '.' || $local[$ll - 1] === '.' || strpos($local, '..') !== false)) {
                return false;
            }
            $labels = explode('.', $domain);
            if (count($labels) < 2) {
                return false;
            }
            foreach ($labels as $lb) {
                $n = strlen($lb);
                if ($n < 1 || $n > 63 || $lb[0] === '-' || $lb[$n - 1] === '-' || !self::allIn($lb, $alnum . '-')) {
                    return false;
                }
            }
            return !Core::isDig($labels[count($labels) - 1]);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_IS_EMAIL, [$t, $mode]);
        }
    }

    /** 使える文字の種類だけでできているか調べる */
    public static function isCharset(string $t, int $classes): bool
    {
        try {
            if ($classes < 1 || $classes > 2047) {
                throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_CHARSET_CLASSES);
            }
            $bits = [];
            for ($b = 1; $b <= 1024; $b <<= 1) {
                if (($classes & $b) !== 0) {
                    $bits[] = $b;
                }
            }
            foreach (Utf8::cps($t) as $o) {
                $ok = false;
                foreach ($bits as $b) {
                    if (self::classHas($b, $o)) {
                        $ok = true;
                        break;
                    }
                }
                if (!$ok) {
                    return false;
                }
            }
            return true;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_IS_CHARSET, [$t, $classes]);
        }
    }

    /** 型（マスク）に合うか調べる（999-9999 など） */
    public static function matchesMask(string $t, string $mask): bool
    {
        try {
            $m = self::maskParse($mask);
            if (count($m) === 0) {
                throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_MASK);
            }
            $cps = Utf8::cps($t);
            if (count($cps) !== count($m)) {
                return false;
            }
            foreach ($m as $i => $km) {
                if (!self::maskOk($km[0], $km[1], $cps[$i])) {
                    return false;
                }
            }
            return true;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_MATCHES_MASK, [$t, $mask]);
        }
    }

    /** 2 つの数を比べる（-1・0・1） */
    public static function compareDecimal(string $a, string $b): int
    {
        try {
            return Core::decCmp(Core::readNumber($a, 0), Core::readNumber($b, 0));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_COMPARE_DECIMAL, [$a, $b]);
        }
    }
}
