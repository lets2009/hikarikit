package allocate

import "testing"

func TestDiscountSharesInvalid(t *testing.T) {
	if _, err := SplitDiscountShares([]int64{10, -1}, 1, 0); err == nil {
		t.Error("負の明細")
	}
	if _, err := SplitDiscountShares(nil, 0, 0); err == nil {
		t.Error("空")
	}
	if _, err := SplitDiscountShares([]int64{10}, 11, 0); err == nil {
		t.Error("値引きが合計より多い")
	}
}

// SplitDiscountShares の正常系（tsuhan が使う内部 API。ここでは性質で確かめる: 合計は値引きに一致・各行は 0 以上で行の金額以下）。
func TestDiscountSharesValid(t *testing.T) {
	amounts := []int64{10, 20, 30}
	for mode := 0; mode <= 3; mode++ {
		got, err := SplitDiscountShares(amounts, 7, mode)
		if err != nil {
			t.Fatalf("mode %d: %v", mode, err)
		}
		var sum int64
		for i, v := range got {
			if v < 0 || v > amounts[i] {
				t.Errorf("mode %d: 行 %d の値引き %d が範囲の外", mode, i, v)
			}
			sum += v
		}
		if sum != 7 {
			t.Errorf("mode %d: 合計 %d（7 のはず）", mode, sum)
		}
	}
	for _, c := range []struct {
		amounts  []int64
		discount int64
	}{{[]int64{10, 20}, 0}, {[]int64{0, 0}, 0}} {
		got, err := SplitDiscountShares(c.amounts, c.discount, 0)
		if err != nil {
			t.Fatal(err)
		}
		for _, v := range got {
			if v != 0 {
				t.Errorf("値引き 0 または合計 0 なら全部 0: %v", got)
			}
		}
	}
	if _, err := SplitDiscountShares([]int64{10}, -1, 0); err == nil {
		t.Error("負の値引き")
	}
}
