<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Time;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Time\ErrorCodes as TimeErrorCodes;
use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Time\ErrorCodes as LookCodes;

/** 時間（長さ）。分の整数で持つ（0〜5,999,999 分＝99999 時間 59 分）。時間の読み書きと換算（関数 id time.duration.*）。 */
final class Duration
{
    /** 時間の上限（99999 時間 59 分） */
    const DUR_MAX = 5999999;
    /** 秒の上限 */
    const SEC_MAX = 359999999;   // (DUR_MAX + 1) * 60 - 1

    private function __construct()
    {
    }

    /** 時間の書き方 → 分（上限は呼ぶ側が見る。7 桁の分だけ先に !RANGE）。 */
    private static function durationMinutes(string $text): int
    {
        $s = Util::readText($text);
        if (strpos($s, ':') !== false) {
            list($h, , $mm) = Util::partition($s, ':');
            if (!(strlen($h) >= 1 && strlen($h) <= 5 && Util::digits($h) && strlen($mm) === 2 && Util::digits($mm))) {
                throw Err::parse('読み取れません', null, TimeErrorCodes::UNREADABLE);
            }
            if ((int) $mm > 59) {
                throw Err::invalid(null, '分は 00〜59 です', TimeErrorCodes::MINUTE_OVER_59);
            }
            return (int) $h * 60 + (int) $mm;
        }
        if (strpos($s, '時間') !== false) {
            list($hp, , $rest) = Util::partition($s, '時間');
            if (strpos($hp, '.') !== false) {
                list($ip, , $fp) = Util::partition($hp, '.');
                if ($rest !== '' || !Util::digits($ip) || strlen($ip) > 5 || !Util::digits($fp)) {
                    throw Err::parse('読み取れません', null, TimeErrorCodes::UNREADABLE);
                }
                if (strlen($fp) > 4) {
                    throw Err::invalid(null, '小数点以下は 4 桁までです', BizcoreErrorCodes::TOO_MANY_DECIMALS);
                }
                $d = Arith::POW10[strlen($fp)];
                $num = ((int) $ip * $d + (int) $fp) * 60;
                if ($num % $d !== 0) {
                    throw Err::invalid(null, '分で割り切れません（丸めるなら from_decimal）', TimeErrorCodes::NOT_WHOLE_MINUTE);
                }
                return intdiv($num, $d);
            }
            if (!(Util::digits($hp) && strlen($hp) <= 5)) {
                throw Err::parse('読み取れません', null, TimeErrorCodes::UNREADABLE);
            }
            $h = (int) $hp;
            if ($rest === '') {
                return $h * 60;
            }
            if ($rest === '半') {
                return $h * 60 + 30;
            }
            if (Util::endsWith($rest, '分') && strlen($rest) - 3 >= 1 && strlen($rest) - 3 <= 2
                && Util::digits(Str::sub($rest, 0, strlen($rest) - 3))) {
                $m = (int) Str::sub($rest, 0, strlen($rest) - 3);
                if ($m > 59) {
                    throw Err::invalid(null, '分は 0〜59 です', TimeErrorCodes::MINUTE_OVER_59);
                }
                return $h * 60 + $m;
            }
            throw Err::parse('読み取れません', null, TimeErrorCodes::UNREADABLE);
        }
        if (Util::endsWith($s, '分') && strlen($s) - 3 >= 1 && strlen($s) - 3 <= 7 && Util::digits(Str::sub($s, 0, strlen($s) - 3))) {
            $v = (int) Str::sub($s, 0, strlen($s) - 3);
            if ($v > self::DUR_MAX) {
                throw Err::range('時間が大きすぎます', TimeErrorCodes::DURATION_OUT_OF_RANGE);
            }
            return $v;
        }
        throw Err::parse('読み取れません', null, TimeErrorCodes::UNREADABLE);
    }

