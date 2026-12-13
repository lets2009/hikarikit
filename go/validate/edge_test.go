package validate

import (
	"testing"

	"mileage-techno.com/hikarikit/bizcore/bz"
)

func TestNormNum(t *testing.T) {
	if normNum("000") != "0" || normNum("007") != "7" {
		t.Error("normNum")
	}
}

func TestBranchSummaryLongCodeAndEmptyRule(t *testing.T) {
	r, err := TableSummary([][]string{{"1", "1", "9999999999", "x", "y"}})
	if err != nil || len(r) != 1 || r[0][1] != "" || r[0][2] != "1" {
		t.Errorf("10 桁以上の番号は名前なし: %v %v", r, err)
	}
	if _, err := TableCheckRows([][]string{{"a"}}, [][]string{{}}, ""); err == nil {
		t.Error("空の規則の行は誤り")
	}
	if !runRuleSafe(func() bool { return true }) || runRuleSafe(func() bool { return false }) {
		t.Error("runRuleSafe: そのまま返す")
	}
	if runRuleSafe(func() bool { panic(bz.Invalid("x")) }) {
		t.Error("runRuleSafe: panic は不合格")
	}
}
