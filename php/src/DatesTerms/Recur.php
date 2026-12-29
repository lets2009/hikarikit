<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesTerms;

use DateTimeImmutable;
use DateTimeInterface;
use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Spec;
use MileageTechno\HikariKit\DatesCalc\Core;
use MileageTechno\HikariKit\DatesCalc\HikariKitCalcException;
use MileageTechno\HikariKit\DatesCalendar\CompanyCalendar;
use MileageTechno\HikariKit\DatesTerms\ErrorCodes as DatesTermsErrorCodes;
use MileageTechno\HikariKit\Dates\DateErrorCodes;
use MileageTechno\HikariKit\DatesCalendar\ErrorCodes as DatesCalendarErrorCodes;
use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\DatesTerms\ErrorCodes as LookCodes;

/** 繰り返しの予定（関数 id dates.terms.recur_next）。 */
final class Recur
{
    const REC_COMMON = ['type', 'include', 'adjust'];
    const REC_KEYS = [
        'daily' => ['interval'],
        'weekly' => ['interval', 'weekday'],
        'monthly_day' => ['interval', 'day', 'short'],
        'monthly_end' => ['interval'],
        'monthly_nth' => ['interval', 'nth', 'weekday'],
        'monthly_bd' => ['interval', 'nth'],
        'yearly' => ['interval', 'month', 'day', 'short'],
    ];
    const REC_INTERVAL_MAX = ['daily' => 3700, 'weekly' => 520, 'monthly_day' => 120, 'monthly_end' => 120,
        'monthly_nth' => 120, 'monthly_bd' => 120, 'yearly' => 100];
    const WD = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    const REC_SCAN_LIMIT = 200000;
    /** 寄せた日が起点以降のものを数えるため、起点の何日前の予定から数え始めるか */
    const REC_BACK = 62;
    /**
     * カレンダーを引く回数の上限（1 回の呼び出しで。休みが多い定義でも計算の時間を抑える。超えたら !RANGE）。
     * 数えるのは「その日が営業日か」を調べた回数。
     */
    const REC_BD_BUDGET = 300000;

    /** @var array 読み込み済みのカレンダー */
    private $cal;
    /** @var int カレンダーを引いた回数 */
    private $budget = 0;

    private function __construct(array $cal)
    {
        $this->cal = $cal;
    }

    /** @return array<string, mixed> */
    private static function parseRule(string $rule): array
    {
        $allowed = self::REC_COMMON;
        foreach (self::REC_KEYS as $ks) {
            foreach ($ks as $k) {
                $allowed[] = $k;
            }
        }
        $allowed = array_values(array_unique($allowed));
        sort($allowed, SORT_STRING);
        $spec = Spec::parse($rule, $allowed);
        $typ = $spec['type'] ?? null;
        if ($typ === null || !array_key_exists($typ, self::REC_KEYS)) {
            throw Err::invalid('type', '不正な値です', DatesTermsErrorCodes::BAD_RULE);
        }
        foreach ($spec as $k => $_) {
            $k = (string) $k;
            if (!in_array($k, self::REC_COMMON, true) && !in_array($k, self::REC_KEYS[$typ], true)) {
                throw Err::invalid($k, '不正な値です', DatesTermsErrorCodes::SPEC_KEY_NOT_ALLOWED);
            }
        }
        $r = ['type' => $typ];
        $r['interval'] = Spec::int($spec, 'interval', 1, self::REC_INTERVAL_MAX[$typ], 1);
        $r['include'] = Spec::int($spec, 'include', 0, 1, 0);
        $r['adjust'] = Spec::int($spec, 'adjust', 0, 4, 0);
        if (in_array('short', self::REC_KEYS[$typ], true)) {
            $sh = $spec['short'] ?? 'clip';
            if ($sh !== 'clip' && $sh !== 'skip') {
                throw Err::invalid('short', '不正な値です', DatesTermsErrorCodes::BAD_RULE);
            }
            $r['short'] = $sh;
        }
        if ($typ === 'weekly') {
            if (!array_key_exists('weekday', $spec)) {
                throw Err::invalid('weekday', '不正な値です', DatesTermsErrorCodes::BAD_RULE);
            }
            $items = explode(',', $spec['weekday']);
            $idx = [];
            foreach ($items as $t) {
                $p = array_search($t, self::WD, true);
                if ($p === false) {
                    throw Err::invalid('weekday', '不正な値です', DatesTermsErrorCodes::BAD_RULE);
                }
                $idx[$p + 1] = true;
            }
            $w = array_keys($idx);
            sort($w);
            $r['weekday'] = $w;
        }
        if ($typ === 'monthly_day') {
            $r['day'] = Spec::int($spec, 'day', 1, 31);
        }
        if ($typ === 'monthly_nth') {
            $nth = Spec::int($spec, 'nth', -5, 5);
            if ($nth === 0) {
                throw Err::invalid('nth', '不正な値です', DatesTermsErrorCodes::BAD_RULE);
            }
            $r['nth'] = $nth;
            $wd = $spec['weekday'] ?? null;
            $p = $wd === null ? false : array_search($wd, self::WD, true);
            if ($p === false) {
                throw Err::invalid('weekday', '不正な値です', DatesTermsErrorCodes::BAD_RULE);
            }
            $r['weekday'] = $p + 1;
        }
        if ($typ === 'monthly_bd') {
            $nth = Spec::int($spec, 'nth', -23, 23);
            if ($nth === 0) {
                throw Err::invalid('nth', '不正な値です', DatesTermsErrorCodes::BAD_RULE);
            }
            $r['nth'] = $nth;
        }
        if ($typ === 'yearly') {
            $r['month'] = Spec::int($spec, 'month', 1, 12);
            $r['day'] = Spec::int($spec, 'day', 1, 31);
            if ($r['day'] > Core::dim(2000, $r['month'])) {
                throw Err::invalid('day', '不正な値です', DatesTermsErrorCodes::BAD_RULE);
            }
        }
        return $r;
    }

