package text

import "strings"

// Kana の変換対象を選ぶフラグ（ToHankaku・ToZenkaku の flags）。
const (
	// Alnum は英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9）。
	Alnum = 1
	// Symbol は英数字以外の記号（！-～ ⇔ !-~。＼⇔\、～⇔~ のとおりコード位置で対応）。
	Symbol = 2
	// Space は空白（全角空白 U+3000 ⇔ 半角空白）。
	Space = 4
	// KanaFlag はカタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ）。
	KanaFlag = 8
	// All は全部。
	All = Alnum | Symbol | Space | KanaFlag
)

// fullOfHalf は U+FF61〜U+FF9D の半角カナに対応する全角の文字。
var fullOfHalf = []rune("。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン")

const (
	halfDakuten    = 'ﾞ'
	halfHandakuten = 'ﾟ'
)

func isASCIILetterOrDigit(c rune) bool {
	return (c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
}

// halfOf は全角の文字に対応する半角カナ（U+FF61〜U+FF9D）。無ければ 0。
func halfOf(full rune) rune {
	for i, r := range fullOfHalf {
		if r == full {
			return rune(0xFF61 + i)
		}
	}
	return 0
}

// halfKana は全角カナを半角にする。濁点つきは 2 文字。変換できなければ ok=false。
func halfKana(c rune) (string, bool) {
	if h := halfOf(c); h != 0 {
		return string(h), true
	}
	switch c {
	case 0x30F4:
		return "ｳﾞ", true // ヴ
	case 0x30F7:
		return "ﾜﾞ", true // ヷ
	case 0x30FA:
		return "ｦﾞ", true // ヺ
	case 0x309B, 0x3099: // ゛ と結合用の濁点
		return string(rune(halfDakuten)), true
	case 0x309C, 0x309A: // ゜ と結合用の半濁点
		return string(rune(halfHandakuten)), true
	}
	// ガ〜ド（カ〜トの次の文字）、バ〜ボ・パ〜ポ
	if c >= 0x30AC && c <= 0x30C9 && isVoicedKa(c) {
		return string(halfOf(c-1)) + "ﾞ", true
	}
	if c >= 0x30CF && c <= 0x30DD {
		k := (c - 0x30CF) % 3
		base := c - k
		if k == 1 {
			return string(halfOf(base)) + "ﾞ", true
		}
		return string(halfOf(base)) + "ﾟ", true // k == 2（k == 0 は上で処理済みの清音）
	}
	return "", false
}

// isVoicedKa はカ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド）。
func isVoicedKa(c rune) bool {
	if c <= 0x30C2 {
		return (c-0x30AB)%2 == 1
	}
	return c == 0x30C5 || c == 0x30C7 || c == 0x30C9
}

// combine は半角カナ＋濁点・半濁点を 1 文字の全角にできればその文字、できなければ 0。
func combine(half, mark rune) rune {
	i := int(half) - 0xFF61
	if i < 0 || i >= len(fullOfHalf) {
		return 0
	}
	full := fullOfHalf[i]
	if mark == halfDakuten {
		switch full {
		case 0x30A6:
			return 0x30F4 // ウ → ヴ
		case 0x30EF:
			return 0x30F7 // ワ → ヷ
		case 0x30F2:
			return 0x30FA // ヲ → ヺ
		}
		if (full >= 0x30AB && full <= 0x30C1 && (full-0x30AB)%2 == 0) ||
			full == 0x30C4 || full == 0x30C6 || full == 0x30C8 {
			return full + 1
		}
		if full >= 0x30CF && full <= 0x30DB && (full-0x30CF)%3 == 0 {
			return full + 1
		}
	} else { // 半濁点
		if full >= 0x30CF && full <= 0x30DB && (full-0x30CF)%3 == 0 {
			return full + 2
		}
	}
	return 0
}

// ToHankaku は全角を半角にする。flags は Alnum・Symbol・Space・KanaFlag の組み合わせ。
// 変換の対象でない文字（漢字など）はそのまま残す。
func ToHankaku(s string, flags int) string {
	var sb strings.Builder
	for _, c := range s {
		switch {
		case c >= 0xFF01 && c <= 0xFF5E:
			a := c - 0xFEE0
			alnum := isASCIILetterOrDigit(a)
			if (alnum && flags&Alnum != 0) || (!alnum && flags&Symbol != 0) {
				sb.WriteRune(a)
				continue
			}
		case c == 0x3000:
			if flags&Space != 0 {
				sb.WriteByte(' ')
				continue
			}
		case flags&KanaFlag != 0:
			if h, ok := halfKana(c); ok {
				sb.WriteString(h)
				continue
			}
		}
		sb.WriteRune(c)
	}
	return sb.String()
}

// ToZenkaku は半角を全角にする。flags は Alnum・Symbol・Space・KanaFlag の組み合わせ。
// ｶﾞ のような 2 文字は 1 文字にまとめる。
func ToZenkaku(s string, flags int) string {
	rs := []rune(s)
	var sb strings.Builder
	for i := 0; i < len(rs); i++ {
		c := rs[i]
		switch {
		case c >= 0x21 && c <= 0x7E:
			alnum := isASCIILetterOrDigit(c)
			if (alnum && flags&Alnum != 0) || (!alnum && flags&Symbol != 0) {
				sb.WriteRune(c + 0xFEE0)
				continue
			}
		case c == ' ':
			if flags&Space != 0 {
				sb.WriteRune('　')
				continue
			}
		case flags&KanaFlag != 0 && c >= 0xFF61 && c <= 0xFF9D:
			if i+1 < len(rs) {
				if m := rs[i+1]; m == halfDakuten || m == halfHandakuten {
					if comb := combine(c, m); comb != 0 {
						sb.WriteRune(comb)
						i++
						continue
					}
				}
			}
			sb.WriteRune(fullOfHalf[c-0xFF61])
			continue
		case flags&KanaFlag != 0 && c == halfDakuten:
			sb.WriteRune('゛')
			continue
		case flags&KanaFlag != 0 && c == halfHandakuten:
			sb.WriteRune('゜')
			continue
		}
		sb.WriteRune(c)
	}
	return sb.String()
}

// HiraganaToKatakana はひらがなをカタカナにする（ぁ〜ゖ、ゝゞ）。半角カナにはしない。
func HiraganaToKatakana(s string) string {
	return strings.Map(hiraToKata, s)
}

// KatakanaToHiragana はカタカナをひらがなにする（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま。
func KatakanaToHiragana(s string) string {
	return strings.Map(func(c rune) rune {
		if (c >= 0x30A1 && c <= 0x30F6) || c == 0x30FD || c == 0x30FE {
			return c - 0x60
		}
		return c
	}, s)
}

func hiraToKata(c rune) rune {
	if (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E {
		return c + 0x60
	}
	return c
}
