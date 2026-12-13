package hkencoding

import (
	"strings"
	"testing"
)

func TestCustomTableTooMany(t *testing.T) {
	if _, err := CustomCheckTable(strings.Repeat(";", maxTable+1)); err == nil {
		t.Error("項目が多すぎる")
	}
}

func TestCp932CharWidth(t *testing.T) {
	for _, c := range []struct {
		r  rune
		w  int
		ok bool
	}{{'a', 1, true}, {'ｱ', 1, true}, {'あ', 2, true}, {'😀', 0, false}, {0xFF9F, 1, true}} {
		if w, ok := Cp932CharWidth(c.r); w != c.w || ok != c.ok {
			t.Errorf("%q: %d %v", c.r, w, ok)
		}
	}
}
