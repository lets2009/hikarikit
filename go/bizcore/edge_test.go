package bizcore

import (
	"math"
	"math/big"
	"testing"
)

func TestKindStringAndRange(t *testing.T) {
	for k, s := range map[Kind]string{KindRange: "RANGE", KindInvalid: "INVALID", KindParse: "PARSE", KindProtocol: "PROTOCOL", 0: "UNKNOWN"} {
		if k.String() != s {
			t.Errorf("%d: %s", k, k.String())
		}
	}
	if code(Range()) != "!RANGE" {
		t.Error(code(Range()))
	}
	if c, ok := CodeOf(Range()); !ok || c == "" {
		t.Error("CodeOf")
	}
	if _, ok := CodeOf(nil); ok {
		t.Error("CodeOf(nil)")
	}
	if KindOf(nil) != 0 {
		t.Error("KindOf")
	}
}

func TestCheckHelpers(t *testing.T) {
	if _, err := CheckI64(math.MinInt64); err == nil {
		t.Error("CheckI64")
	}
	huge := new(big.Int).Lsh(big.NewInt(1), 70)
	if _, err := CheckBig(huge); err == nil {
		t.Error("CheckBig")
	}
	if _, err := CheckBigLimit(huge, 10); err == nil {
		t.Error("CheckBigLimit 大")
	}
	if _, err := CheckBigLimit(big.NewInt(11), 10); err == nil {
		t.Error("CheckBigLimit 上")
	}
	if _, err := CheckBigLimit(big.NewInt(-11), 10); err == nil {
		t.Error("CheckBigLimit 下")
	}
	if v, err := CheckBigLimit(big.NewInt(9), 10); err != nil || v != 9 {
		t.Error("CheckBigLimit 内")
	}
	if CheckRoundMode(4, false) == nil || CheckRoundMode(4, true) != nil || CheckRoundMode(-1, true) == nil {
		t.Error("CheckRoundMode")
	}
	if err := NeedCount(3, 2); KindOf(err) != KindRange {
		t.Error("NeedCount")
	}
	if NeedCount(2, 2) != nil {
		t.Error("NeedCount ok")
	}
}

func TestMulDivEdges(t *testing.T) {
	if _, err := MulDivLimit(1, 1, 0, 0, 10); KindOf(err) != KindInvalid {
		t.Error("c=0")
	}
	if _, err := MulDivLimit(1, 1, 1, 9, 10); KindOf(err) != KindInvalid {
		t.Error("mode")
	}
	if _, err := MulDivLimit(math.MaxInt64, math.MaxInt64, 1, 0, math.MaxInt64); KindOf(err) != KindRange {
		t.Error("商が大きい")
	}
	if _, err := MulDivLimit(100, 100, 1, 0, 50); KindOf(err) != KindRange {
		t.Error("limit")
	}
	if _, err := BigRoundDiv(big.NewInt(1), big.NewInt(0), 0); KindOf(err) != KindInvalid {
		t.Error("d=0")
	}
	if _, err := BigRoundDiv(big.NewInt(1), big.NewInt(1), 9); KindOf(err) != KindInvalid {
		t.Error("big mode")
	}
	if _, err := ISqrt(big.NewInt(-1)); KindOf(err) != KindInvalid {
		t.Error("isqrt")
	}
	if r, _ := ISqrt(big.NewInt(17)); r.Int64() != 4 {
		t.Error("isqrt 17")
	}
	q, m := BigFloorDivMod(big.NewInt(-7), big.NewInt(2))
	if q.Int64() != -4 || m.Int64() != 1 {
		t.Error("BigFloorDivMod")
	}
	if v, err := BigMulDiv(big.NewInt(7), big.NewInt(3), big.NewInt(2), 1); err != nil || v.Int64() != 11 {
		t.Error("BigMulDiv", v)
	}
	if v, err := Pow10(3); err != nil || v != 1000 {
		t.Error("Pow10")
	}
	if _, err := Pow10(19); KindOf(err) != KindRange {
		t.Error("Pow10 大")
	}
	if _, err := Pow10(-1); KindOf(err) != KindRange {
		t.Error("Pow10 負")
	}
}

func TestSpecDecimalAndDecimalEdges(t *testing.T) {
	d := int64(5)
	if v, err := SpecDecimal(Spec{}, "x", 2, false, &d, 0); err != nil || v != 5 {
		t.Error("既定値")
	}
	if _, err := SpecDecimal(Spec{}, "x", 2, false, nil, 0); KindOf(err) != KindInvalid {
		t.Error("必須")
	}
	if v, err := SpecDecimal(Spec{"x": "1.5"}, "x", 2, false, nil, 0); err != nil || v != 150 {
		t.Error("値", v)
	}
	if _, err := ParseDecimal("123456789012345678901", 2, false, nil, 0); KindOf(err) != KindInvalid {
		t.Error("int64 超え")
	}
	if _, err := ParseDecimal("1234567890", 0, false, nil, 3); KindOf(err) != KindInvalid {
		t.Error("桁")
	}
	if v, err := ParseDecimal("-1.5", 1, true, nil, 0); err != nil || v != -15 {
		t.Error("負")
	}
}

func TestSpecOrderAndAsError(t *testing.T) {
	if len(SpecOrder("")) != 0 {
		t.Error("空")
	}
	if got := SpecOrder("a=1;;b=2"); len(got) != 2 || got[0] != "a" || got[1] != "b" {
		t.Error("順", got)
	}
	if _, ok := AsError(nil); ok {
		t.Error("AsError")
	}
}
