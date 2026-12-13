<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Text;

/**
 * CP932（Windows の Shift_JIS）で表せない文字の検出。
 *
 * 「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
 * 〜（波ダッシュ U+301C）や −（マイナス U+2212）は Shift_JIS に変換できるように見えて、
 * Windows で読み戻すと ～ や － に化ける。これらも「表せない」として扱い、
 * {@see Cp932::toCp932Safe()} で化けない字に置き換えられる。
 *
 * 入力は UTF-8 の文字列。不正な UTF-8 の扱い（例外は投げない）:
 * - {@see Cp932::findNonCp932()} … 不正なバイト列も「表せない文字」とみなし、その位置を返す
 * - {@see Cp932::isCp932()} … false を返す
 * - {@see Cp932::toCp932Safe()} … 不正なバイトには触らず、そのまま残す
 */
final class Cp932
{
    /** 化けやすい 7 文字と、その置き換え先 */
    const UNSAFE = '〜−‖¢£¬—';
    const SAFE = '～－∥￠￡￢―';

    /** @var string|null 表のビット列（バイナリ） */
    private static $bits = null;

    private function __construct()
    {
    }

    /** そのコードポイントを CP932 で表せるか */
    public static function isCp932Char(int $codePoint): bool
    {
        if ($codePoint < 0 || $codePoint > 0xFFFF) {
            return false;
        }
        if (self::$bits === null) {
            self::$bits = base64_decode(Cp932Table::BITS_BASE64, true);
        }
        return (ord(self::$bits[$codePoint >> 3]) & (1 << ($codePoint & 7))) !== 0;
    }

    /** 全部 CP932 で表せるなら true（不正な UTF-8 なら false） */
    public static function isCp932(string $s): bool
    {
        return self::findNonCp932($s) < 0;
    }

    /**
     * CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1。
     * 不正な UTF-8 は、その箇所までに読めたコードポイント数を位置として返す。
     */
    public static function findNonCp932(string $s): int
    {
        try {
            $cps = Utf8::decode($s);
        } catch (HikariKitTextException $e) {
            // 不正なバイト列より前に表せない文字があれば、そちらが先
            $idx = $e->getIndex();
            $head = self::validPrefix($s, $idx);
            foreach (Utf8::decode($head) as $i => $c) {
                if (!self::isCp932Char($c)) {
                    return $i;
                }
            }
            return $idx;
        }
        foreach ($cps as $i => $c) {
            if (!self::isCp932Char($c)) {
                return $i;
            }
        }
        return -1;
    }

    /** 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える */
    public static function toCp932Safe(string $s): string
    {
        $from = Utf8::decode(self::UNSAFE);
        $to = Utf8::decode(self::SAFE);
        $map = [];
        foreach ($from as $k => $c) {
            $map[Utf8::encode($c)] = Utf8::encode($to[$k]);
        }
        return strtr($s, $map);
    }

    /** 先頭から $count 個のコードポイント分のバイト列（$s はその範囲まで正しい UTF-8 であること） */
    private static function validPrefix(string $s, int $count): string
    {
        $n = strlen($s);
        $i = 0;
        for ($seen = 0; $seen < $count && $i < $n; $seen++) {
            $b = ord($s[$i]);
            $i += $b < 0x80 ? 1 : ($b < 0xE0 ? 2 : ($b < 0xF0 ? 3 : 4));
        }
        return substr($s, 0, $i);
    }
}
