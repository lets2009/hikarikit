<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Text;

/**
 * 全角⇔半角、ひらがな⇔カタカナの変換。
 *
 * どの関数も、変換の対象でない文字（漢字など）はそのまま残す。4 バイト文字（𠮷 など）も壊さない。
 *
 * 入力は UTF-8 の文字列。不正な UTF-8 が混じっていたら {@see HikariKitTextException} を投げる
 * （getIndex() は不正な箇所までに読めたコードポイント数）。
 */
final class Kana
{
    /** 英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9） */
    const ALNUM = 1;
    /** 英数字以外の記号（！-～ ⇔ !-~。＼⇔\、～⇔~ のとおりコード位置で対応） */
    const SYMBOL = 2;
    /** 空白（全角空白 U+3000 ⇔ 半角空白） */
    const SPACE = 4;
    /** カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ） */
    const KANA = 8;
    /** 全部 */
    const ALL = 15;

    /** U+FF61〜U+FF9D の半角カナに対応する全角の文字 */
    const FULL_OF_HALF =
        '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン';
    const HALF_DAKUTEN = 0xFF9E;
    const HALF_HANDAKUTEN = 0xFF9F;

    /** @var int[]|null FULL_OF_HALF のコードポイント */
    private static $fullOfHalf = null;

    private function __construct()
    {
    }

    /** @return int[] */
    private static function fullOfHalf(): array
    {
        if (self::$fullOfHalf === null) {
            self::$fullOfHalf = Utf8::decode(self::FULL_OF_HALF);
        }
        return self::$fullOfHalf;
    }

    /**
     * 全角の文字に対応する半角カナ（U+FF61〜U+FF9D）。無ければ 0
     *
     * @internal
     */
    public static function halfOf(int $full): int
    {
        $i = array_search($full, self::fullOfHalf(), true);
        return $i === false ? 0 : 0xFF61 + $i;
    }

    /**
     * 全角カナを半角にする。濁点つきは 2 文字。変換できなければ null
     *
     * @internal
     * @return int[]|null コードポイントの配列
     */
    public static function halfKana(int $c): ?array
    {
        $h = self::halfOf($c);
        if ($h !== 0) {
            return [$h];
        }
        switch ($c) {
            case 0x30F4: return [0xFF73, self::HALF_DAKUTEN]; // ヴ → ｳﾞ
            case 0x30F7: return [0xFF9C, self::HALF_DAKUTEN]; // ヷ → ﾜﾞ
            case 0x30FA: return [0xFF66, self::HALF_DAKUTEN]; // ヺ → ｦﾞ
            case 0x309B: // ゛
            case 0x3099: // 結合用の濁点
                return [self::HALF_DAKUTEN];
            case 0x309C: // ゜
            case 0x309A: // 結合用の半濁点
                return [self::HALF_HANDAKUTEN];
            default:
                break;
        }
        // ガ〜ド（カ〜トの次の文字）、バ〜ボ・パ〜ポ
        if ($c >= 0x30AC && $c <= 0x30C9 && self::isVoicedKa($c)) {
            return [self::halfOf($c - 1), self::HALF_DAKUTEN];
        }
        if ($c >= 0x30CF && $c <= 0x30DD) {
            $k = ($c - 0x30CF) % 3;
            $base = $c - $k;
            if ($k === 1) {
                return [self::halfOf($base), self::HALF_DAKUTEN];
            }
            if ($k === 2) {
                return [self::halfOf($base), self::HALF_HANDAKUTEN];
            }
        }
        return null;
    }

    /** カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド） */
    private static function isVoicedKa(int $c): bool
    {
        if ($c <= 0x30C2) {
            return ($c - 0x30AB) % 2 === 1;
        }
        return $c === 0x30C5 || $c === 0x30C7 || $c === 0x30C9;
    }

    /**
     * 半角カナ＋濁点・半濁点を 1 文字の全角にできればその文字、できなければ 0
     *
     * @internal
     */
    public static function combine(int $half, int $mark): int
    {
        $table = self::fullOfHalf();
        $i = $half - 0xFF61;
        if ($i < 0 || $i >= count($table)) {
            return 0;
        }
        $full = $table[$i];
        if ($mark === self::HALF_DAKUTEN) {
            if ($full === 0x30A6) {
                return 0x30F4; // ウ → ヴ
            }
            if ($full === 0x30EF) {
                return 0x30F7; // ワ → ヷ
            }
            if ($full === 0x30F2) {
                return 0x30FA; // ヲ → ヺ
            }
            if (($full >= 0x30AB && $full <= 0x30C1 && ($full - 0x30AB) % 2 === 0)
                || $full === 0x30C4 || $full === 0x30C6 || $full === 0x30C8) {
                return $full + 1;
            }
            if ($full >= 0x30CF && $full <= 0x30DB && ($full - 0x30CF) % 3 === 0) {
                return $full + 1;
            }
        } elseif ($mark === self::HALF_HANDAKUTEN) {
            if ($full >= 0x30CF && $full <= 0x30DB && ($full - 0x30CF) % 3 === 0) {
                return $full + 2;
            }
        }
        return 0;
    }

