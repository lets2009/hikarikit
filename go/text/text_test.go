package text

import (
	"errors"
	"fmt"
	"strconv"
	"strings"
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

// run は成功なら結果、*Error なら "!INVALID@位置"。
func run(s string, err error) string {
	var e *Error
	if errors.As(err, &e) {
		return fmt.Sprintf("!INVALID@%d", e.Index)
	}
	return s
}

func hex(b []byte) string {
	var sb strings.Builder
	for _, x := range b {
		fmt.Fprintf(&sb, "%02X", x)
	}
	return sb.String()
}

type checker struct{ ng []string }

func (c *checker) check(expect, got, label string) {
	if expect != got {
		c.ng = append(c.ng, fmt.Sprintf("%s\n  期待=[%s]\n  結果=[%s]", label, expect, got))
	}
}

func (c *checker) report(t *testing.T) {
	t.Helper()
	if len(c.ng) > 0 {
		t.Errorf("%d 件の不一致\n%s", len(c.ng), strings.Join(c.ng, "\n"))
	}
}

func atoi(t *testing.T, s string) int {
	t.Helper()
	n, err := strconv.Atoi(s)
	if err != nil {
		t.Fatal(err)
	}
	return n
}

func TestHankaku(t *testing.T) {
	var c checker
	for _, r := range vectors.TSV(t, "text_hankaku.tsv") {
		c.check(r[2], ToHankaku(r[0], atoi(t, r[1])), "hankaku ["+r[0]+"] flags="+r[1])
	}
	c.report(t)
}

func TestZenkaku(t *testing.T) {
	var c checker
	for _, r := range vectors.TSV(t, "text_zenkaku.tsv") {
		c.check(r[2], ToZenkaku(r[0], atoi(t, r[1])), "zenkaku ["+r[0]+"] flags="+r[1])
	}
	c.report(t)
}

func TestHiraganaKatakana(t *testing.T) {
	var c checker
	for _, r := range vectors.TSV(t, "text_kana.tsv") {
		c.check(r[1], HiraganaToKatakana(r[0]), "hira→kata ["+r[0]+"]")
		c.check(r[2], KatakanaToHiragana(r[0]), "kata→hira ["+r[0]+"]")
	}
	c.report(t)
}

func TestZengin(t *testing.T) {
	var c checker
	for _, r := range vectors.TSV(t, "text_zengin.tsv") {
		ext := r[1] == "1"
		s, err := ToZengin(r[0], ext)
		c.check(r[2], run(s, err), "zengin ["+r[0]+"] ext="+r[1])
		b, err := ToZenginBytes(r[0], ext)
		c.check(r[3], run(hex(b), err), "zenginBytes ["+r[0]+"]")
	}
	c.report(t)
}

func TestAccountName(t *testing.T) {
	var c checker
	for _, r := range vectors.TSV(t, "text_zengin_name.tsv") {
		s, err := AccountName(r[0], r[1] == "1")
		c.check(r[2], run(s, err), "accountName ["+r[0]+"] ext="+r[1])
	}
	c.report(t)
}

func TestCp932(t *testing.T) {
	var c checker
	for _, r := range vectors.TSV(t, "text_cp932.tsv") {
		c.check(r[1], strconv.Itoa(FindNonCp932(r[0])), "find ["+r[0]+"]")
		c.check(r[2], ToCp932Safe(r[0]), "safe ["+r[0]+"]")
		c.check(r[3], strconv.Itoa(FindNonCp932(ToCp932Safe(r[0]))), "safe→find ["+r[0]+"]")
		c.check(strconv.FormatBool(r[1] == "-1"), strconv.FormatBool(IsCp932(r[0])), "is ["+r[0]+"]")
	}
	c.report(t)
}

func TestMisc(t *testing.T) {
	// タブは TSV に書けないのでここで
	_, err := ToZengin("ﾔﾏﾀﾞ \tﾀﾛｳ", false)
	var e *Error
	if !errors.As(err, &e) || e.Index != 5 {
		t.Error("タブの位置は 5", err)
	}
	// サロゲートペアを壊さない・位置はコードポイントで数える
	if got := ToHankaku("𠮷ＡＢＣ", All); got != "𠮷ABC" {
		t.Error(got)
	}
	if _, err := ToZengin("ヤマ𠮷", false); !errors.As(err, &e) || e.Index != 2 {
		t.Error("位置は 2", err)
	}
	if n := FindNonCp932("あい𠮷う"); n != 2 {
		t.Error(n)
	}
	// 略語表
	if a, ok := FindAbbreviation("株式会社"); !ok || a.Kana != "ｶ" {
		t.Error("株式会社")
	}
	if a, _ := FindAbbreviation("生命保険"); a.Category != Business {
		t.Error("生命保険")
	}
	if _, ok := FindAbbreviation("株式"); ok {
		t.Error("株式 は無い")
	}
	if n := len(Abbreviations()); n != 64 {
		t.Error(n)
	}
	// 全銀の結果は必ず 1 バイト文字
	b, err := ToZenginBytes("ヤマダ￥タロウ", true)
	if err != nil || len(b) != len([]rune("ﾔﾏﾀﾞ\\ﾀﾛｳ")) {
		t.Error(hex(b), err)
	}
	if ToZenkaku("", All) != "" {
		t.Error("空")
	}
	// 表は BMP の外と範囲外を表せないとする
	if IsCp932Char(-1) || IsCp932Char(0x10000) || IsCp932Char(0xD800) {
		t.Error("範囲外")
	}
}
