package migrate

import (
	"math/big"
	"strings"
	"testing"

	"mileage-techno.com/hikarikit/bizcore/bz"
)

func TestBadDefsAndLimits(t *testing.T) {
	bad := [][][]string{
		{{"a", "1", "upper"}, {"b"}},                 // 列が足りない
		{{"a", "1", "nokind"}},                       // 種類が無い
		{{"a", "0", "upper"}},                        // 元の列 0 は const だけ
		{{"a", "1+2", "upper"}},                      // + は concat だけ
		{{"a", "01", "upper"}},                       // 先頭 0
		{{"a", "99999", "upper"}},                    // 桁が多い
		{{"a", "9999", "upper"}},                     // 列番号が大きい
		{{"a", "x", "upper"}},                        // 数字でない
		{{"a", "0", "const"}, {"b", "1+2", "const"}}, // const の元が 2 つ
	}
	for i, defs := range bad {
		if _, err := ConvertCheckDefs(defs, 5); err == nil {
			t.Errorf("定義 %d: 誤りにならない", i)
		}
	}
	if _, err := ConvertCheckDefs([][]string{{"a", "6", "upper"}}, 5); err == nil {
		t.Error("列が表より右")
	}
	if _, err := ConvertCheckDefs(nil, 5); err == nil {
		t.Error("空の定義")
	}
	if _, err := ConvertCheckDefs([][]string{{"a", "1", "upper"}}, -1); err == nil {
		t.Error("ncols 負")
	}
	if _, err := ConvertCheckDefs(make([][]string, MaxCols+1), 5); err == nil {
		t.Error("定義が多すぎ")
	}
	long := strings.Repeat("1+", MaxLen+1)
	if _, err := ConvertCheckDefs([][]string{{"a", long + "1", "concat"}}, 0); err == nil {
		t.Error("concat が長い")
	}

	badLimits := [][][]string{
		{{"1", "chars"}},               // 列が足りない
		{{"x", "chars", "3"}},          // 列が数字でない
		{{"1", "nokind", "3"}},         // 種類が無い
		{{"1", "chars", "3", "4"}},     // 引数の数
		{{"1", "chars", "x"}},          // 数字でない
		{{"1", "chars", "0"}},          // 範囲
		{{"1", "decimal", "5", "9"}},   // 小数が桁より多い
		{{"1", "int", "7", "0"}},       // ビット数
		{{"1", "int", "8", "2"}},       // 符号
		{{"1", "chars", "9999999999"}}, // 桁が多い
	}
	for i, lim := range badLimits {
		if _, err := ConvertFindOverflow([][]string{{"a"}}, lim, ""); err == nil {
			t.Errorf("limits %d: 誤りにならない", i)
		}
	}
	if _, err := ConvertFindOverflow([][]string{{"a"}}, make([][]string, MaxCols+1), ""); err == nil {
		t.Error("limits が多すぎ")
	}
}

func TestParseColsAndTable(t *testing.T) {
	for _, v := range []string{"1,1", "0", "x", "10001", "1001", "01", "1,2,3,4,5,6"} {
		if err := Try(func() { ParseCols(v, "cols", 5) }); err == nil {
			t.Errorf("%q: 誤りにならない", v)
		}
	}
	o := ParseOpts("c=1,2", []string{"c", "d"})
	if cols, ok := OptCols(o, "c", 5); !ok || len(cols) != 2 || Atoi("12") != 12 {
		t.Error("OptCols")
	}
	if _, ok := OptCols(o, "d", 5); ok {
		t.Error("OptCols 無し")
	}
	rows := DataRows([][]string{{"h"}, {"a"}}, true)
	if len(rows) != 1 || rows[0].N != 2 {
		t.Error("DataRows", rows)
	}
	a, b := Dec{big.NewInt(5), 0}, Dec{big.NewInt(50), 1}
	if DecCmp(a, b) != 0 || DecCmp(b, Dec{big.NewInt(4), 0}) <= 0 || DecCmp(Dec{big.NewInt(4), 0}, b) >= 0 {
		t.Error("DecCmp")
	}
	if err := Try(func() { SumScaled([]Dec{{big.NewInt(1), MaxScaleSum + 1}}, false) }); err == nil {
		t.Error("桁が多い")
	}
	huge := new(big.Int).Lsh(big.NewInt(1), 70)
	if err := Try(func() { SumScaled([]Dec{{huge, 0}}, true) }); err == nil {
		t.Error("合計が大きい")
	}
	if v, s := SumScaled([]Dec{a, b}, true); v.Int64() != 100 || s != 1 {
		t.Error("SumScaled", v, s)
	}
	if FoldKey(" Ａ ", 2|1|4) != "a" || FoldKey("Ａ", 0) != "Ａ" {
		t.Error("FoldKey")
	}
	// 種類の無い panic（実行時の誤りではない）は投げ直す
	func() {
		defer func() {
			if recover() != "他" {
				t.Error("投げ直し")
			}
		}()
		Try(func() { panic("他") })
	}()
	if err := At(bz.RangeErr("x"), "1:1"); ErrKind(err) != "RANGE" {
		t.Error("At RANGE")
	}
}
