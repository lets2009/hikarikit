<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Aggregate;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Bizcore\Spec;
use MileageTechno\HikariKit\DatesCalc\Core;
use MileageTechno\HikariKit\DatesTerms\Terms;
use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;
use MileageTechno\HikariKit\Aggregate\ErrorCodes as AggregateErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\DatesCalc\ErrorCodes as DatesCalcErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Aggregate\ErrorCodes as LookCodes;

/**
 * 期間の名前（aggregate.period.*。日付の期間名・期間の一覧・期間ごとの集計）。
 *
 * 単位 0 日・1 週（ISO）・2 月・3 四半期・4 半期・5 年度・6 年・7 月度（締め日）。日付は通日（整数）で計算する。
 * 手本は Python 版 hikarikit/aggregate/aggregate.py。仕様は docs/analytics.md。
 */
final class Period
{
    /** 期間の一覧・欠けた期間の補いで数える日数の上限 */
    private const SPAN_MAX = 36600;

    private const KNOWN = ['start', 'closing', 'naming', 'fill'];

    private function __construct()
    {
    }

    /**
     * 指定を読む。年度の始まりの月 start は単位 3〜5、締め日 closing は単位 7 で必須（会社ごとに違うので既定値を持たない）。
     * closing は 0〜31（0 と 31 は月末。dates_terms と同じ）、naming は 0（期間の終わりの月）か 1（期間の始まりの月。締め日 0〜28 だけ）。
     *
     * @return array{0: int, 1: int, 2: int, 3: int}
     */
    private static function periodArgs(string $spec, int $unit): array
    {
        $sp = Spec::parse($spec, self::KNOWN);
        if (($unit === 3 || $unit === 4 || $unit === 5) && !array_key_exists('start', $sp)) {
            throw Err::invalid('start', 'start が必要です', BizcoreErrorCodes::SPEC_MISSING_NAME);
        }
        if ($unit === 7 && !array_key_exists('closing', $sp)) {
            throw Err::invalid('closing', 'closing が必要です', BizcoreErrorCodes::SPEC_MISSING_NAME);
        }
        $start = Spec::int($sp, 'start', 1, 12, 4);
        $closing = Spec::int($sp, 'closing', 0, 31, 31);
        $naming = Spec::int($sp, 'naming', 0, 1, 0);
        if ($unit === 7 && $naming === 1 && $closing > 28) {
            throw Err::invalid('naming', 'naming=1 の締め日は 0〜28 です', AggregateErrorCodes::BAD_NAMING_CLOSING);
        }
        $fill = Spec::int($sp, 'fill', 0, 1, 0);
        return [$start, $closing, $naming, $fill];
    }

    private static function needUnit(int $unit): int
    {
        if ($unit < 0 || $unit > 7) {
            throw Err::invalid(null, '単位は 0〜7 です', ComErrorCodes::BAD_ENUM);
        }
        return $unit;
    }

    /** 通日 $n（0001-01-01 = 1）の期間名 */
    private static function periodLabel(int $n, int $unit, int $start, int $closing, int $naming): string
    {
        if ($unit === 0) {
            return Core::fmtDate($n);
        }
        if ($unit === 1) {
            $th = $n - Core::isoWd($n) + 4;          // その週の木曜日
            $y = Core::fromOrd($th)[0];
            return sprintf('%04d-W%02d', $y, Core::fdiv($th - Core::toOrd($y, 1, 1), 7) + 1);
        }
        list($y, $m) = Core::fromOrd($n);
        if ($unit === 2) {
            return sprintf('%04d-%02d', $y, $m);
        }
        if ($unit === 6) {
            return sprintf('%04d', $y);
        }
        if ($unit === 7) {
            // 月度は dates_terms と同じ答え（締め日 0〜31・0 と 31 は月末・naming 0 か 1）
            return Terms::fiscalMonth(Core::dateOf($n), $closing, $naming);
        }
        $fy = $m >= $start ? $y : $y - 1;
        $k = Core::mod($m - $start, 12);
        if ($unit === 3) {
            return sprintf('%04d-Q%d', $fy, intdiv($k, 3) + 1);
        }
        if ($unit === 4) {
            return sprintf('%04d-H%d', $fy, $k < 6 ? 1 : 2);
        }
        return sprintf('%04d', $fy);
    }

