package datestext

import (
	"testing"
	"time"
)

func TestHugeEraYears(t *testing.T) {
	texts := []string{
		"令和99999999年1月1日", "令和99999999年2月29日", "令和99999999年13月1日", "平成99999999年1月1日", "平成99999999年2月30日",
		"令和九九九九九九九九九九年一月一日", "令和0年1月1日", "令和百億年1月1日", "令和99999999年1月", "平成99999999年1月", "令和0年1月",
		"R99999999.1.1", "H99999999.1.1", "R99999999.2.29", "19999999-1-1", "0-1-1", "10000-1-1", "20261301", "202601", "",
		"2026年12月x", "令和元年", "令和元年5月1日(x)", "令和元年5月1日（月）",
	}
	for _, s := range texts {
		ParseDate(s)
		ParseYearMonth(s)
	}
	bad := time.Date(10000, 1, 1, 0, 0, 0, 0, time.UTC)
	ok := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	if _, err := FormatDate(bad, "yyyy"); err == nil {
		t.Error("FormatDate")
	}
	if _, err := FormatRange(bad, ok, 0); err == nil {
		t.Error("FormatRange from")
	}
	if _, err := FormatRange(ok, bad, 0); err == nil {
		t.Error("FormatRange to")
	}
	for _, y := range []string{"令和99999999年01月", "平成99999999年01月", "0000-01"} {
		FormatYearMonth(y, 0)
	}
	if isAllDigits(nil) || !isAllDigits([]rune("12")) || isAllDigits([]rune("1a")) {
		t.Error("isAllDigits")
	}
}
