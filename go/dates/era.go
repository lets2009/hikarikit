package dates

import "time"

// Era は元号。
type Era int

const (
	// Meiji は明治（本ライブラリは 1873-01-01 = 明治6年1月1日 から扱う）。
	Meiji Era = iota
	// Taisho は大正。
	Taisho
	// Showa は昭和。
	Showa
	// Heisei は平成。
	Heisei
	// Reiwa は令和。
	Reiwa
)

var eras = [...]struct {
	kanji  string
	letter rune
	start  time.Time
}{
	{"明治", 'M', ymd(1868, 1, 25)},
	{"大正", 'T', ymd(1912, 7, 30)},
	{"昭和", 'S', ymd(1926, 12, 25)},
	{"平成", 'H', ymd(1989, 1, 8)},
	{"令和", 'R', ymd(2019, 5, 1)},
}

// Kanji は "令和" のような漢字の名前。
func (e Era) Kanji() string { return eras[e].kanji }

// Letter は 'R' のような英字。
func (e Era) Letter() rune { return eras[e].letter }

// Start は元号の始まりの日。
func (e Era) Start() time.Time { return eras[e].start }

// Code は C 版の元号番号（明治=1 … 令和=5）。
func (e Era) Code() int { return int(e) + 1 }
