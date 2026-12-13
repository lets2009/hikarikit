package dates

import (
	"fmt"
	"strconv"
	"strings"
	"testing"
	"time"

	"mileage-techno.com/hikarikit/internal/vectors"
)

func date(t testing.TB, s string) time.Time {
	t.Helper()
	d, err := time.Parse("2006-01-02", s)
	if err != nil {
		t.Fatal(err)
	}
	return d
}

func iso(d time.Time) string { return d.Format("2006-01-02") }

func atoi(t testing.TB, s string) int {
	t.Helper()
	n, err := strconv.Atoi(s)
	if err != nil {
		t.Fatal(err)
	}
	return n
}

func calendar(t testing.TB, flags, extra string) *BusinessCalendar {
	t.Helper()
	var days []time.Time
	if extra != "" {
		for _, s := range strings.Split(extra, ";") {
			days = append(days, date(t, s))
		}
	}
	return NewBusinessCalendar(atoi(t, flags)).WithClosedDays(days)
}

// result は成功なら結果、失敗ならエラーの種類名にする。
func result(v string, err error) string {
	if err != nil {
		return KindOf(err).String()
	}
	return v
}

func report(t *testing.T, ng []string) {
	t.Helper()
	if len(ng) > 0 {
		t.Errorf("%d 件の不一致\n%s", len(ng), strings.Join(ng, "\n"))
	}
}

func TestWarekiFormat(t *testing.T) {
	var ng []string
	rows := vectors.CSV(t, "wareki.csv")
	for _, r := range rows {
		d := date(t, r[0])
		for st := StyleKanji; st <= StyleAlphaPad; st++ {
			s, err := FormatStyle(d, st)
			if got := result(s, err); got != r[1+int(st)] {
				ng = append(ng, fmt.Sprintf("%s %d 期待=%s 結果=%s", r[0], st, r[1+int(st)], got))
			}
		}
	}
	if len(rows) < 10 {
		t.Errorf("正解表が少なすぎる: %d", len(rows))
	}
	report(t, ng)
}

func TestWarekiParse(t *testing.T) {
	var ng []string
	for _, r := range vectors.CSV(t, "wareki_parse.csv") {
		d, err := Parse(r[0])
		var s string
		if err == nil {
			s = iso(d)
		}
		if got := result(s, err); got != r[1] {
			ng = append(ng, fmt.Sprintf("[%s] 期待=%s 結果=%s", r[0], r[1], got))
		}
	}
	report(t, ng)
}

func TestWarekiMisc(t *testing.T) {
	e, _ := EraOf(date(t, "2019-05-01"))
	if e != Reiwa {
		t.Error("元号")
	}
	if y, _ := EraYear(date(t, "2019-05-01")); y != 1 {
		t.Error("和暦年")
	}
	if d, err := ToDate(Showa, 64, 1, 7); err != nil || iso(d) != "1989-01-07" {
		t.Error("ToDate", d, err)
	}
	if _, err := ToDate(Showa, 64, 1, 8); KindOf(err) != KindInvalid {
		t.Error("期間外は INVALID", err)
	}
	if _, err := Parse(""); KindOf(err) != KindParse {
		t.Error("空は PARSE", err)
	}
	if s, _ := Format(date(t, "2026-12-08")); s != "令和8年12月8日" {
		t.Error(s)
	}
	if Reiwa.Code() != 5 || Meiji.Code() != 1 {
		t.Error("Code")
	}
	// 時刻・タイムゾーンに左右されない
	jst := time.FixedZone("JST", 9*3600)
	if s, _ := Format(time.Date(2019, 4, 30, 23, 59, 0, 0, jst)); s != "平成31年4月30日" {
		t.Error(s)
	}
}

func TestHolidaysAgainstCabinetOffice(t *testing.T) {
	expect := map[string]string{}
	maxYear := 0
	for _, r := range vectors.CSV(t, "holidays.csv") {
		expect[r[0]] = r[1]
		if y := date(t, r[0]).Year(); y > maxYear {
			maxYear = y
		}
	}
	var ng []string
	days := 0
	for d := ymd(HolidayMinYear, 1, 1); d.Year() <= maxYear; d = d.AddDate(0, 0, 1) {
		e, has := expect[iso(d)]
		g, err := HolidayName(d)
		if err != nil {
			t.Fatal(err)
		}
		if g != e {
			ng = append(ng, fmt.Sprintf("%s 期待=%s 結果=%s", iso(d), e, g))
		}
		if h, _ := IsHoliday(d); h != has {
			ng = append(ng, iso(d)+" IsHoliday")
		}
		days++
	}
	if len(ng) > 20 {
		ng = ng[:20]
	}
	report(t, ng)
	if days <= 26000 {
		t.Errorf("日数が少なすぎる: %d", days)
	}
}

func TestHolidaysRange(t *testing.T) {
	if _, err := HolidayName(date(t, "1954-12-31")); KindOf(err) != KindRange {
		t.Error("1954 は RANGE", err)
	}
	if _, err := IsHoliday(date(t, "2100-01-01")); KindOf(err) != KindRange {
		t.Error("2100 は RANGE", err)
	}
}

