<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates;

use DateTimeImmutable;
use DateTimeInterface;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Dates\DateErrorCodes as LookCodes;

/**
 * 和暦（元号）の変換。
 *
 * 対応範囲は 1873-01-01（明治6年＝グレゴリオ暦の採用）から。
 * 「元年」表記・英字表記・全角入力の読み取り・元号の期間外の厳密なエラーに対応する。
 */
final class Wareki
{
    /** 令和元年5月1日 */
    const KANJI = 0;
    /** 令和1年5月1日 */
    const KANJI_NUM = 1;
    /** R1.5.1 */
    const ALPHA = 2;
    /** R01.05.01 */
    const ALPHA_PAD = 3;

    /** @var string[] */
    private static $shortKanji = ['明', '大', '昭', '平', '令'];

    private function __construct()
    {
    }

    /** 扱う最初の日 */
    public static function minDate(): DateTimeImmutable
    {
        return DateUtil::make(1873, 1, 1);
    }

    private static function minSerial(): int
    {
        return DateUtil::serial(1873, 1, 1);
    }

    private static function rangeError(string $date): HikariKitDateException
    {
        return new HikariKitDateException(HikariKitDateException::RANGE, '1873-01-01 より前は扱えません', DateErrorCodes::WAREKI_OUT_OF_RANGE);
    }

    private static function eraOfSerial(int $z): Era
    {
        if ($z < self::minSerial()) {
            throw self::rangeError(DateUtil::fromSerial($z)->format('Y-m-d'));
        }
        $eras = Era::values();
        for ($i = count($eras) - 1; $i >= 0; $i--) {
            if ($z >= $eras[$i]->startSerial()) {
                return $eras[$i];
            }
        }
        throw new \LogicException('到達しない');
    }

    /** 日付の元号。範囲外は HikariKitDateException（RANGE） */
    public static function eraOf(DateTimeInterface $date): Era
    {
        return self::eraOfSerial(DateUtil::toSerial($date));
    }

    /** 和暦の年（元年は 1） */
    public static function eraYear(DateTimeInterface $date): int
    {
        $z = DateUtil::toSerial($date);
        $era = self::eraOfSerial($z);
        return DateUtil::ymd($z)[0] - $era->startYear() + 1;
    }

    /**
     * 元号・和暦年・月・日 → 日付。
     * その元号の期間に無い日付（平成31年5月1日 など）は INVALID。
     */
    public static function toDate(Era $era, int $eraYear, int $month, int $day): DateTimeImmutable
    {
        if ($eraYear < 1 || $eraYear > 9999 - $era->startYear() + 1) {
            throw self::invalid('和暦の年が不正です', DateErrorCodes::BAD_ERA_YEAR);
        }
        $y = $era->startYear() + $eraYear - 1;
        if ($month < 1 || $month > 12 || $day < 1 || $day > DateUtil::daysInMonth($y, $month)) {
            throw self::invalid('存在しない日付です', ComErrorCodes::NO_SUCH_DATE);
        }
        $z = DateUtil::serial($y, $month, $day);
        if ($z < self::minSerial()) {
            throw self::rangeError(sprintf('%04d-%02d-%02d', $y, $month, $day));
        }
        if (self::eraOfSerial($z) !== $era) {
            throw self::invalid($era->kanji() . 'の期間外です', DateErrorCodes::OUTSIDE_ERA);
        }
        return DateUtil::make($y, $month, $day);
    }

