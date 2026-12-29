<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesTerms;

use DateTimeImmutable;
use DateTimeInterface;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Spec;
use MileageTechno\HikariKit\DatesCalc\Core;
use MileageTechno\HikariKit\DatesCalc\DateCalc;
use MileageTechno\HikariKit\DatesCalendar\CompanyCalendar;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\DatesTerms\ErrorCodes as DatesTermsErrorCodes;
use MileageTechno\HikariKit\Dates\DateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\DatesTerms\ErrorCodes as LookCodes;

/**
 * 締めと支払いの書き方・締めの期間と月度・支払日・手形のサイト（関数 id dates.terms.parse ほか）。
 * 締め日 closingDay は 0〜31（0 と 31 は月末）。カレンダー calendar は dates_calendar の定義の文字列。
 *
 * 休みの日の寄せ方 adjust: 0 そのまま・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌）
 * 月度の名づけ naming: 0 期間の終わりの月・1 期間の始まりの月（締め日 0〜28 だけ）
 */
final class Terms
{
    const PAY_SUFFIX = ['', 'お支払い', 'お支払', '支払い', '支払', '払い', '払', '振込み', '振込'];
    const KA = ['か', 'ヶ', 'ケ', 'カ', 'ヵ', '箇'];

    private function __construct()
    {
    }

    private static function day31(int $v): int
    {
        return $v === 31 ? 0 : $v;
    }

    /**
     * 締め日と支払い方の内部の形。close・after・pay・days（無ければ null）
     *
     * @return array{close: int, after: ?int, pay: ?int, days: ?int}
     */
    private static function mk(int $close, ?int $after = null, ?int $pay = null, ?int $days = null): array
    {
        return ['close' => $close, 'after' => $after, 'pay' => $pay, 'days' => $days];
    }

    /** @param array{close: int, after: ?int, pay: ?int, days: ?int} $t */
    private static function specOf(array $t): string
    {
        if ($t['days'] !== null) {
            return 'close=' . $t['close'] . ';days=' . $t['days'];
        }
        return 'close=' . $t['close'] . ';after=' . $t['after'] . ';pay=' . $t['pay'];
    }

    /** @param array{close: int, after: ?int, pay: ?int, days: ?int} $t */
    private static function japanese(array $t): string
    {
        $c = $t['close'] === 0 ? '月末' : $t['close'] . '日';
        if ($t['days'] !== null) {
            return $c . '締め' . $t['days'] . '日後払い';
        }
        $p = $t['pay'] === 0 ? '末' : $t['pay'] . '日';
        $a = $t['after'] <= 2 ? ['当月', '翌月', '翌々月'][$t['after']] : $t['after'] . 'か月後の';
        return $c . '締め' . $a . $p . '払い';
    }

    private static function specTerms(string $text): array
    {
        $spec = Spec::parse($text, ['close', 'after', 'pay', 'days']);
        $close = Spec::int($spec, 'close', 0, 31);
        if (array_key_exists('days', $spec)) {
            foreach (['after', 'pay'] as $k) {
                if (array_key_exists($k, $spec)) {
                    throw Err::invalid($k, '不正な値です', DatesTermsErrorCodes::SPEC_KEY_NOT_ALLOWED);
                }
            }
            return self::mk(self::day31($close), null, null, Spec::int($spec, 'days', 1, Util::SITE_DAYS_MAX));
        }
        $after = Spec::int($spec, 'after', 0, 120);
        $pay = Spec::int($spec, 'pay', 0, 31);
        return self::mk(self::day31($close), $after, self::day31($pay));
    }

    /**
     * `月末日` `月末` `末日` `末` `N日` を読む → [日・0 は月末, 次の位置]。読めなければ null
     *
     * @return int[]|null
     */
    private static function dayAt(string $s, int $i): ?array
    {
        foreach (['月末日', '月末', '末日', '末'] as $w) {
            if (Util::startsWith($s, $w, $i)) {
                return [0, $i + strlen($w)];
            }
        }
        if ($i < strlen($s) && $s[$i] >= '0' && $s[$i] <= '9') {
            list($n, $j) = Util::digitsAt($s, $i, 3);
            if (Util::startsWith($s, '日', $j)) {
                if ($n < 1 || $n > 31) {
                    throw Err::invalid(null, '日は 1〜31 です', DatesTermsErrorCodes::BAD_CLOSING_DAY);
                }
                return [self::day31($n), $j + 3];
            }
        }
        return null;
    }

