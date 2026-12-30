<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesText;

use DateTimeImmutable;
use DateTimeInterface;
use MileageTechno\HikariKit\DatesCalc\Core;
use MileageTechno\HikariKit\DatesText\ErrorCodes as DatesTextErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Dates\DateErrorCodes;
use MileageTechno\HikariKit\DatesCalc\ErrorCodes as DatesCalcErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\DatesText\ErrorCodes as LookCodes;

/**
 * 日付の読み書き：いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。
 *
 * 読み取りの誤りは、読めない形が PARSE、形は読めるが存在しない日・元号の期間外・曜日の食い違いが INVALID、
 * 範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が RANGE。仕様は 説明書_日付の拡充モジュール.md。関数 id は dates.text.*。
 * 全角の英数・記号（U+FF01〜U+FF5E）だけ半角にする（Unicode の正規化・mb_* の大文字小文字変換は使わない）。
 * 数字は半角 0〜9 と漢数字だけ。入力は UTF-8（そうでなければ PARSE）。
 */
final class DateText
{
    /** format_range の書式 */
    const RANGE_SEIREKI = 0;         // 2026年4月1日〜2027年3月31日
    const RANGE_SEIREKI_SHORT = 1;   // 2026年4月1日〜30日（同じ年・月を省く）
    const RANGE_WAREKI = 2;          // 令和8年4月1日〜令和9年3月31日
    const RANGE_WAREKI_SHORT = 3;
    /** format_year_month の書式 */
    const YM_SEIREKI = 0;            // 2026年12月
    const YM_WAREKI = 1;             // 令和8年12月
    const YM_ABBR = 2;               // R8.12
    const YM_ABBR_ZERO = 3;          // R08.12

