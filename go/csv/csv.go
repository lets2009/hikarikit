package hkcsv

import (
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	maxCol     = 16384   // Excel の列の数（XFD）
	maxRow     = 1048576 // Excel の行の数
	maxRecords = 1000000
	bom        = rune(0xFEFF)
)

var delims = []rune{',', '\t', ';', '|'}
var newlines = []string{"\r\n", "\n", "\r"}

func delimOf(d int) rune {
	if d < 0 || d > 3 {
		panic(bz.Invalid("区切りの番号が不正です", comcodes.CodeBadEnum))
	}
	return delims[d]
}

func digits(t string) bool {
	if t == "" {
		return false
	}
	for i := 0; i < len(t); i++ {
		if t[i] < '0' || t[i] > '9' {
			return false
		}
	}
	return true
}

func isPlainNumber(s string) bool {
	t := strings.TrimPrefix(s, "-")
	if t == "" {
		return false
	}
	if i := strings.Index(t, "."); i >= 0 {
		return digits(t[:i]) && digits(t[i+1:])
	}
	return digits(t)
}

func quote(s string, d rune, mode int) string {
	if mode < 0 || mode > 2 {
		panic(bz.Invalid("引用の番号が不正です", comcodes.CodeBadEnum))
	}
	need := strings.ContainsRune(s, d) || strings.ContainsAny(s, "\"\r\n")
	if mode == 1 {
		need = true
	} else if mode == 2 {
		need = need || !(s == "" || isPlainNumber(s))
	}
	if need {
		return "\"" + strings.ReplaceAll(s, "\"", "\"\"") + "\""
	}
	return s
}

// parseRecords は text → [[項目…]…]。!PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字。
func parseRecords(text []rune, d rune) [][]string {
	recs := [][]string{}
	i, n := 0, len(text)
	for i < n {
		row := []string{}
		for {
			if i < n && text[i] == '"' {
				i++
				var buf []rune
				for {
					if i >= n {
						panic(bz.ParseErr("引用符が閉じていません", CodeUnclosedQuote))
					}
					c := text[i]
					if c == '"' {
						if i+1 < n && text[i+1] == '"' {
							buf = append(buf, '"')
							i += 2
							continue
						}
						i++
						break
					}
					buf = append(buf, c)
					i++
				}
				row = append(row, string(buf))
				if i < n && text[i] != d && text[i] != '\r' && text[i] != '\n' {
					panic(bz.ParseErr("閉じ引用符のあとに余計な文字があります", CodeTextAfterQuote))
				}
			} else {
				j := i
				for j < n && text[j] != d && text[j] != '\r' && text[j] != '\n' {
					j++
				}
				row = append(row, string(text[i:j]))
				i = j
			}
			if i < n && text[i] == d {
				i++
				if i >= n {
					row = append(row, "")
					break
				}
				continue
			}
			break
		}
		recs = append(recs, row)
		if len(recs) > maxRecords {
			panic(bz.RangeErr("行が多すぎます", CodeTooManyRecords))
		}
		if i < n {
			if text[i] == '\r' {
				if i+1 < n && text[i+1] == '\n' {
					i += 2
				} else {
					i++
				}
			} else {
				i++
			}
		}
	}
	return recs
}

func sheetParse(text string, delim int, dropBom bool) [][]string {
	d := delimOf(delim)
	rs := []rune(text)
	if dropBom && len(rs) > 0 && rs[0] == bom {
		rs = rs[1:]
	}
	return parseRecords(rs, d)
}

func quoteRow(row []string, d rune, mode int) string {
	parts := make([]string, len(row))
	for i, c := range row {
		parts[i] = quote(c, d, mode)
	}
	return strings.Join(parts, string(d))
}

// LineQuoteField は項目を書く（区切り・"・CR・LF を含むときは " で囲み、中の " は 2 つにする）。
// mode: 0 必要なときだけ囲む（Excel と同じ）・1 すべて囲む・2 数字だけと空の項目以外を囲む。
func LineQuoteField(s string, delim, mode int) (r string, err error) {
	r, err = lineQuoteFieldRaw(s, delim, mode)
	if err != nil {
		err = comcodes.Look(err, lookLineQuoteField, s, delim, mode)
	}
	return
}

