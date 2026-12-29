<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\TextCheck;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Bizcore\Utf8 as U8;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\TextCheck\ErrorCodes as LookCodes;

/** 文字の整え。空白の範囲 scope 0 空白類（U+0020・U+3000・U+00A0・タブ）・1 Unicode の White_Space 全部。 */
final class Clean
{
    private function __construct()
    {
    }

    /** @return array<int, bool> */
    private static function ws(int $scope): array
    {
        if ($scope === 0) {
            return Util::wsSpaces();
        }
        if ($scope === 1) {
            return Util::wsAll();
        }
        throw Err::invalid(null, '空白の範囲の番号が不正です', ComErrorCodes::BAD_ENUM);
    }

    /** 前後の空白を取り除く。mode 0 両端・1 前だけ・2 後ろだけ。 */
    public static function trim(string $s, int $scope, int $mode): string
    {
        try {
            $ws = self::ws($scope);
            if ($mode < 0 || $mode > 2) {
                throw Err::invalid(null, '取り除く側の番号が不正です', ComErrorCodes::BAD_ENUM);
            }
            $cps = U8::cps($s);
            $a = 0;
            $b = count($cps);
            if ($mode === 0 || $mode === 1) {
                while ($a < $b && isset($ws[$cps[$a]])) {
                    $a++;
                }
            }
            if ($mode === 0 || $mode === 2) {
                while ($b > $a && isset($ws[$cps[$b - 1]])) {
                    $b--;
                }
            }
            return U8::fromCps(array_slice($cps, $a, $b - $a));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLEAN_TRIM, [$s, $scope, $mode]);
        }
    }

    /** 空白の並びを 1 つにする。keep 0 半角空白にする・1 並びの最初の文字を残す。 */
    public static function squeezeSpaces(string $s, int $scope, int $keep): string
    {
        try {
            $ws = self::ws($scope);
            if ($keep !== 0 && $keep !== 1) {
                throw Err::invalid(null, '残し方の番号が不正です', ComErrorCodes::BAD_ENUM);
            }
            $cps = U8::cps($s);
            $n = count($cps);
            $out = [];
            $i = 0;
            while ($i < $n) {
                if (isset($ws[$cps[$i]])) {
                    $j = $i;
                    while ($j < $n && isset($ws[$cps[$j]])) {
                        $j++;
                    }
                    $out[] = $keep === 0 ? 0x20 : $cps[$i];
                    $i = $j;
                } else {
                    $out[] = $cps[$i];
                    $i++;
                }
            }
            return U8::fromCps($out);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLEAN_SQUEEZE_SPACES, [$s, $scope, $keep]);
        }
    }

    /** CRLF・LF・CR を style（0 CRLF・1 LF・2 CR）にそろえる。U+2028・U+0085・VT・FF は改行として扱わない。 */
    public static function normalizeNewline(string $s, int $style): string
    {
        try {
            if ($style < 0 || $style > 2) {
                throw Err::invalid(null, '改行の番号が不正です', ComErrorCodes::BAD_ENUM);
            }
            $nl = ["\r\n", "\n", "\r"][$style];
            $out = '';
            $i = 0;
            $n = strlen($s);
            while ($i < $n) {
                $c = $s[$i];
                if ($c === "\r") {
                    $out .= $nl;
                    $i += ($i + 1 < $n && $s[$i + 1] === "\n") ? 2 : 1;
                } elseif ($c === "\n") {
                    $out .= $nl;
                    $i++;
                } else {
                    $out .= $c;
                    $i++;
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLEAN_NORMALIZE_NEWLINE, [$s, $style]);
        }
    }

    /** 先頭が U+FEFF か。 */
    public static function hasBom(string $s): bool
    {
        return Str::startsWith($s, Util::BOM);
    }

    /** 先頭の U+FEFF を 1 つだけ取り除く。 */
    public static function stripBom(string $s): string
    {
        return self::hasBom($s) ? Str::sub($s, 3) : $s;
    }

    /** 先頭が U+FEFF でなければ付ける。 */
    public static function addBom(string $s): string
    {
        return self::hasBom($s) ? $s : Util::BOM . $s;
    }

    /** findControl と同じ種類の文字を取り除く。 */
    public static function removeControl(string $s, int $flags): string
    {
        try {
            Util::flagsOk($flags, 15);
            $out = [];
            foreach (U8::cps($s) as $o) {
                if (!Util::isCtl($o, $flags)) {
                    $out[] = $o;
                }
            }
            return U8::fromCps($out);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLEAN_REMOVE_CONTROL, [$s, $flags]);
        }
    }
}
