package number

import (
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

// phoneRules は市外局番の先頭 → 市外局番の桁数（先頭の 0 を含む）。
var phoneRules = func() map[string]int {
	m := make(map[string]int)
	for _, r := range strings.Split(phoneAreaRules, ";") {
		eq := strings.IndexByte(r, '=')
		n, err := strconv.Atoi(r[eq+1:])
		if err != nil {
			panic("市外局番の表が壊れています: " + r)
		}
		m[r[:eq]] = n
	}
	return m
}()

// FormatPhone は電話番号をハイフン区切りにする。固定電話の区切り（市外局番の長さ）は、
// 総務省「電気通信番号指定状況」の固定電話（0AB～J 番号）のデータによる。
// 元データで市外局番が決まらない番号（まだ使われていない番号の範囲など）はエラーにする。
//
//   - 受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
//     （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）
//   - 固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）
//   - 携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678
//   - 0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567
//
// 上のどれにも当たらないものは *Error。
func FormatPhone(s string) (string, error) {
	r0, err := formatPhoneRaw(s)
	if err != nil {
		err = comcodes.Look(err, lookPhoneNumbersFormatPhone, s)
	}
	return r0, err
}

// formatPhoneRaw は FormatPhone の本体（エラーの文に「見る引数」を付ける前）。
func formatPhoneRaw(s string) (string, error) {
	d, ok := phoneDigits(s)
	if !ok || !strings.HasPrefix(d, "0") {
		return "", invalid(s, CodeCannotFormatPhone)
	}
	n := len(d)
	if n == 11 && strings.HasPrefix(d, "0800") {
		return d[:4] + "-" + d[4:7] + "-" + d[7:], nil
	}
	if n == 11 {
		switch p3 := d[:3]; p3 {
		case "070", "080", "090", "060", "050", "020":
			return p3 + "-" + d[3:7] + "-" + d[7:], nil
		}
	}
	if n == 10 {
		switch p4 := d[:4]; p4 {
		case "0120", "0570", "0990", "0180":
			return p4 + "-" + d[4:7] + "-" + d[7:], nil
		}
		if d[1] != '0' {
			for k := 6; k >= 2; k-- {
				if l, found := phoneRules[d[:k]]; found {
					return d[:l] + "-" + d[l:6] + "-" + d[6:], nil
				}
			}
		}
	}
	return "", invalid(s, CodeCannotFormatPhone)
}

// IsValidPhone は電話番号として整形できれば true。
func IsValidPhone(s string) bool {
	_, err := FormatPhone(s)
	return err == nil
}

// phoneDigits は数字だけにする（+81 は 0 に）。使えない文字があれば ok=false。
func phoneDigits(s string) (string, bool) {
	var sb strings.Builder
	for _, c := range s {
		if c >= '０' && c <= '９' {
			c -= 0xFEE0
		} else if c == '＋' {
			c = '+'
		}
		if (c >= '0' && c <= '9') || c == '+' {
			sb.WriteRune(c)
		} else if !strings.ContainsRune(" 　-‐−ー－―()（）.", c) {
			return "", false
		}
	}
	d := sb.String()
	if strings.HasPrefix(d, "+81") {
		d = "0" + d[3:]
	}
	if strings.Contains(d, "+") {
		return "", false
	}
	return d, true
}

// FormatPostalCode は郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
// 7 桁でなければ *Error（実在するかは確かめない）。
func FormatPostalCode(s string) (string, error) {
	r0, err := formatPostalCodeRaw(s)
	if err != nil {
		err = comcodes.Look(err, lookPhoneNumbersFormatPostalCode, s)
	}
	return r0, err
}

// formatPostalCodeRaw は FormatPostalCode の本体（エラーの文に「見る引数」を付ける前）。
func formatPostalCodeRaw(s string) (string, error) {
	t := strings.Trim(s, " 　")
	t = strings.TrimPrefix(t, "〒")
	t = Normalize(t)
	if !isDigits(t, 7) {
		return "", invalid(s, CodeCannotFormatPostal)
	}
	return t[:3] + "-" + t[3:], nil
}

func invalid(s, code string) error {
	return newErr("整形できない番号です", code)
}
