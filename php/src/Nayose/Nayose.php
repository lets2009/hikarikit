<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Nayose;

use MileageTechno\HikariKit\Text\HikariKitTextException;
use MileageTechno\HikariKit\Text\Utf8;
use MileageTechno\HikariKit\Nayose\ErrorCodes as NayoseErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Nayose\ErrorCodes as LookCodes;

/**
 * 名寄せの土台になる正規化（ゆれをそろえる）。手順は 説明書_名寄せモジュール.md。
 *
 * 表（幅・互換・旧字体・法人格・カナ）は NayoseTables に埋め込んである。
 * mbstring・intl（Normalizer）は使わない（全言語で同じ結果にするため）。
 * 文字は Unicode の符号位置で扱うので、𠮷 のような 4 バイトの文字も 1 文字。
 * 入力は UTF-8 の文字列。不正な UTF-8 は HikariKitNayoseException。
 */
final class Nayose
{
    /** 英数字・記号は半角、カナは全角にそろえる */
    public const WIDTH = 1;
    /** 囲み文字・単位記号・互換漢字などを分解する */
    public const COMPAT = 2;
    /** 旧字体・異体字を標準の字にする */
    public const KANJI = 4;
    /** 空白を取り除く */
    public const SPACE = 8;
    /** 英字を大文字にそろえる */
    public const CASE = 16;
    /** ハイフン・長音・ダッシュの類を 1 種類にそろえる */
    public const HYPHEN = 32;
    /** 中黒・読点・括弧などの区切り記号を取り除く */
    public const SYMBOL = 64;
    /** カナのゆれを吸収する */
    public const KANA_LOOSE = 128;
    /** WIDTH | COMPAT | KANJI | SPACE | CASE | HYPHEN */
    public const STANDARD = 63;
    /** 全部 */
    public const LOOSE = 255;

    /** corp_mode：法人格はそのまま */
    public const CORP_KEEP = 0;
    /** corp_mode：法人格を取り除く */
    public const CORP_REMOVE = 1;
    /** corp_mode：法人格を正式名に統一する */
    public const CORP_UNIFY = 2;

    /** @var bool */
    private static $ready = false;
    /** @var array<int, int[]> */
    private static $compat = [];
    /** @var array<int, int> */
    private static $wide = [];
    /** @var array<int, int> */
    private static $narrow = [];
    /** @var array<int, int> キーは (基本の字 << 16) | 濁点（3099 か 309A） */
    private static $compose = [];
    /** @var array<int, int> */
    private static $kanji = [];
    /** @var array<string, array<int, int>> first / small / voice */
    private static $kana = ['first' => [], 'small' => [], 'voice' => []];
    /** @var array<int, bool> */
    private static $symbols = [];
    /** @var array<int, bool> */
    private static $hyphens = [];
    /** @var array<int, bool> */
    private static $spaces = [];
    /** @var array<int, array{0: int[], 1: int, 2: string}> 検出用の形・種類・位置（A 前後・F 前だけ・B 後ろだけ） */
    private static $corpVariants = [];
    /** @var array<int, int[]> */
    private static $corpFormal = [];

    private function __construct()
    {
    }

