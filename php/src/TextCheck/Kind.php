<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\TextCheck;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Utf8 as U8;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\TextCheck\ErrorCodes as TextCheckErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\TextCheck\ErrorCodes as LookCodes;

/**
 * 文字の検査。is* は空の文字列なら false。位置を返す関数は、無ければ -1。flags は足し合わせる整数（決めたビット以外は !INVALID）。
 */
final class Kind
{
    private function __construct()
    {
    }

    /** 全部が全角カタカナ（ァ〜ヺ・ー・ヽ・ヾ）。flags 1 空白（全角・半角）も許す・2 中黒（・）も許す。 */
    public static function isZenkakuKana(string $s, int $flags): bool
    {
        try {
            Util::flagsOk($flags, 3);
            if ($s === '') {
                return false;
            }
            foreach (U8::cps($s) as $o) {
                if (Util::zkana($o)) {
                    continue;
                }
                if (($flags & 1) !== 0 && ($o === Util::SPACE_FULL || $o === Util::SPACE_HALF)) {
                    continue;
                }
                if (($flags & 2) !== 0 && $o === 0x30FB) {
                    continue;
                }
                return false;
            }
            return true;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KIND_IS_ZENKAKU_KANA, [$s, $flags]);
        }
    }

    /** 全部が半角カタカナ（ｦ〜ﾟ）。flags 1 半角空白・2 ･・4 ｡ ｢ ｣ ､（0〜7）。 */
    public static function isHankakuKana(string $s, int $flags): bool
    {
        try {
            Util::flagsOk($flags, 7);
            if ($s === '') {
                return false;
            }
            foreach (U8::cps($s) as $o) {
                if (Util::hkana($o)) {
                    continue;
                }
                if (($flags & 1) !== 0 && $o === Util::SPACE_HALF) {
                    continue;
                }
                if (($flags & 2) !== 0 && $o === 0xFF65) {
                    continue;
                }
                if (($flags & 4) !== 0 && $o >= 0xFF61 && $o <= 0xFF64) {
                    continue;
                }
                return false;
            }
            return true;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KIND_IS_HANKAKU_KANA, [$s, $flags]);
        }
    }

    /** 全部がひらがな（ぁ〜ゖ・ゝ・ゞ・ー）。flags 1 空白・2 中黒（・）。 */
    public static function isHiragana(string $s, int $flags): bool
    {
        try {
            Util::flagsOk($flags, 3);
            if ($s === '') {
                return false;
            }
            foreach (U8::cps($s) as $o) {
                if (Util::hira($o)) {
                    continue;
                }
                if (($flags & 1) !== 0 && ($o === Util::SPACE_FULL || $o === Util::SPACE_HALF)) {
                    continue;
                }
                if (($flags & 2) !== 0 && $o === 0x30FB) {
                    continue;
                }
                return false;
            }
            return true;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KIND_IS_HIRAGANA, [$s, $flags]);
        }
    }

    /** 英数字だけ。width 0 半角・1 全角・2 文字ごとにどちらでも。 */
    public static function isAlnum(string $s, int $width): bool
    {
        try {
            if ($width < 0 || $width > 2) {
                throw Err::invalid(null, '幅の番号が不正です', ComErrorCodes::BAD_ENUM);
            }
            if ($s === '') {
                return false;
            }
            foreach (U8::cps($s) as $o) {
                if (!Util::alnumCh($o, $width, true)) {
                    return false;
                }
            }
            return true;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KIND_IS_ALNUM, [$s, $width]);
        }
    }

    /** 数字だけ。width は isAlnum と同じ。 */
    public static function isDigits(string $s, int $width): bool
    {
        try {
            if ($width < 0 || $width > 2) {
                throw Err::invalid(null, '幅の番号が不正です', ComErrorCodes::BAD_ENUM);
            }
            if ($s === '') {
                return false;
            }
            foreach (U8::cps($s) as $o) {
                if (!Util::alnumCh($o, $width, false)) {
                    return false;
                }
            }
            return true;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KIND_IS_DIGITS, [$s, $width]);
        }
    }

    /** 機種依存文字（CP932 に直すと 87 区・FA〜FC になる字）の最初の位置。無ければ -1。 */
    public static function findPlatformDependent(string $s): int
    {
        foreach (U8::cps($s) as $i => $o) {
            $code = Util::code($o);
            if ($code !== null && in_array($code >> 8, [0x87, 0xFA, 0xFB, 0xFC], true)) {
                return $i;
            }
        }
        return -1;
    }

    /**
     * 1 文字の水準。0 1 バイト文字・1 JIS X 0208 の非漢字・2 第 1 水準・3 第 2 水準・4 JIS X 0208 の外の CP932 の字・-1 CP932 に無い。
     * 1 文字でなければ !INVALID。
     */
    public static function jisLevel(string $ch): int
    {
        try {
            $cps = U8::cps($ch);
            if (count($cps) !== 1) {
                throw Err::invalid(null, '1 文字ではありません', TextCheckErrorCodes::NOT_ONE_CHAR);
            }
            return Util::level($cps[0]);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KIND_JIS_LEVEL, [$ch]);
        }
    }

    /** 全部が JIS X 0208 の字。maxLevel 1 は第 1 水準まで・2 は第 2 水準まで（ほかは !INVALID）。singleByte が true なら半角（ASCII・半角カナ）も許す。 */
    public static function isJisX0208(string $s, int $maxLevel, bool $singleByte): bool
    {
        try {
            if ($maxLevel !== 1 && $maxLevel !== 2) {
                throw Err::invalid(null, '水準が不正です', TextCheckErrorCodes::BAD_LEVEL);
            }
            if ($s === '') {
                return false;
            }
            foreach (U8::cps($s) as $o) {
                $lv = Util::level($o);
                if ($lv === 0) {
                    if (!$singleByte) {
                        return false;
                    }
                } elseif ($lv === 1 || $lv === 2) {
                    continue;
                } elseif ($lv === 3) {
                    if ($maxLevel < 2) {
                        return false;
                    }
                } else {
                    return false;
                }
            }
            return true;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KIND_IS_JIS_X0208, [$s, $maxLevel, $singleByte]);
        }
    }

    /** U+10000 以上の字（UTF-16 でサロゲートペアになる字）の最初の位置。無ければ -1。 */
    public static function findNonbmp(string $s): int
    {
        foreach (U8::cps($s) as $i => $o) {
            if ($o >= 0x10000) {
                return $i;
            }
        }
        return -1;
    }

    /** U+10000 以上の字の数。 */
    public static function countNonbmp(string $s): int
    {
        $n = 0;
        foreach (U8::cps($s) as $o) {
            if ($o >= 0x10000) {
                $n++;
            }
        }
        return $n;
    }

    /** flags の種類の文字の最初の位置。1 制御文字・2 タブ・改行・4 ゼロ幅・向きの制御・BOM・8 私用領域（0〜15）。無ければ -1。 */
    public static function findControl(string $s, int $flags): int
    {
        try {
            Util::flagsOk($flags, 15);
            foreach (U8::cps($s) as $i => $o) {
                if (Util::isCtl($o, $flags)) {
                    return $i;
                }
            }
            return -1;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KIND_FIND_CONTROL, [$s, $flags]);
        }
    }

    /** 半角数字 3 桁＋4 桁。style 0 `123-4567`・1 `1234567`・2 どちらでも。実在は調べない。 */
    public static function isPostalCode(string $s, int $style): bool
    {
        try {
            return Util::postalDigits($s, $style) !== null;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KIND_IS_POSTAL_CODE, [$s, $style]);
        }
    }

    /** どちらの形も受けて、hyphen が true なら `123-4567`、false なら `1234567`。形が違えば !INVALID。 */
    public static function formatPostalCode(string $s, bool $hyphen): string
    {
        try {
            $d = Util::postalDigits($s, 2);
            if ($d === null) {
                throw Err::invalid(null, '郵便番号の形ではありません', TextCheckErrorCodes::BAD_POSTAL_FORMAT);
            }
            return $hyphen ? substr($d, 0, 3) . '-' . substr($d, 3) : $d;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KIND_FORMAT_POSTAL_CODE, [$s, $hyphen]);
        }
    }

    /**
     * 実務の簡易なメールアドレスの形（RFC 5322 の全部ではない）。legacy が true のときだけ先頭・末尾のドットと連続ドットを許す。
     * 判定に使える文字は ASCII だけなので、UTF-8 のバイト列のまま調べてよい（ASCII 以外が混ざれば偽）。
     */
    public static function isEmail(string $s, bool $legacy): bool
    {
        if (substr_count($s, '@') !== 1 || strlen($s) > 254) {
            return false;
        }
        list($local, $domain) = explode('@', $s);
        if (!(strlen($local) >= 1 && strlen($local) <= 64) || !(strlen($domain) >= 1 && strlen($domain) <= 253)) {
            return false;
        }
        if (preg_match('/\A[A-Za-z0-9!#$%&\'*+\-\/=?^_`{|}~.]+\z/', $local) !== 1) {
            return false;
        }
        if (!$legacy && ($local[0] === '.' || $local[strlen($local) - 1] === '.' || strpos($local, '..') !== false)) {
            return false;
        }
        $labels = explode('.', $domain);
        if (count($labels) < 2) {
            return false;
        }
        foreach ($labels as $lb) {
            if (!(strlen($lb) >= 1 && strlen($lb) <= 63) || $lb[0] === '-' || $lb[strlen($lb) - 1] === '-') {
                return false;
            }
            if (preg_match('/\A[A-Za-z0-9\-]+\z/', $lb) !== 1) {
                return false;
            }
        }
        return preg_match('/\A[0-9]+\z/', $labels[count($labels) - 1]) !== 1;
    }

    /**
     * @param int[] $p
     */
    private static function part(array $p, string $ok): bool
    {
        if (count($p) === 0) {
            return false;
        }
        foreach ($p as $o) {
            if (!Util::$ok($o)) {
                return false;
            }
        }
        return true;
    }

    /** カナ（ひらがな）の氏名。kind 0 全角カナ・1 半角カナ・2 ひらがな。sep 0 空白 1 つで姓と名を区切る・1 区切りなし・2 どちらでも。 */
    public static function isKanaName(string $s, int $kind, int $sep): bool
    {
        try {
            if ($kind < 0 || $kind > 2 || $sep < 0 || $sep > 2) {
                throw Err::invalid(null, '種類・区切りの番号が不正です', ComErrorCodes::BAD_ENUM);
            }
            $ok = ['zkana', 'hkana', 'hira'][$kind];
            $cps = U8::cps($s);
            $spaces = [];
            foreach ($cps as $i => $o) {
                if ($o === Util::SPACE_HALF || $o === Util::SPACE_FULL) {
                    $spaces[] = $i;
                }
            }
            if (count($spaces) === 0) {
                return ($sep === 1 || $sep === 2) && self::part($cps, $ok);
            }
            if (count($spaces) !== 1 || $sep === 1) {
                return false;
            }
            $i = $spaces[0];
            return self::part(array_slice($cps, 0, $i), $ok) && self::part(array_slice($cps, $i + 1), $ok);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KIND_IS_KANA_NAME, [$s, $kind, $sep]);
        }
    }
}
