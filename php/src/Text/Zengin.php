<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Text;

use MileageTechno\HikariKit\Text\ErrorCodes as TextErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Text\ErrorCodes as LookCodes;

/**
 * 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナへの変換。
 *
 * 使える文字は全銀協「全銀コード便覧」付録のデータレコードの文字：
 * 数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
 * $ext を true にすると EDI 情報などで使える \（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。
 *
 * - 全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。
 * - 小さい字は大きい字に（ｯ → ﾂ、ｬ → ﾔ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。
 * - 長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .
 * - それ以外の文字（漢字・、 。 , & など）は {@see HikariKitTextException}。位置は getIndex() で分かる。
 *
 * 入力は UTF-8 の文字列。不正な UTF-8 が混じっていたら {@see HikariKitTextException}
 * （getIndex() は不正な箇所までに読めたコードポイント数）。位置はすべてコードポイント単位（0 始まり）。
 */
final class Zengin
{
    const SMALL_FULL = 'ァィゥェォッャュョヮヵヶヰヱ';
    const LARGE_FULL = 'アイウエオツヤユヨワカケイエ';
    const SMALL_HALF = 'ｧｨｩｪｫｯｬｭｮ';
    const LARGE_HALF = 'ｱｲｳｴｵﾂﾔﾕﾖ';
    const DASHES = 'ーｰ-‐‑–—―−';

    /** @var array<string, int[]> 定数の文字列をコードポイントにした結果 */
    private static $cps = [];

    /** @var Abbreviation[]|null */
    private static $abbreviations = null;
    /** @var Abbreviation[]|null 長い名称から順に（「医療法人社団」を「医療法人」より先に見る） */
    private static $byLength = null;

    private function __construct()
    {
    }

    /** @return int[] */
    private static function cp(string $constName): array
    {
        if (!isset(self::$cps[$constName])) {
            self::$cps[$constName] = Utf8::decode(constant('self::' . $constName));
        }
        return self::$cps[$constName];
    }

