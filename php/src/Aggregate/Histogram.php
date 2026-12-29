<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Aggregate;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Bizcore\Spec;
use MileageTechno\HikariKit\Aggregate\ErrorCodes as AggregateErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Aggregate\ErrorCodes as LookCodes;

/**
 * 度数分布（aggregate.histogram.*。階級ごとの件数・値の属する階級）。手本は Python 版 hikarikit/aggregate/aggregate.py の Histogram。仕様は docs/analytics.md。
 */
final class Histogram
{
    private const HIST_MAX = 10000;
    private const KNOWN = ['width', 'start', 'right'];

    private function __construct()
    {
    }

    /** 階級の番号。right 0 は [下, 上)、1 は (下, 上]。w > 0。 */
    private static function classIndex(int $x, int $w, int $st, int $right): int
    {
        $q = $x - $st;
        if ($right === 0) {
            return Arith::fdiv($q, $w);
        }
        return -Arith::fdiv(-$q, $w) - 1;
    }

    /**
     * 階級ごとの件数。行は [下限, 上限, 件数]（件数 0 の階級も出す）。spec は width（必須）・start・right。
     *
     * @param string[] $values
     * @return array<int, array<int, string>>
     */
    public static function bins(array $values, string $spec): array
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            $sp = Spec::parse($spec, self::KNOWN, ['width']);
            [$wm, $ws] = Scaled::sDec($sp, 'width');
            [$sm, $ss] = array_key_exists('start', $sp) ? Scaled::sDec($sp, 'start') : [0, 0];
            $right = Spec::int($sp, 'right', 0, 1, 0);
            if ($wm <= 0) {
                throw Err::invalid('width', '階級の幅は正です', AggregateErrorCodes::BAD_CLASS_WIDTH);
            }
            if (count($xs) === 0) {
                return [];
            }
            $sh = max($S, $ws, $ss);
            $xs2 = Scaled::realign($xs, $S, $sh);
            $w = Scaled::rescale($wm, $ws, $sh);
            $st = Scaled::rescale($sm, $ss, $sh);
            $ks = [];
            foreach ($xs2 as $x) {
                $ks[] = self::classIndex($x, $w, $st, $right);
            }
            $k0 = min($ks);
            $k1 = max($ks);
            if ($k1 - $k0 + 1 > self::HIST_MAX) {
                throw Err::range('階級が多すぎます', AggregateErrorCodes::TOO_MANY_CLASSES);
            }
            $cnt = [];
            foreach ($ks as $k) {
                $cnt[$k] = ($cnt[$k] ?? 0) + 1;
            }
            $out = [];
            for ($k = $k0; $k <= $k1; $k++) {
                $lo = $st + $k * $w;
                $out[] = [Scaled::fmtAns($lo, $sh), Scaled::fmtAns($lo + $w, $sh), (string) ($cnt[$k] ?? 0)];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_HISTOGRAM_BINS, [$values, $spec]);
        }
    }

    /**
     * 値が属する階級 [下限, 上限]。
     *
     * @return string[]
     */
    public static function classOf(string $value, string $width, string $start, int $right): array
    {
        try {
            [$vm, $vs] = Scaled::parseDec($value);
            [$wm, $ws] = Scaled::parseDec($width);
            [$sm, $ss] = Scaled::parseDec($start);
            if ($right < 0 || $right > 1) {
                throw Err::invalid(null, 'right は 0 か 1 です', ComErrorCodes::BAD_ENUM);
            }
            if ($wm <= 0) {
                throw Err::invalid(null, '階級の幅は正です', AggregateErrorCodes::BAD_CLASS_WIDTH);
            }
            $sh = max($vs, $ws, $ss);
            $x = Scaled::rescale($vm, $vs, $sh);
            $w = Scaled::rescale($wm, $ws, $sh);
            $st = Scaled::rescale($sm, $ss, $sh);
            $k = self::classIndex($x, $w, $st, $right);
            $lo = $st + $k * $w;
            return [Scaled::fmtAns($lo, $sh), Scaled::fmtAns($lo + $w, $sh)];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_HISTOGRAM_CLASS_OF, [$value, $width, $start, $right]);
        }
    }
}
