package hkencoding

import (
	"strconv"
	"strings"
	"sync"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	subChar  = 0x3F // 「代わりの文字」（?）
	fffd     = '�'
	maxTable = 100000 // 利用者の変換表の項目数の上限
)

// entry は表の 1 行（バイト列のコード・文字の並び・印）。印は 0 往復・1 Unicode→バイトだけ・3 バイト→Unicode だけ。
type entry struct {
	code int
	cps  []rune
	flag int
}

// seqKey は文字の並びの辞書のキー（1 文字 3 バイトで区切る）。
func seqKey(cps []rune) string {
	b := make([]byte, 0, len(cps)*3)
	for _, c := range cps {
		b = append(b, byte(c>>16), byte(c>>8), byte(c))
	}
	return string(b)
}

type encVal struct{ code, flag int }

// codec は 1 バイト・2 バイト＋シフトの表で変換する（EBCDIC と利用者の変換表で共通）。so・si は -1 ならシフトなし。
type codec struct {
	so, si   int
	stateful bool
	sdec     map[int][]rune
	senc     map[string]encVal
	ddec     map[int][]rune
	denc     map[string]encVal
	maxseq   int
	leads    map[int]bool
}

func newCodec(sentries, dentries []entry, so, si int) *codec {
	c := &codec{so: so, si: si, stateful: so >= 0, sdec: map[int][]rune{}, senc: map[string]encVal{}, ddec: map[int][]rune{}, denc: map[string]encVal{}, leads: map[int]bool{}}
	c.maxseq = 1
	for _, e := range sentries {
		if e.flag == 0 || e.flag == 1 {
			put(c.senc, e.cps, e.code, e.flag)
		}
	}
	for _, e := range dentries {
		if e.flag == 0 || e.flag == 1 {
			put(c.denc, e.cps, e.code, e.flag)
		}
	}
	// 同じコードが複数あれば最初の行を使う（後ろから上書きして、最後に最初の行が残る）
	for i := len(sentries) - 1; i >= 0; i-- {
		if e := sentries[i]; e.flag == 0 || e.flag == 3 {
			c.sdec[e.code] = e.cps
		}
	}
	for i := len(dentries) - 1; i >= 0; i-- {
		if e := dentries[i]; e.flag == 0 || e.flag == 3 {
			c.ddec[e.code] = e.cps
		}
	}
	for _, m := range []map[string]encVal{c.senc, c.denc} {
		for k := range m {
			if n := len(k) / 3; n > c.maxseq {
				c.maxseq = n
			}
		}
	}
	for code := range c.ddec {
		c.leads[code>>8] = true
	}
	return c
}

func put(enc map[string]encVal, cps []rune, code, flag int) {
	k := seqKey(cps)
	old, ok := enc[k]
	if !ok || (flag == 0 && old.flag != 0) || (flag == old.flag && code < old.code) {
		enc[k] = encVal{code, flag}
	}
}

// find は s[i:] の先頭から変換できる最長の並び → (長さ, 種類 'S'|'D', コード)。無ければ ok=false。
func (c *codec) find(s []rune, i int) (int, byte, int, bool) {
	lens := []int{1}
	if c.maxseq >= 2 {
		lens = []int{2, 1}
	}
	for _, length := range lens {
		if i+length <= len(s) {
			k := seqKey(s[i : i+length])
			if v, ok := c.senc[k]; ok {
				return length, 'S', v.code, true
			}
			if v, ok := c.denc[k]; ok {
				return length, 'D', v.code, true
			}
		}
	}
	return 0, 0, 0, false
}