    /**
     * anchor 以降で lo 以上の元の予定の日（寄せる前）を昇順に出す。9999-12-31 を超えたら終わり
     *
     * @param array<string, mixed> $r
     * @return \Generator<int>
     */
    private static function candidates(array $r, int $anchor, int $lo, Recur $cal): \Generator
    {
        $typ = $r['type'];
        $itv = $r['interval'];
        $scans = 0;
        if ($typ === 'daily') {
            $k = max(0, -Arith::fdiv($anchor - $lo, $itv));
            while (true) {
                $c = $anchor + $k * $itv;
                if ($c > Core::MAX_ORD) {
                    return;
                }
                yield $c;
                $k++;
            }
        }
        if ($typ === 'weekly') {
            $w0 = $anchor - (Core::isoWd($anchor) - 1);
            $step = 7 * $itv;
            $k = max(0, Arith::fdiv($lo - $w0, $step));
            while (true) {
                $base = $w0 + $k * $step;
                if ($base > Core::MAX_ORD) {
                    return;
                }
                foreach ($r['weekday'] as $wd) {
                    $c = $base + $wd - 1;
                    if ($c >= $anchor && $c >= $lo) {
                        if ($c > Core::MAX_ORD) {
                            return;
                        }
                        yield $c;
                    }
                }
                $k++;
            }
        }
        list($ay, $am) = Core::fromOrd($anchor);
        if ($typ === 'yearly') {
            $k = max(0, Arith::fdiv(Core::fromOrd($lo)[0] - $ay, $itv));
            while (true) {
                $y = $ay + $k * $itv;
                if ($y > 9999) {
                    return;
                }
                $scans++;
                if ($scans > self::REC_SCAN_LIMIT) {
                    throw Err::range('探す範囲が広すぎます', DatesTermsErrorCodes::SEARCH_TOO_WIDE);
                }
                $mo = $r['month'];
                $d = $r['day'];
                if ($d <= Core::dim($y, $mo)) {
                    $c = Core::toOrd($y, $mo, $d);
                } elseif ($r['short'] === 'clip') {
                    $c = Core::toOrd($y, $mo, Core::dim($y, $mo));
                } else {
                    $c = null;
                }
                if ($c !== null && $c >= $anchor && $c >= $lo) {
                    yield $c;
                }
                $k++;
            }
        }
        $idx0 = $ay * 12 + $am - 1;
        list($ly, $lm) = Core::fromOrd($lo);
        $k = max(0, Arith::fdiv($ly * 12 + $lm - 1 - $idx0, $itv));
        while (true) {
            $t = $idx0 + $k * $itv;
            $y = intdiv($t, 12);
            $m = $t % 12 + 1;
            if ($y > 9999) {
                return;
            }
            $scans++;
            if ($scans > self::REC_SCAN_LIMIT) {
                throw Err::range('探す範囲が広すぎます', DatesTermsErrorCodes::SEARCH_TOO_WIDE);
            }
            $dm = Core::dim($y, $m);
            $c = null;
            if ($typ === 'monthly_day') {
                if ($r['day'] <= $dm) {
                    $c = Core::toOrd($y, $m, $r['day']);
                } elseif ($r['short'] === 'clip') {
                    $c = Core::toOrd($y, $m, $dm);
                }
            } elseif ($typ === 'monthly_end') {
                $c = Core::toOrd($y, $m, $dm);
            } elseif ($typ === 'monthly_nth') {
                $nth = $r['nth'];
                $wd = $r['weekday'];
                if ($nth > 0) {
                    $first = Core::toOrd($y, $m, 1);
                    $day = 1 + Arith::fmod($wd - Core::isoWd($first), 7) + ($nth - 1) * 7;
                } else {
                    $last = Core::toOrd($y, $m, $dm);
                    $day = $dm - Arith::fmod(Core::isoWd($last) - $wd, 7) - (-$nth - 1) * 7;
                }
                if ($day >= 1 && $day <= $dm) {
                    $c = Core::toOrd($y, $m, $day);
                }
            } else {                                   // monthly_bd
                try {
                    $c = $cal->nthBd($y, $m, $r['nth']);
                } catch (HikariKitCalcException $e) {
                    if ($e->getKind() !== HikariKitCalcException::INVALID) {
                        throw $e;
                    }
                }
            }
            if ($c !== null && $c >= $anchor && $c >= $lo) {
                yield $c;
            }
            $k++;
        }
    }

