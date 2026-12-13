package dates

import "time"

// day は t の年月日だけを取り出した UTC の 0 時（時刻・タイムゾーンを捨てる）。
func day(t time.Time) time.Time {
	y, m, d := t.Date()
	return time.Date(y, m, d, 0, 0, 0, 0, time.UTC)
}

// ymd は年月日だけの UTC の日付。
func ymd(y, m, d int) time.Time {
	return time.Date(y, time.Month(m), d, 0, 0, 0, 0, time.UTC)
}

// md は月日を 100 * 月 + 日 で表した数。
func md(t time.Time) int { return int(t.Month())*100 + t.Day() }

// plusDays は n 日後（年月日のみ）。
func plusDays(t time.Time, n int) time.Time { return t.AddDate(0, 0, n) }

// dayNumber は 1970-01-01 からの日数。
func dayNumber(t time.Time) int64 { return t.Unix() / 86400 }

func isLeapYear(y int) bool { return (y%4 == 0 && y%100 != 0) || y%400 == 0 }

func daysInMonth(y, m int) int {
	if m == 2 && isLeapYear(y) {
		return 29
	}
	return monthDays[m-1]
}

// monthDays は平年の各月の日数。
var monthDays = [12]int{31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}
