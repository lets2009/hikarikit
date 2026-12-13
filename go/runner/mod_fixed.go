//go:build hikarikitrunner

package main

import (
	fx "mileage-techno.com/hikarikit/fixed"
)

// 固定長モジュール（fixed）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("fixed.width.byte_length", "string enum", "long", func(a args) (any, error) { return fx.WidthByteLength(a.s(0), a.i(1)) })
	addX("fixed.width.fits", "string long enum", "bool", func(a args) (any, error) { return fx.WidthFits(a.s(0), a.l(1), a.i(2)) })
	addX("fixed.width.truncate", "string long enum", "string", func(a args) (any, error) { return fx.WidthTruncate(a.s(0), a.l(1), a.i(2)) })
	addX("fixed.pad.ljust", "string long string enum enum", "string", func(a args) (any, error) {
		return fx.PadLjust(a.s(0), a.l(1), a.s(2), a.i(3), a.i(4))
	})
	addX("fixed.pad.rjust", "string long string enum enum", "string", func(a args) (any, error) {
		return fx.PadRjust(a.s(0), a.l(1), a.s(2), a.i(3), a.i(4))
	})
	addX("fixed.pad.zero_pad", "long long enum", "string", func(a args) (any, error) { return fx.PadZeroPad(a.l(0), a.l(1), a.i(2)) })
	addX("fixed.record.record_length", "string", "long", func(a args) (any, error) { return fx.RecordRecordLength(a.s(0)) })
	addX("fixed.record.split", "string string", "table", func(a args) (any, error) { return fx.RecordSplit(a.s(0), a.s(1)) })
	addX("fixed.record.split_hex", "bytes string", "table", func(a args) (any, error) { return fx.RecordSplitHex(a.y(0), a.s(1)) })
	addX("fixed.record.join_hex", "string table", "bytes", func(a args) (any, error) { return fx.RecordJoinHex(a.s(0), a.t(1)) })
	addX("fixed.record.join", "string table", "string", func(a args) (any, error) { return fx.RecordJoin(a.s(0), a.t(1)) })
}
