package text

import (
	"encoding/base64"
	"strings"
)

var cp932Bits = func() []byte {
	b, err := base64.StdEncoding.DecodeString(cp932BitsBase64)
	if err != nil {
		panic("CP932 の表が壊れています: " + err.Error())
	}
	return b
}()

// 化けやすい 7 文字と、その置き換え先。
const (
	cp932Unsafe = "〜−‖¢£¬—"
	cp932Safe   = "～－∥￠￡￢―"
)

// IsCp932Char はそのコードポイントを CP932 で表せるか。
//
// 「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
// 〜（波ダッシュ U+301C）や −（マイナス U+2212）は Shift_JIS に変換できるように見えて、
// Windows で読み戻すと ～ や － に化ける。これらも「表せない」として扱う。
func IsCp932Char(codePoint rune) bool {
	if codePoint < 0 || codePoint > 0xFFFF {
		return false
	}
	return cp932Bits[codePoint>>3]&(1<<(uint(codePoint)&7)) != 0
}

// IsCp932 は全部 CP932 で表せるなら true。
func IsCp932(s string) bool { return FindNonCp932(s) < 0 }

// FindNonCp932 は CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1。
func FindNonCp932(s string) int {
	idx := 0
	for _, c := range s {
		if !IsCp932Char(c) {
			return idx
		}
		idx++
	}
	return -1
}

// ToCp932Safe は化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える。
func ToCp932Safe(s string) string {
	safe := []rune(cp932Safe)
	return strings.Map(func(c rune) rune {
		k := 0
		for _, u := range cp932Unsafe {
			if u == c {
				return safe[k]
			}
			k++
		}
		return c
	}, s)
}
