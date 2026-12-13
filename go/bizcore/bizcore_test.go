package bizcore

import (
	"math"
	"math/big"
	"strings"
	"testing"
)

func code(err error) string {
	if err == nil {
		return "OK"
	}
	if c, ok := CodeOf(err); ok {
		return c
	}
	return err.Error()
}

func TestRoundDiv(t *testing.T) {
	// (n, d) → 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型・4 五捨六入
	cases := []struct {
		n, d int64
		want [5]int64
	}{
		{5, 2, [5]int64{2, 3, 3, 2, 2}},
		{7, 2, [5]int64{3, 4, 4, 4, 3}},
		{-5, 2, [5]int64{-2, -3, -3, -2, -2}},
		{-7, 3, [5]int64{-2, -2, -3, -2, -2}},
		{6, 3, [5]int64{2, 2, 2, 2, 2}},
		{0, 7, [5]int64{0, 0, 0, 0, 0}},
	}
	for _, c := range cases {
		for m := 0; m < 5; m++ {
			got, err := RoundDiv(c.n, c.d, m)
			if err != nil || got != c.want[m] {
				t.Errorf("RoundDiv(%d,%d,%d)=%d,%v want %d", c.n, c.d, m, got, err, c.want[m])
			}
			bg, err := BigRoundDiv(big.NewInt(c.n), big.NewInt(c.d), m)
			if err != nil || bg.Int64() != c.want[m] {
				t.Errorf("BigRoundDiv(%d,%d,%d)=%v,%v want %d", c.n, c.d, m, bg, err, c.want[m])
			}
		}
	}
	if _, err := RoundDiv(1, 2, 5); code(err) != "!INVALID" {
		t.Error(code(err))
	}
	if _, err := RoundDiv(1, 0, 0); code(err) != "!INVALID" {
		t.Error(code(err))
	}
}

func TestMulDiv(t *testing.T) {
	big18 := int64(1e18)
	if v, err := MulDiv(big18, big18, big18, 0); err != nil || v != big18 {
		t.Errorf("%d %v", v, err)
	}
	if v, err := MulDiv(math.MaxInt64, 3, 3, 0); err != nil || v != math.MaxInt64 {
		t.Errorf("%d %v", v, err)
	}
	if _, err := MulDiv(1<<62, 4, 2, 0); code(err) != "!RANGE" {
		t.Error(code(err))
	}
	if v, err := MulDiv(-5, 3, 5, 1); err != nil || v != -3 {
		t.Errorf("%d %v", v, err)
	}
	if v, err := MulDiv(1000, 1, 3, 2); err != nil || v != 334 {
		t.Errorf("%d %v", v, err)
	}
	// 128 ビットの積と多倍長の答えが一致する
	for _, a := range []int64{1, -7, 123456789012345678, math.MaxInt64, -math.MaxInt64} {
		for _, b := range []int64{1, 3, 999999999999999999, -math.MaxInt64} {
			for _, c := range []int64{1, 2, 7, 1000000007, math.MaxInt64} {
				for m := 0; m < 5; m++ {
					got, err := MulDiv(a, b, c, m)
					want, _ := BigMulDiv(big.NewInt(a), big.NewInt(b), big.NewInt(c), m)
					wv, werr := CheckBig(want)
					if (err == nil) != (werr == nil) || (err == nil && got != wv) {
						t.Errorf("MulDiv(%d,%d,%d,%d)=%d,%v want %v,%v", a, b, c, m, got, err, want, werr)
					}
				}
			}
		}
	}
}

func TestParse(t *testing.T) {
	if v, err := ParseASCIIInt("-12", nil, nil, nil, false); err != nil || v != -12 {
		t.Error(v, err)
	}
	for _, bad := range []string{"+1", " 1", "１", "1_0", "", "-", strings.Repeat("1", 19)} {
		if _, err := ParseASCIIInt(bad, nil, nil, W("x"), false); code(err) != "!INVALID@x" {
			t.Errorf("%q %s", bad, code(err))
		}
	}
	if _, err := ParseASCIIInt("11", nil, I(10), W("x"), true); code(err) != "!RANGE" {
		t.Error(code(err))
	}
	if v, _ := ParseDecimal("1.5", 3, false, nil, 0); v != 1500 {
		t.Error(v)
	}
	if v, _ := ParseDecimal("-0.05", 3, true, nil, 0); v != -50 {
		t.Error(v)
	}
	for _, bad := range []string{".5", "5.", "1e3", "１.5", "-1"} {
		if _, err := ParseDecimal(bad, 3, false, nil, 0); code(err) != "!INVALID" {
			t.Errorf("%q %s", bad, code(err))
		}
	}
	if _, err := ParseDecimal("1.2345", 3, false, nil, 0); code(err) != "!INVALID" {
		t.Error(code(err))
	}
	for _, c := range []struct {
		v     int64
		sc    int
		trim  bool
		wantS string
	}{{-150, 2, false, "-1.50"}, {150, 2, true, "1.5"}, {200, 2, true, "2"}, {0, 2, false, "0.00"}} {
		if got := FormatDecimal(c.v, c.sc, c.trim); got != c.wantS {
			t.Errorf("%d %d: %s want %s", c.v, c.sc, got, c.wantS)
		}
	}
}

func TestSpecAndTable(t *testing.T) {
	s, err := ParseSpec("a=1;;b=;", []string{"a", "b"}, nil)
	if err != nil || s["a"] != "1" || s["b"] != "" || len(s) != 2 {
		t.Error(s, err)
	}
	for _, c := range []struct{ text, want string }{{"a", "!INVALID@spec"}, {"=1", "!INVALID@spec"}, {"c=1", "!INVALID@c"}, {"a=1;a=2", "!INVALID@a"}} {
		if _, err := ParseSpec(c.text, []string{"a"}, nil); code(err) != c.want {
			t.Errorf("%q %s", c.text, code(err))
		}
	}
	if _, err := ParseSpec("", []string{"a"}, []string{"a"}); code(err) != "!INVALID@a" {
		t.Error(code(err))
	}
	if _, err := SpecInt(Spec{"a": " 1"}, "a", IntOpt{}); code(err) != "!INVALID@a" {
		t.Error(code(err))
	}
	if v, _ := SpecInt(Spec{}, "a", IntOpt{Default: I(5)}); v != 5 {
		t.Error(v)
	}
	if err := NeedColumns([][]string{{"1", "2"}}, 2); err != nil {
		t.Error(err)
	}
	if err := NeedColumns([][]string{{"1"}}, 2); KindOf(err) != KindProtocol {
		t.Error(err)
	}
	if got := FullwidthASCIIToHalf("ＡＢ　１２"); got != "AB 12" {
		t.Error(got)
	}
}
