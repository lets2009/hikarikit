package bz

import (
	"errors"
	"math/big"
	"testing"
)

// 失敗する（panic する）ことを確かめる。
func mustPanic(t *testing.T, name string, f func()) {
	t.Helper()
	defer func() {
		if recover() == nil {
			t.Errorf("%s: panic しない", name)
		}
	}()
	f()
}

func TestCatchRethrowsNonError(t *testing.T) {
	mustPanic(t, "文字列の panic", func() {
		var err error
		defer Catch(&err)
		panic("x")
	})
	mustPanic(t, "実行時の誤り", func() {
		var err error
		defer Catch(&err)
		var a []int
		_ = a[1]
	})
	var err error
	func() {
		defer Catch(&err)
		panic(Invalid("みす"))
	}()
	if Kind(err) != "INVALID" || Kind(errors.New("x")) != "" || !IsKind(err, "INVALID") {
		t.Error("Kind")
	}
}

func TestIntegerHelpers(t *testing.T) {
	huge := new(big.Int).Lsh(big.NewInt(1), 70)
	mustPanic(t, "CheckBigLimit", func() { CheckBigLimit(huge, 5) })
	if CheckBigLimit(big.NewInt(3), 5) != 3 {
		t.Error("CheckBigLimit")
	}
	mustPanic(t, "CheckRoundMode4", func() { CheckRoundMode4(5) })
	if CheckRoundMode4(4) != 4 || B(3).Int64() != 3 {
		t.Error("CheckRoundMode4/B")
	}
	if _, ok := MulOK(1<<62, 4); ok {
		t.Error("MulOK 超え")
	}
	if _, ok := MulOK(-1, -1<<63); ok {
		t.Error("MulOK 最小値")
	}
	if _, ok := AddOK(1<<62, 1<<62); ok {
		t.Error("AddOK 超え")
	}
	if s, ok := AddOK(2, 3); !ok || s != 5 {
		t.Error("AddOK")
	}
}

func TestSpecDecimalBz(t *testing.T) {
	s := Spec{"x": "1.25"}
	if SpecDecimal(s, "x", 2, false, Required, 0) != 125 {
		t.Error("値")
	}
	if SpecDecimal(s, "y", 2, false, 7, 0) != 7 {
		t.Error("既定")
	}
	mustPanic(t, "必須", func() { SpecDecimal(s, "y", 2, false, Required, 0) })
	if SpecIntRE(Spec{"n": "3"}, "n", 0, 5, Required) != 3 {
		t.Error("SpecIntRE")
	}
	mustPanic(t, "NeedCount", func() { NeedCount(3, 2) })
	NeedCount(2, 2)
}

func TestScaledHelpers(t *testing.T) {
	if FmtDecBig(big.NewInt(150), 2) != "1.50" {
		t.Error("FmtDecBig")
	}
	if PRange(3, 1, 5) != 3 {
		t.Error("PRange")
	}
	mustPanic(t, "PRange", func() { PRange(9, 1, 5) })
	if DivRound64(7, 2, 0, 1) != 4 {
		t.Error("DivRound64")
	}
	mustPanic(t, "Rescale 大", func() { Rescale(1<<62, 0, 1) })
	mustPanic(t, "Rescale 上限", func() { Rescale(1_000_000_000_000_000, 0, 0) })
	mustPanic(t, "Pow10", func() { Pow10(19) })
	mustPanic(t, "SDec", func() { SDec(Spec{"x": "abc"}, "x") })
	mustPanic(t, "SDec 実行時", func() {
		defer func() {
			r := recover()
			panic(r)
		}()
		SDec(nil, "x")
	})
}

func TestTry(t *testing.T) {
	if err := Try(func() {}); err != nil {
		t.Errorf("nil のはず: %v", err)
	}
	if err := Try(func() { panic(Invalid("x")) }); !IsKind(err, "INVALID") {
		t.Errorf("INVALID のはず: %v", err)
	}
}

func TestParseDecAndSDec(t *testing.T) {
	if m, sc := SDec(Spec{"a": "-1.25"}, "a"); m != -125 || sc != 2 {
		t.Errorf("SDec: %d %d", m, sc)
	}
	for _, s := range []string{"x", "1234567890123456"} {
		err := Try(func() { SDec(Spec{"a": s}, "a") })
		if !IsKind(err, "INVALID") {
			t.Errorf("SDec(%q): %v", s, err)
		}
	}
	if !IsKind(Try(func() { ParseDec("x") }), "INVALID") || !IsKind(Try(func() { ParseDec("1234567890123456") }), "RANGE") {
		t.Error("ParseDec の誤り")
	}
}
