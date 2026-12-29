package validate

import (
	"strings"

	"mileage-techno.com/hikarikit/bizcore/bz"
	dc "mileage-techno.com/hikarikit/dates_calc"
	dt "mileage-techno.com/hikarikit/dates_text"
	"mileage-techno.com/hikarikit/internal/comcodes"
	m "mileage-techno.com/hikarikit/migrate"
)

type ymd struct{ y, m, d int }

// dateParts は t（sep で区切る YYYY?MM?DD。sep が空なら YYYYMMDD）を年月日にする。形・日付の誤りは ok=false。
func dateParts(t string, sep string) (ymd, bool) {
	r := []rune(t)
	var y, mo, d string
	if sep != "" {
		sr := []rune(sep)[0]
		if len(r) != 10 || r[4] != sr || r[7] != sr {
			return ymd{}, false
		}
		y, mo, d = string(r[:4]), string(r[5:7]), string(r[8:])
	} else {
		if len(r) != 8 {
			return ymd{}, false
		}
		y, mo, d = string(r[:4]), string(r[4:6]), string(r[6:])
	}
	if !(m.IsDig(y) && m.IsDig(mo) && m.IsDig(d)) {
		return ymd{}, false
	}
	yi, mi, di := m.Atoi(y), m.Atoi(mo), m.Atoi(d)
	if yi < 1 || mi < 1 || mi > 12 || di < 1 || di > dc.Dim(yi, mi) {
		return ymd{}, false
	}
	return ymd{yi, mi, di}, true
}

