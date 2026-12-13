package hkencoding

import (
	"strconv"
	"strings"
	"sync"
)

// CP932（Windows の Shift_JIS）の表と 1 文字の変換。表は tables.go から最初に使うときに 1 回だけ読む。
//
// 2 バイト文字は表（バイト列 → Unicode の BMP の 1 文字）。1 バイト文字は規則: 00〜7F はそのまま、A1〜DF は U+FF61〜FF9F。
// 80・A0・FD〜FF は使わない。同じ字が複数のコードに当たるときは「JIS の区（81〜84・88〜EA）→ NEC 13 区（87）→
// IBM 拡張（FA〜FC）→ NEC 選定 IBM 拡張（ED・EE）」の順で最初のものを書き込みに使う（Windows の変換と同じ）。

var (
	cp932Once sync.Once
	cp932Dec  [0x10000]uint16 // 2 バイトのコード → Unicode（0 は無し）
	cp932Enc  [0x10000]uint16 // Unicode → 2 バイトのコード（0 は無し）
)

func cp932Rank(code int) int {
	a := code >> 8
	switch {
	case a == 0x87:
		return 1
	case a >= 0xFA && a <= 0xFC:
		return 2
	case a == 0xED || a == 0xEE:
		return 3
	}
	return 0
}

func loadCp932() {
	for _, line := range strings.Split(cp932Text, "\n") {
		if line == "" || line[0] == '#' {
			continue
		}
		f := strings.Fields(line)
		code, _ := strconv.ParseInt(f[0], 16, 32)
		uni, _ := strconv.ParseInt(f[1], 16, 32)
		n, _ := strconv.Atoi(f[2])
		for k := 0; k < n; k++ {
			cp932Dec[int(code)+k] = uint16(int(uni) + k)
		}
	}
	for code := 0; code < 0x10000; code++ {
		u := cp932Dec[code]
		if u == 0 {
			continue
		}
		old := int(cp932Enc[u])
		if old == 0 || cp932Rank(code) < cp932Rank(old) || (cp932Rank(code) == cp932Rank(old) && code < old) {
			cp932Enc[u] = uint16(code)
		}
	}
}

func cp932Tables() { cp932Once.Do(loadCp932) }

// Cp932EncodeChar は 1 文字 → CP932 のバイト列（表せなければ ok=false）。
func Cp932EncodeChar(c rune) ([]byte, bool) {
	if c < 0x80 {
		return []byte{byte(c)}, true
	}
	if c >= 0xFF61 && c <= 0xFF9F {
		return []byte{byte(c - 0xFF61 + 0xA1)}, true
	}
	cp932Tables()
	if c > 0xFFFF {
		return nil, false
	}
	code := cp932Enc[c]
	if code == 0 {
		return nil, false
	}
	return []byte{byte(code >> 8), byte(code & 0xFF)}, true
}

// Cp932CharWidth は CP932 のバイト数（1 か 2）。表せない文字は ok=false。
func Cp932CharWidth(c rune) (int, bool) {
	if c < 0x80 || (c >= 0xFF61 && c <= 0xFF9F) {
		return 1, true
	}
	cp932Tables()
	if c <= 0xFFFF && cp932Enc[c] != 0 {
		return 2, true
	}
	return 0, false
}

func cp932IsLead(b byte) bool  { return (b >= 0x81 && b <= 0x9F) || (b >= 0xE0 && b <= 0xFC) }
func cp932IsTrail(b byte) bool { return (b >= 0x40 && b <= 0x7E) || (b >= 0x80 && b <= 0xFC) }

// Cp932DecodeAt は data[i:] の先頭の 1 文字を読む。戻りは (文字, 読めたか, 使うバイト数)。読めないときの使うバイト数は読み飛ばす長さ。
func Cp932DecodeAt(data []byte, i int) (rune, bool, int) {
	b := data[i]
	switch {
	case b < 0x80:
		return rune(b), true, 1
	case b >= 0xA1 && b <= 0xDF:
		return rune(b-0xA1) + 0xFF61, true, 1
	case cp932IsLead(b):
		if i+1 >= len(data) {
			return 0, false, 1
		}
		t := data[i+1]
		if !cp932IsTrail(t) {
			return 0, false, 1
		}
		cp932Tables()
		u := cp932Dec[int(b)<<8|int(t)]
		if u == 0 {
			return 0, false, 2
		}
		return rune(u), true, 2
	}
	return 0, false, 1
}
