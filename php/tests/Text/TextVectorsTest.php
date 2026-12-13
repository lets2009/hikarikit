<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Text\Tests;

use MileageTechno\HikariKit\Text\Abbreviation;
use MileageTechno\HikariKit\Text\Cp932;
use MileageTechno\HikariKit\Text\Kana;
use MileageTechno\HikariKit\Text\HikariKitTextException;
use MileageTechno\HikariKit\Text\Zengin;
use PHPUnit\Framework\TestCase;

/** 全言語共通の正解表（tests/vectors/text_*.tsv）で照合する */
class TextVectorsTest extends TestCase
{
    /** 成功なら結果、HikariKitTextException なら "!INVALID@位置" */
    private static function outcome(callable $f): string
    {
        try {
            return $f();
        } catch (HikariKitTextException $e) {
            return '!INVALID@' . $e->getIndex();
        }
    }

    /** @param string[] $ng */
    private static function check(array &$ng, string $expect, string $got, string $label): void
    {
        if ($expect !== $got) {
            $ng[] = $label . "\n  期待=[" . $expect . "]\n  結果=[" . $got . ']';
        }
    }

    /** @param string[] $ng */
    private function assertNone(array $ng, int $rows): void
    {
        $this->assertGreaterThan(0, $rows, '正解表の行がありません');
        $this->assertSame([], $ng, implode("\n", $ng));
    }

    public function test全角から半角(): void
    {
        $ng = [];
        $rows = TextVectors::read('text_hankaku.tsv');
        foreach ($rows as $r) {
            self::check($ng, $r[2], Kana::toHankaku($r[0], (int) $r[1]), "hankaku [{$r[0]}] flags={$r[1]}");
        }
        $this->assertNone($ng, count($rows));
    }

    public function test半角から全角(): void
    {
        $ng = [];
        $rows = TextVectors::read('text_zenkaku.tsv');
        foreach ($rows as $r) {
            self::check($ng, $r[2], Kana::toZenkaku($r[0], (int) $r[1]), "zenkaku [{$r[0]}] flags={$r[1]}");
        }
        $this->assertNone($ng, count($rows));
    }

    public function testひらがなとカタカナ(): void
    {
        $ng = [];
        $rows = TextVectors::read('text_kana.tsv');
        foreach ($rows as $r) {
            self::check($ng, $r[1], Kana::hiraganaToKatakana($r[0]), "hira→kata [{$r[0]}]");
            self::check($ng, $r[2], Kana::katakanaToHiragana($r[0]), "kata→hira [{$r[0]}]");
        }
        $this->assertNone($ng, count($rows));
    }

    public function test全銀カナ(): void
    {
        $ng = [];
        $rows = TextVectors::read('text_zengin.tsv');
        foreach ($rows as $r) {
            $ext = $r[1] === '1';
            self::check($ng, $r[2], self::outcome(function () use ($r, $ext) {
                return Zengin::toZengin($r[0], $ext);
            }), "zengin [{$r[0]}] ext={$r[1]}");
            self::check($ng, $r[3], self::outcome(function () use ($r, $ext) {
                return strtoupper(bin2hex(Zengin::toZenginBytes($r[0], $ext)));
            }), "zenginBytes [{$r[0]}]");
        }
        $this->assertNone($ng, count($rows));
    }

    public function test口座名義の略語(): void
    {
        $ng = [];
        $rows = TextVectors::read('text_zengin_name.tsv');
        foreach ($rows as $r) {
            $ext = $r[1] === '1';
            self::check($ng, $r[2], self::outcome(function () use ($r, $ext) {
                return Zengin::accountName($r[0], $ext);
            }), "accountName [{$r[0]}] ext={$r[1]}");
        }
        $this->assertNone($ng, count($rows));
    }