    private static function init(): void
    {
        if (self::$ready) {
            return;
        }
        foreach (NayoseTables::COMPAT as $line) {
            $f = explode(';', $line);
            $cp = (int) hexdec($f[0]);
            $to = self::hexList($f[2]);
            switch ($f[1]) {
                case 'wide':
                    self::$wide[$cp] = $to[0];
                    break;
                case 'narrow':
                    self::$narrow[$cp] = $to[0];
                    break;
                case 'compose':
                    self::$compose[($to[0] << 16) | $to[1]] = $cp;
                    break;
                default:
                    self::$compat[$cp] = $to;
                    break;
            }
        }
        foreach (NayoseTables::KANJI as $line) {
            $f = explode(';', $line);
            self::$kanji[(int) hexdec($f[0])] = (int) hexdec($f[1]);
        }
        foreach (NayoseTables::KANA as $line) {
            $f = explode(';', $line);
            self::$kana[$f[0]][(int) hexdec($f[1])] = (int) hexdec($f[2]);
        }
        foreach (['・', '･', '·', '、', '､', '。', '｡', ',', '，', '.', '．', '(', ')', '（', '）', '[', ']', '［', '］',
                     '{', '}', '｛', '｝', '「', '」', '｢', '｣', '『', '』', '【', '】', '〔', '〕', '〈', '〉', '《', '》'] as $ch) {
            self::$symbols[Utf8::decode($ch)[0]] = true;
        }
        foreach ([0x2D, 0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x2015, 0x2212, 0xFF0D, 0x30FC, 0xFF70, 0x2500, 0x2501,
                     0xFE58, 0xFE63] as $c) {
            self::$hyphens[$c] = true;
        }
        foreach ([0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000] as $c) {
            self::$spaces[$c] = true;
        }
        for ($c = 0x2000; $c <= 0x200A; $c++) {
            self::$spaces[$c] = true;
        }
        self::$ready = true; // normalizeCps が表を使うので、法人格の検出形を作る前に立てる
        foreach (NayoseTables::CORP as $line) {
            $f = explode(';', $line);
            $id = (int) $f[0];
            $formal = self::hexList($f[1]);
            self::$corpFormal[$id] = $formal;
            $add = [[$formal, 'A']];
            if ($f[2] !== '') {
                foreach (explode('|', $f[2]) as $sh) {
                    $add[] = [self::wrap(0x28, self::hexList($sh), 0x29), 'A'];
                }
            }
            if ($f[3] !== '') {
                $z = self::hexList($f[3]);
                $add[] = [self::wrap(-1, $z, 0x29), 'F'];
                $add[] = [self::wrap(0x28, $z, -1), 'B'];
            }
            foreach ($add as $v) {
                // 検出に使う形（COMPAT | WIDTH | KANJI をかけたもの）
                self::$corpVariants[] = [self::normalizeCps($v[0], self::COMPAT | self::WIDTH | self::KANJI), $id, $v[1]];
            }
        }
    }

    // ------------------------------------------------------------ 部品

    /** @return int[] */
    private static function hexList(string $s): array
    {
        if ($s === '') {
            return [];
        }
        $r = [];
        foreach (explode(' ', $s) as $p) {
            $r[] = (int) hexdec($p);
        }
        return $r;
    }

    /**
     * 前後に 1 文字ずつ付ける（-1 なら付けない）
     *
     * @param int[] $mid
     * @return int[]
     */
    private static function wrap(int $before, array $mid, int $after): array
    {
        $r = [];
        if ($before >= 0) {
            $r[] = $before;
        }
        foreach ($mid as $c) {
            $r[] = $c;
        }
        if ($after >= 0) {
            $r[] = $after;
        }
        return $r;
    }

    /** @return int[] */
    private static function cps(string $s): array
    {
        try {
            return Utf8::decode($s);
        } catch (HikariKitTextException $e) {
            throw new HikariKitNayoseException('入力が不正な UTF-8 です（位置 ' . $e->getIndex() . '）', $e->getErrorCode());
        }
    }

    /** @param int[] $cps */
    private static function str(array $cps): string
    {
        return Utf8::encodeAll($cps);
    }

    private static function checkFlags(int $flags): void
    {
        if ($flags < 0 || $flags > 255) {
            throw new HikariKitNayoseException('flags は 0〜255', NayoseErrorCodes::BAD_FLAGS);
        }
    }

    private static function isKana(int $c): bool
    {
        return ($c >= 0x3041 && $c <= 0x3096) || ($c >= 0x309D && $c <= 0x309F) || ($c >= 0x30A1 && $c <= 0x30FA)
            || ($c >= 0x30FC && $c <= 0x30FF) || ($c >= 0x31F0 && $c <= 0x31FF) || ($c >= 0xFF66 && $c <= 0xFF9F);
    }

    private static function isKanji(int $c): bool
    {
        return ($c >= 0x3400 && $c <= 0x4DBF) || ($c >= 0x4E00 && $c <= 0x9FFF) || ($c >= 0xF900 && $c <= 0xFAFF)
            || ($c >= 0x20000 && $c <= 0x2FA1F) || $c === 0x3005;
    }

    // ------------------------------------------------------------ normalize_text

    /**
     * @param int[] $in
     * @return int[]
     */
    private static function compat(array $in): array
    {
        $out = [];
        foreach ($in as $c) {
            if (isset(self::$compat[$c])) {
                foreach (self::$compat[$c] as $t) {
                    $out[] = $t;
                }
            } else {
                $out[] = $c;
            }
        }
        return $out;
    }

