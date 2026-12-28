package datescalc

import (
	"fmt"
	"sync"
	"time"

	"mileage-techno.com/hikarikit/dates"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

// 一覧の要素・営業日を探す日数の上限、祝日・和暦の範囲（年）、通日の範囲。
const (
	ListLimit     = 3700
	HolMin        = 1955
	HolMax        = 2099
	WarekiMinYear = 1873
	WarekiMaxYear = 2099
	MinOrd        = 1
	// MaxOrd は 9999-12-31 の通日。
	MaxOrd = 3652059
)

var cum = [12]int{0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334}

// Error は日付モジュールと同じエラー型。
type Error = dates.Error

// RangeErr は範囲外（RANGE）のエラー。
func RangeErr(msg string, code ...string) error { return dates.NewError(dates.KindRange, msg, code...) }

// InvalidErr は不正な値（INVALID）のエラー。
func InvalidErr(msg string, code ...string) error {
	return dates.NewError(dates.KindInvalid, msg, code...)
}

// ParseErr は読み取れない（PARSE）エラー。
func ParseErr(msg string, code ...string) error { return dates.NewError(dates.KindParse, msg, code...) }

// FloorDiv は切り下げる整数の割り算（b > 0）。
func FloorDiv(a, b int) int {
	q := a / b
	if a%b != 0 && a < 0 {
		q--
	}
	return q
}

// FloorMod は 0 以上 b 未満になる余り（b > 0）。
func FloorMod(a, b int) int { return a - FloorDiv(a, b)*b }

// truncDiv は 0 の方へ切り捨てる整数の割り算（Go の / と同じ）。
func truncDiv(a, b int) int { return a / b }

// IsLeap はうるう年か。
func IsLeap(y int) bool { return (y%4 == 0 && y%100 != 0) || y%400 == 0 }

// Dim はその月の日数。
func Dim(y, m int) int {
	if m == 2 && IsLeap(y) {
		return 29
	}
	return monthDays[m-1]
}

// monthDays は平年の各月の日数。
var monthDays = [12]int{31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}

// ToOrd は年月日 → 通日（0001-01-01 = 1）。
func ToOrd(y, m, d int) int {
	y1 := y - 1
	n := y1*365 + FloorDiv(y1, 4) - FloorDiv(y1, 100) + FloorDiv(y1, 400) + cum[m-1] + d
	if m > 2 && IsLeap(y) {
		n++
	}
	return n
}

// FromOrd は通日 → 年月日。
func FromOrd(n int) (int, int, int) {
	n0 := n - 1
	q400 := FloorDiv(n0, 146097)
	r := n0 - q400*146097
	q100 := r / 36524
	if q100 > 3 {
		q100 = 3
	}
	r -= q100 * 36524
	q4 := r / 1461
	r -= q4 * 1461
	q1 := r / 365
	if q1 > 3 {
		q1 = 3
	}
	r -= q1 * 365
	y := q400*400 + q100*100 + q4*4 + q1 + 1
	m := 1
	for r >= Dim(y, m) {
		r -= Dim(y, m)
		m++
	}
	return y, m, r + 1
}

// IsoWd は ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜。
func IsoWd(n int) int { return FloorMod(n-1, 7) + 1 }

// Chk は通日が範囲の中か確かめる（外なら RANGE）。
func Chk(n int) error {
	if n < MinOrd || n > MaxOrd {
		return RangeErr("日付が範囲外です", dates.CodeDateOutOfRange)
	}
	return nil
}

// OrdOf は time.Time（年月日だけ）→ 通日。
func OrdOf(t time.Time) int {
	y, m, d := t.Date()
	return ToOrd(y, int(m), d)
}

// DateOf は通日 → time.Time（UTC の 0 時。範囲外は RANGE）。
func DateOf(n int) (time.Time, error) {
	if err := Chk(n); err != nil {
		return time.Time{}, err
	}
	y, m, d := FromOrd(n)
	return time.Date(y, time.Month(m), d, 0, 0, 0, 0, time.UTC), nil
}

// FmtDate は通日 → YYYY-MM-DD。
func FmtDate(n int) string {
	y, m, d := FromOrd(n)
	return fmt.Sprintf("%04d-%02d-%02d", y, m, d)
}

// IsDig は 1 文字以上の半角数字だけか。
func IsDig(s string) bool {
	if s == "" {
		return false
	}
	for i := 0; i < len(s); i++ {
		if s[i] < '0' || s[i] > '9' {
			return false
		}
	}
	return true
}

// atoi は半角数字だけの文字列（IsDig 済み）を整数にする。
func atoi(s string) int {
	n := 0
	for i := 0; i < len(s); i++ {
		n = n*10 + int(s[i]-'0')
	}
	return n
}

// Atoi は半角数字だけの文字列（IsDig 済み）を整数にする。
func Atoi(s string) int { return atoi(s) }

// ParseISO は YYYY-MM-DD（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID。
func ParseISO(s string) (int, error) {
	if len(s) != 10 || s[4] != '-' || s[7] != '-' || !IsDig(s[:4]) || !IsDig(s[5:7]) || !IsDig(s[8:]) {
		return 0, InvalidErr("YYYY-MM-DD の形ではありません", CodeDateFormat)
	}
	y, m, d := atoi(s[:4]), atoi(s[5:7]), atoi(s[8:])
	if y < 1 || m < 1 || m > 12 || d < 1 || d > Dim(y, m) {
		return 0, InvalidErr("存在しない日付です", comcodes.CodeNoSuchDate)
	}
	return ToOrd(y, m, d), nil
}

// ParseYM は YYYY-MM → 年・月。形の誤り・月が 1〜12 以外は INVALID、0000 年は RANGE。
func ParseYM(s string) (int, int, error) {
	if len(s) != 7 || s[4] != '-' || !IsDig(s[:4]) || !IsDig(s[5:]) {
		return 0, 0, InvalidErr("YYYY-MM の形ではありません", CodeYearMonthFormat)
	}
	y, m := atoi(s[:4]), atoi(s[5:])
	if m < 1 || m > 12 {
		return 0, 0, InvalidErr("月は 1〜12 です", CodeBadMonth)
	}
	if y < 1 {
		return 0, 0, RangeErr("日付が範囲外です", dates.CodeDateOutOfRange)
	}
	return y, m, nil
}

// FmtYM は年・月 → YYYY-MM。
func FmtYM(y, m int) string { return fmt.Sprintf("%04d-%02d", y, m) }

// YmAdd は年月に k か月を足す（結果の年が 1〜9999 の外なら RANGE）。
func YmAdd(y, m, k int) (int, int, error) {
	t := y*12 + (m - 1) + k
	y2, m2 := FloorDiv(t, 12), FloorMod(t, 12)+1
	if y2 < 1 || y2 > 9999 {
		return 0, 0, RangeErr("日付が範囲外です", dates.CodeDateOutOfRange)
	}
	return y2, m2, nil
}

// NeedYear は年が 1〜9999 か確かめる（外なら RANGE）。
func NeedYear(y int) error {
	if y < 1 || y > 9999 {
		return RangeErr("年は 1〜9999 です", dates.CodeYearOutOfRange)
	}
	return nil
}

// NeedMonth は月が 1〜12 か確かめる（外なら INVALID）。
func NeedMonth(m int) error {
	if m < 1 || m > 12 {
		return InvalidErr("月は 1〜12 です", CodeBadMonth)
	}
	return nil
}

// 足し算であふれる恐れのある極端に大きな数を RANGE にする。32 ビットの int（Windows x86 の CLI など）でも
// あふれないよう、有効な日付の範囲（9999 年）から見て確実に外れる大きさだけを境にする。
const (
	guardDays   = 100_000_000 // 日数（範囲全体で約 365 万日）
	guardWeeks  = 10_000_000  // 週数
	guardMonths = 1_000_000   // 月数・年数（年は 12 倍する）
)

// bigGuard は引数が極端に大きいとき（手本は多倍長で計算して範囲の外になる）に範囲の外を返す。code は手本がその場合に出す番号。
func bigGuard(limit int, code string, ns ...int) error {
	for _, n := range ns {
		if n > limit || n < -limit {
			return RangeErr("日付が範囲外です", code)
		}
	}
	return nil
}

// 曜日の名前。
const (
	WdKanji = "月火水木金土日"
)

// WdEn3・WdEn は英語の曜日の名前（月曜から）。
var (
	WdEn3 = [7]string{"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"}
	WdEn  = [7]string{"Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"}
)

// WdKanjiAt は月曜を 0 とした曜日の漢字 1 文字。
func WdKanjiAt(i int) string { return []string{"月", "火", "水", "木", "金", "土", "日"}[i] }

// Era は元号の 1 行。
type Era struct {
	Name   string // 令和
	Abbr   string // R
	Short  string // 令
	Start  int    // 初日の通日
	End    int    // 末日の通日（HasEnd が false なら無効）
	HasEnd bool
}

// Eras は元号の表（明治〜令和）。
var Eras = []Era{
	{"明治", "M", "明", ToOrd(1868, 1, 25), ToOrd(1912, 7, 29), true},
	{"大正", "T", "大", ToOrd(1912, 7, 30), ToOrd(1926, 12, 24), true},
	{"昭和", "S", "昭", ToOrd(1926, 12, 25), ToOrd(1989, 1, 7), true},
	{"平成", "H", "平", ToOrd(1989, 1, 8), ToOrd(2019, 4, 30), true},
	{"令和", "R", "令", ToOrd(2019, 5, 1), 0, false},
}

// 和暦の範囲（通日）。
var (
	WarekiMinOrd = ToOrd(WarekiMinYear, 1, 1)
	WarekiMaxOrd = ToOrd(WarekiMaxYear, 12, 31)
)

// EraOfOrd は通日の元号の行の番号（Eras の添字。1873-01-01〜2099-12-31 の外は RANGE）。
func EraOfOrd(n int) (int, error) {
	if n < WarekiMinOrd || n > WarekiMaxOrd {
		return 0, RangeErr("和暦は 1873-01-01〜2099-12-31 だけです", dates.CodeWarekiOutOfRange)
	}
	for i := len(Eras) - 1; i >= 0; i-- {
		if n >= Eras[i].Start {
			return i, nil
		}
	}
	return 0, RangeErr("和暦は 1873-01-01〜2099-12-31 だけです", dates.CodeWarekiOutOfRange)
}

// EraParts は (元号の行の番号, 元号の年)。
func EraParts(n int) (int, int, error) {
	i, err := EraOfOrd(n)
	if err != nil {
		return 0, 0, err
	}
	y, _, _ := FromOrd(n)
	sy, _, _ := FromOrd(Eras[i].Start)
	return i, y - sy + 1, nil
}

var (
	holMu    sync.Mutex
	holCache = map[int]string{}
)

// HolidayName は祝日の名前。祝日でなければ ok=false。1955〜2099 年の外は RANGE。
func HolidayName(n int) (name string, ok bool, err error) {
	holMu.Lock()
	s, hit := holCache[n]
	holMu.Unlock()
	if !hit {
		y, m, d := FromOrd(n)
		if y < HolMin || y > HolMax {
			return "", false, RangeErr("祝日は 1955〜2099 年だけです", dates.CodeHolidayYearOutOfRange)
		}
		// 年は上で 1955〜2099 年に確かめ済みなので dates.HolidayName は誤りを返さない。
		s, _ = dates.HolidayName(time.Date(y, time.Month(m), d, 0, 0, 0, 0, time.UTC))
		holMu.Lock()
		if len(holCache) > 20000 {
			holCache = map[int]string{}
		}
		holCache[n] = s
		holMu.Unlock()
	}
	return s, s != "", nil
}

// KindName は err の種類の名前（"RANGE"・"INVALID"・"PARSE"）。日付モジュールのエラーでなければ空文字。
// 他のモジュールが dates を直接 import せずにエラーの種類を調べる口（*dates.Error だけ。カレンダーの定義の誤りは
// datescalendar.CalendarError で、場所を持つ）。
func KindName(err error) string {
	if k := dates.KindOf(err); k != 0 {
		return k.String()
	}
	return ""
}

// OrdChecked は time.Time（年月日だけ）→ 通日。年が 1〜9999 の外なら RANGE。
func OrdChecked(t time.Time) (int, error) { return ord(t) }
