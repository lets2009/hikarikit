package bizcore

import "strings"

// Spec は spec（名前=値;名前=値）を読んだ結果（名前 → 値の文字列）。
type Spec map[string]string

// ParseSpec は spec を読む（書き方の誤りの場所は spec）。空の文字列は空の指定。空の要素（;;・末尾の ;）は読み飛ばす。
// 空白は取り除かない。= の無い要素・名前が空は !INVALID@spec。知らない名前・同じ名前が 2 回は !INVALID@名前。
// required の名前が無ければ !INVALID@名前。
func ParseSpec(text string, allowed []string, required []string) (Spec, error) {
	return ParseSpecAt(text, allowed, required, "spec")
}

// ParseSpecAt は ParseSpec で、書き方の誤りの場所を where にする。
func ParseSpecAt(text string, allowed []string, required []string, where string) (Spec, error) {
	out := Spec{}
	if text != "" {
		for _, part := range strings.Split(text, ";") {
			if part == "" {
				continue
			}
			i := strings.IndexByte(part, '=')
			if i <= 0 {
				return nil, InvalidW(where, "spec の書き方が不正です", CodeSpecSyntax)
			}
			name, value := part[:i], part[i+1:]
			if !contains(allowed, name) {
				return nil, InvalidW(name, "spec の名前が不正です", CodeSpecUnknownName)
			}
			if _, dup := out[name]; dup {
				return nil, InvalidW(name, "spec の名前が不正です", CodeSpecUnknownName)
			}
			out[name] = value
		}
	}
	for _, name := range required {
		if _, ok := out[name]; !ok {
			return nil, InvalidW(name, "spec に必要な名前がありません", CodeSpecMissingName)
		}
	}
	return out, nil
}

func contains(xs []string, s string) bool {
	for _, x := range xs {
		if x == s {
			return true
		}
	}
	return false
}

// Has は名前が指定されているか。
func (s Spec) Has(name string) bool { _, ok := s[name]; return ok }

// IntOpt は SpecInt の範囲・既定値。Lo・Hi・Default は nil なら無し。
// Default が nil で名前が無ければ !INVALID@名前。RangeIsError なら Hi を超えたときだけ !RANGE。
type IntOpt struct {
	Lo, Hi       *int64
	Default      *int64
	RangeIsError bool
}

// SpecInt は spec の整数。形・範囲の誤りは !INVALID@名前。
func SpecInt(s Spec, name string, o IntOpt) (int64, error) {
	v, ok := s[name]
	if !ok {
		if o.Default == nil {
			return 0, InvalidW(name, "spec に必要な名前がありません", CodeSpecMissingName)
		}
		return *o.Default, nil
	}
	return ParseASCIIInt(v, o.Lo, o.Hi, W(name), o.RangeIsError)
}

// SpecDecimal は spec の小数（10^scale 倍の整数）。無ければ def（nil なら !INVALID@名前）。
// 形の誤り・桁の超過は !INVALID@名前。maxIntDigits は 0 以下なら見ない。
func SpecDecimal(s Spec, name string, scale int, allowNeg bool, def *int64, maxIntDigits int) (int64, error) {
	v, ok := s[name]
	if !ok {
		if def == nil {
			return 0, InvalidW(name, "spec に必要な名前がありません", CodeSpecMissingName)
		}
		return *def, nil
	}
	return ParseDecimal(v, scale, allowNeg, W(name), maxIntDigits)
}

// SpecOrder は spec の中の名前を書いた順に返す（空の要素は読み飛ばす。ParseSpec が通った spec 用）。
// Spec は map なので、「書いた順に調べる」手本（Python の dict）の処理にはこれを使う。
func SpecOrder(text string) []string {
	var out []string
	if text == "" {
		return out
	}
	for _, part := range strings.Split(text, ";") {
		if part == "" {
			continue
		}
		if i := strings.IndexByte(part, '='); i > 0 {
			out = append(out, part[:i])
		}
	}
	return out
}
