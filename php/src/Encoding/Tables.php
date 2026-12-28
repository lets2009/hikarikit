<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Encoding;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Encoding\ErrorCodes as EncodingErrorCodes;

/**
 * EBCDIC の表（EbcdicData）と利用者の変換表の読み取り。表は最初に使うときに読む。
 *
 * @internal
 */
final class Tables
{
    const CCSIDS = [37, 290, 930, 939, 1390, 1399];

    /** @var array|null [sbcs, dbcs, ccsid の表] */
    private static $eb = null;
    /** @var array<int, Codec> */
    private static $codecs = [];
    /** @var array<string, Codec> */
    private static $customCache = [];

    private function __construct()
    {
    }

    /** @return int[] */
    private static function parseCps(string $tok): array
    {
        $out = [];
        foreach (explode('+', $tok) as $x) {
            $out[] = (int) hexdec($x);
        }
        return $out;
    }

    private static function buildEbcdic(): array
    {
        // 1390 の行は 930 との差。同じコードの行は 930 の行を置き換える
        $sb = [];
        $db = [];
        $cc = [];
        $cur = null;
        $deltaSeen = [];
        foreach (explode("\n", EbcdicData::text()) as $line) {
            if ($line === '' || $line[0] === '#') {
                continue;
            }
            if ($line[0] === '[') {
                $close = strpos($line, ']');
                $head = preg_split('/\s+/', trim(substr($line, 1, $close - 1)));
                $kind = $head[0];
                $num = (int) $head[1];
                $rest = preg_split('/\s+/', trim(Str::sub($line, $close + 1)), -1, PREG_SPLIT_NO_EMPTY);
                $cur = [$kind, $num];
                if ($kind === 'sbcs') {
                    $sb[$num] = [];
                } elseif ($kind === 'dbcs') {
                    if ($num === 930) {
                        $db[930] = [];
                    } else {
                        $db[1390] = $db[930];
                        $deltaSeen = [];
                    }
                } else {
                    $m = [];
                    foreach ($rest as $x) {
                        $kv = explode('=', $x, 2);
                        $m[$kv[0]] = $kv[1];
                    }
                    $cc[$num] = $m;
                }
                continue;
            }
            if ($cur[0] === 'sbcs') {
                $p = preg_split('/\s+/', trim($line));
                $sb[$cur[1]][] = [(int) hexdec($p[0]), self::parseCps($p[1]), (int) $p[2]];
                continue;
            }
            $n1 = $cur[1];
            if ($line[0] === '-') {
                unset($db[$n1][(int) hexdec(substr($line, 1))]);
                continue;
            }
            $p = preg_split('/\s+/', trim($line));
            $code = (int) hexdec($p[0]);
            $cps = self::parseCps($p[1]);
            $n = (int) $p[2];
            $f = (int) $p[3];
            for ($k = 0; $k < $n; $k++) {
                $c = $code + $k;
                if ($n1 === 1390 && !isset($deltaSeen[$c])) {
                    $deltaSeen[$c] = true;
                    $db[$n1][$c] = '';
                }
                // 1 つのコードの項目は「印,コードポイント…」を ; でつないだ文字列で持つ（配列にするとメモリを食う）
                $shifted = [$f];
                foreach ($cps as $x) {
                    $shifted[] = $x + $k;
                }
                $db[$n1][$c] = (isset($db[$n1][$c]) && $db[$n1][$c] !== '' ? $db[$n1][$c] . ';' : '') . implode(',', $shifted);
            }
        }
        return [$sb, $db, $cc];
    }

    /** CCSID の表（37・290・930・939・1390・1399 以外は !INVALID）。最初に使うときに表を読む。 */
    public static function ebcdicCodec(int $ccsid): Codec
    {
        if (!in_array($ccsid, self::CCSIDS, true)) {
            throw Err::invalid(null, 'CCSID が不正です', ComErrorCodes::BAD_ENUM);
        }
        if (!isset(self::$codecs[$ccsid])) {
            if (self::$eb === null) {
                self::$eb = self::buildEbcdic();
            }
            list($sb, $db, $cc) = self::$eb;
            $spec = $cc[$ccsid];
            $dn = $spec['dbcs'];
            $dent = $dn !== '-' ? self::dbcsEntries($db[(int) $dn]) : [];
            self::$codecs[$ccsid] = new Codec($sb[(int) $spec['sbcs']], $dent, $dn !== '-' ? 0x0E : null, $dn !== '-' ? 0x0F : null);
        }
        return self::$codecs[$ccsid];
    }