// encode は onError 0 エラー・1 代わりの文字（1 バイトの 3F）・2 読み飛ばす。
func (c *codec) encode(s []rune, onError int) []byte {
	var out []byte
	shifted := false
	for i := 0; i < len(s); {
		length, kind, code, ok := c.find(s, i)
		if !ok {
			if onError == 0 {
				panic(bz.InvalidW(strconv.Itoa(i), "不正な値です", CodeCharNotConvertible))
			}
			if onError == 1 {
				if shifted {
					out = append(out, byte(c.si))
					shifted = false
				}
				out = append(out, subChar)
			}
			i++
			continue
		}
		if kind == 'S' {
			if shifted {
				out = append(out, byte(c.si))
				shifted = false
			}
			out = append(out, byte(code))
		} else {
			if c.stateful && !shifted {
				out = append(out, byte(c.so))
				shifted = true
			}
			out = append(out, byte(code>>8), byte(code&0xFF))
		}
		i += length
	}
	if shifted {
		out = append(out, byte(c.si))
	}
	return out
}

// decode は onError 0 エラー・1 U+FFFD・2 読み飛ばす。
func (c *codec) decode(d []byte, onError int) string {
	var out []rune
	shifted := false
	n := len(d)
	bad := func(pos, length int) int {
		if onError == 0 {
			panic(bz.InvalidW(strconv.Itoa(pos), "不正な値です", CodeBadBytes))
		}
		if onError == 1 {
			out = append(out, fffd)
		}
		return length
	}
	for i := 0; i < n; {
		b := int(d[i])
		if c.stateful {
			if !shifted && b == c.so {
				shifted = true
				i++
				continue
			}
			if b == c.si {
				shifted = false
				i++
				continue
			}
		}
		_, inS := c.sdec[b]
		if shifted || (!c.stateful && c.leads[b] && !inS) {
			if i+1 >= n {
				i += bad(i, 1)
				continue
			}
			cps, ok := c.ddec[b<<8|int(d[i+1])]
			if !ok {
				i += bad(i, 2)
			} else {
				out = append(out, cps...)
				i += 2
			}
			continue
		}
		cps, ok := c.sdec[b]
		if !ok {
			i += bad(i, 1)
		} else {
			out = append(out, cps...)
			i++
		}
	}
	if shifted && onError == 0 {
		panic(bz.InvalidW(strconv.Itoa(n), "不正な値です", CodeBadBytes))
	}
	return string(out)
}

// ---------------------------------------------------------------- EBCDIC の表（tables.go）

func parseCps(tok string) []rune {
	var out []rune
	for _, x := range strings.Split(tok, "+") {
		v, _ := strconv.ParseInt(x, 16, 32)
		out = append(out, rune(v))
	}
	return out
}

type dbItem struct {
	cps  []rune
	flag int
}

type dbTable struct {
	order []int // コードの出現順（辞書の挿入順）
	m     map[int][]dbItem
}

func (t *dbTable) set(code int, items []dbItem) {
	if _, ok := t.m[code]; !ok {
		t.order = append(t.order, code)
	}
	t.m[code] = items
}

func (t *dbTable) del(code int) {
	if _, ok := t.m[code]; ok {
		delete(t.m, code)
		for i, c := range t.order {
			if c == code {
				t.order = append(t.order[:i], t.order[i+1:]...)
				break
			}
		}
	}
}

type ebcdicData struct {
	sb map[int][]entry
	db map[int]*dbTable
	cc map[int]map[string]string
}