    private static function phrasePay(string $s, int $i, int $close, int $after): array
    {
        $got = self::dayAt($s, $i);
        if ($got === null) {
            throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
        }
        list($pay, $j) = $got;
        if (!in_array(Str::sub($s, $j), self::PAY_SUFFIX, true)) {
            throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
        }
        return self::mk($close, $after, $pay);
    }

    private static function phraseTerms(string $text): array
    {
        $s = str_replace('〆', '締め', Util::squash($text));
        if (Util::startsWith($s, '毎月')) {
            $s = Str::sub($s, 6);
        }
        $got = self::dayAt($s, 0);
        if ($got === null) {
            throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
        }
        list($close, $i) = $got;
        if (Util::startsWith($s, '締め', $i)) {
            $i += 6;
        } elseif (Util::startsWith($s, '締', $i)) {
            $i += 3;
        } else {
            throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
        }
        $len = strlen($s);
        // N日後払い・N日サイト
        if ($i < $len && $s[$i] >= '0' && $s[$i] <= '9') {
            list($n, $j) = Util::digitsAt($s, $i, 4);
            if (Util::startsWith($s, '日', $j) && (Util::startsWith($s, '後', $j + 3) || Util::startsWith($s, 'サイト', $j + 3))) {
                if ($n < 1 || $n > Util::SITE_DAYS_MAX) {
                    throw Err::invalid(null, '日数は 1〜3650 です', DatesTermsErrorCodes::BAD_TERM_LENGTH);
                }
                $j = Util::startsWith($s, '後', $j + 3) ? $j + 6 : $j + 12;
                if (!in_array(Str::sub($s, $j), self::PAY_SUFFIX, true)) {
                    throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
                }
                return self::mk($close, null, null, $n);
            }
            if ($j < $len && in_array(Str::sub($s, $j, 3), self::KA, true) && Util::startsWith($s, '月後', $j + 3)) {
                if ($n < 1 || $n > 120) {
                    throw Err::invalid(null, '月数は 1〜120 です', DatesTermsErrorCodes::BAD_TERM_LENGTH);
                }
                $after = $n;
                $i = $j + 9;
                if (Util::startsWith($s, 'の', $i)) {
                    $i += 3;
                }
                return self::phrasePay($s, $i, $close, $after);
            }
        }
        foreach ([['翌々月', 2], ['翌翌月', 2], ['翌月', 1], ['当月', 0]] as $wa) {
            if (Util::startsWith($s, $wa[0], $i)) {
                return self::phrasePay($s, $i + strlen($wa[0]), $close, $wa[1]);
            }
        }
        throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
    }

    /** 締めと支払いの書き方（日本語か `close=…;after=…;pay=…` の spec）を読む。 */
    private static function readTerms(string $text): array
    {
        return strpos($text, '=') !== false ? self::specTerms($text) : self::phraseTerms($text);
    }

    private static function needClose(int $c): void
    {
        if ($c < 0 || $c > 31) {
            throw Err::invalid(null, '締め日は 0〜31 です（0 と 31 は月末）', DatesTermsErrorCodes::BAD_CLOSING_DAY);
        }
    }

    /** y 年 m 月の締めの期間の初日（前の月の締め日の翌日） */
    private static function prevCloseNextDay(int $y, int $m, int $c): int
    {
        if ($y === 1 && $m === 1) {
            if ($c === 0 || $c >= 31) {
                return 1;
            }
            throw Err::range('0001-01 より前の締め日は扱えません', DateErrorCodes::DATE_OUT_OF_RANGE);
        }
        list($py, $pm) = Core::ymAdd($y, $m, -1);
        return Util::closeOf($py, $pm, $c) + 1;
    }

    private static function payOrd(int $n, array $t): int
    {
        $e = Util::closingOrd($n, $t['close']);
        if ($t['days'] !== null) {
            return Core::chk($e + $t['days']);
        }
        list($y, $m) = Core::fromOrd($e);
        list($y2, $m2) = Core::ymAdd($y, $m, $t['after']);
        return Util::closeOf($y2, $m2, $t['pay']);
    }

