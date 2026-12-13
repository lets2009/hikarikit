//go:build hikarikitrunner

package main

import (
	df "mileage-techno.com/hikarikit/decimal_format"
)

// 10 進の形式モジュール（decimal_format）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("decimal_format.packed.encode", "long int bool enum enum", "bytes", func(a args) (any, error) {
		return df.PackedEncode(a.l(0), a.i(1), a.b(2), a.i(3), a.i(4))
	})
	addX("decimal_format.packed.decode", "bytes enum bool", "long", func(a args) (any, error) {
		return df.PackedDecode(a.y(0), a.i(1), a.b(2))
	})
	addX("decimal_format.packed.is_valid", "bytes enum bool", "bool", func(a args) (any, error) {
		return df.PackedIsValid(a.y(0), a.i(1), a.b(2))
	})
	addX("decimal_format.zoned.encode", "long int bool enum enum enum", "bytes", func(a args) (any, error) {
		return df.ZonedEncode(a.l(0), a.i(1), a.b(2), a.i(3), a.i(4), a.i(5))
	})
	addX("decimal_format.zoned.decode", "bytes enum bool", "long", func(a args) (any, error) {
		return df.ZonedDecode(a.y(0), a.i(1), a.b(2))
	})
	addX("decimal_format.zoned.is_valid", "bytes enum bool", "bool", func(a args) (any, error) {
		return df.ZonedIsValid(a.y(0), a.i(1), a.b(2))
	})
	addX("decimal_format.binary.size", "int enum", "int", func(a args) (any, error) { return df.BinarySize(a.i(0), a.i(1)) })
	addX("decimal_format.binary.encode", "long int bool enum enum enum", "bytes", func(a args) (any, error) {
		return df.BinaryEncode(a.l(0), a.i(1), a.b(2), a.i(3), a.i(4), a.i(5))
	})
	addX("decimal_format.binary.decode", "bytes int bool enum enum bool", "long", func(a args) (any, error) {
		return df.BinaryDecode(a.y(0), a.i(1), a.b(2), a.i(3), a.i(4), a.b(5))
	})
}