    /**
     * n1〜n2 の日が属する期間名の一覧（昇順・重複なし）。
     *
     * @return string[]
     */
    private static function allLabels(int $n1, int $n2, int $unit, int $start, int $closing, int $naming): array
    {
        if ($n2 - $n1 > self::SPAN_MAX) {
            throw Err::range('期間が長すぎます', AggregateErrorCodes::PERIOD_TOO_LONG);
        }
        $seen = [];
        for ($n = $n1; $n <= $n2; $n++) {
            $seen[self::periodLabel($n, $unit, $start, $closing, $naming)] = true;
        }
        $labs = [];
        foreach ($seen as $k => $_) {
            $labs[] = (string) $k;
        }
        sort($labs, SORT_STRING);
        return $labs;
    }

    /** date の期間名。単位 0〜7。 */
    public static function periodOf(string $date, int $unit, string $spec): string
    {
        try {
            $n = Util::pdate($date);
            $u = self::needUnit($unit);
            [$start, $closing, $naming] = self::periodArgs($spec, $u);
            return self::periodLabel($n, $u, $start, $closing, $naming);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PERIOD_PERIOD_OF, [$date, $unit, $spec]);
        }
    }

    /**
     * from〜to の期間名の一覧（昇順・重複なし）。
     *
     * @return string[]
     */
    public static function listPeriods(string $fromDate, string $toDate, int $unit, string $spec): array
    {
        try {
            $a = Util::pdate($fromDate);
            $b = Util::pdate($toDate);
            $u = self::needUnit($unit);
            [$start, $closing, $naming] = self::periodArgs($spec, $u);
            if ($a > $b) {
                throw Err::invalid(null, '開始が終了より後です', DatesCalcErrorCodes::PERIOD_REVERSED);
            }
            return self::allLabels($a, $b, $u, $start, $closing, $naming);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PERIOD_LIST_PERIODS, [$fromDate, $toDate, $unit, $spec]);
        }
    }

    /**
     * 期間ごとの件数と合計。行は [期間名, 件数, 合計]。fill=1 なら欠けた期間も 0 で出す。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function byPeriod(array $table, int $unit, string $spec): array
    {
        try {
            $rows = Scaled::needRows($table);
            $u = self::needUnit($unit);
            [$start, $closing, $naming, $fill] = self::periodArgs($spec, $u);
            $dates = [];
            foreach ($rows as $r) {
                if (count($r) < 2) {
                    throw Err::invalid(null, '行の列が足りません', AggregateErrorCodes::ROW_TOO_SHORT);
                }
                $dates[] = Util::pdate($r[0]);
            }
            [$xs, $S] = Util::colDec($rows, 1);
            if (count($rows) === 0) {
                return [];
            }
            $cnt = [];
            $tot = [];
            foreach ($dates as $i => $n) {
                $lab = self::periodLabel($n, $u, $start, $closing, $naming);
                if (!array_key_exists($lab, $cnt)) {
                    $cnt[$lab] = 0;
                    $tot[$lab] = 0;
                }
                $cnt[$lab]++;
                $tot[$lab] = N::add($tot[$lab], $xs[$i]);
            }
            if ($fill === 1) {
                $labs = self::allLabels(min($dates), max($dates), $u, $start, $closing, $naming);
            } else {
                $labs = [];
                foreach ($cnt as $k => $_) {
                    $labs[] = (string) $k;
                }
                sort($labs, SORT_STRING);
            }
            $out = [];
            foreach ($labs as $lab) {
                $c = array_key_exists($lab, $cnt) ? $cnt[$lab] : 0;
                $t = array_key_exists($lab, $tot) ? $tot[$lab] : 0;
                $out[] = [$lab, (string) $c, Scaled::fmtAns($t, $S)];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PERIOD_BY_PERIOD, [$table, $unit, $spec]);
        }
    }
}
