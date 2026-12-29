package number

import (
	"fmt"
	"strings"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

// Error は検査用数字を計算できない入力（桁数違い・数字以外を含む など）。
type Error struct {
	Message string
	Code    string
}

// Error はエラーの文を返す。番号があれば、文の先頭に「[HK-NUM-0001] 」が付いている。
func (e *Error) Error() string { return e.Message }

// ErrorCode はエラー番号（一覧は docs/error-codes.md）。番号が無ければ空文字。
func (e *Error) ErrorCode() string { return e.Code }

func newErr(msg, code string) error {
	if code != "" {
		msg = "[" + code + "] " + msg
	}
	return &Error{Message: msg, Code: code}
}

// isDigits は半角数字だけで、n 桁（n<0 なら 1 桁以上）。
func isDigits(s string, n int) bool {
	if s == "" || (n >= 0 && len(s) != n) {
		return false
	}
	for i := 0; i < len(s); i++ {
		if s[i] < '0' || s[i] > '9' {
			return false
		}
	}
	return true
}

func requireDigits(s string, n int, what string) error {
	if isDigits(s, n) {
		return nil
	}
	digits := ""
	if n >= 0 {
		digits = fmt.Sprintf("%d 桁", n)
	}
	return newErr(fmt.Sprintf("%sは半角数字%sで指定してください", what, digits), CodeBadDigits)
}

// ---- 個人番号（マイナンバー） ------------------------------------------

// MyNumberCheckDigit は個人番号の検査用数字（番号法施行令 第 8 条）。body は先頭 11 桁。
func MyNumberCheckDigit(body string) (int, error) {
	r0, err := myNumberCheckDigitRaw(body)
	if err != nil {
		err = comcodes.Look(err, lookCheckDigitsMyNumberCheckDigit, body)
	}
	return r0, err
}

// myNumberCheckDigitRaw は MyNumberCheckDigit の本体（エラーの文に「見る引数」を付ける前）。
func myNumberCheckDigitRaw(body string) (int, error) {
	if err := requireDigits(body, 11, "個人番号の先頭 11 桁"); err != nil {
		return 0, err
	}
	sum := 0
	for n := 1; n <= 11; n++ {
		p := int(body[11-n] - '0')
		q := n - 5
		if n <= 6 {
			q = n + 1
		}
		sum += p * q
	}
	r := sum % 11
	if r <= 1 {
		return 0, nil
	}
	return 11 - r, nil
}

// IsValidMyNumber は個人番号（12 桁）として正しいか。
func IsValidMyNumber(s string) bool {
	if !isDigits(s, 12) {
		return false
	}
	cd, err := MyNumberCheckDigit(s[:11])
	return err == nil && cd == int(s[11]-'0')
}

// ---- 法人番号 -----------------------------------------------------------

// CorporateNumberCheckDigit は法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。
// 法人番号では先頭の 1 桁になる。body は基礎番号 12 桁。
func CorporateNumberCheckDigit(body string) (int, error) {
	r0, err := corporateNumberCheckDigitRaw(body)
	if err != nil {
		err = comcodes.Look(err, lookCheckDigitsCorporateNumberCheckDigit, body)
	}
	return r0, err
}

// corporateNumberCheckDigitRaw は CorporateNumberCheckDigit の本体（エラーの文に「見る引数」を付ける前）。
func corporateNumberCheckDigitRaw(body string) (int, error) {
	if err := requireDigits(body, 12, "法人番号の基礎番号 12 桁"); err != nil {
		return 0, err
	}
	sum := 0
	for n := 1; n <= 12; n++ {
		p := int(body[12-n] - '0')
		if n%2 == 1 {
			sum += p
		} else {
			sum += p * 2
		}
	}
	return 9 - sum%9, nil
}

// IsValidCorporateNumber は法人番号（13 桁）として正しいか。
func IsValidCorporateNumber(s string) bool {
	if !isDigits(s, 13) {
		return false
	}
	cd, err := CorporateNumberCheckDigit(s[1:])
	return err == nil && cd == int(s[0]-'0')
}

// IsValidInvoiceNumber は適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ。
func IsValidInvoiceNumber(s string) bool {
	return len(s) == 14 && s[0] == 'T' && IsValidCorporateNumber(s[1:])
}

// ---- GTIN（JAN など） ----------------------------------------------------

// GtinCheckDigit は GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。
// body は検査用数字を除いた 7・11・12・13 桁。
func GtinCheckDigit(body string) (int, error) {
	r0, err := gtinCheckDigitRaw(body)
	if err != nil {
		err = comcodes.Look(err, lookCheckDigitsGtinCheckDigit, body)
	}
	return r0, err
}

// gtinCheckDigitRaw は GtinCheckDigit の本体（エラーの文に「見る引数」を付ける前）。
func gtinCheckDigitRaw(body string) (int, error) {
	if err := requireDigits(body, -1, "GTIN"); err != nil {
		return 0, err
	}
	n := len(body)
	if n != 7 && n != 11 && n != 12 && n != 13 {
		return 0, newErr(fmt.Sprintf("GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）"), CodeBadGtinLength)
	}
	sum := 0
	for i := 1; i <= n; i++ {
		p := int(body[n-i] - '0')
		if i%2 == 1 {
			sum += p * 3
		} else {
			sum += p
		}
	}
	return (10 - sum%10) % 10, nil
}

// IsValidGtin は GTIN（8・12・13・14 桁）として正しいか。
func IsValidGtin(s string) bool {
	if !isDigits(s, -1) {
		return false
	}
	n := len(s)
	if n != 8 && n != 12 && n != 13 && n != 14 {
		return false
	}
	cd, err := GtinCheckDigit(s[:n-1])
	return err == nil && cd == int(s[n-1]-'0')
}

// ---- Luhn ---------------------------------------------------------------

// LuhnCheckDigit は Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上。
func LuhnCheckDigit(body string) (int, error) {
	r0, err := luhnCheckDigitRaw(body)
	if err != nil {
		err = comcodes.Look(err, lookCheckDigitsLuhnCheckDigit, body)
	}
	return r0, err
}

// luhnCheckDigitRaw は LuhnCheckDigit の本体（エラーの文に「見る引数」を付ける前）。
func luhnCheckDigitRaw(body string) (int, error) {
	if err := requireDigits(body, -1, "Luhn"); err != nil {
		return 0, err
	}
	n := len(body)
	sum := 0
	for i := 1; i <= n; i++ {
		x := int(body[n-i] - '0')
		if i%2 == 1 {
			x *= 2
			if x > 9 {
				x -= 9
			}
		}
		sum += x
	}
	return (10 - sum%10) % 10, nil
}

// IsValidLuhn は Luhn で正しいか（2 桁以上）。
func IsValidLuhn(s string) bool {
	if !isDigits(s, -1) || len(s) < 2 {
		return false
	}
	cd, err := LuhnCheckDigit(s[:len(s)-1])
	return err == nil && cd == int(s[len(s)-1]-'0')
}

// ---- 正規化 ---------------------------------------------------------------

// Normalize は全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。
// IsValid* は空白やハイフンを取り除かないので、必要なら先に通す。
func Normalize(s string) string {
	var sb strings.Builder
	for _, c := range s {
		switch c {
		case ' ', '　', '-', '‐', '−', 'ー', '－', '―':
			continue
		}
		if (c >= '０' && c <= '９') || (c >= 'Ａ' && c <= 'Ｚ') || (c >= 'ａ' && c <= 'ｚ') {
			c -= 0xFEE0
		}
		sb.WriteRune(c)
	}
	return sb.String()
}
