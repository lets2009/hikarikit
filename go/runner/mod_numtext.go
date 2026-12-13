//go:build hikarikitrunner

package main

import (
	nt "mileage-techno.com/hikarikit/numtext"
)

// 数の書き方モジュール（numtext）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("numtext.parse.amount", "string enum", "long", func(a args) (any, error) { return nt.ParseAmount(a.s(0), a.i(1)) })
	addX("numtext.parse.fixed", "string int enum", "long", func(a args) (any, error) { return nt.ParseFixed(a.s(0), a.i(1), a.i(2)) })
	addX("numtext.kanji.parse", "string", "long", func(a args) (any, error) { return nt.KanjiParse(a.s(0)) })
	addX("numtext.kanji.to_positional", "long", "string", func(a args) (any, error) { return nt.KanjiToPositional(a.l(0)) })
	addX("numtext.format.fixed", "long int bool", "string", func(a args) (any, error) { return nt.FormatFixed(a.l(0), a.i(1), a.b(2)) })
	addX("numtext.format.negative", "long enum", "string", func(a args) (any, error) { return nt.FormatNegative(a.l(0), a.i(1)) })
	addX("numtext.format.man_oku", "long enum", "string", func(a args) (any, error) { return nt.FormatManOku(a.l(0), a.i(1)) })
	addX("numtext.format.to_unit", "long enum int enum", "long", func(a args) (any, error) {
		return nt.FormatToUnit(a.l(0), a.i(1), a.i(2), a.i(3))
	})
	addX("numtext.format.from_unit", "long int enum enum", "long", func(a args) (any, error) {
		return nt.FormatFromUnit(a.l(0), a.i(1), a.i(2), a.i(3))
	})
	addX("numtext.fixed.rescale", "long int int enum", "long", func(a args) (any, error) {
		return nt.FixedRescale(a.l(0), a.i(1), a.i(2), a.i(3))
	})
}
