//go:build hikarikitrunner

package main

import (
	e "mileage-techno.com/hikarikit/encoding"
)

// 文字コードモジュール（encoding）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("encoding.convert.apply_replace_table", "string string", "string", func(a args) (any, error) { return e.ConvertApplyReplaceTable(a.s(0), a.s(1)) })
	addX("encoding.utf8.encode", "string", "bytes", func(a args) (any, error) { return e.Utf8Encode(a.s(0)) })
	addX("encoding.utf8.decode", "bytes", "string", func(a args) (any, error) { return e.Utf8Decode(a.y(0)) })
	addX("encoding.utf8.is_valid", "bytes", "bool", func(a args) (any, error) { return e.Utf8IsValid(a.y(0)) })
	addX("encoding.utf16.encode", "string enum bool", "bytes", func(a args) (any, error) { return e.Utf16Encode(a.s(0), a.i(1), a.b(2)) })
	addX("encoding.utf16.decode", "bytes enum", "string", func(a args) (any, error) { return e.Utf16Decode(a.y(0), a.i(1)) })
	addX("encoding.bom.detect", "bytes", "string", func(a args) (any, error) { return e.BomDetect(a.y(0)) })
	addX("encoding.bom.strip", "bytes", "bytes", func(a args) (any, error) { return e.BomStrip(a.y(0)) })
	addX("encoding.cp932.encode", "string enum string", "bytes", func(a args) (any, error) { return e.Cp932Encode(a.s(0), a.i(1), a.s(2)) })
	addX("encoding.cp932.find_unconvertible", "string string", "long", func(a args) (any, error) { return e.Cp932FindUnconvertible(a.s(0), a.s(1)) })
	addX("encoding.cp932.decode", "bytes enum", "string", func(a args) (any, error) { return e.Cp932Decode(a.y(0), a.i(1)) })
	addX("encoding.ebcdic.encode", "string enum enum", "bytes", func(a args) (any, error) { return e.EbcdicEncode(a.s(0), a.i(1), a.i(2)) })
	addX("encoding.ebcdic.decode", "bytes enum enum", "string", func(a args) (any, error) { return e.EbcdicDecode(a.y(0), a.i(1), a.i(2)) })
	addX("encoding.ebcdic.find_unconvertible", "string enum", "long", func(a args) (any, error) { return e.EbcdicFindUnconvertible(a.s(0), a.i(1)) })
	addX("encoding.ebcdic.is_valid", "bytes enum", "bool", func(a args) (any, error) { return e.EbcdicIsValid(a.y(0), a.i(1)) })
	addX("encoding.custom.check_table", "string", "long", func(a args) (any, error) { return e.CustomCheckTable(a.s(0)) })
	addX("encoding.custom.encode", "string string enum", "bytes", func(a args) (any, error) { return e.CustomEncode(a.s(0), a.s(1), a.i(2)) })
	addX("encoding.custom.decode", "bytes string enum", "string", func(a args) (any, error) { return e.CustomDecode(a.y(0), a.s(1), a.i(2)) })
}
