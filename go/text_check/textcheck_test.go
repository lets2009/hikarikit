package textcheck

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"text_check.kind.is_zenkaku_kana":         fn("string int", "bool", func(a A) (any, error) { return KindIsZenkakuKana(a.S(0), a.I(1)) }),
	"text_check.kind.is_hankaku_kana":         fn("string int", "bool", func(a A) (any, error) { return KindIsHankakuKana(a.S(0), a.I(1)) }),
	"text_check.kind.is_hiragana":             fn("string int", "bool", func(a A) (any, error) { return KindIsHiragana(a.S(0), a.I(1)) }),
	"text_check.kind.is_alnum":                fn("string enum", "bool", func(a A) (any, error) { return KindIsAlnum(a.S(0), a.I(1)) }),
	"text_check.kind.is_digits":               fn("string enum", "bool", func(a A) (any, error) { return KindIsDigits(a.S(0), a.I(1)) }),
	"text_check.kind.find_platform_dependent": fn("string", "long", func(a A) (any, error) { return KindFindPlatformDependent(a.S(0)) }),
	"text_check.kind.jis_level":               fn("string", "int", func(a A) (any, error) { return KindJisLevel(a.S(0)) }),
	"text_check.kind.is_jis_x0208":            fn("string int bool", "bool", func(a A) (any, error) { return KindIsJisX0208(a.S(0), a.I(1), a.B(2)) }),
	"text_check.kind.find_nonbmp":             fn("string", "long", func(a A) (any, error) { return KindFindNonbmp(a.S(0)) }),
	"text_check.kind.count_nonbmp":            fn("string", "long", func(a A) (any, error) { return KindCountNonbmp(a.S(0)) }),
	"text_check.kind.find_control":            fn("string int", "long", func(a A) (any, error) { return KindFindControl(a.S(0), a.I(1)) }),
	"text_check.kind.is_postal_code":          fn("string enum", "bool", func(a A) (any, error) { return KindIsPostalCode(a.S(0), a.I(1)) }),
	"text_check.kind.format_postal_code":      fn("string bool", "string", func(a A) (any, error) { return KindFormatPostalCode(a.S(0), a.B(1)) }),
	"text_check.kind.is_email":                fn("string bool", "bool", func(a A) (any, error) { return KindIsEmail(a.S(0), a.B(1)) }),
	"text_check.kind.is_kana_name":            fn("string enum enum", "bool", func(a A) (any, error) { return KindIsKanaName(a.S(0), a.I(1), a.I(2)) }),
	"text_check.clean.trim":                   fn("string enum enum", "string", func(a A) (any, error) { return CleanTrim(a.S(0), a.I(1), a.I(2)) }),
	"text_check.clean.squeeze_spaces":         fn("string enum enum", "string", func(a A) (any, error) { return CleanSqueezeSpaces(a.S(0), a.I(1), a.I(2)) }),
	"text_check.clean.normalize_newline":      fn("string enum", "string", func(a A) (any, error) { return CleanNormalizeNewline(a.S(0), a.I(1)) }),
	"text_check.clean.has_bom":                fn("string", "bool", func(a A) (any, error) { return CleanHasBom(a.S(0)) }),
	"text_check.clean.strip_bom":              fn("string", "string", func(a A) (any, error) { return CleanStripBom(a.S(0)) }),
	"text_check.clean.add_bom":                fn("string", "string", func(a A) (any, error) { return CleanAddBom(a.S(0)) }),
	"text_check.clean.remove_control":         fn("string int", "string", func(a A) (any, error) { return CleanRemoveControl(a.S(0), a.I(1)) }),
}

func TestVectors(t *testing.T) {
	if len(fns) != 22 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	if n := vectors.CheckWire(t, []string{"text_check_kind.tsv", "text_check_clean.tsv"}, fns, 1, nil); n < 1000 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}