    /**
     * @param int[] $in
     * @return int[]
     */
    private static function width(array $in): array
    {
        $out = [];
        $n = 0;
        foreach ($in as $c) {
            if (isset(self::$wide[$c])) {
                $out[$n++] = self::$wide[$c];
                continue;
            }
            if (!isset(self::$narrow[$c])) {
                $out[$n++] = $c;
                continue;
            }
            if ($c === 0xFF9E || $c === 0xFF9F) {
                $mark = $c === 0xFF9E ? 0x3099 : 0x309A;
                if ($n > 0 && isset(self::$compose[($out[$n - 1] << 16) | $mark])) {
                    $out[$n - 1] = self::$compose[($out[$n - 1] << 16) | $mark];
                    continue;
                }
            }
            $out[$n++] = self::$narrow[$c];
        }
        return $out;
    }

    /**
     * @param int[] $in
     * @return int[]
     */
    private static function kanji(array $in): array
    {
        $out = [];
        foreach ($in as $c) {
            $out[] = self::$kanji[$c] ?? $c;
        }
        return $out;
    }

    /**
     * @param int[] $in
     * @return int[]
     */
    private static function hyphen(array $in): array
    {
        $out = [];
        $n = 0;
        foreach ($in as $c) {
            if (isset(self::$hyphens[$c])) {
                $out[$n] = ($n > 0 && self::isKana($out[$n - 1])) ? 0x30FC : 0x2D;
            } else {
                $out[$n] = $c;
            }
            $n++;
        }
        return $out;
    }

    private static function looseOne(int $c): int
    {
        $hira = ($c >= 0x3041 && $c <= 0x3096) || $c === 0x309D || $c === 0x309E;
        if ($hira) {
            $c += 0x60;
        }
        foreach (['first', 'small', 'voice'] as $step) {
            if (isset(self::$kana[$step][$c])) {
                $c = self::$kana[$step][$c];
            }
        }
        if ($hira) {
            $c -= 0x60;
        }
        return $c;
    }

    /**
     * @param int[] $in
     * @return int[]
     */
    private static function loose(array $in): array
    {
        $out = [];
        foreach ($in as $c) {
            if ($c === 0x30FC || ($c >= 0x3099 && $c <= 0x309C)) {
                continue;
            }
            $out[] = self::looseOne($c);
        }
        return $out;
    }

    /**
     * @param int[] $in
     * @return int[]
     */
    private static function upper(array $in): array
    {
        $out = [];
        foreach ($in as $c) {
            if (($c >= 0x61 && $c <= 0x7A) || ($c >= 0xFF41 && $c <= 0xFF5A)) {
                $c -= 0x20;
            }
            $out[] = $c;
        }
        return $out;
    }

    /**
     * @param int[] $in
     * @param array<int, bool> $set
     * @return int[]
     */
    private static function remove(array $in, array $set): array
    {
        $out = [];
        foreach ($in as $c) {
            if (!isset($set[$c])) {
                $out[] = $c;
            }
        }
        return $out;
    }

    /**
     * @param int[] $cps
     * @return int[]
     */
    private static function normalizeCps(array $cps, int $flags): array
    {
        self::init();
        if (($flags & self::COMPAT) !== 0) {
            $cps = self::compat($cps);
        }
        if (($flags & self::WIDTH) !== 0) {
            $cps = self::width($cps);
        }
        if (($flags & self::KANJI) !== 0) {
            $cps = self::kanji($cps);
        }
        if (($flags & self::HYPHEN) !== 0) {
            $cps = self::hyphen($cps);
        }
        if (($flags & self::KANA_LOOSE) !== 0) {
            $cps = self::loose($cps);
        }
        if (($flags & self::SYMBOL) !== 0) {
            $cps = self::remove($cps, self::$symbols);
        }
        if (($flags & self::SPACE) !== 0) {
            $cps = self::remove($cps, self::$spaces);
        }
        if (($flags & self::CASE) !== 0) {
            $cps = self::upper($cps);
        }
        return $cps;
    }

