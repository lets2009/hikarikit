package decimalformat

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"decimal_format.packed.encode": fn("long int bool enum enum", "bytes", func(a A) (any, error) {
		return PackedEncode(a.L(0), a.I(1), a.B(2), a.I(3), a.I(4))
	}),
	"decimal_format.packed.decode":   fn("bytes enum bool", "long", func(a A) (any, error) { return PackedDecode(a.Y(0), a.I(1), a.B(2)) }),
	"decimal_format.packed.is_valid": fn("bytes enum bool", "bool", func(a A) (any, error) { return PackedIsValid(a.Y(0), a.I(1), a.B(2)) }),
	"decimal_format.zoned.encode": fn("long int bool enum enum enum", "bytes", func(a A) (any, error) {
		return ZonedEncode(a.L(0), a.I(1), a.B(2), a.I(3), a.I(4), a.I(5))
	}),
	"decimal_format.zoned.decode":   fn("bytes enum bool", "long", func(a A) (any, error) { return ZonedDecode(a.Y(0), a.I(1), a.B(2)) }),
	"decimal_format.zoned.is_valid": fn("bytes enum bool", "bool", func(a A) (any, error) { return ZonedIsValid(a.Y(0), a.I(1), a.B(2)) }),
	"decimal_format.binary.size":    fn("int enum", "int", func(a A) (any, error) { return BinarySize(a.I(0), a.I(1)) }),
	"decimal_format.binary.encode": fn("long int bool enum enum enum", "bytes", func(a A) (any, error) {
		return BinaryEncode(a.L(0), a.I(1), a.B(2), a.I(3), a.I(4), a.I(5))
	}),
	"decimal_format.binary.decode": fn("bytes int bool enum enum bool", "long", func(a A) (any, error) {
		return BinaryDecode(a.Y(0), a.I(1), a.B(2), a.I(3), a.I(4), a.B(5))
	}),
}

func TestVectors(t *testing.T) {
	if len(fns) != 9 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	tables := []string{"decimal_format_packed.tsv", "decimal_format_zoned.tsv", "decimal_format_binary.tsv"}
	if n := vectors.CheckWire(t, tables, fns, 1, nil); n < 300 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}