    /** 和暦の文字列にする（書式は KANJI / KANJI_NUM / ALPHA / ALPHA_PAD） */
    public static function format(DateTimeInterface $date, int $style = self::KANJI): string
    {
        try {
            $z = DateUtil::toSerial($date);
            $era = self::eraOfSerial($z);
            list($y, $m, $d) = DateUtil::ymd($z);
            $ey = $y - $era->startYear() + 1;
            switch ($style) {
                case self::KANJI:
                    return $era->kanji() . ($ey === 1 ? '元' : (string) $ey) . '年' . $m . '月' . $d . '日';
                case self::KANJI_NUM:
                    return $era->kanji() . $ey . '年' . $m . '月' . $d . '日';
                case self::ALPHA:
                    return $era->letter() . $ey . '.' . $m . '.' . $d;
                case self::ALPHA_PAD:
                    return sprintf('%s%02d.%02d.%02d', $era->letter(), $ey, $m, $d);
                default:
                    throw self::invalid('書式の番号が不正です: ' . $style, ComErrorCodes::BAD_ENUM);
            }
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_WAREKI_FORMAT, [$date, $style]);
        }
    }

    /**
     * 和暦の文字列を読む。
     *
     *   令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日
     *   R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１（全角も可・空白は無視）
     *
     * 読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。
     */
    public static function parse(?string $text): DateTimeImmutable
    {
        try {
            if ($text === null) {
                throw self::parseError(null);
            }
            $s = self::normalize($text);
            if ($s === null) {
                throw self::parseError($text);
            }
            if (preg_match('/\A([1-5])([0-9]{2})([0-9]{2})([0-9]{2})\z/', $s, $mt) === 1) {
                // 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
                $s = Era::values()[(int) $mt[1] - 1]->letter() . $mt[2] . '.' . $mt[3] . '.' . $mt[4];
            }
            $pos = 0;
            $eras = Era::values();

            $era = null;
            foreach ($eras as $e) {
                if (strncmp($s, $e->kanji(), strlen($e->kanji())) === 0) {
                    $era = $e;
                    $pos = strlen($e->kanji());
                    break;
                }
            }
            for ($i = 0; $era === null && $i < count($eras); $i++) {
                if (strncmp($s, self::$shortKanji[$i], strlen(self::$shortKanji[$i])) === 0) {
                    $era = $eras[$i];
                    $pos = strlen(self::$shortKanji[$i]);
                }
            }
            if ($era === null && $s !== '') {
                $c = $s[0];
                if ($c >= 'a' && $c <= 'z') {
                    $c = chr(ord($c) - 32);
                }
                foreach ($eras as $e) {
                    if ($c === $e->letter()) {
                        $era = $e;
                        $pos = 1;
                        break;
                    }
                }
            }
            if ($era === null) {
                throw self::parseError($text);
            }

            if (strncmp(substr($s, $pos), '元', strlen('元')) === 0) {
                $ey = 1;
                $pos += strlen('元');
            } else {
                $ey = self::readNumber($s, $pos, $text);
            }
            $sep1 = self::readSeparator($s, $pos, '年');
            if ($sep1 === 0) {
                throw self::parseError($text);
            }
            $m = self::readNumber($s, $pos, $text);
            $sep2 = self::readSeparator($s, $pos, '月');
            if ($sep2 === 0 || $sep1 !== $sep2) {
                throw self::parseError($text);
            }
            $d = self::readNumber($s, $pos, $text);
            if ($sep1 === 1 && strncmp(substr($s, $pos), '日', strlen('日')) === 0) {
                $pos += strlen('日');
            }
            if ($pos !== strlen($s)) {
                throw self::parseError($text);
            }
            return self::toDate($era, $ey, $m, $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_WAREKI_PARSE, [$text]);
        }
    }

    /** 読めれば日付、読めなければ null（範囲外・存在しない日付も null） */
    public static function tryParse(?string $text): ?DateTimeImmutable
    {
        try {
            return self::parse($text);
        } catch (HikariKitDateException $e) {
            return null;
        }
    }

    /** 全角英数記号→半角、空白を除く。UTF-8 として不正なら null */
    private static function normalize(string $text): ?string
    {
        $chars = preg_split('//u', $text, -1, PREG_SPLIT_NO_EMPTY);
        if ($chars === false) {
            return null;
        }
        $out = '';
        foreach ($chars as $ch) {
            if ($ch === ' ' || $ch === "\t" || $ch === "\r" || $ch === "\n" || $ch === '　') {
                continue;
            }
            if (strlen($ch) === 3) {
                $cp = ((ord($ch[0]) & 0x0F) << 12) | ((ord($ch[1]) & 0x3F) << 6) | (ord($ch[2]) & 0x3F);
                if ($cp >= 0xFF01 && $cp <= 0xFF5E) {
                    $ch = chr($cp - 0xFF01 + 0x21);
                }
            }
            $out .= $ch;
        }
        return $out;
    }

    private static function readNumber(string $s, int &$pos, string $original): int
    {
        $p = $pos;
        $len = strlen($s);
        $v = 0;
        $n = 0;
        while ($p < $len && $s[$p] >= '0' && $s[$p] <= '9') {
            if ($n >= 4) {
                throw self::parseError($original);
            }
            $v = $v * 10 + (ord($s[$p]) - 48);
            $p++;
            $n++;
        }
        if ($n === 0) {
            throw self::parseError($original);
        }
        $pos = $p;
        return $v;
    }

    /** 1=漢字, 2=記号, 0=なし */
    private static function readSeparator(string $s, int &$pos, string $kanji): int
    {
        if ($pos >= strlen($s)) {
            return 0;
        }
        if (strncmp(substr($s, $pos), $kanji, strlen($kanji)) === 0) {
            $pos += strlen($kanji);
            return 1;
        }
        $c = $s[$pos];
        if ($c === '.' || $c === '/' || $c === '-') {
            $pos++;
            return 2;
        }
        return 0;
    }

    private static function parseError(?string $text): HikariKitDateException
    {
        return new HikariKitDateException(HikariKitDateException::PARSE, '和暦として読めません', DateErrorCodes::WAREKI_UNREADABLE);
    }

    private static function invalid(string $message, string $errorCode): HikariKitDateException
    {
        return new HikariKitDateException(HikariKitDateException::INVALID, $message, $errorCode);
    }
}