    public function testCP932(): void
    {
        $ng = [];
        $rows = TextVectors::read('text_cp932.tsv');
        foreach ($rows as $r) {
            self::check($ng, $r[1], (string) Cp932::findNonCp932($r[0]), "find [{$r[0]}]");
            self::check($ng, $r[2], Cp932::toCp932Safe($r[0]), "safe [{$r[0]}]");
            self::check($ng, $r[3], (string) Cp932::findNonCp932(Cp932::toCp932Safe($r[0])), "safe→find [{$r[0]}]");
            self::check($ng, $r[1] === '-1' ? 'true' : 'false', Cp932::isCp932($r[0]) ? 'true' : 'false', "is [{$r[0]}]");
        }
        $this->assertNone($ng, count($rows));
    }

    public function testその他(): void
    {
        // タブは TSV に書けないのでここで
        $this->assertSame(5, $this->indexOf(function () {
            Zengin::toZengin("ﾔﾏﾀﾞ \tﾀﾛｳ", false);
        }));
        // 4 バイト文字を壊さない・位置はコードポイントで数える
        $this->assertSame('𠮷ABC', Kana::toHankaku('𠮷ＡＢＣ', Kana::ALL));
        $this->assertSame('𠮷ＡＢＣ', Kana::toZenkaku('𠮷ABC', Kana::ALL));
        $this->assertSame('𠮷あ', Kana::katakanaToHiragana('𠮷ア'));
        $this->assertSame(2, $this->indexOf(function () {
            Zengin::toZengin('ヤマ𠮷', false);
        }));
        $this->assertSame(2, Cp932::findNonCp932('あい𠮷う'));
        // 略語表
        $this->assertSame('ｶ', Zengin::findAbbreviation('株式会社')->getKana());
        $this->assertSame(Abbreviation::BUSINESS, Zengin::findAbbreviation('生命保険')->getCategory());
        $this->assertNull(Zengin::findAbbreviation('株式'));
        $this->assertCount(64, Zengin::abbreviations());
        // 全銀の結果は必ず JIS X 0201 の 1 バイト文字（SJIS-win で読み戻すと全銀カナそのもの）
        $b = Zengin::toZenginBytes('ヤマダ￥タロウ', true);
        $this->assertSame(Zengin::toZengin('ヤマダ￥タロウ', true), $this->fromSjis($b));
        $this->assertSame('', Kana::toZenkaku('', Kana::ALL));
    }

    public function test不正なUTF8(): void
    {
        $bad = "ＡＢ\xFF" . 'Ｃ'; // 3 文字目が不正
        foreach ([
            function () use ($bad) {
                Kana::toHankaku($bad);
            },
            function () use ($bad) {
                Kana::toZenkaku($bad);
            },
            function () use ($bad) {
                Kana::hiraganaToKatakana($bad);
            },
            function () use ($bad) {
                Zengin::toZengin($bad);
            },
            function () use ($bad) {
                Zengin::accountName($bad);
            },
        ] as $f) {
            $this->assertSame(2, $this->indexOf($f));
        }
        // 過長表現・サロゲート・範囲外・途中で切れた並びも不正
        foreach (["\xC0\x80", "\xED\xA0\x80", "\xF4\x90\x80\x80", "\xE3\x81", "\x80"] as $s) {
            $this->assertSame(0, $this->indexOf(function () use ($s) {
                Kana::toHankaku($s);
            }), bin2hex($s));
        }
        // CP932 は例外を投げない
        $this->assertSame(2, Cp932::findNonCp932("あい\xFF"));
        $this->assertSame(0, Cp932::findNonCp932("\xFFあ"));
        $this->assertSame(1, Cp932::findNonCp932("あ〜\xFF")); // 不正より前の「表せない文字」が先
        $this->assertFalse(Cp932::isCp932("あ\xFF"));
        $this->assertSame("あ\xFF～", Cp932::toCp932Safe("あ\xFF〜"));
    }

