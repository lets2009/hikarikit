package datescalendar

// 拡充の新しいモジュール（dates_terms・kessai・tsuhan・yoyaku など）が使う内部の部品の公開口。
// Python 版 company_calendar の parse_calendar・_is_bd・_step・parse_hours・_hm・_parse_dt に当たる。

// Cal は読み取り済みのカレンダーの定義（Python の Cal）。
type Cal = calDef

// ParseCalendar はカレンダーの定義の文字列を読む（誤りは場所つきの INVALID）。
func ParseCalendar(text string) (*Cal, error) { return parseCalendar(text) }

// IsBD は通日 n が営業日か。
func (c *calDef) IsBD(n int) (bool, error) { return c.isBD(n) }

// Step は通日 n から direction（1 か −1）の向きに次の営業日を探す。
func (c *calDef) Step(n, direction int) (int, error) { return c.step(n, direction) }

// Period は営業時間の 1 つの時間帯（0 時からの分。S 以上 E 未満）。
type Period struct{ S, E int }

// ParseHours は営業時間の定義 09:00-12:00,13:00-18:00 を時間帯にする。
func ParseHours(text string) ([]Period, error) {
	ps, err := parseHours(text)
	if err != nil {
		return nil, err
	}
	out := make([]Period, len(ps))
	for i, p := range ps {
		out[i] = Period{p.s, p.e}
	}
	return out, nil
}

// HM は HH:MM → 0 時からの分（allow24 なら 24:00 も可）。誤りは INVALID。code は誤りに付けるエラー番号（省略できる）。
func HM(t string, allow24 bool, code ...string) (int, error) {
	c := ""
	if len(code) > 0 {
		c = code[0]
	}
	return hm(t, allow24, c)
}

// ParseDT は YYYY-MM-DD HH:MM → (通日, 0 時からの分)。形の誤りは INVALID。
func ParseDT(s string) (int, int, error) { return parseDT(s) }
