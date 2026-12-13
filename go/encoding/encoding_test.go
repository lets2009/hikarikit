package hkencoding

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"encoding.convert.apply_replace_table": fn("string string", "string", func(a A) (any, error) { return ConvertApplyReplaceTable(a.S(0), a.S(1)) }),
	"encoding.utf8.encode":                 fn("string", "bytes", func(a A) (any, error) { return Utf8Encode(a.S(0)) }),
	"encoding.utf8.decode":                 fn("bytes", "string", func(a A) (any, error) { return Utf8Decode(a.Y(0)) }),
	"encoding.utf8.is_valid":               fn("bytes", "bool", func(a A) (any, error) { return Utf8IsValid(a.Y(0)) }),
	"encoding.utf16.encode":                fn("string enum bool", "bytes", func(a A) (any, error) { return Utf16Encode(a.S(0), a.I(1), a.B(2)) }),
	"encoding.utf16.decode":                fn("bytes enum", "string", func(a A) (any, error) { return Utf16Decode(a.Y(0), a.I(1)) }),
	"encoding.bom.detect":                  fn("bytes", "string", func(a A) (any, error) { return BomDetect(a.Y(0)) }),
	"encoding.bom.strip":                   fn("bytes", "bytes", func(a A) (any, error) { return BomStrip(a.Y(0)) }),
	"encoding.cp932.encode":                fn("string enum string", "bytes", func(a A) (any, error) { return Cp932Encode(a.S(0), a.I(1), a.S(2)) }),
	"encoding.cp932.find_unconvertible":    fn("string string", "long", func(a A) (any, error) { return Cp932FindUnconvertible(a.S(0), a.S(1)) }),
	"encoding.cp932.decode":                fn("bytes enum", "string", func(a A) (any, error) { return Cp932Decode(a.Y(0), a.I(1)) }),
	"encoding.ebcdic.encode":               fn("string enum enum", "bytes", func(a A) (any, error) { return EbcdicEncode(a.S(0), a.I(1), a.I(2)) }),
	"encoding.ebcdic.decode":               fn("bytes enum enum", "string", func(a A) (any, error) { return EbcdicDecode(a.Y(0), a.I(1), a.I(2)) }),
	"encoding.ebcdic.find_unconvertible":   fn("string enum", "long", func(a A) (any, error) { return EbcdicFindUnconvertible(a.S(0), a.I(1)) }),
	"encoding.ebcdic.is_valid":             fn("bytes enum", "bool", func(a A) (any, error) { return EbcdicIsValid(a.Y(0), a.I(1)) }),
	"encoding.custom.check_table":          fn("string", "long", func(a A) (any, error) { return CustomCheckTable(a.S(0)) }),
	"encoding.custom.encode":               fn("string string enum", "bytes", func(a A) (any, error) { return CustomEncode(a.S(0), a.S(1), a.I(2)) }),
	"encoding.custom.decode":               fn("bytes string enum", "string", func(a A) (any, error) { return CustomDecode(a.Y(0), a.S(1), a.I(2)) }),
}

func TestVectors(t *testing.T) {
	if len(fns) != 18 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	tables := []string{"encoding_utf.tsv", "encoding_cp932.tsv", "encoding_ebcdic.tsv", "encoding_custom.tsv"}
	if n := vectors.CheckWire(t, tables, fns, 1, nil); n < 1000 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}