    private const WS = [' ', "\t", "\r", "\n", '　'];
    private const KPOS = ['〇', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
    private const KNZ = ['一', '二', '三', '四', '五', '六', '七', '八', '九'];
    private const KALL = ['〇', '一', '二', '三', '四', '五', '六', '七', '八', '九', '十', '百', '千'];
    private const TOKENS = ['yyyy', 'dddd', 'aaaa', 'ggg', 'ddd', 'aaa', 'yy', 'mm', 'dd', 'gg', 'ee', 'm', 'd', 'g', 'e', 'E'];

    private function __construct()
    {
    }

    // ---------------------------------------------------------------- 文字の配列（1 要素 = 1 文字）
    /** UTF-8 の文字列 → 1 文字ずつの配列（UTF-8 でなければ PARSE） */
    private static function chars(string $s): array
    {
        if ($s === '') {
            return [];
        }
        $r = preg_split('//u', $s, -1, PREG_SPLIT_NO_EMPTY);
        if ($r === false) {
            throw Core::parseError('UTF-8 として読めません', ComErrorCodes::INVALID_UTF8);
        }
        return $r;
    }

    /** 1 文字（UTF-8）→ コードポイント */
    private static function cp(string $c): int
    {
        $n = strlen($c);
        $b0 = ord($c[0]);
        if ($n === 1) {
            return $b0;
        }
        if ($n === 2) {
            return (($b0 & 0x1F) << 6) | (ord($c[1]) & 0x3F);
        }
        if ($n === 3) {
            return (($b0 & 0x0F) << 12) | ((ord($c[1]) & 0x3F) << 6) | (ord($c[2]) & 0x3F);
        }
        return (($b0 & 0x07) << 18) | ((ord($c[1]) & 0x3F) << 12) | ((ord($c[2]) & 0x3F) << 6) | (ord($c[3]) & 0x3F);
    }

    /** 全角の記号・英数（U+FF01〜U+FF5E）を半角にする。 */
    private static function norm(array $cs): array
    {
        foreach ($cs as $i => $c) {
            if (strlen($c) === 3) {
                $o = self::cp($c);
                if ($o >= 0xFF01 && $o <= 0xFF5E) {
                    $cs[$i] = chr($o - 0xFEE0);
                }
            }
        }
        return $cs;
    }

    private static function isD(string $c): bool
    {
        return strlen($c) === 1 && $c >= '0' && $c <= '9';
    }

    private static function isK(string $c): bool
    {
        return in_array($c, self::KALL, true);
    }

    private static function isWs(string $c): bool
    {
        return in_array($c, self::WS, true);
    }

    /** 配列の [from, to) が空でない半角数字だけか */
    private static function allDigits(array $s, int $from, int $to): bool
    {
        if ($to <= $from) {
            return false;
        }
        for ($i = $from; $i < $to; $i++) {
            if (!self::isD($s[$i])) {
                return false;
            }
        }
        return true;
    }

    private static function stripWs(array $s): array
    {
        $i = 0;
        $j = count($s);
        while ($i < $j && self::isWs($s[$i])) {
            $i++;
        }
        while ($j > $i && self::isWs($s[$j - 1])) {
            $j--;
        }
        return array_slice($s, $i, $j - $i);
    }

    /** 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば null */
    private static function weekdayToken(array $tok): ?int
    {
        $n = count($tok);
        $kanji = Core::WD_KANJI;
        if ($n === 1 && in_array($tok[0], $kanji, true)) {
            return (int) array_search($tok[0], $kanji, true) + 1;
        }
        if ($n === 3 && in_array($tok[0], $kanji, true) && $tok[1] === '曜' && $tok[2] === '日') {
            return (int) array_search($tok[0], $kanji, true) + 1;
        }
        $low = strtr(implode('', $tok), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz');
        for ($i = 0; $i < 7; $i++) {
            if ($low === strtolower(Core::WD_EN3[$i]) || $low === strtolower(Core::WD_EN[$i])) {
                return $i + 1;
            }
        }
        return null;
    }

    /** 語と語の間の空白（半角・全角・複数・タブ）を取り除く。数字の途中（`20 26`）に空白があれば PARSE。 */
    private static function squeezeWs(array $s): array
    {
        $out = [];
        $n = count($s);
        for ($i = 0; $i < $n; $i++) {
            $c = $s[$i];
            if (self::isWs($c)) {
                if ($i > 0 && $i < $n - 1) {
                    $a = $s[$i - 1];
                    $j = $i + 1;
                    while ($j < $n && self::isWs($s[$j])) {
                        $j++;
                    }
                    $b = $j < $n ? $s[$j] : '';
                    if ((self::isD($a) || self::isK($a)) && (self::isD($b) || self::isK($b))) {
                        throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
                    }
                }
                continue;
            }
            $out[] = $c;
        }
        return $out;
    }

    /**
     * 末尾の曜日を取り除く。[残り, ISO の曜日 or null]。決め: `(月)` `(月曜日)` `(Mon)` `(Monday)` のかっこつきと、
     * かっこなしの `月曜日` だけ。日付と曜日の間の空白は可。大文字小文字は区別しない（英語）。
     */
    private static function stripWeekday(array $s): array
    {
        $n = count($s);
        if ($n > 0 && $s[$n - 1] === ')') {
            $i = -1;
            for ($k = $n - 1; $k >= 0; $k--) {
                if ($s[$k] === '(') {
                    $i = $k;
                    break;
                }
            }
            if ($i >= 0) {
                $w = self::weekdayToken(array_slice($s, $i + 1, $n - 1 - ($i + 1)));
                if ($w !== null) {
                    return [self::stripWs(array_slice($s, 0, $i)), $w];
                }
            }
        }
        if ($n >= 3 && $s[$n - 2] === '曜' && $s[$n - 1] === '日' && in_array($s[$n - 3], Core::WD_KANJI, true)) {
            return [self::stripWs(array_slice($s, 0, $n - 3)), (int) array_search($s[$n - 3], Core::WD_KANJI, true) + 1];
        }
        return [$s, null];
    }

    /**
     * 漢数字の並びの値。[値, 形] 形は ['pos', 文字数] か ['place', 千があるか]。読めなければ null。
     * 位取り（二千二十六・十二）と、〇 の並べ書き（二〇二六・一二）の両方。両方の混在は読めない。
     */
    private static function kanjiValue(array $tok): ?array
    {
        $allPos = true;
        foreach ($tok as $c) {
            if (!in_array($c, self::KPOS, true)) {
                $allPos = false;
            }
        }
        if ($allPos) {
            $v = 0;
            foreach ($tok as $c) {
                $v = $v * 10 + (int) array_search($c, self::KPOS, true);
            }
            return [$v, ['pos', count($tok)]];
        }
        $n = count($tok);
        $pos = 0;
        $total = 0;
        $hasSen = false;
        foreach ([['千', 1000], ['百', 100], ['十', 10]] as $um) {
            $unit = $um[0];
            $mult = $um[1];
            if ($pos + 1 < $n && in_array($tok[$pos], self::KNZ, true) && $tok[$pos + 1] === $unit) {
                $total += ((int) array_search($tok[$pos], self::KPOS, true)) * $mult;
                $pos += 2;
                $hasSen = $hasSen || $unit === '千';
            } elseif ($pos < $n && $tok[$pos] === $unit) {
                $total += $mult;
                $pos += 1;
                $hasSen = $hasSen || $unit === '千';
            }
        }
        if ($pos < $n && in_array($tok[$pos], self::KNZ, true)) {
            $total += (int) array_search($tok[$pos], self::KPOS, true);
            $pos += 1;
        }
        if ($pos !== $n) {
            return null;
        }
        return [$total, ['place', $hasSen]];
    }

    /**
     * 数を読む。[種類 'a'|'k', 値, 形, 次の位置] か null（数でなければ）。漢数字の文法違反は PARSE。
     * 'a' の形は桁数。
     */
    private static function readNum(array $s, int $i): ?array
    {
        $n = count($s);
        if ($i >= $n) {
            return null;
        }
        $c = $s[$i];
        if (self::isD($c)) {
            $j = $i;
            while ($j < $n && self::isD($s[$j])) {
                $j++;
            }
            return ['a', (int) implode('', array_slice($s, $i, $j - $i)), $j - $i, $j];
        }
        if (self::isK($c)) {
            $j = $i;
            while ($j < $n && self::isK($s[$j])) {
                $j++;
            }
            $r = self::kanjiValue(array_slice($s, $i, $j - $i));
            if ($r === null) {
                throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
            }
            return ['k', $r[0], $r[1], $j];
        }
        return null;
    }

    /** s の位置 i から lit（文字列）がそのまま始まるか */
    private static function startsAt(array $s, int $i, string $lit): bool
    {
        $l = self::chars($lit);
        foreach ($l as $k => $c) {
            if (!isset($s[$i + $k]) || $s[$i + $k] !== $c) {
                return false;
            }
        }
        return true;
    }

    /** 元号の書き出し。[元号の行, 読んだ長さ] か [null, 0] */
    private static function readEraPrefix(array $s): array
    {
        foreach (Core::eras() as $e) {
            if (self::startsAt($s, 0, $e[0])) {
                return [$e, 2];
            }
        }
        foreach (Core::eras() as $e) {
            if (self::startsAt($s, 0, $e[2])) {
                return [$e, 1];
            }
        }
        if (isset($s[0]) && strlen($s[0]) === 1 && preg_match('/\A[A-Za-z]\z/', $s[0]) === 1) {
            $up = strtoupper($s[0]);
            foreach (Core::eras() as $e) {
                if ($up === $e[1]) {
                    return [$e, 1];
                }
            }
        }
        return [null, 0];
    }

    /** 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り（2 桁・3 桁の年はあいまい → PARSE） */
    private static function gregYearOk(array $tok): bool
    {
        if ($tok[0] === 'a') {
            return $tok[2] === 4;
        }
        $form = $tok[2];
        return ($form[0] === 'pos' && $form[1] === 4) || ($form[0] === 'place' && $form[1] === true);
    }

    /**
     * 日付（年月日）か年月の書き方を読む。意味の検査はしない。[元号の行 or null, 年 or 元号の年, 月, 日 or null]
     */
    private static function scan(array $s, bool $withDay): array
    {
        $n = count($s);
        if ($withDay && $n === 8 && self::allDigits($s, 0, 8)) {
            return [null, (int) implode('', array_slice($s, 0, 4)), (int) implode('', array_slice($s, 4, 2)),
                (int) implode('', array_slice($s, 6))];
        }
        if (!$withDay && $n === 6 && self::allDigits($s, 0, 6)) {
            return [null, (int) implode('', array_slice($s, 0, 4)), (int) implode('', array_slice($s, 4)), null];
        }
        list($era, $k) = self::readEraPrefix($s);
        $i = $k;
        $gan = false;
        if ($era !== null) {
            if (self::startsAt($s, $i, '元')) {
                $gan = true;
                $yv = 1;
                $ykind = 'g';
                $i += 1;
            } else {
                $t = self::readNum($s, $i);
                if ($t === null) {
                    throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
                }
                if ($t[0] === 'a' && $t[2] > 3) {
                    throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
                }
                $ykind = $t[0];
                $yv = $t[1];
                $i = $t[3];
            }
        } else {
            $t = self::readNum($s, $i);
            if ($t === null || !self::gregYearOk($t)) {
                throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
            }
            $ykind = $t[0];
            $yv = $t[1];
            $i = $t[3];
        }
        if ($i >= $n) {
            throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
        }
        $sep = $s[$i];
        if ($sep === '年') {
            $marker = true;
        } elseif (($sep === '.' || $sep === '/' || $sep === '-') && !$gan && $ykind === 'a') {
            $marker = false;                  // 記号の区切りは半角の数だけ
        } else {
            throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
        }
        $i += 1;
        $t = self::readNum($s, $i);
        if ($t === null || ($t[0] === 'a' && $t[2] > 2) || (!$marker && $t[0] !== 'a')) {
            throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
        }
        $mv = $t[1];
        $i = $t[3];
        $dv = null;
        if ($marker) {
            if (!self::startsAt($s, $i, '月')) {
                throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
            }
            $i += 1;
            if ($withDay) {
                $t = self::readNum($s, $i);
                if ($t === null || ($t[0] === 'a' && $t[2] > 2)) {
                    throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
                }
                $dv = $t[1];
                $i = $t[3];
                if (!self::startsAt($s, $i, '日')) {
                    throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
                }
                $i += 1;
            }
        } elseif ($withDay) {
            if (!isset($s[$i]) || $s[$i] !== $sep) {
                throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
            }
            $t = self::readNum($s, $i + 1);
            if ($t === null || $t[0] !== 'a' || $t[2] > 2) {
                throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
            }
            $dv = $t[1];
            $i = $t[3];
        }
        if ($i !== $n) {
            throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
        }
        return [$era, $yv, $mv, $dv];
    }

    private static function resolveDate(?array $era, int $yv, int $m, int $d): int
    {
        if ($era === null) {
            if ($m < 1 || $m > 12 || $d < 1 || $d > Core::dim($yv, $m)) {
                throw Core::invalid('不正な値です', ComErrorCodes::NO_SUCH_DATE);
            }
            if ($yv < 1 || $yv > 9999) {
                throw Core::rangeError('日付が範囲外です', DateErrorCodes::YEAR_OUT_OF_RANGE);
            }
            return Core::toOrd($yv, $m, $d);
        }
        if ($yv < 1) {
            throw Core::invalid('不正な値です', DateErrorCodes::BAD_ERA_YEAR);
        }
        $gy = Core::fromOrd($era[3])[0] + $yv - 1;
        if ($m < 1 || $m > 12 || $d < 1 || $d > Core::dim($gy, $m)) {
            throw Core::invalid('不正な値です', ComErrorCodes::NO_SUCH_DATE);
        }
        $n = Core::toOrd($gy, $m, $d);
        if ($n < Core::warekiMinOrd()) {
            throw Core::rangeError('日付が範囲外です', DateErrorCodes::WAREKI_OUT_OF_RANGE);
        }
        if ($n < $era[3] || ($era[4] !== null && $n > $era[4])) {
            throw Core::invalid('不正な値です', DateErrorCodes::OUTSIDE_ERA);
        }
        if ($n > Core::warekiMaxOrd()) {
            throw Core::rangeError('日付が範囲外です', DateErrorCodes::WAREKI_OUT_OF_RANGE);
        }
        return $n;
    }

    private static function parseDateOrd(string $text): int
    {
        $s = self::stripWs(self::norm(self::chars($text)));
        list($s, $wd) = self::stripWeekday($s);
        if (count($s) === 0) {
            throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
        }
        $s = self::squeezeWs($s);
        list($era, $yv, $m, $d) = self::scan($s, true);
        $n = self::resolveDate($era, $yv, $m, $d);
        if ($wd !== null && Core::isoWd($n) !== $wd) {
            throw Core::invalid('不正な値です', DatesTextErrorCodes::WEEKDAY_MISMATCH);            // 曜日が日付と合わない
        }
        return $n;
    }

    private static function fmtEraYear(int $ey): string
    {
        return $ey === 1 ? '元' : (string) $ey;
    }

    private static function formatDateOrd(int $n, string $pattern): string
    {
        list($y, $m, $d) = Core::fromOrd($n);
        $wd = Core::isoWd($n) - 1;
        $out = '';
        $i = 0;
        $len = strlen($pattern);
        while ($i < $len) {
            $c = $pattern[$i];
            if ($c === '"') {
                $j = strpos($pattern, '"', $i + 1);
                if ($j === false) {
                    throw Core::invalid('不正な値です', DatesTextErrorCodes::UNCLOSED_QUOTE);     // 決め: 閉じていない引用符は INVALID
                }
                $out .= substr($pattern, $i + 1, $j - $i - 1);
                $i = $j + 1;
                continue;
            }
            $tok = null;
            foreach (self::TOKENS as $t) {
                if (substr($pattern, $i, strlen($t)) === $t) {
                    $tok = $t;
                    break;
                }
            }
            if ($tok === null) {
                $out .= $c;                    // 記号・日本語（UTF-8 のバイトはそのまま通る）
                $i += 1;
                continue;
            }
            $i += strlen($tok);
            switch ($tok) {
                case 'yyyy':
                    $out .= sprintf('%04d', $y);
                    break;
                case 'yy':
                    $out .= sprintf('%02d', $y % 100);
                    break;
                case 'm':
                    $out .= (string) $m;
                    break;
                case 'mm':
                    $out .= sprintf('%02d', $m);
                    break;
                case 'd':
                    $out .= (string) $d;
                    break;
                case 'dd':
                    $out .= sprintf('%02d', $d);
                    break;
                case 'dddd':
                    $out .= Core::WD_EN[$wd];
                    break;
                case 'ddd':
                    $out .= Core::WD_EN3[$wd];
                    break;
                case 'aaaa':
                    $out .= Core::WD_KANJI[$wd] . '曜日';
                    break;
                case 'aaa':
                    $out .= Core::WD_KANJI[$wd];
                    break;
                default:
                    list($e, $ey) = Core::eraParts($n);
                    if ($tok === 'ggg') {
                        $out .= $e[0];
                    } elseif ($tok === 'gg') {
                        $out .= $e[2];
                    } elseif ($tok === 'g') {
                        $out .= $e[1];
                    } elseif ($tok === 'e') {
                        $out .= (string) $ey;
                    } elseif ($tok === 'ee') {
                        $out .= sprintf('%02d', $ey);
                    } else {
                        $out .= self::fmtEraYear($ey);
                    }
            }
        }
        return $out;
    }

    private static function formatRangeOrd(int $a, int $b, int $style): string
    {
        if ($style < 0 || $style > 3) {
            throw Core::invalid('不正な値です', ComErrorCodes::BAD_ENUM);
        }
        if ($a > $b) {
            throw Core::invalid('不正な値です', DatesCalcErrorCodes::END_BEFORE_START);
        }
        if ($style === 0 || $style === 1) {
            list($ay, $am, $ad) = Core::fromOrd($a);
            list($by, $bm, $bd) = Core::fromOrd($b);
            $left = sprintf('%d年%d月%d日', $ay, $am, $ad);
            if ($style === 1 && $a === $b) {
                return $left;                  // 同じ日なら日付 1 つだけ
            }
            if ($style === 0 || $ay !== $by) {
                $right = sprintf('%d年%d月%d日', $by, $bm, $bd);
            } elseif ($am !== $bm) {
                $right = sprintf('%d月%d日', $bm, $bd);
            } else {
                $right = sprintf('%d日', $bd);
            }
            return $left . '〜' . $right;
        }
        list($ea, $eya) = Core::eraParts($a);
        list($eb, $eyb) = Core::eraParts($b);
        list(, $am, $ad) = Core::fromOrd($a);
        list(, $bm, $bd) = Core::fromOrd($b);
        $left = sprintf('%s%s年%d月%d日', $ea[0], self::fmtEraYear($eya), $am, $ad);
        if ($style === 3 && $a === $b) {
            return $left;
        }
        if ($style === 2 || $ea[0] !== $eb[0] || $eya !== $eyb) {
            $right = sprintf('%s%s年%d月%d日', $eb[0], self::fmtEraYear($eyb), $bm, $bd);
        } elseif ($am !== $bm) {
            $right = sprintf('%d月%d日', $bm, $bd);
        } else {
            $right = sprintf('%d日', $bd);
        }
        return $left . '〜' . $right;
    }

    private static function parseYearMonthText(string $text): string
    {
        $s = self::squeezeWs(self::stripWs(self::norm(self::chars($text))));
        $n = count($s);
        if ($n > 1 && ($s[$n - 1] === '分' || $s[$n - 1] === '度')) {   // 決め: `分` `度` はどの書き方の後ろにもつけてよい
            array_pop($s);
        }
        if (count($s) === 0) {
            throw Core::parseError('読み取れません', DatesTextErrorCodes::UNREADABLE);
        }
        list($era, $yv, $m) = self::scan($s, false);
        if ($m < 1 || $m > 12) {
            throw Core::invalid('不正な値です', DatesCalcErrorCodes::BAD_MONTH);
        }
        if ($era === null) {
            if ($yv < 1 || $yv > 9999) {
                throw Core::rangeError('日付が範囲外です', DateErrorCodes::YEAR_OUT_OF_RANGE);
            }
            return Core::fmtYm($yv, $m);
        }
        if ($yv < 1) {
            throw Core::invalid('不正な値です', DateErrorCodes::BAD_ERA_YEAR);
        }
        $gy = Core::fromOrd($era[3])[0] + $yv - 1;
        $first = Core::toOrd($gy, $m, 1);
        $last = Core::toOrd($gy, $m, Core::dim($gy, $m));
        if ($last < Core::warekiMinOrd()) {
            throw Core::rangeError('日付が範囲外です', DateErrorCodes::WAREKI_OUT_OF_RANGE);
        }
        if ($last < $era[3] || ($era[4] !== null && $first > $era[4])) {
            throw Core::invalid('不正な値です', DateErrorCodes::OUTSIDE_ERA);             // その元号の日が 1 日も無い月
        }
        if ($first > Core::warekiMaxOrd()) {
            throw Core::rangeError('日付が範囲外です', DateErrorCodes::WAREKI_OUT_OF_RANGE);
        }
        return Core::fmtYm($gy, $m);
    }

    private static function formatYearMonthText(string $ym, int $style): string
    {
        list($y, $m) = Core::parseYm($ym);
        if ($style === 0) {
            return sprintf('%d年%d月', $y, $m);
        }
        if ($style < 1 || $style > 3) {
            throw Core::invalid('不正な値です', ComErrorCodes::BAD_ENUM);
        }
        $last = Core::toOrd($y, $m, Core::dim($y, $m));   // 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
        list($e, $ey) = Core::eraParts($last);
        if ($style === 1) {
            return sprintf('%s%s年%d月', $e[0], self::fmtEraYear($ey), $m);
        }
        if ($style === 2) {
            return sprintf('%s%d.%d', $e[1], $ey, $m);
        }
        return sprintf('%s%02d.%02d', $e[1], $ey, $m);
    }

    // ---------------------------------------------------------------- 公開の関数
    /** 西暦・和暦・漢数字・曜日つきの日付を読んで DateTimeImmutable にする。 */
    public static function parseDate(string $text): DateTimeImmutable
    {
        try {
            return Core::dateOf(self::parseDateOrd($text));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TEXT_PARSE_DATE, [$text]);
        }
    }

    /** Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く。 */
    public static function formatDate(DateTimeInterface $date, string $pattern): string
    {
        try {
            return self::formatDateOrd(Core::ordOf($date), $pattern);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TEXT_FORMAT_DATE, [$date, $pattern]);
        }
    }

    /** 期間を文字にする。from が後なら INVALID。 */
    public static function formatRange(DateTimeInterface $from, DateTimeInterface $to, int $style = 0): string
    {
        try {
            $a = Core::ordOf($from);
            return self::formatRangeOrd($a, Core::ordOf($to), $style);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TEXT_FORMAT_RANGE, [$from, $to, $style]);
        }
    }

    /** 年月を読んで `YYYY-MM` にする。 */
    public static function parseYearMonth(string $text): string
    {
        try {
            return self::parseYearMonthText($text);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TEXT_PARSE_YEAR_MONTH, [$text]);
        }
    }

    /** `YYYY-MM` を文字にする（元号をまたぐ月は月末の日の元号）。 */
    public static function formatYearMonth(string $ym, int $style = 0): string
    {
        try {
            return self::formatYearMonthText($ym, $style);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TEXT_FORMAT_YEAR_MONTH, [$ym, $style]);
        }
    }
}
