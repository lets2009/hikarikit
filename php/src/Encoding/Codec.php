<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Encoding;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Utf8 as U8;
use MileageTechno\HikariKit\Encoding\ErrorCodes as EncodingErrorCodes;

/**
 * 1 バイト・2 バイト＋シフトの表で変換する部品（EBCDIC と利用者の変換表で共通）。浮動小数点・iconv は使わない。
 *
 * sentries は [[バイト, [コードポイント…], 印], …]、dentries は [[2 バイトのコード, [コードポイント…], 印], …]。
 * 印は 0 往復・1 Unicode→バイトだけ・3 バイト→Unicode だけ。so・si は null（シフトなし）か 1 バイト。
 *
 * @internal
 */
final class Codec
{
    const SUBCHAR = 0x3F;          // 「代わりの文字」（?）
    const MAX_TABLE = 100000;      // 利用者の変換表の項目数の上限

    /** @var int|null */
    private $so;
    /** @var int|null */
    private $si;
    /** @var bool */
    private $stateful;
    /** @var array<int, int[]> */
    private $sdec = [];
    /** @var array<string, int> コード×4＋印 */
    private $senc = [];
    /** @var array<int, int[]> */
    private $ddec = [];
    /** @var array<string, int> コード×4＋印 */
    private $denc = [];
    /** @var int */
    private $maxseq = 1;
    /** @var array<int, bool> */
    private $leads = [];

    /**
     * @param array<int, array{0: int, 1: int[], 2: int}> $sentries
     * @param iterable<int, array{0: int, 1: int[], 2: int}> $dentries
     */
    public function __construct(array $sentries, iterable $dentries, ?int $so, ?int $si)
    {
        $this->so = $so;
        $this->si = $si;
        $this->stateful = $so !== null;
        foreach ($sentries as $e) {
            list($b, $cps, $flag) = $e;
            if (($flag === 0 || $flag === 3) && !isset($this->sdec[$b])) {
                $this->sdec[$b] = count($cps) === 1 ? $cps[0] : $cps;
            }
            if ($flag === 0 || $flag === 1) {
                self::put($this->senc, $cps, $b, $flag);
            }
        }
        foreach ($dentries as $e) {
            list($code, $cps, $flag) = $e;
            if (($flag === 0 || $flag === 3) && !isset($this->ddec[$code])) {
                $this->ddec[$code] = count($cps) === 1 ? $cps[0] : $cps;
            }
            if ($flag === 0 || $flag === 1) {
                self::put($this->denc, $cps, $code, $flag);
            }
        }
        foreach ([$this->senc, $this->denc] as $m) {
            foreach ($m as $k => $_) {
                $this->maxseq = max($this->maxseq, substr_count((string) $k, '+') + 1);
            }
        }
        foreach ($this->ddec as $c => $_) {
            $this->leads[$c >> 8] = true;
        }
    }

    /** @param int[] $cps */
    private static function key(array $cps): string
    {
        return implode('+', $cps);
    }

    /**
     * @param array<string, int> $enc
     * @param int[] $cps
     */
    private static function put(array &$enc, array $cps, int $code, int $flag): void
    {
        $k = self::key($cps);
        $old = $enc[$k] ?? null;
        if ($old === null || ($flag === 0 && ($old & 3) !== 0) || ($flag === ($old & 3) && $code < ($old >> 2))) {
            $enc[$k] = $code * 4 + $flag;
        }
    }

    /** @return array{0: string, 1: int}|null */
    private function encodeOne(string $key): ?array
    {
        if (isset($this->senc[$key])) {
            return ['S', $this->senc[$key] >> 2];
        }
        if (isset($this->denc[$key])) {
            return ['D', $this->denc[$key] >> 2];
        }
        return null;
    }

    /**
     * cps[i:] の先頭から変換できる最長の並び → [長さ, 種類, コード]。無ければ null。
     *
     * @param int[] $cps
     * @return array{0: int, 1: string, 2: int}|null
     */
    public function find(array $cps, int $i): ?array
    {
        $n = count($cps);
        foreach ($this->maxseq >= 2 ? [2, 1] : [1] as $length) {
            if ($i + $length <= $n) {
                $r = $this->encodeOne(self::key(array_slice($cps, $i, $length)));
                if ($r !== null) {
                    return [$length, $r[0], $r[1]];
                }
            }
        }
        return null;
    }

    /** on_error 0 エラー・1 代わりの文字（1 バイトの 3F）・2 読み飛ばす。 */
    public function encode(string $s, int $onError): string
    {
        $cps = U8::cps($s);
        $out = '';
        $shifted = false;
        $i = 0;
        $n = count($cps);
        while ($i < $n) {
            $r = $this->find($cps, $i);
            if ($r === null) {
                if ($onError === 0) {
                    throw Err::invalid((string) $i, '不正な値です', EncodingErrorCodes::CHAR_NOT_CONVERTIBLE);
                }
                if ($onError === 1) {
                    if ($shifted) {
                        $out .= chr((int) $this->si);
                        $shifted = false;
                    }
                    $out .= chr(self::SUBCHAR);
                }
                $i++;
                continue;
            }
            list($length, $kind, $code) = $r;
            if ($kind === 'S') {
                if ($shifted) {
                    $out .= chr((int) $this->si);
                    $shifted = false;
                }
                $out .= chr($code);
            } else {
                if ($this->stateful && !$shifted) {
                    $out .= chr((int) $this->so);
                    $shifted = true;
                }
                $out .= chr($code >> 8) . chr($code & 0xFF);
            }
            $i += $length;
        }
        if ($shifted) {
            $out .= chr((int) $this->si);
        }
        return $out;
    }

    /** on_error 0 エラー・1 U+FFFD・2 読み飛ばす。 */
    public function decode(string $d, int $onError): string
    {
        $out = '';
        $shifted = false;
        $i = 0;
        $n = strlen($d);
        $bad = function (int $pos, int $length) use (&$out, $onError): int {
            if ($onError === 0) {
                throw Err::invalid((string) $pos, '不正な値です', EncodingErrorCodes::BAD_BYTES);
            }
            if ($onError === 1) {
                $out .= "\u{FFFD}";
            }
            return $length;
        };
        while ($i < $n) {
            $b = ord($d[$i]);
            if ($this->stateful) {
                if (!$shifted && $b === $this->so) {
                    $shifted = true;
                    $i++;
                    continue;
                }
                if ($b === $this->si) {
                    $shifted = false;
                    $i++;
                    continue;
                }
            }
            if ($shifted || (!$this->stateful && isset($this->leads[$b]) && !isset($this->sdec[$b]))) {
                if ($i + 1 >= $n) {
                    $i += $bad($i, 1);
                    continue;
                }
                $key = ($b << 8) | ord($d[$i + 1]);
                if (!isset($this->ddec[$key])) {
                    $i += $bad($i, 2);
                } else {
                    $out .= U8::fromCps((array) $this->ddec[$key]);
                    $i += 2;
                }
                continue;
            }
            if (!isset($this->sdec[$b])) {
                $i += $bad($i, 1);
            } else {
                $out .= U8::fromCps((array) $this->sdec[$b]);
                $i++;
            }
        }
        if ($shifted && $onError === 0) {
            throw Err::invalid((string) $n, '不正な値です', EncodingErrorCodes::BAD_BYTES);
        }
        return $out;
    }
}