    /**
     * 全銀フォーマット用の半角カナにする
     *
     * @throws HikariKitTextException 使えない文字・不正な UTF-8 のとき
     */
    public static function toZengin(string $s, bool $ext = false): string
    {
        try {
            return self::convert(Utf8::decode($s), $ext, 0);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_ZENGIN_TO_ZENGIN, [$s, $ext]);
        }
    }

    /**
     * 全銀フォーマット用の半角カナにし、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す。
     * 戻り値は UTF-8 ではなくバイナリ文字列（1 文字 1 バイト）。
     *
     * @throws HikariKitTextException 使えない文字・不正な UTF-8 のとき
     */
    public static function toZenginBytes(string $s, bool $ext = false): string
    {
        try {
            $bytes = '';
            foreach (Utf8::decode(self::toZengin($s, $ext)) as $c) {
                $bytes .= chr($c < 0x80 ? $c : $c - 0xFF61 + 0xA1);
            }
            return $bytes;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_ZENGIN_TO_ZENGIN_BYTES, [$s, $ext]);
        }
    }

    /**
     * コードポイント配列を全銀カナにして UTF-8 で返す
     *
     * @param int[] $cps
     * @param int   $offset エラー位置に足す値（部分列を渡すとき）
     */
    private static function convert(array $cps, bool $ext, int $offset): string
    {
        $smallFull = self::cp('SMALL_FULL');
        $largeFull = self::cp('LARGE_FULL');
        $smallHalf = self::cp('SMALL_HALF');
        $largeHalf = self::cp('LARGE_HALF');
        $dashes = self::cp('DASHES');
        $out = [];
        foreach ($cps as $idx => $c) {
            if ($c >= 0xFF01 && $c <= 0xFF5E) {
                $c -= 0xFEE0;
            } elseif ($c === 0x3000) {
                $c = 0x20;
            }
            if ($c >= 0x61 && $c <= 0x7A) {
                $c -= 0x20;
            }
            $c = Kana::hiraToKata($c);
            if (in_array($c, $dashes, true)) {
                $out[] = 0x2D;
                continue;
            }
            if ($c === 0x30FB || $c === 0xFF65) {
                $out[] = 0x2E;
                continue;
            }
            if ($c === 0x5C || $c === 0xA5 || $c === 0xFFE5) {
                if (!$ext) {
                    throw self::invalid($offset + $idx, $c, TextErrorCodes::CHAR_NOT_ZENGIN);
                }
                $out[] = 0x5C;
                continue;
            }
            if ($c === 0x300C) {
                $c = 0xFF62;
            } elseif ($c === 0x300D) {
                $c = 0xFF63;
            }
            // 全角カナ: 大きい字にしてから半角へ
            if ($c === 0x30F8) {
                $seq = [0xFF72, 0xFF9E]; // ヸ → ｲﾞ
            } elseif ($c === 0x30F9) {
                $seq = [0xFF74, 0xFF9E]; // ヹ → ｴﾞ
            } else {
                $k = array_search($c, $smallFull, true);
                if ($k !== false) {
                    $c = $largeFull[$k];
                }
                $h = Kana::halfKana($c);
                $seq = $h !== null ? $h : [$c];
            }
            foreach ($seq as $x) {
                $k = array_search($x, $smallHalf, true);
                if ($k !== false) {
                    $x = $largeHalf[$k];
                }
                if (!self::allowed($x, $ext)) {
                    throw self::invalid($offset + $idx, $c, TextErrorCodes::CHAR_NOT_ZENGIN);
                }
                $out[] = $x;
            }
        }
        return Utf8::encodeAll($out);
    }

    private static function allowed(int $x, bool $ext): bool
    {
        if (($x >= 0x30 && $x <= 0x39) || ($x >= 0x41 && $x <= 0x5A)) {
            return true;
        }
        if ($x === 0x20 || $x === 0x28 || $x === 0x29 || $x === 0x2D || $x === 0x2E) {
            return true;
        }
        if ($x >= 0xFF66 && $x <= 0xFF9F && $x !== 0xFF70) {
            return true; // ｦ〜ﾝ ﾞ ﾟ（小さい字は先に大きくしてある。ｰ は - にしてある）
        }
        return $ext && ($x === 0x5C || $x === 0x2F || $x === 0xFF62 || $x === 0xFF63);
    }

    private static function invalid(int $index, int $c, string $errorCode): HikariKitTextException
    {
        return new HikariKitTextException(
            $index,
            '全銀フォーマットで使えない文字です: 位置 ' . $index . ' 「' . Utf8::encode($c) . '」',
            $errorCode
        );
    }

    // ---- 口座名義の略語 --------------------------------------------------

    /**
     * 略語表（種類, 正式名称, 略語）。C=法人 O=営業所 B=事業
     *
     * @return string[][]
     */
    private static function table(): array
    {
        return [
        ['C', '株式会社', 'カ'],
        ['C', '有限会社', 'ユ'],
        ['C', '合名会社', 'メ'],
        ['C', '合資会社', 'シ'],
        ['C', '合同会社', 'ド'],
        ['C', '医療法人', 'イ'],
        ['C', '医療法人社団', 'イ'],
        ['C', '医療法人財団', 'イ'],
        ['C', '社会医療法人', 'イ'],
        ['C', '財団法人', 'ザイ'],
        ['C', '一般財団法人', 'ザイ'],
        ['C', '公益財団法人', 'ザイ'],
        ['C', '社団法人', 'シヤ'],
        ['C', '一般社団法人', 'シヤ'],
        ['C', '公益社団法人', 'シヤ'],
        ['C', '宗教法人', 'シユウ'],
        ['C', '学校法人', 'ガク'],
        ['C', '社会福祉法人', 'フク'],
        ['C', '更生保護法人', 'ホゴ'],
        ['C', '相互会社', 'ソ'],
        ['C', '特定非営利活動法人', 'トクヒ'],
        ['C', '独立行政法人', 'ドク'],
        ['C', '地方独立行政法人', 'チドク'],
        ['C', '中期目標管理法人', 'モク'],
        ['C', '国立研究開発法人', 'ケン'],
        ['C', '行政執行法人', 'シツ'],
        ['C', '弁護士法人', 'ベン'],
        ['C', '有限責任中間法人', 'チユウ'],
        ['C', '無限責任中間法人', 'チユウ'],
        ['C', '行政書士法人', 'ギヨ'],
        ['C', '司法書士法人', 'シホウ'],
        ['C', '税理士法人', 'ゼイ'],
        ['C', '国立大学法人', 'ダイ'],
        ['C', '公立大学法人', 'ダイ'],
        ['C', '農事組合法人', 'ノウ'],
        ['C', '管理組合法人', 'カンリ'],
        ['C', '社会保険労務士法人', 'ロウム'],
        ['O', '営業所', 'エイ'],
        ['O', '出張所', 'シユツ'],
        ['B', '連合会', 'レン'],
        ['B', '共済組合', 'キヨウサイ'],
        ['B', '協同組合', 'キヨウクミ'],
        ['B', '生命保険', 'セイメイ'],
        ['B', '海上火災保険', 'カイジヨウ'],
        ['B', '火災海上保険', 'カサイ'],
        ['B', '健康保険組合', 'ケンポ'],
        ['B', '国民健康保険組合', 'コクホ'],
        ['B', '国民健康保険団体連合会', 'コクホレン'],
        ['B', '社会保険診療報酬支払基金', 'シヤホ'],
        ['B', '厚生年金基金', 'コウネン'],
        ['B', '従業員組合', 'ジユウクミ'],
        ['B', '労働組合', 'ロウクミ'],
        ['B', '生活協同組合', 'セイキヨウ'],
        ['B', '食糧販売協同組合', 'シヨクハンキヨウ'],
        ['B', '国家公務員共済組合連合会', 'コクキヨウレン'],
        ['B', '農業協同組合連合会', 'ノウキヨウレン'],
        ['B', '経済農業協同組合連合会', 'ケイザイレン'],
        ['B', '共済農業協同組合連合会', 'キヨウサイレン'],
        ['B', '漁業協同組合', 'ギヨキヨウ'],
        ['B', '漁業協同組合連合会', 'ギヨレン'],
        ['B', '公共職業安定所', 'シヨクアン'],
        ['B', '社会福祉協議会', 'シヤキヨウ'],
        ['B', '特別養護老人ホーム', 'トクヨウ'],
        ['B', '有限責任事業組合', 'ユウクミ'],
        ];
    }

    private static function init(): void
    {
        if (self::$abbreviations !== null) {
            return;
        }
        $categories = ['C' => Abbreviation::CORP, 'O' => Abbreviation::OFFICE, 'B' => Abbreviation::BUSINESS];
        $list = [];
        foreach (self::table() as $r) {
            $list[] = new Abbreviation($categories[$r[0]], $r[1], self::convert(Utf8::decode($r[2]), false, 0));
        }
        // 長さの降順。同じ長さは表の順のまま（usort は PHP 7 では安定でないので添字で比べる）
        $keyed = [];
        foreach ($list as $i => $a) {
            $keyed[] = [-count(Utf8::decode($a->getName())), $i, $a];
        }
        usort($keyed, function (array $x, array $y): int {
            return $x[0] <=> $y[0] ?: $x[1] <=> $y[1];
        });
        $sorted = [];
        foreach ($keyed as $k) {
            $sorted[] = $k[2];
        }
        self::$abbreviations = $list;
        self::$byLength = $sorted;
    }

    /**
     * 略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語）
     *
     * @return Abbreviation[]
     */
    public static function abbreviations(): array
    {
        self::init();
        return self::$abbreviations;
    }

    /** 正式名称（漢字）から略語を探す。無ければ null */
    public static function findAbbreviation(string $name): ?Abbreviation
    {
        foreach (self::abbreviations() as $a) {
            if ($a->getName() === $name) {
                return $a;
            }
        }
        return null;
    }

    private static function isSpace(int $c): bool
    {
        return $c === 0x20 || $c === 0x3000;
    }

    /**
     * 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
     *
     *     株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
     *     ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
     *
     * 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
     * 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら {@see HikariKitTextException}。
     * 漢字の名称（商事 など）が残っていても {@see HikariKitTextException}（名称部分はカナで渡す）。
     *
     * @throws HikariKitTextException 使えない文字・同じ種類の略語が重複・不正な UTF-8 のとき
     */
    public static function accountName(string $s, bool $ext = false): string
    {
        try {
            self::init();
            $cps = Utf8::decode($s);
            $start = 0;
            $end = count($cps);
            while ($start < $end && self::isSpace($cps[$start])) {
                $start++;
            }
            while ($end > $start && self::isSpace($cps[$end - 1])) {
                $end--;
            }
            $out = '';
            $used = [];
            $bufStart = $start;
            $afterAbbrev = false;
            $i = $start;
            // 略語の先頭の 1 文字（長い入力で、先頭が合わない位置を素早く飛ばす）
            $firstCps = [];
            foreach (self::$byLength as $a) {
                $w0 = Utf8::decode($a->getName());
                $firstCps[$w0[0]] = true;
            }
            while ($i < $end) {
                $hit = null;
                $hitCps = null;
                if (!isset($firstCps[$cps[$i]])) {
                    $i++;
                    continue;
                }
                foreach (self::$byLength as $a) {
                    $w = Utf8::decode($a->getName());
                    if (self::matches($cps, $i, $end, $w)) {
                        $hit = $a;
                        $hitCps = $w;
                        break;
                    }
                }
                if ($hit === null) {
                    $i++;
                    continue;
                }
                if (isset($used[$hit->getCategory()])) {
                    throw new HikariKitTextException(
                        $i,
                        '同じ種類の略語が 2 回あります: 位置 ' . $i . ' 「' . $hit->getName() . '」'
                    , TextErrorCodes::DUPLICATE_ABBREVIATION);
                }
                $used[$hit->getCategory()] = true;
                $out .= self::textPart($cps, $bufStart, $i, $afterAbbrev, true, $ext);
                $len = count($hitCps);
                $head = $i === $start;
                $tail = $i + $len === $end;
                if ($hit->getCategory() === Abbreviation::BUSINESS) {
                    $out .= $hit->getKana();
                } elseif ($head) {
                    $out .= $hit->getKana() . ')';
                } elseif ($tail) {
                    $out .= '(' . $hit->getKana();
                } else {
                    $out .= '(' . $hit->getKana() . ')';
                }
                $i += $len;
                $bufStart = $i;
                $afterAbbrev = true;
            }
            $out .= self::textPart($cps, $bufStart, $end, $afterAbbrev, false, $ext);
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_ZENGIN_ACCOUNT_NAME, [$s, $ext]);
        }
    }

    /**
     * @param int[] $cps
     * @param int[] $word
     */
    private static function matches(array $cps, int $at, int $end, array $word): bool
    {
        $n = count($word);
        if ($at + $n > $end) {
            return false;
        }
        for ($k = 0; $k < $n; $k++) {
            if ($cps[$at + $k] !== $word[$k]) {
                return false;
            }
        }
        return true;
    }

    /**
     * cps[from, to) を全銀カナにして返す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす
     *
     * @param int[] $cps
     */
    private static function textPart(array $cps, int $from, int $to, bool $afterAbbrev, bool $beforeAbbrev, bool $ext): string
    {
        if ($afterAbbrev) {
            while ($from < $to && self::isSpace($cps[$from])) {
                $from++;
            }
        }
        if ($beforeAbbrev) {
            while ($to > $from && self::isSpace($cps[$to - 1])) {
                $to--;
            }
        }
        return self::convert(array_slice($cps, $from, $to - $from), $ext, $from);
    }
}