func buildEbcdic() *ebcdicData {
	d := &ebcdicData{sb: map[int][]entry{}, db: map[int]*dbTable{}, cc: map[int]map[string]string{}}
	var curKind string
	var curNum int
	deltaSeen := map[int]bool{}
	for _, line := range strings.Split(ebcdicText, "\n") {
		if line == "" || line[0] == '#' {
			continue
		}
		if line[0] == '[' {
			end := strings.Index(line, "]")
			head := strings.Fields(line[1:end])
			rest := strings.Fields(line[end+1:])
			curKind = head[0]
			curNum, _ = strconv.Atoi(head[1])
			switch curKind {
			case "sbcs":
				d.sb[curNum] = nil
			case "dbcs":
				if curNum == 930 {
					d.db[930] = &dbTable{m: map[int][]dbItem{}}
				} else {
					t := &dbTable{m: map[int][]dbItem{}}
					for _, code := range d.db[930].order {
						t.set(code, append([]dbItem(nil), d.db[930].m[code]...))
					}
					d.db[1390] = t
					deltaSeen = map[int]bool{}
				}
			default:
				spec := map[string]string{}
				for _, x := range rest {
					kv := strings.SplitN(x, "=", 2)
					spec[kv[0]] = kv[1]
				}
				d.cc[curNum] = spec
			}
			continue
		}
		f := strings.Fields(line)
		if curKind == "sbcs" {
			a, _ := strconv.ParseInt(f[0], 16, 32)
			fl, _ := strconv.Atoi(f[2])
			d.sb[curNum] = append(d.sb[curNum], entry{int(a), parseCps(f[1]), fl})
			continue
		}
		t := d.db[curNum]
		if line[0] == '-' {
			v, _ := strconv.ParseInt(line[1:], 16, 32)
			t.del(int(v))
			continue
		}
		a, _ := strconv.ParseInt(f[0], 16, 32)
		cps := parseCps(f[1])
		n, _ := strconv.Atoi(f[2])
		fl, _ := strconv.Atoi(f[3])
		for k := 0; k < n; k++ {
			c := int(a) + k
			if curNum == 1390 && !deltaSeen[c] {
				deltaSeen[c] = true
				t.set(c, nil)
			}
			shifted := make([]rune, len(cps))
			for i, x := range cps {
				shifted[i] = x + rune(k)
			}
			if _, ok := t.m[c]; !ok {
				t.order = append(t.order, c)
			}
			t.m[c] = append(t.m[c], dbItem{shifted, fl})
		}
	}
	return d
}

var (
	ebcdicOnce sync.Once
	ebcdicTab  *ebcdicData
	codecMu    sync.Mutex
	codecs     = map[int]*codec{}
)

var ccsids = []int{37, 290, 930, 939, 1390, 1399}

// ebcdicCodec は CCSID の表（37・290・930・939・1390・1399 以外は !INVALID）。最初に使うときに表を読む。
func ebcdicCodec(ccsid int) *codec {
	ok := false
	for _, x := range ccsids {
		if x == ccsid {
			ok = true
		}
	}
	if !ok {
		panic(bz.Invalid("CCSID が不正です", comcodes.CodeBadEnum))
	}
	codecMu.Lock()
	defer codecMu.Unlock()
	if c, ok := codecs[ccsid]; ok {
		return c
	}
	ebcdicOnce.Do(func() { ebcdicTab = buildEbcdic() })
	spec := ebcdicTab.cc[ccsid]
	sbN, _ := strconv.Atoi(spec["sbcs"])
	var dent []entry
	so, si := -1, -1
	if spec["dbcs"] != "-" {
		dn, _ := strconv.Atoi(spec["dbcs"])
		t := ebcdicTab.db[dn]
		for _, code := range t.order {
			for _, it := range t.m[code] {
				dent = append(dent, entry{code, it.cps, it.flag})
			}
		}
		so, si = 0x0E, 0x0F
	}
	c := newCodec(ebcdicTab.sb[sbN], dent, so, si)
	codecs[ccsid] = c
	return c
}

// ---------------------------------------------------------------- 利用者の表

const hexDigits = "0123456789abcdefABCDEF"

func hexTok(tok string, n int) (int, bool) {
	if len(tok) != n {
		return 0, false
	}
	for i := 0; i < len(tok); i++ {
		if strings.IndexByte(hexDigits, tok[i]) < 0 {
			return 0, false
		}
	}
	v, _ := strconv.ParseInt(tok, 16, 32)
	return int(v), true
}

var (
	customMu    sync.Mutex
	customCache = map[string]*codec{}
)

// parseCustom は利用者の変換表を codec にする（同じ表の読み直しを省く記憶つき）。
func parseCustom(table string) *codec {
	customMu.Lock()
	c, ok := customCache[table]
	customMu.Unlock()
	if ok {
		return c
	}
	c = parseCustomUncached(table)
	customMu.Lock()
	if len(customCache) > 16 {
		customCache = map[string]*codec{}
	}
	customCache[table] = c
	customMu.Unlock()
	return c
}

