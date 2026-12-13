package fixed

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"fixed.width.byte_length": fn("string enum", "long", func(a A) (any, error) { return WidthByteLength(a.S(0), a.I(1)) }),
	"fixed.width.fits":        fn("string long enum", "bool", func(a A) (any, error) { return WidthFits(a.S(0), a.L(1), a.I(2)) }),
	"fixed.width.truncate":    fn("string long enum", "string", func(a A) (any, error) { return WidthTruncate(a.S(0), a.L(1), a.I(2)) }),
	"fixed.pad.ljust": fn("string long string enum enum", "string", func(a A) (any, error) {
		return PadLjust(a.S(0), a.L(1), a.S(2), a.I(3), a.I(4))
	}),
	"fixed.pad.rjust": fn("string long string enum enum", "string", func(a A) (any, error) {
		return PadRjust(a.S(0), a.L(1), a.S(2), a.I(3), a.I(4))
	}),
	"fixed.pad.zero_pad":         fn("long long enum", "string", func(a A) (any, error) { return PadZeroPad(a.L(0), a.L(1), a.I(2)) }),
	"fixed.record.record_length": fn("string", "long", func(a A) (any, error) { return RecordRecordLength(a.S(0)) }),
	"fixed.record.split":         fn("string string", "table", func(a A) (any, error) { return RecordSplit(a.S(0), a.S(1)) }),
	"fixed.record.split_hex":     fn("bytes string", "table", func(a A) (any, error) { return RecordSplitHex(a.Y(0), a.S(1)) }),
	"fixed.record.join_hex":      fn("string table", "bytes", func(a A) (any, error) { return RecordJoinHex(a.S(0), a.T(1)) }),
	"fixed.record.join":          fn("string table", "string", func(a A) (any, error) { return RecordJoin(a.S(0), a.T(1)) }),
}

func TestVectors(t *testing.T) {
	if len(fns) != 11 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	if n := vectors.CheckWire(t, []string{"fixed_width.tsv", "fixed_pad.tsv", "fixed_record.tsv"}, fns, 1, nil); n < 500 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}