    private function indexOf(callable $f): int
    {
        try {
            $f();
        } catch (HikariKitTextException $e) {
            return $e->getIndex();
        }
        $this->fail('HikariKitTextException が投げられませんでした');
    }

    /** SJIS-win のバイト列を UTF-8 に戻す（mbstring か iconv が無ければ skip） */
    private function fromSjis(string $b): string
    {
        if (function_exists('mb_convert_encoding')) {
            return mb_convert_encoding($b, 'UTF-8', 'SJIS-win');
        }
        if (function_exists('iconv')) {
            $r = @iconv('CP932', 'UTF-8', $b);
            if ($r !== false) {
                return $r;
            }
        }
        $this->markTestSkipped('mbstring も iconv も使えません');
    }

    /**
     * 「変換して読み戻して同じ」になる BMP の文字の一覧（拡張で求める）。
     *
     * @return bool[]|null コードポイント => 同じに戻るか。拡張が無ければ null
     */
    private static function roundTripTable(string $kind): ?array
    {
        $t = [];
        for ($c = 0; $c <= 0xFFFF; $c++) {
            if ($c >= 0xD800 && $c <= 0xDFFF) {
                continue;
            }
            $s = html_entity_decode('&#' . $c . ';', ENT_QUOTES, 'UTF-8');
            if ($kind === 'mb') {
                $b = mb_convert_encoding($s, 'SJIS-win', 'UTF-8');
                $t[$c] = mb_convert_encoding($b, 'UTF-8', 'SJIS-win') === $s;
            } else {
                $b = @iconv('UTF-8', 'CP932', $s);
                $t[$c] = $b !== false && @iconv('CP932', 'UTF-8', $b) === $s;
            }
        }
        return $t;
    }

    /** @return string[][] */
    public function 変換拡張Provider(): array
    {
        return [
            'mbstring SJIS-win' => ['mb'],
            'iconv CP932' => ['iconv'],
        ];
    }

    /** @dataProvider 変換拡張Provider */
    public function testCP932の表は拡張の変換と一致する(string $kind): void
    {
        if ($kind === 'mb' && !function_exists('mb_convert_encoding')) {
            $this->markTestSkipped('mbstring がありません');
        }
        if ($kind === 'iconv' && !function_exists('iconv')) {
            $this->markTestSkipped('iconv がありません');
        }
        $prev = null;
        if ($kind === 'mb') {
            $prev = mb_substitute_character();
            mb_substitute_character(0x3F); // 変換できない字は ? になる（? 自身以外は読み戻しで一致しない）
        }
        try {
            $table = self::roundTripTable($kind);
        } finally {
            if ($prev !== null) {
                mb_substitute_character($prev);
            }
        }
        // 既知の差: C1 制御文字 U+0080〜U+009F。拡張（libiconv・mbstring）は 0x80〜0x9F の 1 バイトに素通しするが、
        // Shift_JIS では 0x81〜0x9F が 2 バイト文字の先頭なので、表（と Java の MS932）は「表せない」とする。
        // 差がこの 32 文字だけであること（これ以外に差が無いこと）を確かめる。
        $ng = [];
        $c1 = 0;
        foreach ($table as $c => $round) {
            if ($round !== Cp932::isCp932Char($c)) {
                if ($c >= 0x80 && $c <= 0x9F && $round && !Cp932::isCp932Char($c)) {
                    $c1++;
                    continue;
                }
                $ng[] = sprintf('U+%04X 表=%s %s=%s', $c, Cp932::isCp932Char($c) ? '○' : '×', $kind, $round ? '○' : '×');
            }
        }
        $this->assertSame(32, $c1, 'C1 制御文字の既知の差が 32 文字であること');
        foreach ([0xD800, 0xDBFF, 0xDC00, 0xDFFF] as $c) {
            $this->assertFalse(Cp932::isCp932Char($c));
        }
        $this->assertSame([], $ng, count($ng) . " 件の差\n" . implode("\n", array_slice($ng, 0, 60)));
    }
}
