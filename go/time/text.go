package hktime

import (
	"strings"

	"mileage-techno.com/hikarikit/bizcore"
)

// readText は人が書いた文字を読む前の整形: 全角英数を半角にして、前後の空白を取る（NFKC は使わない）。
func readText(text string) string {
	return strings.Trim(bizcore.FullwidthASCIIToHalf(text), " \t\r\n")
}

// digits は ASCII の 0〜9 だけか（空は偽）。
func digits(s string) bool { return bizcore.IsASCIIDigits(s) }

// atoi は digits な文字列を整数にする（長い文字列は呼ぶ側が先に制限する）。
func atoi(s string) int {
	n := 0
	for i := 0; i < len(s); i++ {
		n = n*10 + int(s[i]-'0')
	}
	return n
}
