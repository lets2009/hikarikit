package bizcore

// NeedColumns は表の各行の列の数が ncols のどれかでなければ、表の形の誤り（実行役では !PROTOCOL）。行を上から順に確かめる。
func NeedColumns(rows [][]string, ncols ...int) error {
	for _, r := range rows {
		ok := false
		for _, n := range ncols {
			if len(r) == n {
				ok = true
				break
			}
		}
		if !ok {
			return ShapeErr("表の列の数が違います")
		}
	}
	return nil
}

// NeedCount は一覧・表の件数が limit を超えたら !RANGE。
func NeedCount(n, limit int) error {
	if n > limit {
		return RangeErr("件数が多すぎます", CodeTooManyItems)
	}
	return nil
}

// FullwidthASCIIToHalf は全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする（NFKC は使わない）。
func FullwidthASCIIToHalf(s string) string {
	need := false
	for _, c := range s {
		if (c >= 0xFF01 && c <= 0xFF5E) || c == 0x3000 {
			need = true
			break
		}
	}
	if !need {
		return s
	}
	out := make([]rune, 0, len(s))
	for _, c := range s {
		switch {
		case c >= 0xFF01 && c <= 0xFF5E:
			out = append(out, c-0xFEE0)
		case c == 0x3000:
			out = append(out, ' ')
		default:
			out = append(out, c)
		}
	}
	return string(out)
}