    /** ASCII の英字か数字か（Java の Character.isLetterOrDigit を 0x21〜0x7E に限ったもの） */
    private static function isAsciiAlnum(int $a): bool
    {
        return ($a >= 0x30 && $a <= 0x39) || ($a >= 0x41 && $a <= 0x5A) || ($a >= 0x61 && $a <= 0x7A);
    }

    /**
     * 全角 → 半角。flags は ALNUM・SYMBOL・SPACE・KANA の組み合わせ
     *
     * @throws HikariKitTextException 不正な UTF-8 のとき
     */
    public static function toHankaku(string $s, int $flags = self::ALL): string
    {
        $out = [];
        foreach (Utf8::decode($s) as $c) {
            if ($c >= 0xFF01 && $c <= 0xFF5E) {
                $a = $c - 0xFEE0;
                $alnum = self::isAsciiAlnum($a);
                if (($alnum && ($flags & self::ALNUM) !== 0) || (!$alnum && ($flags & self::SYMBOL) !== 0)) {
                    $out[] = $a;
                    continue;
                }
            } elseif ($c === 0x3000) {
                if (($flags & self::SPACE) !== 0) {
                    $out[] = 0x20;
                    continue;
                }
            } elseif (($flags & self::KANA) !== 0) {
                $h = self::halfKana($c);
                if ($h !== null) {
                    foreach ($h as $x) {
                        $out[] = $x;
                    }
                    continue;
                }
            }
            $out[] = $c;
        }
        return Utf8::encodeAll($out);
    }

    /**
     * 半角 → 全角。flags は ALNUM・SYMBOL・SPACE・KANA の組み合わせ。ｶﾞ のような 2 文字は 1 文字にまとめる
     *
     * @throws HikariKitTextException 不正な UTF-8 のとき
     */
    public static function toZenkaku(string $s, int $flags = self::ALL): string
    {
        $cps = Utf8::decode($s);
        $n = count($cps);
        $table = self::fullOfHalf();
        $out = [];
        for ($i = 0; $i < $n;) {
            $c = $cps[$i++];
            if ($c >= 0x21 && $c <= 0x7E) {
                $alnum = self::isAsciiAlnum($c);
                if (($alnum && ($flags & self::ALNUM) !== 0) || (!$alnum && ($flags & self::SYMBOL) !== 0)) {
                    $out[] = $c + 0xFEE0;
                    continue;
                }
            } elseif ($c === 0x20) {
                if (($flags & self::SPACE) !== 0) {
                    $out[] = 0x3000;
                    continue;
                }
            } elseif (($flags & self::KANA) !== 0 && $c >= 0xFF61 && $c <= 0xFF9D) {
                if ($i < $n) {
                    $m = $cps[$i];
                    if ($m === self::HALF_DAKUTEN || $m === self::HALF_HANDAKUTEN) {
                        $comb = self::combine($c, $m);
                        if ($comb !== 0) {
                            $out[] = $comb;
                            $i++;
                            continue;
                        }
                    }
                }
                $out[] = $table[$c - 0xFF61];
                continue;
            } elseif (($flags & self::KANA) !== 0 && $c === self::HALF_DAKUTEN) {
                $out[] = 0x309B; // ゛
                continue;
            } elseif (($flags & self::KANA) !== 0 && $c === self::HALF_HANDAKUTEN) {
                $out[] = 0x309C; // ゜
                continue;
            }
            $out[] = $c;
        }
        return Utf8::encodeAll($out);
    }

    /**
     * ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない
     *
     * @throws HikariKitTextException 不正な UTF-8 のとき
     */
    public static function hiraganaToKatakana(string $s): string
    {
        $out = [];
        foreach (Utf8::decode($s) as $c) {
            $out[] = self::hiraToKata($c);
        }
        return Utf8::encodeAll($out);
    }

    /**
     * カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま
     *
     * @throws HikariKitTextException 不正な UTF-8 のとき
     */
    public static function katakanaToHiragana(string $s): string
    {
        $out = [];
        foreach (Utf8::decode($s) as $c) {
            if (($c >= 0x30A1 && $c <= 0x30F6) || $c === 0x30FD || $c === 0x30FE) {
                $c -= 0x60;
            }
            $out[] = $c;
        }
        return Utf8::encodeAll($out);
    }

    /**
     * ひらがな 1 文字をカタカナにする。ひらがなでなければそのまま
     *
     * @internal
     */
    public static function hiraToKata(int $c): int
    {
        if (($c >= 0x3041 && $c <= 0x3096) || $c === 0x309D || $c === 0x309E) {
            return $c + 0x60;
        }
        return $c;
    }
}
