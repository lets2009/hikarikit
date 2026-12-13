//go:build hikarikitrunner

package main

import (
	text "mileage-techno.com/hikarikit/dates_text"
)

// 日付の読み書きモジュール（dates_text）の関数。
func init() {
	add("dates.text.parse_date", "string", "date", func(a args) (any, error) { return text.ParseDate(a.s(0)) })
	add("dates.text.format_date", "date string", "string", func(a args) (any, error) {
		return text.FormatDate(a.d(0), a.s(1))
	})
	add("dates.text.format_range", "date date enum", "string", func(a args) (any, error) {
		return text.FormatRange(a.d(0), a.d(1), a.i(2))
	})
	add("dates.text.parse_year_month", "string", "string", func(a args) (any, error) { return text.ParseYearMonth(a.s(0)) })
	add("dates.text.format_year_month", "string enum", "string", func(a args) (any, error) {
		return text.FormatYearMonth(a.s(0), a.i(1))
	})
}