    /**
     * 汎用のそろえ。順番は COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE。
     *
     * @throws HikariKitNayoseException flags が 0〜255 でないとき
     */
    public static function normalizeText(string $s, int $flags): string
    {
        try {
            self::checkFlags($flags);
            return self::str(self::normalizeCps(self::cps($s), $flags));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_NAYOSE_NORMALIZE_TEXT, [$s, $flags]);
        }
    }

    /** 旧字体・異体字を標準の字に置き換えるだけ */
    public static function standardKanji(string $s): string
    {
        self::init();
        return self::str(self::kanji(self::cps($s)));
    }

    /**
     * @param int[] $in
     * @return int[]
     */
    private static function trim(array $in): array
    {
        $a = 0;
        $b = count($in);
        while ($a < $b && isset(self::$spaces[$in[$a]])) {
            $a++;
        }
        while ($b > $a && isset(self::$spaces[$in[$b - 1]])) {
            $b--;
        }
        return array_slice($in, $a, $b - $a);
    }

    // ------------------------------------------------------------ 会社・法人

    /**
     * @param int[] $s
     * @param int[] $p
     */
    private static function startsWith(array $s, array $p): bool
    {
        $n = count($p);
        if ($n > count($s)) {
            return false;
        }
        for ($i = 0; $i < $n; $i++) {
            if ($s[$i] !== $p[$i]) {
                return false;
            }
        }
        return true;
    }

    /**
     * @param int[] $s
     * @param int[] $p
     */
    private static function endsWith(array $s, array $p): bool
    {
        $n = count($p);
        $off = count($s) - $n;
        if ($off < 0) {
            return false;
        }
        for ($i = 0; $i < $n; $i++) {
            if ($s[$off + $i] !== $p[$i]) {
                return false;
            }
        }
        return true;
    }

    /** 法人格の種類・位置・本体を返す。本体は COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形。 */
    public static function companyParts(string $s): CompanyParts
    {
        self::init();
        $d = self::trim(self::normalizeCps(self::cps($s), self::COMPAT | self::WIDTH | self::KANJI));
        $bestLen = -1;
        $bestId = 0;
        foreach (self::$corpVariants as $v) {
            if (($v[2] === 'A' || $v[2] === 'F') && self::startsWith($d, $v[0])) {
                $len = count($v[0]);
                if ($len > $bestLen || ($len === $bestLen && $v[1] < $bestId)) {
                    $bestLen = $len;
                    $bestId = $v[1];
                }
            }
        }
        if ($bestLen >= 0) {
            return new CompanyParts($bestId, CompanyParts::POSITION_FRONT,
                self::str(self::trim(array_slice($d, $bestLen))));
        }
        foreach (self::$corpVariants as $v) {
            if (($v[2] === 'A' || $v[2] === 'B') && self::endsWith($d, $v[0])) {
                $len = count($v[0]);
                if ($len > $bestLen || ($len === $bestLen && $v[1] < $bestId)) {
                    $bestLen = $len;
                    $bestId = $v[1];
                }
            }
        }
        if ($bestLen >= 0) {
            return new CompanyParts($bestId, CompanyParts::POSITION_BACK,
                self::str(self::trim(array_slice($d, 0, count($d) - $bestLen))));
        }
        return new CompanyParts(0, CompanyParts::POSITION_NONE, self::str($d));
    }

    /**
     * 会社・法人名のそろえ。corp_mode が 1・2 のときは、法人格の検出のために先に COMPAT・WIDTH・KANJI をかける
     * （flags に含まれていなくても本体に反映される）。
     *
     * @param int $corpMode 0 そのまま、1 取り除く、2 統一表記（種類ごとの正式名）
     * @throws HikariKitNayoseException flags・corpMode が範囲外のとき
     */
    public static function normalizeCompany(string $s, int $flags, int $corpMode): string
    {
        try {
            self::checkFlags($flags);
            if ($corpMode < 0 || $corpMode > 2) {
                throw new HikariKitNayoseException('corp_mode は 0〜2', ComErrorCodes::BAD_ENUM);
            }
            if ($corpMode === self::CORP_KEEP) {
                return self::normalizeText($s, $flags);
            }
            $p = self::companyParts($s);
            $body = $p->getBody();
            if ($corpMode === self::CORP_UNIFY && $p->getType() !== 0) {
                $formal = self::str(self::$corpFormal[$p->getType()]);
                $body = $p->getPosition() === CompanyParts::POSITION_FRONT ? $formal . $body : $body . $formal;
            }
            return self::normalizeText($body, $flags);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_NAYOSE_NORMALIZE_COMPANY, [$s, $flags, $corpMode]);
        }
    }

    // ------------------------------------------------------------ 個人・カナ・住所

    /** 個人の氏名のそろえ。前後の空白を取り除いてから normalizeText。 */
    public static function normalizePerson(string $s, int $flags): string
    {
        try {
            self::checkFlags($flags);
            self::init();
            return self::str(self::normalizeCps(self::trim(self::cps($s)), $flags));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_NAYOSE_NORMALIZE_PERSON, [$s, $flags]);
        }
    }

    /** 読みのカナのそろえ。ひらがな→カタカナを行い、WIDTH を必ず付けて normalizeText。 */
    public static function normalizeKana(string $s, int $flags): string
    {
        try {
            self::checkFlags($flags);
            $cps = self::cps($s);
            foreach ($cps as $i => $c) {
                if (($c >= 0x3041 && $c <= 0x3096) || $c === 0x309D || $c === 0x309E) {
                    $cps[$i] = $c + 0x60;
                }
            }
            return self::str(self::normalizeCps($cps, $flags | self::WIDTH));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_NAYOSE_NORMALIZE_KANA, [$s, $flags]);
        }
    }

    private const KNUM = [0x3007 => 0, 0x4E00 => 1, 0x4E8C => 2, 0x4E09 => 3, 0x56DB => 4, 0x4E94 => 5, 0x516D => 6,
        0x4E03 => 7, 0x516B => 8, 0x4E5D => 9, 0x5341 => 10, 0x767E => 100, 0x5343 => 1000];

    private static function isKNum(int $c): bool
    {
        return isset(self::KNUM[$c]);
    }

    private static function isDigit(int $c): bool
    {
        return $c >= 0x30 && $c <= 0x39;
    }

    /** @param int[] $t */
    private static function has(array $t, int $i, string $lit): bool
    {
        $l = Utf8::decode($lit);
        $n = count($l);
        if ($i + $n > count($t)) {
            return false;
        }
        for ($k = 0; $k < $n; $k++) {
            if ($t[$i + $k] !== $l[$k]) {
                return false;
            }
        }
        return true;
    }

    private static function kunit(int $c): int
    {
        return $c === 0x5341 ? 10 : ($c === 0x767E ? 100 : ($c === 0x5343 ? 1000 : 0));
    }

    /**
     * 漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ null。
     *
     * @param int[] $t
     */
    private static function kanjiNumber(array $t, int $from, int $to): ?string
    {
        $pos = false;
        for ($i = $from; $i < $to; $i++) {
            if (self::kunit($t[$i]) !== 0) {
                $pos = true;
            }
        }
        if (!$pos) {
            $sb = '';
            for ($i = $from; $i < $to; $i++) {
                $sb .= (string) self::KNUM[$t[$i]];
            }
            return $sb;
        }
        $total = 0;
        $cur = -1;
        $last = 10000;
        for ($i = $from; $i < $to; $i++) {
            $c = $t[$i];
            $u = self::kunit($c);
            if ($u === 0) {
                if ($cur !== -1) {
                    return null;
                }
                $cur = self::KNUM[$c];
            } else {
                if ($u >= $last) {
                    return null;
                }
                $total += ($cur === -1 ? 1 : $cur) * $u;
                $cur = -1;
                $last = $u;
            }
        }
        if ($cur !== -1) {
            $total += $cur;
        }
        return (string) $total;
    }

    /** @param int[] $out */
    private static function afterHyphen(array $out): bool
    {
        $k = count($out);
        while ($k > 0 && self::isDigit($out[$k - 1])) {
            $k--;
        }
        return $k > 0 && $out[$k - 1] === 0x2D;
    }

    private static function isNoChar(int $c): bool
    {
        return $c === 0x306E || $c === 0x30CE || $c === 0x4E4B; // の ノ 之
    }

    /**
     * @param int[] $t
     * @return int[]
     */
    private static function addressRules(array $t): array
    {
        $len = count($t);
        // 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
        $out = [];
        $i = 0;
        while ($i < $len) {
            if (self::isKNum($t[$i])) {
                $j = $i;
                while ($j < $len && self::isKNum($t[$j])) {
                    $j++;
                }
                $conv = null;
                $n = count($out);
                $afterNo = $n >= 2 && self::isNoChar($out[$n - 1])
                    && ($out[$n - 2] === 0x756A // 番
                        || ($n >= 3 && $out[$n - 3] === 0x4E01 && $out[$n - 2] === 0x76EE) // 丁目
                        || ($n >= 3 && $out[$n - 3] === 0x756A && $out[$n - 2] === 0x5730)); // 番地
                if ($afterNo) {
                    $conv = self::kanjiNumber($t, $i, $j);
                } elseif (self::has($t, $j, '丁目') || self::has($t, $j, '番地') || self::has($t, $j, '号')
                    || self::has($t, $j, '階')) {
                    $conv = self::kanjiNumber($t, $i, $j);
                } elseif (self::has($t, $j, '番') && !($j - $i === 1 && $t[$i] === 0x5341)) {
                    if ($j + 1 < $len && (self::isDigit($t[$j + 1]) || self::isKNum($t[$j + 1]))) {
                        $conv = self::kanjiNumber($t, $i, $j);
                    }
                }
                if ($conv !== null) {
                    for ($k = 0; $k < strlen($conv); $k++) {
                        $out[] = ord($conv[$k]);
                    }
                } else {
                    for ($k = $i; $k < $j; $k++) {
                        $out[] = $t[$k];
                    }
                }
                $i = $j;
            } else {
                $out[] = $t[$i];
                $i++;
            }
        }
        $t = $out;
        $len = count($t);
        // 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
        $out = [];
        $i = 0;
        while ($i < $len) {
            $c = $t[$i];
            if ($i > 0 && self::isDigit($t[$i - 1])) {
                $unit = null;
                if (self::has($t, $i, '丁目')) {
                    $unit = 2;
                } elseif (self::has($t, $i, '番地')) {
                    $unit = 2;
                } elseif (self::has($t, $i, '番')) {
                    $unit = 1;
                }
                if ($unit !== null) {
                    $k = $i + $unit;
                    if ($k < $len && self::isDigit($t[$k])) {
                        $out[] = 0x2D;
                        $i = $k;
                        continue;
                    }
                    if ($k + 1 < $len && self::isNoChar($t[$k]) && self::isDigit($t[$k + 1])) {
                        $out[] = 0x2D;
                        $i = $k + 1;
                        continue;
                    }
                }
                if (self::isNoChar($c) && $i + 1 < $len && self::isDigit($t[$i + 1])) {
                    $out[] = 0x2D;
                    $i++;
                    continue;
                }
                if ($c === 0x53F7 && ($i + 1 === $len || ($t[$i + 1] !== 0x5BA4 && self::afterHyphen($out)))) { // 号・室
                    $i++;
                    continue;
                }
            }
            $out[] = $c;
            $i++;
        }
        $t = $out;
        $len = count($t);
        // 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
        $out = [];
        for ($i = 0; $i < $len; $i++) {
            $c = $t[$i];
            $prevK = $i > 0 && self::isKanji($t[$i - 1]);
            $nextK = $i + 1 < $len && self::isKanji($t[$i + 1]);
            if ($c === 0x30F6 || $c === 0x3096) { // ヶ ゖ
                $out[] = 0x30B1; // ケ
            } elseif ($c === 0x304C && $prevK && $nextK) { // が
                $out[] = 0x30B1;
            } elseif (self::isNoChar($c) && $prevK && $nextK) {
                $out[] = 0x30CE; // ノ
            } else {
                $out[] = $c;
            }
        }
        return $out;
    }

    /** 住所のそろえ。COMPAT・WIDTH・HYPHEN を必ず付けて normalizeText し、漢数字・丁目番地号・ヶ・ノ をそろえる。 */
    public static function normalizeAddress(string $s, int $flags): string
    {
        try {
            self::checkFlags($flags);
            return self::str(self::addressRules(
                self::normalizeCps(self::cps($s), $flags | self::WIDTH | self::COMPAT | self::HYPHEN)
            ));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_NAYOSE_NORMALIZE_ADDRESS, [$s, $flags]);
        }
    }
}