// lineQuoteFieldRaw は LineQuoteField の本体（エラーの文に「見る引数」を付ける前）。
func lineQuoteFieldRaw(s string, delim, mode int) (r string, err error) {
	defer bz.Catch(&err)
	return quote(s, delimOf(delim), mode), nil
}

// LineNeutralizeFormula は表計算で式として実行されうる先頭（= + - @ タブ CR）の前に ' を付ける。allowNumbers なら -12.5 のような数はそのまま。
func LineNeutralizeFormula(s string, allowNumbers bool) (r string, err error) {
	defer bz.Catch(&err)
	if s != "" && strings.IndexByte("=+-@\t\r", s[0]) >= 0 {
		if allowNumbers && isPlainNumber(s) {
			return s, nil
		}
		return "'" + s, nil
	}
	return s, nil
}

// LineParseRecord は 1 件の CSV 文字列 → 1 行だけの表。ちょうど 1 件でなければ !PARSE。
func LineParseRecord(text string, delim int) (r [][]string, err error) {
	r, err = lineParseRecordRaw(text, delim)
	if err != nil {
		err = comcodes.Look(err, lookLineParseRecord, text, delim)
	}
	return
}

// lineParseRecordRaw は LineParseRecord の本体（エラーの文に「見る引数」を付ける前）。
func lineParseRecordRaw(text string, delim int) (r [][]string, err error) {
	defer bz.Catch(&err)
	d := delimOf(delim)
	recs := parseRecords([]rune(text), d)
	if len(recs) != 1 {
		panic(bz.ParseErr("1 件ではありません", CodeNotOneRecord))
	}
	return recs, nil
}

// LineFormatRecord は 1 行だけの表 → 1 件の CSV 文字列（行が 1 つでなければ !INVALID）。
func LineFormatRecord(table [][]string, delim, mode int) (r string, err error) {
	r, err = lineFormatRecordRaw(table, delim, mode)
	if err != nil {
		err = comcodes.Look(err, lookLineFormatRecord, table, delim, mode)
	}
	return
}

// lineFormatRecordRaw は LineFormatRecord の本体（エラーの文に「見る引数」を付ける前）。
func lineFormatRecordRaw(table [][]string, delim, mode int) (r string, err error) {
	defer bz.Catch(&err)
	d := delimOf(delim)
	if len(table) != 1 {
		panic(bz.Invalid("1 行ではありません", CodeNotOneRow))
	}
	return quoteRow(table[0], d, mode), nil
}

// SheetParse は CSV 全体 → 表。bom が true なら先頭の BOM を読み飛ばす。閉じていない引用符などは !PARSE。
func SheetParse(text string, delim int, dropBom bool) (r [][]string, err error) {
	r, err = sheetParseRaw(text, delim, dropBom)
	if err != nil {
		err = comcodes.Look(err, lookSheetParse, text, delim, dropBom)
	}
	return
}

// sheetParseRaw は SheetParse の本体（エラーの文に「見る引数」を付ける前）。
func sheetParseRaw(text string, delim int, dropBom bool) (r [][]string, err error) {
	defer bz.Catch(&err)
	return sheetParse(text, delim, dropBom), nil
}

// SheetFormat は表 → CSV 全体。newline 0 CRLF・1 LF・2 CR。flags 1 先頭に BOM・2 最後の行にも改行（0〜3）。
func SheetFormat(table [][]string, delim, newline, mode, flags int) (r string, err error) {
	r, err = sheetFormatRaw(table, delim, newline, mode, flags)
	if err != nil {
		err = comcodes.Look(err, lookSheetFormat, table, delim, newline, mode, flags)
	}
	return
}

