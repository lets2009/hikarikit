package dates

import (
	"fmt"
	"time"
	"unicode"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

// Style は和暦の書式。
type Style int

const (
	// StyleKanji は 令和元年5月1日。
	StyleKanji Style = iota
	// StyleKanjiNum は 令和1年5月1日。
	StyleKanjiNum
	// StyleAlpha は R1.5.1。
	StyleAlpha
	// StyleAlphaPad は R01.05.01。
	StyleAlphaPad
)

// MinDate は扱う最初の日（1873-01-01 = 明治6年。グレゴリオ暦の採用）。
var MinDate = ymd(1873, 1, 1)

var shortKanji = [...]rune{'明', '大', '昭', '平', '令'}

func rangeErr(d time.Time) error {
	return newErr(KindRange, "1873-01-01 より前は扱えません", CodeWarekiOutOfRange)
}

// EraOf は日付の元号。1873-01-01 より前は RANGE。
func EraOf(date time.Time) (Era, error) {
	date = day(date)
	if date.Before(MinDate) {
		return 0, rangeErr(date)
	}
	for i := len(eras) - 1; i >= 0; i-- {
		if !date.Before(eras[i].start) {
			return Era(i), nil
		}
	}
	return 0, rangeErr(date) // 到達しない
}

// EraYear は和暦の年（元年は 1）。範囲外は RANGE。
func EraYear(date time.Time) (int, error) {
	e, err := EraOf(date)
	if err != nil {
		return 0, err
	}
	return day(date).Year() - e.Start().Year() + 1, nil
}

// ToDate は元号・和暦年・月・日から日付を作る。
// その元号の期間に無い日付（平成31年5月1日 など）は INVALID。
func ToDate(era Era, eraYear, month, dayOfMonth int) (time.Time, error) {
	if era < Meiji || era > Reiwa {
		return time.Time{}, newErr(KindInvalid, "元号が不正です", comcodes.CodeBadEnum)
	}
	if eraYear < 1 || eraYear > 9999-era.Start().Year()+1 {
		return time.Time{}, newErr(KindInvalid, "和暦の年が不正です", CodeBadEraYear)
	}
	y := era.Start().Year() + eraYear - 1
	if month < 1 || month > 12 || dayOfMonth < 1 || dayOfMonth > daysInMonth(y, month) {
		return time.Time{}, newErr(KindInvalid, "存在しない日付です", comcodes.CodeNoSuchDate)
	}
	d := ymd(y, month, dayOfMonth)
	if d.Before(MinDate) {
		return time.Time{}, rangeErr(d)
	}
	e, err := EraOf(d)
	if err != nil {
		return time.Time{}, err
	}
	if e != era {
		return time.Time{}, newErr(KindInvalid, era.Kanji()+"の期間外です", CodeOutsideEra)
	}
	return d, nil
}

// FormatStyle は和暦の文字列にする。1873-01-01 より前は RANGE。
func FormatStyle(date time.Time, style Style) (string, error) {
	r0, err := formatStyleRaw(date, style)
	if err != nil {
		err = comcodes.Look(err, lookWarekiFormat, date, style)
	}
	return r0, err
}

// formatStyleRaw は FormatStyle の本体（エラーの文に「見る引数」を付ける前）。
func formatStyleRaw(date time.Time, style Style) (string, error) {
	era, err := EraOf(date)
	if err != nil {
		return "", err
	}
	date = day(date)
	ey, _ := EraYear(date)
	m, d := int(date.Month()), date.Day()
	switch style {
	case StyleKanji:
		ys := fmt.Sprint(ey)
		if ey == 1 {
			ys = "元"
		}
		return fmt.Sprintf("%s%s年%d月%d日", era.Kanji(), ys, m, d), nil
	case StyleKanjiNum:
		return fmt.Sprintf("%s%d年%d月%d日", era.Kanji(), ey, m, d), nil
	case StyleAlpha:
		return fmt.Sprintf("%c%d.%d.%d", era.Letter(), ey, m, d), nil
	case StyleAlphaPad:
		return fmt.Sprintf("%c%02d.%02d.%02d", era.Letter(), ey, m, d), nil
	}
	return "", newErr(KindInvalid, "書式が不正です", comcodes.CodeBadEnum)
}

// Format は StyleKanji（令和元年5月1日）で文字列にする。
func Format(date time.Time) (string, error) { return FormatStyle(date, StyleKanji) }

// Parse は和暦の文字列を読む。
//
//	令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日
//	R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１（全角も可・空白は無視）
//
// 読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。
func Parse(text string) (time.Time, error) {
	r0, err := parseRaw(text)
	if err != nil {
		err = comcodes.Look(err, lookWarekiParse, text)
	}
	return r0, err
}

// parseRaw は Parse の本体（エラーの文に「見る引数」を付ける前）。
func parseRaw(text string) (time.Time, error) {
	s := normalize(text)
	if len(s) == 7 && s[0] >= '1' && s[0] <= '5' && allDigits(s) {
		// 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
		s = []rune{eras[s[0]-'1'].letter, s[1], s[2], '.', s[3], s[4], '.', s[5], s[6]}
	}
	pos := 0
	hasEra := false
	var era Era
	for i := range eras {
		k := []rune(eras[i].kanji)
		if hasPrefix(s, 0, k) {
			era, hasEra, pos = Era(i), true, len(k)
			break
		}
	}
	for i := 0; !hasEra && i < len(eras); i++ {
		if len(s) > 0 && s[0] == shortKanji[i] {
			era, hasEra, pos = Era(i), true, 1
		}
	}
	if !hasEra && len(s) > 0 && s[0] < 0x80 {
		c := unicode.ToUpper(s[0])
		for i := range eras {
			if c == eras[i].letter {
				era, hasEra, pos = Era(i), true, 1
				break
			}
		}
	}
	if !hasEra {
		return time.Time{}, parseError(text)
	}

	var ey int
	var err error
	if pos < len(s) && s[pos] == '元' {
		ey = 1
		pos++
	} else if ey, pos, err = readNumber(s, pos, text); err != nil {
		return time.Time{}, err
	}
	sep1, pos := readSeparator(s, pos, '年')
	if sep1 == 0 {
		return time.Time{}, parseError(text)
	}
	m, pos, err := readNumber(s, pos, text)
	if err != nil {
		return time.Time{}, err
	}
	sep2, pos := readSeparator(s, pos, '月')
	if sep2 == 0 || sep1 != sep2 {
		return time.Time{}, parseError(text)
	}
	d, pos, err := readNumber(s, pos, text)
	if err != nil {
		return time.Time{}, err
	}
	if sep1 == 1 && pos < len(s) && s[pos] == '日' {
		pos++
	}
	if pos != len(s) {
		return time.Time{}, parseError(text)
	}
	return ToDate(era, ey, m, d)
}

func hasPrefix(s []rune, at int, p []rune) bool {
	if at+len(p) > len(s) {
		return false
	}
	for i, r := range p {
		if s[at+i] != r {
			return false
		}
	}
	return true
}

func allDigits(s []rune) bool {
	for _, c := range s {
		if c < '0' || c > '9' {
			return false
		}
	}
	return true
}

// normalize は全角英数記号を半角にし、空白を除く。
func normalize(text string) []rune {
	out := make([]rune, 0, len(text))
	for _, c := range text {
		if c == ' ' || c == '\t' || c == '\r' || c == '\n' || c == '　' {
			continue
		}
		if c >= '！' && c <= '～' {
			c = c - 0xFF01 + 0x21
		}
		out = append(out, c)
	}
	return out
}

func readNumber(s []rune, p int, original string) (int, int, error) {
	v, n := 0, 0
	for p < len(s) && s[p] >= '0' && s[p] <= '9' {
		if n >= 4 {
			return 0, p, parseError(original)
		}
		v = v*10 + int(s[p]-'0')
		p++
		n++
	}
	if n == 0 {
		return 0, p, parseError(original)
	}
	return v, p, nil
}

// readSeparator は 1=漢字, 2=記号, 0=なし を返す。
func readSeparator(s []rune, p int, kanji rune) (int, int) {
	if p >= len(s) {
		return 0, p
	}
	switch c := s[p]; c {
	case kanji:
		return 1, p + 1
	case '.', '/', '-':
		return 2, p + 1
	}
	return 0, p
}

func parseError(text string) error {
	return newErr(KindParse, "和暦として読めません", CodeWarekiUnreadable)
}
