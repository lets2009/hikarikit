//go:build hikarikitrunner

package main

import (
	"errors"
	"strconv"

	"mileage-techno.com/hikarikit/money"
)

// cellInt は表の欄の整数（ASCII の -?[0-9]+・64 ビットに入る）。読めなければ !INVALID。
func cellInt(s string) (int64, error) {
	if !(isDigits(s) || (len(s) > 1 && s[0] == '-' && isDigits(s[1:]))) {
		return 0, invalidCode(money.CodeCellNotInteger, "税率・金額が整数ではありません: "+s)
	}
	n, err := strconv.ParseInt(s, 10, 64)
	if err != nil {
		return 0, invalidCode(money.CodeCellNotInteger, "税率・金額が整数ではありません: "+s)
	}
	return n, nil
}

func init() {
	classifiers = append(classifiers, func(err error) (string, bool) {
		var e *money.Error
		if errors.As(err, &e) {
			return "!" + e.Kind.String(), true
		}
		return "", false
	})

	mode := func(code int) (money.Rounding, error) { return money.RoundingOfCode(code) }
	// tax3 は 「long int enum」の 3 引数の税の関数。
	tax3 := func(id string, f func(int64, int, money.Rounding) (int64, error)) {
		add(id, "long int enum", "long", func(a args) (any, error) {
			m, err := mode(a.i(2))
			if err != nil {
				return nil, err
			}
			return f(a.l(0), a.i(1), m)
		})
	}
	add("money.tax.round", "long long enum", "long", func(a args) (any, error) {
		m, err := mode(a.i(2))
		if err != nil {
			return nil, err
		}
		return money.Round(a.l(0), a.l(1), m)
	})
	tax3("money.tax.tax_of_net", money.TaxOfNet)
	tax3("money.tax.gross_of_net", money.GrossOfNet)
	tax3("money.tax.tax_in_gross", money.TaxInGross)
	tax3("money.tax.net_of_gross", money.NetOfGross)
	add("money.tax.invoice", "table bool enum", "table", func(a args) (any, error) {
		m, err := mode(a.i(2))
		if err != nil {
			return nil, err
		}
		var lines []money.Line
		for _, r := range a.t(0) {
			if len(r) != 2 {
				return nil, protocol("行は 税率|金額 の 2 列です")
			}
			// 欄の整数は引数の int・long と同じ書き方（ASCII の -?[0-9]+・64 ビット）。読めなければ製品の引数の誤り !INVALID
			rate, e1 := cellInt(r[0])
			amount, e2 := cellInt(r[1])
			if e1 != nil {
				return nil, e1
			}
			if e2 != nil {
				return nil, e2
			}
			lines = append(lines, money.Line{Rate: int(rate), Amount: amount})
		}
		totals, err := money.Invoice(lines, a.b(1), m)
		if err != nil {
			return nil, err
		}
		var out [][]string
		for _, t := range totals {
			out = append(out, []string{strconv.Itoa(t.Rate), strconv.FormatInt(t.Net, 10),
				strconv.FormatInt(t.Tax, 10), strconv.FormatInt(t.Gross, 10)})
		}
		return out, nil
	})
	kanji := func(id string, f func(int64) (string, error)) {
		add(id, "long", "string", func(a args) (any, error) { return f(a.l(0)) })
	}
	kanji("money.kanji_numbers.to_kanji", money.ToKanji)
	kanji("money.kanji_numbers.to_daiji", money.ToDaiji)
	kanji("money.kanji_numbers.receipt_amount", money.ReceiptAmount)
	kanji("money.kanji_numbers.with_commas", money.WithCommas)
}