const atext = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+/=?^_`{|}~.-"
const alnum = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"

type class struct {
	bit int
	f   func(o rune) bool
}

func between(o, a, b rune) bool { return o >= a && o <= b }

var classes = []class{
	{1, func(o rune) bool { return between(o, 0x30, 0x39) }},
	{2, func(o rune) bool { return between(o, 0x41, 0x5A) }},
	{4, func(o rune) bool { return between(o, 0x61, 0x7A) }},
	{8, func(o rune) bool {
		return between(o, 0x21, 0x7E) && !(between(o, 0x30, 0x39) || between(o, 0x41, 0x5A) || between(o, 0x61, 0x7A))
	}},
	{16, func(o rune) bool { return o == 0x20 }},
	{32, func(o rune) bool { return between(o, 0x30A1, 0x30F6) || o == 0x30FB || o == 0x30FC }},
	{64, func(o rune) bool { return between(o, 0x3041, 0x3096) || o == 0x30FC }},
	{128, func(o rune) bool { return between(o, 0xFF61, 0xFF9F) }},
	{256, func(o rune) bool { return o == 0x3000 }},
	{512, func(o rune) bool {
		return between(o, 0xFF10, 0xFF19) || between(o, 0xFF21, 0xFF3A) || between(o, 0xFF41, 0xFF5A)
	}},
	{1024, func(o rune) bool {
		return between(o, 0x4E00, 0x9FFF) || between(o, 0x3400, 0x4DBF) || o == 0x3005 || o == 0x3006
	}},
}

type maskItem struct {
	lit bool
	ch  rune
}

func maskParse(mask string) []maskItem {
	r := []rune(mask)
	var out []maskItem
	for i := 0; i < len(r); {
		c := r[i]
		if c == '\\' {
			if i+1 >= len(r) {
				panic(bz.Invalid("不正な値です", CodeBadMask))
			}
			out = append(out, maskItem{true, r[i+1]})
			i += 2
		} else {
			out = append(out, maskItem{!strings.ContainsRune("9AaZN*K", c), c})
			i++
		}
	}
	return out
}

func maskOK(it maskItem, c rune) bool {
	if it.lit {
		return c == it.ch
	}
	switch it.ch {
	case '9':
		return between(c, 0x30, 0x39)
	case 'A':
		return between(c, 0x41, 0x5A)
	case 'a':
		return between(c, 0x61, 0x7A)
	case 'Z':
		return between(c, 0x41, 0x5A) || between(c, 0x61, 0x7A)
	case 'N':
		return between(c, 0x30, 0x39) || between(c, 0x41, 0x5A) || between(c, 0x61, 0x7A)
	case '*':
		return true
	}
	return between(c, 0x30A1, 0x30F6) || c == 0x30FB || c == 0x30FC // K
}

// dateOK は日付の読み取り（和暦・漢数字なども）で読めるか。
func dateOK(t string) bool {
	return m.Try(func() { bz.Must(dt.ParseDate(t)) }) == nil
}

func dropSign(t string) string {
	if strings.HasPrefix(t, "+") || strings.HasPrefix(t, "-") {
		return t[1:]
	}
	return t
}

func isInteger(t string) bool {
	body := dropSign(t)
	return m.IsDig(body) && len(body) <= 38
}

func isDecimal(t string, prec, scale int) bool {
	if prec < 1 || prec > 38 || scale < 0 || scale > prec {
		panic(bz.Invalid("不正な値です", CodeBadDecimalSpec))
	}
	body := dropSign(t)
	ip, fp, dot := body, "", false
	if i := strings.Index(body, "."); i >= 0 {
		ip, fp, dot = body[:i], body[i+1:], true
	}
	if !m.IsDig(ip) || (dot && !m.IsDig(fp)) {
		return false
	}
	ip = strings.TrimLeft(ip, "0")
	return len(fp) <= scale && len(ip) <= prec-scale
}

func isDate(t string, mode int) bool {
	if mode < 0 || mode > 2 {
		panic(bz.Invalid("不正な値です", comcodes.CodeBadEnum))
	}
	if mode == 2 {
		return dateOK(t)
	}
	if _, ok := dateParts(t, "-"); ok {
		return true
	}
	if mode == 1 {
		if _, ok := dateParts(t, "/"); ok {
			return true
		}
		_, ok := dateParts(t, "")
		return ok
	}
	return false
}

func isTime(t string, mode int) bool {
	if mode < 0 || mode > 2 {
		panic(bz.Invalid("不正な値です", comcodes.CodeBadEnum))
	}
	r := []rune(t)
	n := 5
	if mode == 2 {
		n = 8
	}
	if len(r) != n || r[2] != ':' || (mode == 2 && r[5] != ':') {
		return false
	}
	hh, mm := string(r[:2]), string(r[3:5])
	ss := "00"
	if mode == 2 {
		ss = string(r[6:])
	}
	if !(m.IsDig(hh) && m.IsDig(mm) && m.IsDig(ss)) {
		return false
	}
	h, mi, s := m.Atoi(hh), m.Atoi(mm), m.Atoi(ss)
	if mode == 1 && h == 24 {
		return mi == 0
	}
	return h <= 23 && mi <= 59 && s <= 59
}

func isYearMonth(t string) bool {
	r := []rune(t)
	if len(r) != 7 || r[4] != '-' || !m.IsDig(string(r[:4])) || !m.IsDig(string(r[5:])) {
		return false
	}
	mo := m.Atoi(string(r[5:]))
	return m.Atoi(string(r[:4])) >= 1 && mo >= 1 && mo <= 12
}

func isPostal(t string, mode int) bool {
	if mode < 0 || mode > 1 {
		panic(bz.Invalid("不正な値です", comcodes.CodeBadEnum))
	}
	r := []rune(t)
	if len(r) == 8 && r[3] == '-' {
		return m.IsDig(string(r[:3])) && m.IsDig(string(r[4:]))
	}
	return mode == 1 && len(r) == 7 && m.IsDig(t)
}

func allIn(set, s string) bool {
	for _, c := range s {
		if !strings.ContainsRune(set, c) {
			return false
		}
	}
	return true
}

func isEmail(t string, mode int) bool {
	if mode < 0 || mode > 1 {
		panic(bz.Invalid("不正な値です", comcodes.CodeBadEnum))
	}
	if len([]rune(t)) > 254 || strings.Count(t, "@") != 1 {
		return false
	}
	i := strings.Index(t, "@")
	local, domain := t[:i], t[i+1:]
	ln := len([]rune(local))
	if ln < 1 || ln > 64 || !allIn(atext, local) {
		return false
	}
	if mode == 0 && (local[0] == '.' || local[len(local)-1] == '.' || strings.Contains(local, "..")) {
		return false
	}
	labels := strings.Split(domain, ".")
	if len(labels) < 2 {
		return false
	}
	for _, lb := range labels {
		n := len([]rune(lb))
		if n < 1 || n > 63 || lb[0] == '-' || lb[len(lb)-1] == '-' || !allIn(alnum+"-", lb) {
			return false
		}
	}
	return !m.IsDig(labels[len(labels)-1])
}

func isCharset(t string, cl int) bool {
	if cl < 1 || cl > 2047 {
		panic(bz.Invalid("不正な値です", CodeBadCharsetClasses))
	}
	var fs []func(rune) bool
	for _, c := range classes {
		if cl&c.bit != 0 {
			fs = append(fs, c.f)
		}
	}
	for _, c := range t {
		ok := false
		for _, f := range fs {
			if f(c) {
				ok = true
				break
			}
		}
		if !ok {
			return false
		}
	}
	return true
}

func matchesMask(t, mask string) bool {
	mk := maskParse(mask)
	if len(mk) == 0 {
		panic(bz.Invalid("不正な値です", CodeBadMask))
	}
	r := []rune(t)
	if len(r) != len(mk) {
		return false
	}
	for i, it := range mk {
		if !maskOK(it, r[i]) {
			return false
		}
	}
	return true
}

// ValueIsInteger は整数の形か調べる。
func ValueIsInteger(t string) (r bool, err error) {
	defer bz.Catch(&err)
	return isInteger(t), nil
}

// ValueIsDecimal は DECIMAL(全体の桁数, 小数点以下)に収まる小数の形か調べる。
func ValueIsDecimal(t string, prec, scale int) (r bool, err error) {
	r, err = valueIsDecimalRaw(t, prec, scale)
	if err != nil {
		err = comcodes.Look(err, lookValueIsDecimal, t, prec, scale)
	}
	return
}

// valueIsDecimalRaw は ValueIsDecimal の本体（エラーの文に「見る引数」を付ける前）。
func valueIsDecimalRaw(t string, prec, scale int) (r bool, err error) {
	defer bz.Catch(&err)
	return isDecimal(t, prec, scale), nil
}

// ValueIsDate は日付の形か調べる。mode 0 YYYY-MM-DD・1 YYYY/MM/DD・YYYYMMDD も・2 和暦・漢数字なども。
func ValueIsDate(t string, mode int) (r bool, err error) {
	r, err = valueIsDateRaw(t, mode)
	if err != nil {
		err = comcodes.Look(err, lookValueIsDate, t, mode)
	}
	return
}

// valueIsDateRaw は ValueIsDate の本体（エラーの文に「見る引数」を付ける前）。
func valueIsDateRaw(t string, mode int) (r bool, err error) {
	defer bz.Catch(&err)
	return isDate(t, mode), nil
}

// ValueIsTime は時刻の形か調べる。
func ValueIsTime(t string, mode int) (r bool, err error) {
	r, err = valueIsTimeRaw(t, mode)
	if err != nil {
		err = comcodes.Look(err, lookValueIsTime, t, mode)
	}
	return
}

// valueIsTimeRaw は ValueIsTime の本体（エラーの文に「見る引数」を付ける前）。
func valueIsTimeRaw(t string, mode int) (r bool, err error) {
	defer bz.Catch(&err)
	return isTime(t, mode), nil
}

// ValueIsYearMonth は年月（YYYY-MM）の形か調べる。
func ValueIsYearMonth(t string) (r bool, err error) {
	defer bz.Catch(&err)
	return isYearMonth(t), nil
}

// ValueIsPostal は郵便番号の形か調べる（存在は調べない）。
func ValueIsPostal(t string, mode int) (r bool, err error) {
	r, err = valueIsPostalRaw(t, mode)
	if err != nil {
		err = comcodes.Look(err, lookValueIsPostal, t, mode)
	}
	return
}

// valueIsPostalRaw は ValueIsPostal の本体（エラーの文に「見る引数」を付ける前）。
func valueIsPostalRaw(t string, mode int) (r bool, err error) {
	defer bz.Catch(&err)
	return isPostal(t, mode), nil
}

// ValueIsEmail はメールアドレスの形か調べる。
func ValueIsEmail(t string, mode int) (r bool, err error) {
	r, err = valueIsEmailRaw(t, mode)
	if err != nil {
		err = comcodes.Look(err, lookValueIsEmail, t, mode)
	}
	return
}

// valueIsEmailRaw は ValueIsEmail の本体（エラーの文に「見る引数」を付ける前）。
func valueIsEmailRaw(t string, mode int) (r bool, err error) {
	defer bz.Catch(&err)
	return isEmail(t, mode), nil
}

// ValueIsCharset は使える文字の種類だけでできているか調べる。
func ValueIsCharset(t string, classes int) (r bool, err error) {
	r, err = valueIsCharsetRaw(t, classes)
	if err != nil {
		err = comcodes.Look(err, lookValueIsCharset, t, classes)
	}
	return
}

// valueIsCharsetRaw は ValueIsCharset の本体（エラーの文に「見る引数」を付ける前）。
func valueIsCharsetRaw(t string, classes int) (r bool, err error) {
	defer bz.Catch(&err)
	return isCharset(t, classes), nil
}

// ValueMatchesMask は型（マスク）に合うか調べる（999-9999 など）。
func ValueMatchesMask(t, mask string) (r bool, err error) {
	r, err = valueMatchesMaskRaw(t, mask)
	if err != nil {
		err = comcodes.Look(err, lookValueMatchesMask, t, mask)
	}
	return
}

// valueMatchesMaskRaw は ValueMatchesMask の本体（エラーの文に「見る引数」を付ける前）。
func valueMatchesMaskRaw(t, mask string) (r bool, err error) {
	defer bz.Catch(&err)
	return matchesMask(t, mask), nil
}

// ValueCompareDecimal は 2 つの数を比べる（-1・0・1）。
func ValueCompareDecimal(a, b string) (r int, err error) {
	r, err = valueCompareDecimalRaw(a, b)
	if err != nil {
		err = comcodes.Look(err, lookValueCompareDecimal, a, b)
	}
	return
}

// valueCompareDecimalRaw は ValueCompareDecimal の本体（エラーの文に「見る引数」を付ける前）。
func valueCompareDecimalRaw(a, b string) (r int, err error) {
	defer bz.Catch(&err)
	return m.DecCmp(m.ReadNumber(a, 0), m.ReadNumber(b, 0)), nil
}
