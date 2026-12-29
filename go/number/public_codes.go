package number

import (
	"fmt"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

var prefectures = [...]string{
	"北海道", "青森県", "岩手県", "宮城県", "秋田県", "山形県", "福島県", "茨城県", "栃木県", "群馬県",
	"埼玉県", "千葉県", "東京都", "神奈川県", "新潟県", "富山県", "石川県", "福井県", "山梨県", "長野県",
	"岐阜県", "静岡県", "愛知県", "三重県", "滋賀県", "京都府", "大阪府", "兵庫県", "奈良県", "和歌山県",
	"鳥取県", "島根県", "岡山県", "広島県", "山口県", "徳島県", "香川県", "愛媛県", "高知県", "福岡県",
	"佐賀県", "長崎県", "熊本県", "大分県", "宮崎県", "鹿児島県", "沖縄県"}

const schoolKinds = "A1A2B1C1C2D1D2E1F1F2G1H1H2"

// PrefectureName は都道府県コード（JIS X 0401。"01"〜"47"）から都道府県名。不正なら ok=false。
func PrefectureName(code string) (name string, ok bool) {
	if !isDigits(code, 2) {
		return "", false
	}
	n, _ := strconv.Atoi(code)
	if n >= 1 && n <= 47 {
		return prefectures[n-1], true
	}
	return "", false
}

// LocalGovernmentCodeCheckDigit は全国地方公共団体コードの検査数字
// （総務省「全国地方公共団体コード仕様」第 11 項）。body は第 1〜5 桁。
func LocalGovernmentCodeCheckDigit(body string) (int, error) {
	r0, err := localGovernmentCodeCheckDigitRaw(body)
	if err != nil {
		err = comcodes.Look(err, lookPublicCodesLocalGovernmentCodeCheckDigit, body)
	}
	return r0, err
}

// localGovernmentCodeCheckDigitRaw は LocalGovernmentCodeCheckDigit の本体（エラーの文に「見る引数」を付ける前）。
func localGovernmentCodeCheckDigitRaw(body string) (int, error) {
	if !isDigits(body, 5) {
		return 0, newErr("地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください", CodeBadPublicCodeBody)
	}
	w := [5]int{6, 5, 4, 3, 2}
	sum := 0
	for i := 0; i < 5; i++ {
		sum += int(body[i]-'0') * w[i]
	}
	return (11 - sum%11) % 10, nil
}

// IsValidLocalGovernmentCode は全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか。
func IsValidLocalGovernmentCode(code string) bool {
	if !isDigits(code, 6) {
		return false
	}
	if _, ok := PrefectureName(code[:2]); !ok {
		return false
	}
	cd, err := LocalGovernmentCodeCheckDigit(code[:5])
	return err == nil && cd == int(code[5]-'0')
}

// SchoolCodeCheckDigit は学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。
// 計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、学校種や都道府県番号の範囲は見ない。
// body は先頭 12 桁（例 "B14821234567"）。
func SchoolCodeCheckDigit(body string) (int, error) {
	r0, err := schoolCodeCheckDigitRaw(body)
	if err != nil {
		err = comcodes.Look(err, lookPublicCodesSchoolCodeCheckDigit, body)
	}
	return r0, err
}

// schoolCodeCheckDigitRaw は SchoolCodeCheckDigit の本体（エラーの文に「見る引数」を付ける前）。
func schoolCodeCheckDigitRaw(body string) (int, error) {
	if len(body) != 12 || body[0] < 'A' || body[0] > 'H' || !isDigits(body[1:], 11) {
		return 0, newErr("学校コードの先頭 12 桁が不正です", CodeBadPublicCodeBody)
	}
	return schoolCd(body, true), nil
}

// IsValidSchoolCode は学校コード（13 桁）として正しいか（文部科学省の資料どおりの計算だけを正しいとする）。
func IsValidSchoolCode(code string) bool { return IsValidSchoolCodeLenient(code, false) }

// IsValidSchoolCodeLenient は学校コード（13 桁）として正しいか。
// lenient が true なら「積の桁を足さない計算」の検査数字も正しいとする。
// 文部科学省の学校コード一覧には、この計算で付けられたとみられる番号が約 200 件ある（2023〜2026 年設定）。
func IsValidSchoolCodeLenient(code string, lenient bool) bool {
	if len(code) != 13 || !schoolBodyOK(code[:12]) {
		return false
	}
	c := code[12]
	if c < '0' || c > '9' {
		return false
	}
	cd := int(c - '0')
	return cd == schoolCd(code, true) || (lenient && cd == schoolCd(code, false))
}

// schoolBodyOK は学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）。
func schoolBodyOK(b string) bool {
	if len(b) != 12 {
		return false
	}
	k := strings.Index(schoolKinds, b[:2])
	if k < 0 || k%2 != 0 {
		return false
	}
	if _, ok := PrefectureName(b[2:4]); !ok {
		return false
	}
	if b[4] < '1' || b[4] > '3' {
		return false
	}
	return isDigits(b[5:12], 7) && b[5] != '0'
}

func schoolCd(code string, split bool) int {
	digits := fmt.Sprintf("%02d", int(code[0])-'A'+1) + code[1:12]
	sum := 0
	for i := 0; i < len(digits); i++ {
		p := int(digits[i] - '0')
		if i%2 != 0 {
			p *= 2
		}
		if split {
			sum += p/10 + p%10
		} else {
			sum += p
		}
	}
	return (10 - sum%10) % 10
}

// InsurerNumberCheckDigit は保険者番号の検証番号
// （法別番号・都道府県番号・保険者別番号の末尾から 2・1 を交互に掛け、積の桁を足す）。
// body は検証番号を除いた 7 桁（国民健康保険は 5 桁）。
func InsurerNumberCheckDigit(body string) (int, error) {
	r0, err := insurerNumberCheckDigitRaw(body)
	if err != nil {
		err = comcodes.Look(err, lookPublicCodesInsurerNumberCheckDigit, body)
	}
	return r0, err
}

// insurerNumberCheckDigitRaw は InsurerNumberCheckDigit の本体（エラーの文に「見る引数」を付ける前）。
func insurerNumberCheckDigitRaw(body string) (int, error) {
	if !isDigits(body, 7) && !isDigits(body, 5) {
		return 0, newErr("保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください", CodeBadPublicCodeBody)
	}
	sum := 0
	for n := 1; n <= len(body); n++ {
		p := int(body[len(body)-n] - '0')
		if n%2 == 1 {
			p *= 2
		}
		sum += p/10 + p%10
	}
	return (10 - sum%10) % 10, nil
}

// IsValidInsurerNumber は保険者番号（8 桁。国民健康保険は 6 桁）として正しいか。
func IsValidInsurerNumber(code string) bool {
	if !isDigits(code, 8) && !isDigits(code, 6) {
		return false
	}
	cd, err := InsurerNumberCheckDigit(code[:len(code)-1])
	return err == nil && cd == int(code[len(code)-1]-'0')
}
