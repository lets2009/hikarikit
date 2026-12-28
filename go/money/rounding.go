package money

import (
	"strconv"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

// Rounding は端数処理の方法。数値（Code）は C 版・COBOL 版などと同じ。
type Rounding int

const (
	// Down は切り捨て（0 に近いほうへ。-1.5 → -1）。
	Down Rounding = iota
	// HalfUp は四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2）。
	HalfUp
	// Up は切り上げ（0 から遠いほうへ。-1.2 → -2）。
	Up
	// HalfEven は銀行型の丸め（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4）。
	HalfEven
)

// Code は端数処理の番号（0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型）。
func (r Rounding) Code() int { return int(r) }

// String は端数処理の名前を返す。
func (r Rounding) String() string {
	switch r {
	case Down:
		return "DOWN"
	case HalfUp:
		return "HALF_UP"
	case Up:
		return "UP"
	case HalfEven:
		return "HALF_EVEN"
	}
	return "Rounding(" + strconv.Itoa(int(r)) + ")"
}

// RoundingOfCode は番号から端数処理を返す。0〜3 以外は *Error。
func RoundingOfCode(code int) (Rounding, error) {
	if code < 0 || code > int(HalfEven) {
		return 0, invalid("端数処理の番号が不正です: "+strconv.Itoa(code), comcodes.CodeBadEnum)
	}
	return Rounding(code), nil
}