    // ---- カレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める（手本 tools/dates_terms_ref.py の _Budget と同じ順で数える）
    private function bd(int $d): bool
    {
        $this->budget++;
        if ($this->budget > self::REC_BD_BUDGET) {
            throw Err::range('カレンダーを調べる回数が多すぎます', DatesTermsErrorCodes::SEARCH_TOO_WIDE);
        }
        return CompanyCalendar::isBd($this->cal, $d);
    }

    private function step(int $d, int $direction): int
    {
        $c = $d;
        for ($i = 0; $i < Core::LIST_LIMIT; $i++) {
            $c += $direction;
            if ($c < Core::MIN_ORD || $c > Core::MAX_ORD) {
                throw Err::range('範囲の外です', DateErrorCodes::DATE_OUT_OF_RANGE);
            }
            if ($this->bd($c)) {
                return $c;
            }
        }
        throw Err::range('範囲の外です', DatesCalendarErrorCodes::NO_BUSINESS_DAY_IN_LIMIT);
    }

    private function adjust(int $d, int $mode): int
    {
        if ($mode === 0 || $this->bd($d)) {
            return $d;
        }
        if ($mode === 1) {
            return $this->step($d, 1);
        }
        if ($mode === 2) {
            return $this->step($d, -1);
        }
        $ym = array_slice(Core::fromOrd($d), 0, 2);
        if ($mode === 3) {
            $f = $this->step($d, 1);
            return array_slice(Core::fromOrd($f), 0, 2) === $ym ? $f : $this->step($d, -1);
        }
        $p = $this->step($d, -1);
        return array_slice(Core::fromOrd($p), 0, 2) === $ym ? $p : $this->step($d, 1);
    }

    private function nthBd(int $y, int $m, int $k): int
    {
        if ($k === 0) {
            throw Core::invalid('n が 0 です', DateErrorCodes::BAD_NTH_OR_MONTH);
        }
        list($lo, $hi) = CompanyCalendar::monthRange($y, $m);
        $c = 0;
        $abs = $k < 0 ? -$k : $k;
        if ($k > 0) {
            for ($d = $lo; $d < $hi; $d++) {
                if ($this->bd($d)) {
                    $c++;
                    if ($c === $abs) {
                        return $d;
                    }
                }
            }
        } else {
            for ($d = $hi - 1; $d >= $lo; $d--) {
                if ($this->bd($d)) {
                    $c++;
                    if ($c === $abs) {
                        return $d;
                    }
                }
            }
        }
        throw Core::invalid('その月に無い営業日です', DateErrorCodes::NOT_ENOUGH_BUSINESS_DAYS);
    }

    /**
     * 規則 rule（`type=monthly_nth;nth=2;weekday=tue` など）の予定を、起点 anchor から数えて fromDate より後（`include=1` ならその日も）の
     * n 件（1〜3700）返す。休みの日の寄せ方は規則の `adjust`。9999-12-31 までに n 件なければ !RANGE。
     *
     * @return DateTimeImmutable[]
     */
    public static function recurNext(string $rule, DateTimeInterface $anchor, DateTimeInterface $fromDate, int $n, string $calendar): array
    {
        try {
            $r = self::parseRule($rule);
            if ($n < 1) {
                throw Err::invalid(null, '個数は 1 以上です', DatesTermsErrorCodes::BAD_COUNT);
            }
            if ($n > Util::LIST_LIMIT) {
                throw Err::range('個数は 3700 までです', BizcoreErrorCodes::TOO_MANY_ITEMS);
            }
            $cal = new self(CompanyCalendar::parse($calendar));
            $a = Core::ordOf($anchor);
            $f = Core::ordOf($fromDate);
            $lo = max($a, $f + ($r['include'] !== 0 ? 0 : 1));
            $rawLo = max($a, $lo - self::REC_BACK);
            $out = [];
            $last = 0;
            foreach (self::candidates($r, $a, $rawLo, $cal) as $c) {
                $adj = $cal->adjust($c, $r['adjust']);
                if ($adj <= $last) {
                    continue;
                }
                $last = $adj;
                if ($adj >= $lo) {
                    $out[] = Core::dateOf($adj);
                    if (count($out) === $n) {
                        return $out;
                    }
                }
            }
            throw Err::range('予定が 9999-12-31 までに足りません', DateErrorCodes::DATE_OUT_OF_RANGE);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TERMS_RECUR_NEXT, [$rule, $anchor, $fromDate, $n, $calendar]);
        }
    }
}