    private static function needNamingEnum(int $naming): void
    {
        Util::needEnum($naming, [0, 1]);
    }

    /** 期間の始まりの月で名づけるのは締め日 0〜28 だけ */
    private static function needNaming(int $c, int $naming): void
    {
        if ($naming === 1 && $c > 28) {
            throw Err::invalid(null, '期間の始まりの月で名づけるのは締め日 0〜28 だけです', DatesTermsErrorCodes::NAMING_CLOSING_DAY);
        }
    }

    /** 締めと支払いの書き方を spec（`close=20;after=1;pay=10`）にする。 */
    public static function parse(string $text): string
    {
        try {
            return self::specOf(self::readTerms($text));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_PARSE, [$text]);
        }
    }

    /** 書き方か spec を日本語の書き方（`20日締め翌月10日払い`）にする。 */
    public static function format(string $text): string
    {
        try {
            return self::japanese(self::readTerms($text));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_FORMAT, [$text]);
        }
    }

    /** date を含む締めの期間の締め日。 */
    public static function closingDate(DateTimeInterface $date, int $closingDay): DateTimeImmutable
    {
        try {
            self::needClose($closingDay);
            return Core::dateOf(Util::closingOrd(Core::ordOf($date), $closingDay));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_CLOSING_DATE, [$date, $closingDay]);
        }
    }

    /**
     * date を含む締めの期間 [初日, 締め日]。
     *
     * @return DateTimeImmutable[]
     */
    public static function closingPeriod(DateTimeInterface $date, int $closingDay): array
    {
        try {
            self::needClose($closingDay);
            $e = Util::closingOrd(Core::ordOf($date), $closingDay);
            list($y, $m) = Core::fromOrd($e);
            return [Core::dateOf(self::prevCloseNextDay($y, $m, $closingDay)), Core::dateOf($e)];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_CLOSING_PERIOD, [$date, $closingDay]);
        }
    }

    /**
     * 年月 fromYm〜toYm（`YYYY-MM`）の月ごとの締め日の一覧。1,200 か月まで。
     *
     * @return DateTimeImmutable[]
     */
    public static function closingDates(string $fromYm, string $toYm, int $closingDay): array
    {
        try {
            list($ya, $ma) = Core::parseYm($fromYm);
            list($yb, $mb) = Core::parseYm($toYm);
            self::needClose($closingDay);
            $cnt = ($yb * 12 + $mb) - ($ya * 12 + $ma) + 1;
            if ($cnt > Util::MONTH_LIMIT) {
                throw Err::range('月の一覧は 1200 か月までです', DatesTermsErrorCodes::TOO_MANY_MONTHS);
            }
            $out = [];
            for ($k = 0; $k < max($cnt, 0); $k++) {
                list($y, $m) = Core::ymAdd($ya, $ma, $k);
                $out[] = Core::dateOf(Util::closeOf($y, $m, $closingDay));
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_CLOSING_DATES, [$fromYm, $toYm, $closingDay]);
        }
    }

    /** date の月度（`YYYY-MM`）。naming 0 は期間の終わりの月、1 は期間の始まりの月（締め日 0〜28 だけ）。 */
    public static function fiscalMonth(DateTimeInterface $date, int $closingDay, int $naming): string
    {
        try {
            self::needNamingEnum($naming);
            self::needClose($closingDay);
            self::needNaming($closingDay, $naming);
            list($y, $m) = Core::fromOrd(Util::closingOrd(Core::ordOf($date), $closingDay));
            if ($naming === 1 && $closingDay !== 0) {
                list($y, $m) = Core::ymAdd($y, $m, -1);
            }
            return Core::fmtYm($y, $m);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_FISCAL_MONTH, [$date, $closingDay, $naming]);
        }
    }

    /**
     * 月度 ym（`YYYY-MM`）の期間 [初日, 末日]。
     *
     * @return DateTimeImmutable[]
     */
    public static function fiscalMonthRange(string $ym, int $closingDay, int $naming): array
    {
        try {
            self::needNamingEnum($naming);
            list($y, $m) = Core::parseYm($ym);
            self::needClose($closingDay);
            self::needNaming($closingDay, $naming);
            if ($naming === 1 && $closingDay !== 0) {
                list($y2, $m2) = Core::ymAdd($y, $m, 1);
                return [Core::dateOf(Util::closeOf($y, $m, $closingDay) + 1), Core::dateOf(Util::closeOf($y2, $m2, $closingDay))];
            }
            return [Core::dateOf(self::prevCloseNextDay($y, $m, $closingDay)), Core::dateOf(Util::closeOf($y, $m, $closingDay))];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_FISCAL_MONTH_RANGE, [$ym, $closingDay, $naming]);
        }
    }

    /** 取引日 date の支払日。terms は締めと支払いの書き方、calendar は会社のカレンダーの定義、adjust は休みの日の寄せ方（0〜4）。 */
    public static function paymentDate(DateTimeInterface $date, string $terms, string $calendar, int $adjust): DateTimeImmutable
    {
        try {
            Util::needEnum($adjust, [0, 1, 2, 3, 4]);
            $t = self::readTerms($terms);
            $cal = CompanyCalendar::parse($calendar);
            return Core::dateOf(Util::adjustDay($cal, self::payOrd(Core::ordOf($date), $t), $adjust));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_PAYMENT_DATE, [$date, $terms, $calendar, $adjust]);
        }
    }

    /**
     * 年月 fromYm〜toYm の月ごとの支払日の一覧（その月の締め日の分）。1,200 か月まで。
     *
     * @return DateTimeImmutable[]
     */
    public static function paymentDates(string $fromYm, string $toYm, string $terms, string $calendar, int $adjust): array
    {
        try {
            Util::needEnum($adjust, [0, 1, 2, 3, 4]);
            list($ya, $ma) = Core::parseYm($fromYm);
            list($yb, $mb) = Core::parseYm($toYm);
            $t = self::readTerms($terms);
            $cal = CompanyCalendar::parse($calendar);
            $cnt = ($yb * 12 + $mb) - ($ya * 12 + $ma) + 1;
            if ($cnt > Util::MONTH_LIMIT) {
                throw Err::range('月の一覧は 1200 か月までです', DatesTermsErrorCodes::TOO_MANY_MONTHS);
            }
            $out = [];
            for ($k = 0; $k < max($cnt, 0); $k++) {
                list($y, $m) = Core::ymAdd($ya, $ma, $k);
                $out[] = Core::dateOf(Util::adjustDay($cal, self::payOrd(Util::closeOf($y, $m, $t['close']), $t), $adjust));
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_PAYMENT_DATES, [$fromYm, $toYm, $terms, $calendar, $adjust]);
        }
    }

    /** 手形のサイト（`90日`・`3か月`・`90d`・`3m`）の満期日。休みの日は adjust で寄せる。 */
    public static function billDueDate(DateTimeInterface $date, string $site, string $calendar, int $adjust): DateTimeImmutable
    {
        try {
            Util::needEnum($adjust, [0, 1, 2, 3, 4]);
            $s = Util::squash($site);
            if ($s === '') {
                throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
            }
            list($v, $j) = Util::digitsAt($s, 0, 6);
            $rest = Str::sub($s, $j);
            if (in_array($rest, ['日', 'd', '日間'], true)) {
                $kind = 'd';
            } elseif (in_array($rest, ['m', 'か月', 'ヶ月', 'ケ月', 'カ月', 'ヵ月', '箇月', '月'], true)) {
                $kind = 'm';
            } else {
                throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
            }
            if ($v < 1) {
                throw Err::invalid(null, 'サイトは 1 以上です', DatesTermsErrorCodes::BAD_TERM_LENGTH);
            }
            $cal = CompanyCalendar::parse($calendar);
            $base = Core::ordOf($date);
            if ($kind === 'd') {
                if ($v > Util::SITE_DAYS_MAX) {
                    throw Err::range('日数は 3650 までです', DatesTermsErrorCodes::TERM_TOO_LONG);
                }
                $d = Core::chk($base + $v);
            } else {
                if ($v > Util::SITE_MONTHS_MAX) {
                    throw Err::range('月数は 120 までです', DatesTermsErrorCodes::TERM_TOO_LONG);
                }
                $d = DateCalc::addMonthsOrd($base, $v, 0);
            }
            return Core::dateOf(Util::adjustDay($cal, $d, $adjust));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_BILL_DUE_DATE, [$date, $site, $calendar, $adjust]);
        }
    }
}
