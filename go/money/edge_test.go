package money

import "testing"

func TestMoneyEdges(t *testing.T) {
	if _, err := Round(1, 2, Rounding(99)); err == nil {
		t.Error("端数処理の指定")
	}
	if Rounding(99).String() != "Rounding(99)" || HalfUp.Code() != 1 {
		t.Error("Rounding")
	}
	bad := int64(1) << 62
	if _, err := GrossOfNet(bad, 10, Down); err == nil {
		t.Error("GrossOfNet")
	}
	if _, err := NetOfGross(bad, 10, Down); err == nil {
		t.Error("NetOfGross")
	}
	if _, err := Invoice([]Line{{Amount: bad, Rate: 10}}, false, Down); err == nil {
		t.Error("Invoice 金額")
	}
	if _, err := Invoice([]Line{{Amount: 1, Rate: -1}}, false, Down); err == nil {
		t.Error("Invoice 税率")
	}
	if _, err := ReceiptAmount(0); err == nil {
		t.Error("ReceiptAmount")
	}
}