    /**
     * 2 バイトの表（コード → 「印,コードポイント…」の ; つなぎ）を [コード, [コードポイント…], 印] の列にする（1 件ずつ作る）。
     *
     * @param array<int, string> $tbl
     * @return \Generator<int, array{0: int, 1: int[], 2: int}>
     */
    private static function dbcsEntries(array $tbl): \Generator
    {
        foreach ($tbl as $code => $lst) {
            if ($lst === '') {
                continue;
            }
            foreach (explode(';', $lst) as $e) {
                $v = array_map('intval', explode(',', $e));
                $f = array_shift($v);
                yield [$code, $v, $f];
            }
        }
    }

    private static function hex(string $tok, int $n): ?int
    {
        if (strlen($tok) !== $n || preg_match('/\A[0-9a-fA-F]+\z/', $tok) !== 1) {
            return null;
        }
        return (int) hexdec($tok);
    }

    /** 利用者の変換表を Codec にする（同じ表の読み直しを省く記憶つき）。 */
    public static function parseCustom(string $table): Codec
    {
        if (!isset(self::$customCache[$table])) {
            $c = self::parseCustomImpl($table);
            if (count(self::$customCache) > 16) {
                self::$customCache = [];
            }
            self::$customCache[$table] = $c;
        }
        return self::$customCache[$table];
    }

    /**
     * 書き方: `so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1`。
     * s: は 1 バイト・d: は 2 バイト。`|1` は Unicode→バイトだけ、`|3` はバイト→Unicode だけ（省略は往復）。
     * 誤りは !INVALID@table:何番目（1 始まり）。
     */
    private static function parseCustomImpl(string $table): Codec
    {
        $items = $table !== '' ? explode(';', $table) : [];
        if (count($items) > Codec::MAX_TABLE) {
            throw Err::range('変換表の項目が多すぎます', EncodingErrorCodes::TABLE_TOO_LARGE);
        }
        $so = null;
        $si = null;
        $sent = [];
        $dent = [];
        $seenS = [];
        $seenD = [];
        foreach ($items as $idx => $item) {
            $n = $idx + 1;
            $where = 'table:' . $n;
            if (Str::startsWith($item, 'so=') || Str::startsWith($item, 'si=')) {
                $v = self::hex(Str::sub($item, 3), 2);
                if ($v === null) {
                    throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
                }
                if (Str::sub($item, 0, 2) === 'so') {
                    if ($so !== null) {
                        throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
                    }
                    $so = $v;
                } else {
                    if ($si !== null) {
                        throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
                    }
                    $si = $v;
                }
                continue;
            }
            if (strlen($item) < 3 || $item[1] !== ':' || ($item[0] !== 's' && $item[0] !== 'd') || strpos($item, '=') === false) {
                throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
            }
            $kind = $item[0];
            $body = Str::sub($item, 2);
            $eq = strpos($body, '=');
            $left = substr($body, 0, $eq);
            $right = Str::sub($body, $eq + 1);
            $flag = 0;
            $bar = strpos($right, '|');
            if ($bar !== false) {
                $fl = Str::sub($right, $bar + 1);
                $right = substr($right, 0, $bar);
                if ($fl !== '0' && $fl !== '1' && $fl !== '3') {
                    throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
                }
                $flag = (int) $fl;
            }
            $code = self::hex($left, $kind === 's' ? 2 : 4);
            if ($code === null || !Str::startsWith($right, 'U+')) {
                throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
            }
            $cps = [];
            foreach (explode('+', Str::sub($right, 2)) as $h) {
                $v = (strlen($h) >= 4 && strlen($h) <= 6) ? self::hex($h, strlen($h)) : null;
                if ($v === null || $v > 0x10FFFF || ($v >= 0xD800 && $v <= 0xDFFF)) {
                    throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
                }
                $cps[] = $v;
            }
            if (count($cps) > 2) {
                throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
            }
            if ($flag === 0 || $flag === 3) {
                if ($kind === 's') {
                    if (isset($seenS[$code])) {
                        throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
                    }
                    $seenS[$code] = true;
                } else {
                    if (isset($seenD[$code])) {
                        throw Err::invalid($where, '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
                    }
                    $seenD[$code] = true;
                }
            }
            if ($kind === 's') {
                $sent[] = [$code, $cps, $flag];
            } else {
                $dent[] = [$code, $cps, $flag];
            }
        }
        if (($so === null) !== ($si === null) || ($so !== null && $so === $si)) {
            throw Err::invalid('table:so', '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
        }
        $sbytes = [];
        foreach ($sent as $e) {
            $sbytes[$e[0]] = true;
        }
        if ($so !== null && (isset($sbytes[$so]) || isset($sbytes[$si]))) {
            throw Err::invalid('table:so', '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
        }
        if ($so === null) {
            foreach ($dent as $e) {
                if (isset($sbytes[$e[0] >> 8])) {
                    throw Err::invalid('table:lead', '不正な値です', EncodingErrorCodes::BAD_CONVERSION_TABLE);
                }
            }
        }
        return new Codec($sent, $dent, $so, $si);
    }
}