// sheetFormatRaw は SheetFormat の本体（エラーの文に「見る引数」を付ける前）。
func sheetFormatRaw(table [][]string, delim, newline, mode, flags int) (r string, err error) {
	defer bz.Catch(&err)
	d := delimOf(delim)
	if newline < 0 || newline > 2 {
		panic(bz.Invalid("改行の番号が不正です", comcodes.CodeBadEnum))
	}
	if flags < 0 || flags > 3 {
		panic(bz.Invalid("flags が不正です", CodeBadFlags))
	}
	nl := newlines[newline]
	rows := make([]string, len(table))
	for i, row := range table {
		rows[i] = quoteRow(row, d, mode)
	}
	body := strings.Join(rows, nl)
	if flags&2 != 0 && len(table) > 0 {
		body += nl
	}
	if flags&1 != 0 {
		return string(bom) + body, nil
	}
	return body, nil
}

// SheetDetectDelimiter は区切り（0〜3）を推定する（引用符の外の、最初の行で数えた個数が最大のもの。同数は番号の小さい方）。
func SheetDetectDelimiter(text string) (r int, err error) {
	defer bz.Catch(&err)
	rs := []rune(text)
	if len(rs) > 0 && rs[0] == bom {
		rs = rs[1:]
	}
	counts := [4]int{}
	inq := false
	for i := 0; i < len(rs); {
		c := rs[i]
		if c == '"' {
			if inq && i+1 < len(rs) && rs[i+1] == '"' {
				i += 2
				continue
			}
			inq = !inq
		} else if !inq {
			if c == '\r' || c == '\n' {
				if counts[0] > 0 || counts[1] > 0 || counts[2] > 0 || counts[3] > 0 {
					break
				}
			} else {
				for k, dc := range delims {
					if c == dc {
						counts[k]++
					}
				}
			}
		}
		i++
	}
	best, bc := 0, counts[0]
	for k := 1; k < 4; k++ {
		if counts[k] > bc {
			best, bc = k, counts[k]
		}
	}
	return best, nil
}

// SheetRecordCount は件数（BOM は読み飛ばす）。
func SheetRecordCount(text string, delim int) (r int64, err error) {
	r, err = sheetRecordCountRaw(text, delim)
	if err != nil {
		err = comcodes.Look(err, lookSheetRecordCount, text, delim)
	}
	return
}

// sheetRecordCountRaw は SheetRecordCount の本体（エラーの文に「見る引数」を付ける前）。
func sheetRecordCountRaw(text string, delim int) (r int64, err error) {
	defer bz.Catch(&err)
	return int64(len(sheetParse(text, delim, true))), nil
}

func columnCounts(text string, delim int) []int {
	recs := sheetParse(text, delim, true)
	out := make([]int, len(recs))
	for i, r := range recs {
		out[i] = len(r)
	}
	return out
}

// SheetColumnCounts は各行の項目の数。
func SheetColumnCounts(text string, delim int) (r []int, err error) {
	r, err = sheetColumnCountsRaw(text, delim)
	if err != nil {
		err = comcodes.Look(err, lookSheetColumnCounts, text, delim)
	}
	return
}

// sheetColumnCountsRaw は SheetColumnCounts の本体（エラーの文に「見る引数」を付ける前）。
func sheetColumnCountsRaw(text string, delim int) (r []int, err error) {
	defer bz.Catch(&err)
	return columnCounts(text, delim), nil
}

// SheetCheckColumns は項目の数が違う最初の行（1 始まり）。全部同じなら 0。expected 0 は 1 行目に合わせる。負は !INVALID。
func SheetCheckColumns(text string, delim int, expected int64) (r int64, err error) {
	r, err = sheetCheckColumnsRaw(text, delim, expected)
	if err != nil {
		err = comcodes.Look(err, lookSheetCheckColumns, text, delim, expected)
	}
	return
}

