package bizcore

import (
	"math"
	"math/big"
	"testing"
)

// 分岐の網羅のための単体テスト（値は定義どおりの手計算）。
func TestBranchDecimalParts(t *testing.T) {
	v, sc, err := ParseDecimalParts("-1.50", nil)
	if err != nil || v.Int64() != -150 || sc != 2 {
		t.Errorf("-1.50: %v %d %v", v, sc, err)
	}
	v, sc, err = ParseDecimalParts("12", nil)
	if err != nil || v.Int64() != 12 || sc != 0 {
		t.Errorf("12: %v %d %v", v, sc, err)
	}
	if _, _, err := ParseDecimalParts("1.x", nil); err == nil {
		t.Error("1.x は誤り")
	}
	if s := FormatDecimalBig(big.NewInt(-12), 0, false); s != "-12" {
		t.Errorf("scale 0: %s", s)
	}
	if s := FormatDecimalBig(big.NewInt(-1234), 2, false); s != "-12.34" {
		t.Errorf("scale 2: %s", s)
	}
}

func TestBranchNum(t *testing.T) {
	if _, err := CheckI64(math.MinInt64); err == nil {
		t.Error("MinInt64 は範囲の外")
	}
	if x, err := CheckI64(5); err != nil || x != 5 {
		t.Error("CheckI64(5)")
	}
	for _, c := range [][3]int64{{-7, 2, -4}, {-6, 2, -3}, {7, 2, 3}} {
		if FloorDiv(c[0], c[1]) != c[2] {
			t.Errorf("FloorDiv(%d,%d)", c[0], c[1])
		}
	}
	lo, hi := int64(0), int64(10)
	w := "x"
	if _, err := ParseASCIIInt("-1", &lo, &hi, &w, false); err == nil {
		t.Error("lo 未満")
	}
	if _, err := ParseASCIIInt("11", &lo, &hi, &w, true); KindOf(err) != KindRange {
		t.Errorf("hi 超過（RANGE）: %v", err)
	}
	if _, err := ParseASCIIInt("11", &lo, &hi, &w, false); KindOf(err) != KindInvalid {
		t.Errorf("hi 超過（INVALID）: %v", err)
	}
	if v, err := ParseASCIIInt("7", &lo, &hi, &w, false); err != nil || v != 7 {
		t.Error("範囲の中")
	}
	if v, err := ParseASCIIInt("-7", nil, nil, &w, false); err != nil || v != -7 {
		t.Error("範囲なし")
	}
}

func TestBranchSpec(t *testing.T) {
	if _, err := ParseSpec("a=1", []string{"a"}, []string{"a"}); err != nil {
		t.Errorf("必要な名前がある: %v", err)
	}
	if _, err := SpecInt(Spec{}, "x", IntOpt{}); err == nil {
		t.Error("名前が無く既定値も無い")
	}
	d := int64(3)
	if v, err := SpecInt(Spec{}, "x", IntOpt{Default: &d}); err != nil || v != 3 {
		t.Error("既定値")
	}
	if got := SpecOrder("=a;b=1;;c=2"); len(got) != 2 || got[0] != "b" || got[1] != "c" {
		t.Errorf("SpecOrder: %v", got)
	}
}

func TestBranchFullwidth(t *testing.T) {
	if s := FullwidthASCIIToHalf("abc"); s != "abc" {
		t.Error("半角のまま")
	}
	if s := FullwidthASCIIToHalf("ＡＢ１　あ"); s != "AB1 あ" {
		t.Errorf("全角: %q", s)
	}
	if s := FullwidthASCIIToHalf("あ　"); s != "あ " {
		t.Errorf("全角の空白だけ: %q", s)
	}
}

// 商がちょうど 2^64−1 で余りが切り上げになる入力（a×b ÷ 2^61。a×b = (2^64−1)×2^61 + 25967530398570756）は !RANGE（q++ であふれない）。
func TestBranchMulDivQuotientMax(t *testing.T) {
	if _, err := MulDiv(6521908912666391106, 6521908912666391106, 1<<61, 2); KindOf(err) != KindRange {
		t.Errorf("RANGE のはず: %v", err)
	}
}
