//go:build hikarikitrunner

package main

import (
	v "mileage-techno.com/hikarikit/validate"
)

// 値の検査モジュール（validate）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("validate.rule.check_rules", "table", "int", func(a args) (any, error) { return v.RuleCheckRules(a.t(0)) })
	addX("validate.rule.check_value", "string string list:string", "int", func(a args) (any, error) { return v.RuleCheckValue(a.s(0), a.s(1), a.sl(2)) })
	addX("validate.rule.reasons", "", "table", func(a args) (any, error) { return v.RuleReasons() })
	addX("validate.table.check", "table table string", "table", func(a args) (any, error) { return v.TableCheck(a.t(0), a.t(1), a.s(2)) })
	addX("validate.table.check_ref", "table list:string table list:string string", "table", func(a args) (any, error) { return v.TableCheckRef(a.t(0), a.sl(1), a.t(2), a.sl(3), a.s(4)) })
	addX("validate.table.check_rows", "table table string", "table", func(a args) (any, error) { return v.TableCheckRows(a.t(0), a.t(1), a.s(2)) })
	addX("validate.table.check_sum", "table table string", "table", func(a args) (any, error) { return v.TableCheckSum(a.t(0), a.t(1), a.s(2)) })
	addX("validate.table.find_duplicates", "table list:string string", "table", func(a args) (any, error) { return v.TableFindDuplicates(a.t(0), a.sl(1), a.s(2)) })
	addX("validate.table.summary", "table", "table", func(a args) (any, error) { return v.TableSummary(a.t(0)) })
	addX("validate.value.compare_decimal", "string string", "int", func(a args) (any, error) { return v.ValueCompareDecimal(a.s(0), a.s(1)) })
	addX("validate.value.is_charset", "string int", "bool", func(a args) (any, error) { return v.ValueIsCharset(a.s(0), a.i(1)) })
	addX("validate.value.is_date", "string enum", "bool", func(a args) (any, error) { return v.ValueIsDate(a.s(0), a.i(1)) })
	addX("validate.value.is_decimal", "string int int", "bool", func(a args) (any, error) { return v.ValueIsDecimal(a.s(0), a.i(1), a.i(2)) })
	addX("validate.value.is_email", "string enum", "bool", func(a args) (any, error) { return v.ValueIsEmail(a.s(0), a.i(1)) })
	addX("validate.value.is_integer", "string", "bool", func(a args) (any, error) { return v.ValueIsInteger(a.s(0)) })
	addX("validate.value.is_postal", "string enum", "bool", func(a args) (any, error) { return v.ValueIsPostal(a.s(0), a.i(1)) })
	addX("validate.value.is_time", "string enum", "bool", func(a args) (any, error) { return v.ValueIsTime(a.s(0), a.i(1)) })
	addX("validate.value.is_year_month", "string", "bool", func(a args) (any, error) { return v.ValueIsYearMonth(a.s(0)) })
	addX("validate.value.matches_mask", "string string", "bool", func(a args) (any, error) { return v.ValueMatchesMask(a.s(0), a.s(1)) })
}
