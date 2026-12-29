<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Number;

use MileageTechno\HikariKit\Number\ErrorCodes as NumberErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Number\ErrorCodes as LookCodes;

/**
 * 電話番号・郵便番号の整形。
 *
 * 電話番号の固定電話の区切り（市外局番の長さ）は、総務省「電気通信番号指定状況」の
 * 固定電話（0AB～J 番号）のデータによる。元データで市外局番が決まらない番号
 * （まだ使われていない番号の範囲など）はエラーにする。
 *
 * null・不正な UTF-8 の扱い: formatPhone / formatPostalCode は HikariKitNumberException、
 * isValidPhone は false。文字列以外を渡すと strict_types により TypeError。
 */
final class PhoneNumbers
{
    /** @var array<string,int>|null */
    private static $rules = null;

    private function __construct()
    {
    }

    /** @return array<string,int> */
    private static function rules(): array
    {
        if (self::$rules === null) {
            $m = [];
            foreach (explode(';', PhoneAreaTable::RULES) as $r) {
                $eq = strpos($r, '=');
                $m[substr($r, 0, $eq)] = (int) substr($r, $eq + 1);
            }
            self::$rules = $m;
        }
        return self::$rules;
    }

    /**
     * 電話番号をハイフン区切りにする。
     *
     * - 受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
     *   （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）
     * - 固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）
     * - 携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678
     * - 0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567
     *
     * 上のどれにも当たらないものは HikariKitNumberException。
     *
     * @throws HikariKitNumberException
     */
    public static function formatPhone(?string $s): string
    {
        try {
            $d = self::phoneDigits($s);
            if ($d === null || $d === '' || $d[0] !== '0') {
                throw self::invalid($s, NumberErrorCodes::CANNOT_FORMAT_PHONE);
            }
            $n = strlen($d);
            if ($n === 11 && strpos($d, '0800') === 0) {
                return substr($d, 0, 4) . '-' . substr($d, 4, 3) . '-' . substr($d, 7);
            }
            if ($n === 11) {
                $p3 = substr($d, 0, 3);
                if (in_array($p3, ['070', '080', '090', '060', '050', '020'], true)) {
                    return $p3 . '-' . substr($d, 3, 4) . '-' . substr($d, 7);
                }
            }
            if ($n === 10) {
                $p4 = substr($d, 0, 4);
                if (in_array($p4, ['0120', '0570', '0990', '0180'], true)) {
                    return $p4 . '-' . substr($d, 4, 3) . '-' . substr($d, 7);
                }
                if ($d[1] !== '0') {
                    $rules = self::rules();
                    for ($k = 6; $k >= 2; $k--) {
                        $key = substr($d, 0, $k);
                        if (isset($rules[$key])) {
                            $len = $rules[$key];
                            return substr($d, 0, $len) . '-' . substr($d, $len, 6 - $len) . '-' . substr($d, 6);
                        }
                    }
                }
            }
            throw self::invalid($s, NumberErrorCodes::CANNOT_FORMAT_PHONE);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PHONE_NUMBERS_FORMAT_PHONE, [$s]);
        }
    }

    /** 電話番号として整形できれば true */
    public static function isValidPhone(?string $s): bool
    {
        try {
            self::formatPhone($s);
            return true;
        } catch (HikariKitNumberException $e) {
            return false;
        }
    }

    /** 数字だけにする（+81 は 0 に）。使えない文字があれば null */
    private static function phoneDigits(?string $s): ?string
    {
        if ($s === null || !CheckDigits::isUtf8($s)) {
            return null;
        }
        static $map = null;
        if ($map === null) {
            $map = ['＋' => '+'];
            foreach (['　', '-', '‐', '−', 'ー', '－', '―', '(', ')', '（', '）', '.', ' '] as $c) {
                $map[$c] = '';
            }
            for ($i = 0; $i < 10; $i++) {
                $map[CheckDigits::codepointToUtf8(0xFF10 + $i)] = (string) $i;
            }
        }
        $d = strtr($s, $map);
        if (preg_match('/\A[0-9+]*\z/', $d) !== 1) {
            return null;
        }
        if (strpos($d, '+81') === 0) {
            $d = '0' . substr($d, 3);
        }
        return strpos($d, '+') !== false ? null : $d;
    }

    /**
     * 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
     * 7 桁でなければ HikariKitNumberException（実在するかは確かめない）。
     *
     * @throws HikariKitNumberException
     */
    public static function formatPostalCode(?string $s): string
    {
        try {
            if ($s === null || !CheckDigits::isUtf8($s)) {
                throw self::invalid($s, NumberErrorCodes::CANNOT_FORMAT_POSTAL);
            }
            $t = preg_replace('/\A[ 　]+|[ 　]+\z/u', '', $s);
            if (strpos($t, '〒') === 0) {
                $t = substr($t, strlen('〒'));
            }
            $t = (string) CheckDigits::normalize($t);
            if (preg_match('/\A[0-9]{7}\z/', $t) !== 1) {
                throw self::invalid($s, NumberErrorCodes::CANNOT_FORMAT_POSTAL);
            }
            return substr($t, 0, 3) . '-' . substr($t, 3);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE, [$s]);
        }
    }

    private static function invalid(?string $s, string $errorCode): HikariKitNumberException
    {
        return new HikariKitNumberException('整形できない番号です', $errorCode);
    }
}