// sheetCheckColumnsRaw は SheetCheckColumns の本体（エラーの文に「見る引数」を付ける前）。
func sheetCheckColumnsRaw(text string, delim int, expected int64) (r int64, err error) {
	defer bz.Catch(&err)
	if expected < 0 {
		panic(bz.Invalid("項目の数が負です", CodeNegativeColumnCount))
	}
	counts := columnCounts(text, delim)
	if len(counts) == 0 {
		return 0, nil
	}
	want := int64(counts[0])
	if expected != 0 {
		want = expected
	}
	for i, c := range counts {
		if int64(c) != want {
			return int64(i + 1), nil
		}
	}
	return 0, nil
}

// SheetGetCell は row 行目（1 始まり）・col 列目の項目。範囲の外は nil（ok=false）。row・col が 1 未満は !INVALID。
func SheetGetCell(text string, delim int, row, col int64) (r string, ok bool, err error) {
	r, ok, err = sheetGetCellRaw(text, delim, row, col)
	if err != nil {
		err = comcodes.Look(err, lookSheetGetCell, text, delim, row, col)
	}
	return
}

// sheetGetCellRaw は SheetGetCell の本体（エラーの文に「見る引数」を付ける前）。
func sheetGetCellRaw(text string, delim int, row, col int64) (r string, ok bool, err error) {
	defer bz.Catch(&err)
	if row < 1 || col < 1 {
		panic(bz.Invalid("行・列は 1 以上です", CodeRowColTooSmall))
	}
	recs := sheetParse(text, delim, true)
	if row > int64(len(recs)) || col > int64(len(recs[row-1])) {
		return "", false, nil
	}
	return recs[row-1][col-1], true, nil
}

// ---------------------------------------------------------------- Excel の列名・セル番地

func colNum(letters string) int {
	v := 0
	for _, c := range letters {
		if c >= 'a' && c <= 'z' {
			c -= 32
		}
		v = v*26 + int(c-64)
		if v > maxCol {
			panic(bz.RangeErr("列が XFD を超えています", CodeColumnBeyondXfd))
		}
	}
	return v
}

