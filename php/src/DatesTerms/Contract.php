<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesTerms;

use DateTimeImmutable;
use DateTimeInterface;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\DatesCalc\Core;
use MileageTechno\HikariKit\DatesCalc\DateCalc;
use MileageTechno\HikariKit\DatesCalendar\CompanyCalendar;
use MileageTechno\HikariKit\DatesTerms\ErrorCodes as DatesTermsErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\DatesTerms\ErrorCodes as LookCodes;

/**
 * 契約の期間・保証・更新・通知の期限（関数 id dates.terms.contract_end ほか）。
 * 期間 term は `1年`・`6か月`・`90日`・`2週間`・`1年6か月` など。first_day（初日の扱い）: 0 開始日を初日に入れる・1 入れない（翌日から数える）。
 */
final class Contract
{
    const KA = ['か', 'ヶ', 'ケ', 'カ', 'ヵ', '箇'];

    private function __construct()
    {
    }

    /**
     * `90日`・`90d`・`3か月`・`3m`・`1年`・`1年6か月`・`2週間`・`1週間3日` など → ['m' か 'd', 数]。
     * 月の仲間（年・月）と日の仲間（週・日）を混ぜると !PARSE。0 は !INVALID。
     *
     * @return array{0: string, 1: int}
     */
    public static function parsePeriod(string $text): array
    {
        $s = Util::squash($text);
        if ($s === '') {
            throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
        }
        $len = strlen($s);
        $i = 0;
        $months = null;
        $days = null;
        $lastRank = ['m' => -1, 'd' => -1];
        while ($i < $len) {
            if (!($s[$i] >= '0' && $s[$i] <= '9')) {
                throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
            }
            list($v, $j) = Util::digitsAt($s, $i, 7);
            if ($j >= $len) {
                throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
            }
            $c = Str::sub($s, $j, 3);
            if ($c === '年' || $s[$j] === 'y') {
                $grp = 'm';
                $rank = 0;
                $mult = 12;
                $j += $c === '年' ? 3 : 1;
            } elseif (in_array($c, self::KA, true) && Util::startsWith($s, '月', $j + 3)) {
                $grp = 'm';
                $rank = 1;
                $mult = 1;
                $j += 6;
            } elseif ($c === '月' || $s[$j] === 'm') {
                $grp = 'm';
                $rank = 1;
                $mult = 1;
                $j += $c === '月' ? 3 : 1;
            } elseif (Util::startsWith($s, '週間', $j)) {
                $grp = 'd';
                $rank = 0;
                $mult = 7;
                $j += 6;
            } elseif ($c === '週' || $s[$j] === 'w') {
                $grp = 'd';
                $rank = 0;
                $mult = 7;
                $j += $c === '週' ? 3 : 1;
            } elseif ($c === '日' || $s[$j] === 'd') {
                $grp = 'd';
                $rank = 1;
                $mult = 1;
                $j += $c === '日' ? 3 : 1;
            } else {
                throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
            }
            if ($rank <= $lastRank[$grp]) {
                throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
            }
            $lastRank[$grp] = $rank;
            if ($j < $len && Util::startsWith($s, '間', $j) && !($rank === 0 && $grp === 'd')) {
                $j += 3;
            }
            if ($grp === 'm') {
                $months = ($months ?? 0) + $v * $mult;
            } else {
                $days = ($days ?? 0) + $v * $mult;
            }
            $i = $j;
        }
        if ($months !== null && $days !== null) {
            throw Err::parse('読み取れません', null, DatesTermsErrorCodes::UNREADABLE);
        }
        if ($months !== null) {
            if ($months === 0) {
                throw Err::invalid(null, '期間が 0 です', DatesTermsErrorCodes::BAD_TERM_LENGTH);
            }
            if ($months > Util::TERM_MONTHS_MAX) {
                throw Err::range('期間が長すぎます', DatesTermsErrorCodes::TERM_TOO_LONG);
            }
            return ['m', $months];
        }
        if ($days === 0) {
            throw Err::invalid(null, '期間が 0 です', DatesTermsErrorCodes::BAD_TERM_LENGTH);
        }
        if ($days > Util::TERM_DAYS_MAX) {
            throw Err::range('期間が長すぎます', DatesTermsErrorCodes::TERM_TOO_LONG);
        }
        return ['d', (int) $days];
    }

    /**
     * base 日（通日）を起算日として n か月（kind='m'）・n 日（'d'）の期間が満了する日（通日）。
     * 民法 143 条: 月は応当日の前日、応当日がなければその月の末日。
     */
    public static function periodEnd(int $base, string $kind, int $n): int
    {
        if ($kind === 'd') {
            return Core::chk($base + $n - 1);
        }
        list($y, $m, $d) = Core::fromOrd($base);
        list($y2, $m2) = Core::ymAdd($y, $m, $n);
        if ($d <= Core::dim($y2, $m2)) {
            return Core::toOrd($y2, $m2, $d) - 1;
        }
        return Core::toOrd($y2, $m2, Core::dim($y2, $m2));
    }