    /**
     * 時間の書き方（7:30・7時間30分・7時間半・7.75時間・450分。全角数字も読む）を分にする。
     * 読めない形は !PARSE、小数が分で割り切れないものは !INVALID、99999 時間 59 分の外は !RANGE。
     */
    public static function parse(string $text): int
    {
        try {
            $v = self::durationMinutes($text);
            if ($v > self::DUR_MAX) {
                throw Err::range('時間が大きすぎます', TimeErrorCodes::DURATION_OUT_OF_RANGE);
            }
            return $v;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DURATION_PARSE, [$text]);
        }
    }

    /** 分を時間の書き方にする。style: 0 H:MM・1 HH:MM・2 H時間M分・3 0 の位を省く。0〜5,999,999 分。 */
    public static function format(int $minutes, int $style): string
    {
        try {
            if ($style < 0 || $style > 3) {
                throw Err::invalid(null, '書き方の番号が不正です', ComErrorCodes::BAD_ENUM);
            }
            if ($minutes < 0 || $minutes > self::DUR_MAX) {
                throw Err::range('分は 0〜5999999 です', TimeErrorCodes::DURATION_OUT_OF_RANGE);
            }
            $h = intdiv($minutes, 60);
            $m = $minutes % 60;
            if ($style === 0) {
                return sprintf('%d:%02d', $h, $m);
            }
            if ($style === 1) {
                return sprintf('%02d:%02d', $h, $m);
            }
            if ($style === 2) {
                return $h . '時間' . $m . '分';
            }
            if ($h === 0) {
                return $m . '分';
            }
            return $m === 0 ? $h . '時間' : $h . '時間' . $m . '分';
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DURATION_FORMAT, [$minutes, $style]);
        }
    }

    /** 分を小数の時間にする（例: 465 分 → `7.75`）。digits は小数点以下の桁数（0〜4）、mode は端数処理（0〜3）。 */
    public static function toDecimal(int $minutes, int $digits, int $mode): string
    {
        try {
            Arith::checkRoundMode($mode);
            if ($digits < 0 || $digits > 4) {
                throw Err::invalid(null, '桁数は 0〜4 です', TimeErrorCodes::BAD_DECIMAL_DIGITS);
            }
            if ($minutes < 0 || $minutes > self::DUR_MAX) {
                throw Err::range('分は 0〜5999999 です', TimeErrorCodes::DURATION_OUT_OF_RANGE);
            }
            $d = Arith::POW10[$digits];
            $v = Arith::roundDiv($minutes * $d, 60, $mode);
            if ($digits === 0) {
                return (string) $v;
            }
            return intdiv($v, $d) . '.' . str_pad((string) ($v % $d), $digits, '0', STR_PAD_LEFT);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DURATION_TO_DECIMAL, [$minutes, $digits, $mode]);
        }
    }

    /** 小数の時間（`7.75`。全角数字も読む）を分にする。小数点以下は 4 桁まで。 */
    public static function fromDecimal(string $text, int $mode): int
    {
        try {
            Arith::checkRoundMode($mode);
            $s = Util::readText($text);
            list($ip, $dot, $fp) = Util::partition($s, '.');
            if (!Util::digits($ip) || ($dot !== '' && !Util::digits($fp))) {
                throw Err::parse('読み取れません', null, TimeErrorCodes::UNREADABLE);
            }
            if (strlen($fp) > 4) {
                throw Err::invalid(null, '小数点以下は 4 桁までです', BizcoreErrorCodes::TOO_MANY_DECIMALS);
            }
            if (strlen($ip) > 5) {
                throw Err::range('時間が大きすぎます', TimeErrorCodes::DURATION_OUT_OF_RANGE);
            }
            $d = Arith::POW10[strlen($fp)];
            return Arith::roundDiv(((int) $ip * $d + ($dot !== '' ? (int) $fp : 0)) * 60, $d, $mode);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DURATION_FROM_DECIMAL, [$text, $mode]);
        }
    }

    /** `H:MM:SS` を秒にする（全角数字も読む）。読めない形は !PARSE、分・秒が 60 以上は !INVALID。 */
    public static function hmsToSeconds(string $text): int
    {
        try {
            $s = Util::readText($text);
            $parts = explode(':', $s);
            if (count($parts) !== 3) {
                throw Err::parse('読み取れません', null, TimeErrorCodes::UNREADABLE);
            }
            list($h, $m, $sec) = $parts;
            if (!(strlen($h) >= 1 && strlen($h) <= 5 && Util::digits($h) && strlen($m) === 2 && Util::digits($m)
                && strlen($sec) === 2 && Util::digits($sec))) {
                throw Err::parse('読み取れません', null, TimeErrorCodes::UNREADABLE);
            }
            if ((int) $m > 59 || (int) $sec > 59) {
                throw Err::invalid(null, '分・秒は 00〜59 です', TimeErrorCodes::MINUTE_OVER_59);
            }
            return (int) $h * 3600 + (int) $m * 60 + (int) $sec;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DURATION_HMS_TO_SECONDS, [$text]);
        }
    }

    /** 秒を `H:MM:SS` にする。0〜359,999,999 秒の外は !RANGE。 */
    public static function secondsToHms(int $seconds): string
    {
        try {
            if ($seconds < 0 || $seconds > self::SEC_MAX) {
                throw Err::range('秒は 0〜359999999 です', TimeErrorCodes::DURATION_OUT_OF_RANGE);
            }
            return sprintf('%d:%02d:%02d', intdiv($seconds, 3600), intdiv($seconds, 60) % 60, $seconds % 60);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DURATION_SECONDS_TO_HMS, [$seconds]);
        }
    }

    /** 分を unit 分（1〜1440）の単位に丸める（例: 62 分を 15 分単位で切り上げ → 75）。 */
    public static function roundMinutes(int $minutes, int $unit, int $mode): int
    {
        try {
            Arith::checkRoundMode($mode);
            if ($unit < 1 || $unit > 1440) {
                throw Err::invalid(null, '単位は 1〜1440 分です', TimeErrorCodes::BAD_ROUND_UNIT);
            }
            if ($minutes < 0 || $minutes > self::DUR_MAX) {
                throw Err::range('分は 0〜5999999 です', TimeErrorCodes::DURATION_OUT_OF_RANGE);
            }
            return Arith::roundDiv($minutes, $unit, $mode) * $unit;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DURATION_ROUND_MINUTES, [$minutes, $unit, $mode]);
        }
    }
}