func isLetters(s string) bool {
	if s == "" {
		return false
	}
	for _, c := range s {
		if !((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')) {
			return false
		}
	}
	return true
}

func colName(n int64) string {
	if n < 1 {
		panic(bz.Invalid("列番号は 1 以上です", CodeColumnNumberTooSmall))
	}
	if n > maxCol {
		panic(bz.RangeErr("列番号が 16384 を超えています", CodeColumnBeyondXfd))
	}
	var out []byte
	for k := int(n); k > 0; {
		r := (k - 1) % 26
		k = (k - 1) / 26
		out = append([]byte{byte(65 + r)}, out...)
	}
	return string(out)
}

func parseRef(s string) (int, int) {
	rs := []rune(s)
	i := 0
	if len(rs) > 0 && rs[0] == '$' {
		i = 1
	}
	j := i
	for j < len(rs) && ((rs[j] >= 'A' && rs[j] <= 'Z') || (rs[j] >= 'a' && rs[j] <= 'z')) {
		j++
	}
	letters := string(rs[i:j])
	if letters == "" {
		panic(bz.Invalid("列の英字がありません", CodeBadColumnName))
	}
	if j < len(rs) && rs[j] == '$' {
		j++
	}
	dg := string(rs[j:])
	if dg == "" || !digits(dg) || dg[0] == '0' {
		panic(bz.Invalid("行番号が不正です", CodeBadRowNumber))
	}
	col := colNum(letters)
	if len(dg) > 7 {
		panic(bz.RangeErr("行が 1048576 を超えています", CodeRowBeyondLimit))
	}
	row, _ := strconv.Atoi(dg)
	if row > maxRow {
		panic(bz.RangeErr("行が 1048576 を超えています", CodeRowBeyondLimit))
	}
	return col, row
}

// CellColumnToNumber は列名 → 列番号（A=1・XFD=16384。大文字小文字は区別しない）。英字以外は !INVALID・XFD を超えると !RANGE。
func CellColumnToNumber(letters string) (r int, err error) {
	r, err = cellColumnToNumberRaw(letters)
	if err != nil {
		err = comcodes.Look(err, lookCellColumnToNumber, letters)
	}
	return
}

// cellColumnToNumberRaw は CellColumnToNumber の本体（エラーの文に「見る引数」を付ける前）。
func cellColumnToNumberRaw(letters string) (r int, err error) {
	defer bz.Catch(&err)
	if !isLetters(letters) {
		panic(bz.Invalid("列名ではありません", CodeBadColumnName))
	}
	return colNum(letters), nil
}

// CellNumberToColumn は列番号 → 列名。1 未満は !INVALID・16384 超は !RANGE。
func CellNumberToColumn(n int64) (r string, err error) {
	r, err = cellNumberToColumnRaw(n)
	if err != nil {
		err = comcodes.Look(err, lookCellNumberToColumn, n)
	}
	return
}

// cellNumberToColumnRaw は CellNumberToColumn の本体（エラーの文に「見る引数」を付ける前）。
func cellNumberToColumnRaw(n int64) (r string, err error) {
	defer bz.Catch(&err)
	return colName(n), nil
}

// CellParseRef はセル番地（B2・$B$2・$B2・B$2）→ [列番号, 行番号]。
func CellParseRef(ref string) (r []int, err error) {
	r, err = cellParseRefRaw(ref)
	if err != nil {
		err = comcodes.Look(err, lookCellParseRef, ref)
	}
	return
}

// cellParseRefRaw は CellParseRef の本体（エラーの文に「見る引数」を付ける前）。
func cellParseRefRaw(ref string) (r []int, err error) {
	defer bz.Catch(&err)
	c, rw := parseRef(ref)
	return []int{c, rw}, nil
}

// CellFormatRef は列番号・行番号 → セル番地。absolute 0 B2・1 $B$2・2 $B2・3 B$2。
func CellFormatRef(col, row int64, absolute int) (r string, err error) {
	r, err = cellFormatRefRaw(col, row, absolute)
	if err != nil {
		err = comcodes.Look(err, lookCellFormatRef, col, row, absolute)
	}
	return
}

// cellFormatRefRaw は CellFormatRef の本体（エラーの文に「見る引数」を付ける前）。
func cellFormatRefRaw(col, row int64, absolute int) (r string, err error) {
	defer bz.Catch(&err)
	if absolute < 0 || absolute > 3 {
		panic(bz.Invalid("絶対参照の番号が不正です", comcodes.CodeBadEnum))
	}
	name := colName(col)
	if row < 1 {
		panic(bz.Invalid("行番号は 1 以上です", CodeBadRowNumber))
	}
	if row > maxRow {
		panic(bz.RangeErr("行が 1048576 を超えています", CodeRowBeyondLimit))
	}
	ca, ra := "", ""
	if absolute == 1 || absolute == 2 {
		ca = "$"
	}
	if absolute == 1 || absolute == 3 {
		ra = "$"
	}
	return ca + name + ra + strconv.FormatInt(row, 10), nil
}

// CellParseRange は範囲（A1:C3・1 つのセルも可）→ [左の列, 上の行, 右の列, 下の行]。
func CellParseRange(ref string) (r []int, err error) {
	r, err = cellParseRangeRaw(ref)
	if err != nil {
		err = comcodes.Look(err, lookCellParseRange, ref)
	}
	return
}

// cellParseRangeRaw は CellParseRange の本体（エラーの文に「見る引数」を付ける前）。
func cellParseRangeRaw(ref string) (r []int, err error) {
	defer bz.Catch(&err)
	if strings.Count(ref, ":") > 1 {
		panic(bz.Invalid("範囲の書き方が不正です", CodeBadRange))
	}
	a, b := ref, ref
	if i := strings.Index(ref, ":"); i >= 0 {
		a, b = ref[:i], ref[i+1:]
	}
	c1, r1 := parseRef(a)
	c2, r2 := parseRef(b)
	mn := func(x, y int) int {
		if x < y {
			return x
		}
		return y
	}
	mx := func(x, y int) int {
		if x > y {
			return x
		}
		return y
	}
	return []int{mn(c1, c2), mn(r1, r2), mx(c1, c2), mx(r1, r2)}, nil
}