    private static function needFirstDay(int $firstDay): void
    {
        Util::needEnum($firstDay, [0, 1]);
    }

    /** 期間の起算日（初日を入れるなら開始日、入れないなら翌日） */
    private static function firstBase(int $start, int $firstDay): int
    {
        return $firstDay === 0 ? $start : Core::chk($start + 1);
    }

    /** 開始日 start から期間 term の契約が満了する日。 */
    public static function contractEnd(DateTimeInterface $start, string $term, int $firstDay): DateTimeImmutable
    {
        try {
            self::needFirstDay($firstDay);
            list($kind, $n) = self::parsePeriod($term);
            return Core::dateOf(self::periodEnd(self::firstBase(Core::ordOf($start), $firstDay), $kind, $n));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_CONTRACT_END, [$start, $term, $firstDay]);
        }
    }

    /** 引渡日 delivery の翌日から数えた保証期間の満了日。 */
    public static function warrantyEnd(DateTimeInterface $delivery, string $term): DateTimeImmutable
    {
        try {
            list($kind, $n) = self::parsePeriod($term);
            return Core::dateOf(self::periodEnd(Core::chk(Core::ordOf($delivery) + 1), $kind, $n));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_WARRANTY_END, [$delivery, $term]);
        }
    }

    /** 更新ごとの期間 term で n 回更新した後の満了日（n=0 は最初の期間の満了日。10,000 回まで）。 */
    public static function renewalEnd(DateTimeInterface $start, string $term, int $n, int $firstDay): DateTimeImmutable
    {
        try {
            self::needFirstDay($firstDay);
            list($kind, $k) = self::parsePeriod($term);
            if ($n < 0) {
                throw Err::invalid(null, '更新の回数が負です', DatesTermsErrorCodes::BAD_COUNT);
            }
            if ($n > Util::RENEW_LIMIT) {
                throw Err::range('更新の回数は 10000 までです', DatesTermsErrorCodes::TOO_MANY_RENEWALS);
            }
            $e = self::periodEnd(self::firstBase(Core::ordOf($start), $firstDay), $kind, $k);
            for ($i = 0; $i < $n; $i++) {
                $e = self::periodEnd(Core::chk($e + 1), $kind, $k);
            }
            return Core::dateOf($e);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_RENEWAL_END, [$start, $term, $n, $firstDay]);
        }
    }

    /**
     * 日 on を含む期間 [初日, 満了日]（開始日 start から更新を繰り返したもの）。on が start より前なら !INVALID。
     *
     * @return DateTimeImmutable[]
     */
    public static function currentTerm(DateTimeInterface $start, string $term, DateTimeInterface $on, int $firstDay): array
    {
        try {
            self::needFirstDay($firstDay);
            list($kind, $k) = self::parsePeriod($term);
            $s = Core::ordOf($start);
            $o = Core::ordOf($on);
            $base = self::firstBase($s, $firstDay);
            if ($o < $s) {
                throw Err::invalid(null, '調べる日が開始日より前です', DatesTermsErrorCodes::ON_BEFORE_START);
            }
            $frm = $s;
            $e = self::periodEnd($base, $kind, $k);
            $cnt = 0;
            while ($e < $o) {
                $frm = Core::chk($e + 1);
                $e = self::periodEnd($frm, $kind, $k);
                $cnt++;
                if ($cnt > Util::RENEW_LIMIT) {
                    throw Err::range('更新の回数が 10000 を超えます', DatesTermsErrorCodes::TOO_MANY_RENEWALS);
                }
            }
            return [Core::dateOf($frm), Core::dateOf($e)];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_CURRENT_TERM, [$start, $term, $on, $firstDay]);
        }
    }

    /**
     * 基準の日 base（満了日など）から notice（`60日`・`3か月`）さかのぼった通知の期限。
     * endMode は月の戻し方（0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ）、休みの日は adjust で寄せる。
     */
    public static function noticeDeadline(DateTimeInterface $base, string $notice, int $endMode, string $calendar, int $adjust): DateTimeImmutable
    {
        try {
            Util::needEnum($endMode, [0, 1, 2]);
            Util::needEnum($adjust, [0, 1, 2, 3, 4]);
            list($kind, $n) = self::parsePeriod($notice);
            $cal = CompanyCalendar::parse($calendar);
            $b = Core::ordOf($base);
            $d = $kind === 'd' ? Core::chk($b - $n) : DateCalc::addMonthsOrd($b, -$n, $endMode);
            return Core::dateOf(Util::adjustDay($cal, $d, $adjust));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_NOTICE_DEADLINE, [$base, $notice, $endMode, $calendar, $adjust]);
        }
    }
}