// parseCustomUncached の書き方: so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1。
// s: は 1 バイト・d: は 2 バイト。|1 は Unicode→バイトだけ、|3 はバイト→Unicode だけ（省略は往復）。誤りは !INVALID@table:何番目（1 始まり）。
func parseCustomUncached(table string) *codec {
	var items []string
	if table != "" {
		items = strings.Split(table, ";")
	}
	if len(items) > maxTable {
		panic(bz.RangeErr("変換表の項目が多すぎます", CodeTableTooLarge))
	}
	so, si := -1, -1
	var sent, dent []entry
	seenS, seenD := map[int]bool{}, map[int]bool{}
	for n, item := range items {
		where := "table:" + strconv.Itoa(n+1)
		if strings.HasPrefix(item, "so=") || strings.HasPrefix(item, "si=") {
			v, ok := hexTok(item[3:], 2)
			if !ok {
				panic(bz.InvalidW(where, "", CodeBadConversionTable))
			}
			if item[:2] == "so" {
				if so >= 0 {
					panic(bz.InvalidW(where, "", CodeBadConversionTable))
				}
				so = v
			} else {
				if si >= 0 {
					panic(bz.InvalidW(where, "", CodeBadConversionTable))
				}
				si = v
			}
			continue
		}
		ir := []rune(item)
		if len(ir) < 3 || ir[1] != ':' || (ir[0] != 's' && ir[0] != 'd') || !strings.Contains(item, "=") {
			panic(bz.InvalidW(where, "", CodeBadConversionTable))
		}
		kind := ir[0]
		rest := string(ir[2:])
		eq := strings.Index(rest, "=")
		left, right := rest[:eq], rest[eq+1:]
		flag := 0
		if i := strings.Index(right, "|"); i >= 0 {
			fl := right[i+1:]
			right = right[:i]
			if fl != "0" && fl != "1" && fl != "3" {
				panic(bz.InvalidW(where, "", CodeBadConversionTable))
			}
			flag, _ = strconv.Atoi(fl)
		}
		w := 2
		if kind == 'd' {
			w = 4
		}
		code, ok := hexTok(left, w)
		if !ok || !strings.HasPrefix(right, "U+") {
			panic(bz.InvalidW(where, "", CodeBadConversionTable))
		}
		var cps []rune
		for _, h := range strings.Split(right[2:], "+") {
			var v int
			ok := false
			if len(h) >= 4 && len(h) <= 6 {
				v, ok = hexTok(h, len(h))
			}
			if !ok || v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF) {
				panic(bz.InvalidW(where, "", CodeBadConversionTable))
			}
			cps = append(cps, rune(v))
		}
		if len(cps) > 2 {
			panic(bz.InvalidW(where, "", CodeBadConversionTable))
		}
		seen := seenS
		if kind == 'd' {
			seen = seenD
		}
		if flag == 0 || flag == 3 {
			if seen[code] {
				panic(bz.InvalidW(where, "", CodeBadConversionTable))
			}
			seen[code] = true
		}
		e := entry{code, cps, flag}
		if kind == 's' {
			sent = append(sent, e)
		} else {
			dent = append(dent, e)
		}
	}
	if (so < 0) != (si < 0) || (so >= 0 && so == si) {
		panic(bz.InvalidW("table:so", "", CodeBadConversionTable))
	}
	sbytes := map[int]bool{}
	for _, e := range sent {
		sbytes[e.code] = true
	}
	if so >= 0 && (sbytes[so] || sbytes[si]) {
		panic(bz.InvalidW("table:so", "", CodeBadConversionTable))
	}
	if so < 0 {
		for _, e := range dent {
			if sbytes[e.code>>8] {
				panic(bz.InvalidW("table:lead", "", CodeBadConversionTable))
			}
		}
	}
	return newCodec(sent, dent, so, si)
}