func TestHolidaysForecast(t *testing.T) {
	for y := 2028; y <= HolidayMaxYear; y++ {
		cnt := 0
		for d := ymd(y, 1, 1); d.Year() == y; d = d.AddDate(0, 0, 1) {
			if h, _ := IsHoliday(d); h {
				cnt++
			}
		}
		if cnt < 16 || cnt > 22 {
			t.Errorf("%d 年 %d", y, cnt)
		}
	}
	if n, _ := HolidayName(date(t, "2028-01-10")); n != "成人の日" {
		t.Error(n)
	}
	if n, _ := HolidayName(date(t, "2032-09-21")); n != "休日" {
		t.Error(n)
	}
}

func TestBusinessDayIs(t *testing.T) {
	var ng []string
	for _, r := range vectors.CSV(t, "bd_is.csv") {
		ok, err := calendar(t, r[1], r[2]).IsBusinessDay(date(t, r[0]))
		got := "0"
		if ok {
			got = "1"
		}
		got = result(got, err) // 範囲の外はエラーの種類名（RANGE など）
		if got != r[3] {
			ng = append(ng, fmt.Sprintf("is %s flags=%s 期待=%s 結果=%s", r[0], r[1], r[3], got))
		}
	}
	report(t, ng)
}

func TestBusinessDayAdd(t *testing.T) {
	var ng []string
	for _, r := range vectors.CSV(t, "bd_add.csv") {
		d, err := calendar(t, r[2], r[3]).AddBusinessDays(date(t, r[0]), atoi(t, r[1]))
		if got := result(iso(d), err); got != r[4] {
			ng = append(ng, fmt.Sprintf("add %s n=%s 期待=%s 結果=%s", r[0], r[1], r[4], got))
		}
	}
	report(t, ng)
}

func TestBusinessDayAdjust(t *testing.T) {
	var ng []string
	for _, r := range vectors.CSV(t, "bd_adjust.csv") {
		mode, err := AdjustOfCode(atoi(t, r[1]))
		if err != nil {
			t.Fatal(err)
		}
		d, err := calendar(t, r[2], r[3]).Adjust(date(t, r[0]), mode)
		if got := result(iso(d), err); got != r[4] {
			ng = append(ng, fmt.Sprintf("adjust %s mode=%s 期待=%s 結果=%s", r[0], r[1], r[4], got))
		}
	}
	report(t, ng)
}

func TestBusinessDayCount(t *testing.T) {
	var ng []string
	for _, r := range vectors.CSV(t, "bd_count.csv") {
		n, err := calendar(t, r[2], r[3]).CountBusinessDays(date(t, r[0]), date(t, r[1]))
		if got := result(strconv.Itoa(n), err); got != r[4] {
			ng = append(ng, fmt.Sprintf("count %s〜%s 期待=%s 結果=%s", r[0], r[1], r[4], got))
		}
	}
	report(t, ng)
}

func TestBusinessDayNth(t *testing.T) {
	var ng []string
	for _, r := range vectors.CSV(t, "bd_nth.csv") {
		d, err := calendar(t, r[3], r[4]).NthBusinessDayOfMonth(atoi(t, r[0]), atoi(t, r[1]), atoi(t, r[2]))
		if got := result(iso(d), err); got != r[5] {
			ng = append(ng, fmt.Sprintf("nth %s-%s n=%s flags=%s 期待=%s 結果=%s", r[0], r[1], r[2], r[3], r[5], got))
		}
	}
	report(t, ng)
}

func TestAgeVectors(t *testing.T) {
	var ng []string
	for _, r := range vectors.CSV(t, "age.csv") {
		n, err := Age(date(t, r[0]), date(t, r[1]))
		if got := result(strconv.Itoa(n), err); got != r[2] {
			ng = append(ng, fmt.Sprintf("age %s %s 期待=%s 結果=%s", r[0], r[1], r[2], got))
		}
	}
	report(t, ng)
}

func TestSchoolEntryVectors(t *testing.T) {
	var ng []string
	for _, r := range vectors.CSV(t, "school_entry.csv") {
		if got := strconv.Itoa(SchoolEntryYear(date(t, r[0]))); got != r[1] {
			ng = append(ng, fmt.Sprintf("entry %s 期待=%s 結果=%s", r[0], r[1], got))
		}
	}
	report(t, ng)
}

func TestPaymentDate(t *testing.T) {
	var ng []string
	for _, r := range vectors.CSV(t, "payment.csv") {
		mode, err := AdjustOfCode(atoi(t, r[4]))
		if err != nil {
			t.Fatal(err)
		}
		d, err := calendar(t, r[5], r[6]).PaymentDate(date(t, r[0]), atoi(t, r[1]), atoi(t, r[2]), atoi(t, r[3]), mode)
		if got := result(iso(d), err); got != r[7] {
			ng = append(ng, fmt.Sprintf("payment %s 期待=%s 結果=%s", strings.Join(r, ","), r[7], got))
		}
	}
	report(t, ng)
}
