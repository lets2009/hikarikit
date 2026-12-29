package money

import (
	"math"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	kanjiDigits = "〇一二三四五六七八九"
	kanjiMax    = int64(10_000_000_000_000_000) // 1 京
)

var groupUnits = [4]string{"", "万", "億", "兆"}

// ToKanji は数を漢数字で書く（0 以上 1 京未満）。12345 → 一万二千三百四十五。
// 十・百・千の前の 一 は書かない。万・億・兆の前は書く。0 は「零」。
func ToKanji(n int64) (string, error) {
	r0, err := toKanjiRaw(n)
	if err != nil {
		err = comcodes.Look(err, lookKanjiNumbersToKanji, n)
	}
	return r0, err
}

// toKanjiRaw は ToKanji の本体（エラーの文に「見る引数」を付ける前）。
func toKanjiRaw(n int64) (string, error) { return build(n, false) }

// ToDaiji は数を大字（壱 弐 参 拾）で書く（0 以上 1 京未満）。12345 → 壱万弐千参百四拾五。
// 書き換えを防ぐため、十・百・千の前の 1 も書く。0 は「零」。
func ToDaiji(n int64) (string, error) {
	r0, err := toDaijiRaw(n)
	if err != nil {
		err = comcodes.Look(err, lookKanjiNumbersToDaiji, n)
	}
	return r0, err
}

// toDaijiRaw は ToDaiji の本体（エラーの文に「見る引数」を付ける前）。
func toDaijiRaw(n int64) (string, error) { return build(n, true) }

// ReceiptAmount は領収書の金額欄の書き方（1 以上 1 京未満）。金壱万弐千参百四拾五円也。
func ReceiptAmount(n int64) (string, error) {
	r0, err := receiptAmountRaw(n)
	if err != nil {
		err = comcodes.Look(err, lookKanjiNumbersReceiptAmount, n)
	}
	return r0, err
}

// receiptAmountRaw は ReceiptAmount の本体（エラーの文に「見る引数」を付ける前）。
func receiptAmountRaw(n int64) (string, error) {
	if n <= 0 || n >= kanjiMax {
		return "", invalid("金額が範囲外です（1 以上 1 京未満）", CodeReceiptAmountOutOfRange)
	}
	s, _ := build(n, true) // 上で 1 以上 1 京未満に確かめ済み
	return "金" + s + "円也", nil
}

// WithCommas は 3 桁区切り（-1234567 → -1,234,567）。
func WithCommas(n int64) (string, error) {
	r0, err := withCommasRaw(n)
	if err != nil {
		err = comcodes.Look(err, lookKanjiNumbersWithCommas, n)
	}
	return r0, err
}

// withCommasRaw は WithCommas の本体（エラーの文に「見る引数」を付ける前）。
func withCommasRaw(n int64) (string, error) {
	if n == math.MinInt64 {
		return "", invalid("範囲外です", comcodes.CodeInt64Min)
	}
	a := n
	if a < 0 {
		a = -a
	}
	s := strconv.FormatInt(a, 10)
	var sb strings.Builder
	first := len(s) % 3
	if first == 0 {
		first = 3
	}
	sb.WriteString(s[:first])
	for i := first; i < len(s); i += 3 {
		sb.WriteByte(',')
		sb.WriteString(s[i : i+3])
	}
	if n < 0 {
		return "-" + sb.String(), nil
	}
	return sb.String(), nil
}

func build(n int64, daiji bool) (string, error) {
	if n < 0 || n >= kanjiMax {
		return "", invalid("範囲外です（0 以上 1 京未満）", CodeKanjiOutOfRange)
	}
	if n == 0 {
		return "零", nil
	}
	pow := [4]int64{1, 10_000, 100_000_000, 1_000_000_000_000}
	vals := [4]int{1000, 100, 10, 1}
	units := [4]string{"千", "百", "十", ""}
	var sb strings.Builder
	for gi := 3; gi >= 0; gi-- {
		g := int(n / pow[gi] % 10000)
		if g == 0 {
			continue
		}
		for k := 0; k < 4; k++ {
			d := g / vals[k] % 10
			if d == 0 {
				continue
			}
			if !(d == 1 && k < 3 && !daiji) {
				sb.WriteString(digit(d, daiji))
			}
			if daiji && k == 2 {
				sb.WriteString("拾")
			} else {
				sb.WriteString(units[k])
			}
		}
		sb.WriteString(groupUnits[gi])
	}
	return sb.String(), nil
}

func digit(d int, daiji bool) string {
	if daiji {
		switch d {
		case 1:
			return "壱"
		case 2:
			return "弐"
		case 3:
			return "参"
		}
	}
	return string([]rune(kanjiDigits)[d])
}
