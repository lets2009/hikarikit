//go:build hikarikitrunner

package main

import (
	m "mileage-techno.com/hikarikit/migrate"
)

// データ移行・変換モジュール（migrate）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("migrate.convert.apply", "table table string", "table", func(a args) (any, error) { return m.ConvertApply(a.t(0), a.t(1), a.s(2)) })
	addX("migrate.convert.apply_column", "table int string list:string string", "table", func(a args) (any, error) {
		return m.ConvertApplyColumn(a.t(0), a.i(1), a.s(2), a.sl(3), a.s(4))
	})
	addX("migrate.convert.check_defs", "table int", "int", func(a args) (any, error) { return m.ConvertCheckDefs(a.t(0), a.i(1)) })
	addX("migrate.convert.errors", "table table string", "table", func(a args) (any, error) { return m.ConvertErrors(a.t(0), a.t(1), a.s(2)) })
	addX("migrate.convert.find_overflow", "table table string", "table", func(a args) (any, error) {
		return m.ConvertFindOverflow(a.t(0), a.t(1), a.s(2))
	})
	addX("migrate.convert.kinds", "", "list:string", func(a args) (any, error) { return m.ConvertKinds() })
	addX("migrate.convert.value", "string string list:string", "string", func(a args) (any, error) {
		return m.ConvertValue(a.s(0), a.s(1), a.sl(2))
	})
	addX("migrate.value.fit_decimal", "string int int enum", "string", func(a args) (any, error) {
		return m.ValueFitDecimal(a.s(0), a.i(1), a.i(2), a.i(3))
	})
	addX("migrate.value.fit_int", "string int bool", "string", func(a args) (any, error) { return m.ValueFitInt(a.s(0), a.i(1), a.b(2)) })
	addX("migrate.value.fit_text", "string int enum enum", "string", func(a args) (any, error) {
		return m.ValueFitText(a.s(0), a.i(1), a.i(2), a.i(3))
	})
	addX("migrate.value.is_blank", "string", "bool", func(a args) (any, error) { return m.ValueIsBlank(a.s(0)) })
	addX("migrate.value.length", "string enum", "int", func(a args) (any, error) { return m.ValueLength(a.s(0), a.i(1)) })
	addX("migrate.value.pad", "string int string enum", "string", func(a args) (any, error) {
		return m.ValuePad(a.s(0), a.i(1), a.s(2), a.i(3))
	})
	addX("migrate.value.parse_bool", "string", "bool", func(a args) (any, error) {
		r, err := m.ValueParseBool(a.s(0))
		if r == nil {
			return nil, err
		}
		return *r, err
	})
	addX("migrate.value.parse_number", "string enum", "string", func(a args) (any, error) { return m.ValueParseNumber(a.s(0), a.i(1)) })
	addX("migrate.value.set_scale", "string int enum", "string", func(a args) (any, error) {
		return m.ValueSetScale(a.s(0), a.i(1), a.i(2))
	})
	addX("migrate.value.split_part", "string string int", "string", func(a args) (any, error) {
		return m.ValueSplitPart(a.s(0), a.s(1), a.i(2))
	})
	addX("migrate.value.substr", "string int int", "string", func(a args) (any, error) { return m.ValueSubstr(a.s(0), a.i(1), a.i(2)) })
}
